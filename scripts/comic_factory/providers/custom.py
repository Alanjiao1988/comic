"""Custom HTTP provider for Azure AI Foundry gpt-image-2 deployments.

This is the **default provider** for the comic-reader project — it talks
directly to the project's Azure AI Foundry resource (RG `comic`, account
`comic-image2-wus3`, deployment `image2`). The Azure account has
``disableLocalAuth=true`` (MCAPS security governance), so API key auth is
unavailable; we use Entra ID (AAD) token via DefaultAzureCredential.

Key behaviors:

1. **AAD auth (default)**: ``auth_mode=aad`` uses ``DefaultAzureCredential``
   to mint a Cognitive Services bearer token on demand and refresh it
   every call (azure-identity caches under the hood).

2. **Per-job multi-reference**: every job gets ``character-poster.png``
   attached; ``cover`` jobs also get ``cover-style.jpg``; page jobs get
   ``panel-style.jpg``. This mirrors what ``codex_exec.py`` does so the
   visual lock (character look + 4-panel layout) carries over.

3. **Auto endpoint compose**: providing ``account`` + ``deployment``
   in providers.json is enough — the provider builds the right
   ``generations`` / ``edits`` URLs. A full ``endpoint`` URL still works
   for backward compatibility.

4. **Legacy key auth**: if ``api_key`` is set and ``auth_mode != aad``,
   falls back to the old ``api-key`` header — kept for non-Azure
   deployments and dev experimentation.
"""

from __future__ import annotations

import asyncio
import base64
import json
import os
import threading
import time
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

from ..core import PKG_DIR, REPO_DIR, die, info, warn
from ..jobs import GenerationJob, GenerationResult


_REFERENCES_DIR = REPO_DIR / "references"
_REF_CHARACTER = _REFERENCES_DIR / "character-poster.png"
_REF_COVER_STYLE = _REFERENCES_DIR / "cover-style.jpg"
_REF_PANEL_STYLE = _REFERENCES_DIR / "panel-style.jpg"

_DEFAULT_API_VERSION = "2025-04-01-preview"
_DEFAULT_AAD_SCOPE = "https://cognitiveservices.azure.com/.default"

# Module-level singleton AAD credential. azure-identity is thread-safe and
# caches tokens internally; sharing one credential across all workers keeps
# the cache warm so we don't `az account get-access-token` for every job.
_cred_lock = threading.Lock()
_aad_credential = None  # type: ignore[var-annotated]
_aad_token_cache: Dict[str, Tuple[str, float]] = {}


def _get_aad_credential():
    global _aad_credential
    with _cred_lock:
        if _aad_credential is None:
            try:
                from azure.identity import DefaultAzureCredential  # type: ignore
            except ImportError:
                die(
                    "azure-identity is not installed. Run: "
                    "pip install -r scripts/comic_factory/requirements.txt"
                )
            # AzureCliCredential's default process timeout (10s) is too tight on
            # busy Windows worktrees, especially while publish/generate jobs run
            # in parallel. Give `az account get-access-token` enough time to
            # return before falling through the credential chain.
            _aad_credential = DefaultAzureCredential(process_timeout=60)
        return _aad_credential


def _get_aad_token(scope: str) -> str:
    """Return a (cached) bearer token for the given scope.

    Tokens are cached in-process until 5 minutes before expiry. azure-identity
    has its own cache too, but a tiny extra layer here keeps every job's hot
    path away from the credential chain.
    """
    now = time.time()
    cached = _aad_token_cache.get(scope)
    if cached and cached[1] - now > 300:
        return cached[0]
    cred = _get_aad_credential()
    tok = cred.get_token(scope)
    _aad_token_cache[scope] = (tok.token, tok.expires_on)
    return tok.token


def _load_config() -> Dict[str, Any]:
    cfg_path = PKG_DIR / "providers.json"
    if not cfg_path.exists():
        die(
            f"{cfg_path} not found. Copy providers.json.example to providers.json "
            "and fill in your Azure account / deployment (or endpoint + key)."
        )
    raw = json.loads(cfg_path.read_text(encoding="utf-8"))
    if not isinstance(raw, dict) or "custom" not in raw:
        die(f"{cfg_path} must contain a top-level 'custom' object")
    cfg = dict(raw["custom"])

    # Env overrides (handy for CI / one-off swaps without editing the file)
    if env_url := os.environ.get("COMIC_IMAGE2_URL"):
        cfg["endpoint"] = env_url
    if env_key := os.environ.get("COMIC_IMAGE2_KEY"):
        cfg["api_key"] = env_key
    if env_acct := os.environ.get("COMIC_IMAGE2_ACCOUNT"):
        cfg["account"] = env_acct
    if env_dep := os.environ.get("COMIC_IMAGE2_DEPLOYMENT"):
        cfg["deployment"] = env_dep
    if env_mode := os.environ.get("COMIC_IMAGE2_AUTH_MODE"):
        cfg["auth_mode"] = env_mode

    # Defaults
    cfg.setdefault("api_version", _DEFAULT_API_VERSION)
    cfg.setdefault("aad_scope", _DEFAULT_AAD_SCOPE)
    cfg.setdefault("concurrency", 4)
    # gpt-image-2 returns b64_json by default and REJECTS an explicit
    # `response_format` field, while older gpt-image-1 / dall-e-3 require it.
    # We default to "" (drop the field) so the Azure Foundry gpt-image-2
    # default config works out of the box; set this in providers.json only
    # if you're targeting an older deployment that needs it.
    cfg.setdefault("response_format", "")
    cfg.setdefault("multi_image_field", "image[]")
    # gpt-image-2 quota is per-minute; on 429 wait at least this many
    # seconds before retrying, then back off linearly.
    cfg.setdefault("max_429_retries", 6)

    # Default auth_mode: aad if no api_key configured, else key (back-compat)
    if "auth_mode" not in cfg:
        cfg["auth_mode"] = "key" if cfg.get("api_key") else "aad"

    # Auto-compose endpoint from account + deployment if not already provided
    if not cfg.get("endpoint"):
        account = cfg.get("account")
        deployment = cfg.get("deployment")
        if not account or not deployment:
            die(
                "custom provider: provide either 'endpoint' OR both "
                "'account' and 'deployment' in providers.json (account = "
                "Azure resource name, e.g. 'comic-image2-wus3')."
            )
        cfg["endpoint"] = (
            f"https://{account}.cognitiveservices.azure.com"
            f"/openai/deployments/{deployment}/images/generations"
            f"?api-version={cfg['api_version']}"
        )

    if cfg["auth_mode"] == "key" and not cfg.get("api_key"):
        die(
            "custom provider: auth_mode=key requires 'api_key' in providers.json "
            "or COMIC_IMAGE2_KEY env var."
        )
    if cfg["auth_mode"] not in {"aad", "key"}:
        die(f"custom provider: auth_mode must be 'aad' or 'key', got {cfg['auth_mode']!r}")

    cfg.setdefault("auth_header", "api-key")
    return cfg


def _reference_images_for(logical_name: str) -> List[Path]:
    """Pick reference images for this job. Mirrors codex_exec.py order."""
    refs: List[Path] = []
    if _REF_CHARACTER.exists():
        refs.append(_REF_CHARACTER)
    if logical_name == "cover":
        if _REF_COVER_STYLE.exists():
            refs.append(_REF_COVER_STYLE)
    else:
        if _REF_PANEL_STYLE.exists():
            refs.append(_REF_PANEL_STYLE)
    return refs


def _edits_endpoint(endpoint: str) -> str:
    if "/images/generations" in endpoint:
        return endpoint.replace("/images/generations", "/images/edits")
    if "/images/edits" in endpoint:
        return endpoint
    # No /images/ at all — assume caller already supplied an edits URL
    return endpoint


def _mime_type_for(path: Path) -> str:
    suffix = path.suffix.lower()
    if suffix == ".png":
        return "image/png"
    if suffix in {".jpg", ".jpeg"}:
        return "image/jpeg"
    return "application/octet-stream"


def _parse_retry_after(resp: "httpx.Response", *, default: int) -> int:  # type: ignore[name-defined]
    """Best-effort retry-after parsing. Always returns at least `default`."""
    val = resp.headers.get("Retry-After") or resp.headers.get("retry-after")
    if val:
        try:
            return max(int(float(val)), default)
        except ValueError:
            pass
    # Some Azure errors embed "Please retry after N seconds" in the body
    body = (resp.text or "")[:400]
    import re

    m = re.search(r"retry after (\d+)\s*seconds?", body, flags=re.IGNORECASE)
    if m:
        try:
            return max(int(m.group(1)), default)
        except ValueError:
            pass
    return default


def _build_auth_headers(cfg: Dict[str, Any]) -> Dict[str, str]:
    if cfg["auth_mode"] == "aad":
        token = _get_aad_token(cfg["aad_scope"])
        return {"Authorization": f"Bearer {token}"}
    return {cfg["auth_header"]: cfg["api_key"]}


def _decode_image_response(
    resp: "httpx.Response",  # type: ignore[name-defined]
    job: GenerationJob,
    png_path: Path,
) -> GenerationResult:
    if resp.status_code != 200:
        return GenerationResult(
            job.logical_name,
            png_path,
            ok=False,
            error=f"HTTP {resp.status_code}: {resp.text[:400]}",
        )
    try:
        data = resp.json()
    except json.JSONDecodeError as exc:
        return GenerationResult(job.logical_name, png_path, ok=False, error=f"bad JSON: {exc}")

    items = data.get("data") or []
    if not items:
        return GenerationResult(
            job.logical_name,
            png_path,
            ok=False,
            error="response missing data[0]",
        )
    item = items[0]
    if "b64_json" in item and item["b64_json"]:
        png_bytes = base64.b64decode(item["b64_json"])
    elif "url" in item and item["url"]:
        # Some Azure API versions only return URL even with response_format=b64_json
        # for content-policy reasons. Fall back to fetching it.
        try:
            import httpx  # type: ignore

            with httpx.Client(timeout=120.0) as c:
                r2 = c.get(item["url"])
                if r2.status_code != 200:
                    return GenerationResult(
                        job.logical_name,
                        png_path,
                        ok=False,
                        error=f"fetching url failed: HTTP {r2.status_code}",
                    )
                png_bytes = r2.content
        except Exception as exc:  # noqa: BLE001
            return GenerationResult(job.logical_name, png_path, ok=False, error=f"url fetch: {exc}")
    else:
        return GenerationResult(
            job.logical_name,
            png_path,
            ok=False,
            error=f"response data[0] missing b64_json and url; keys={list(item.keys())}",
        )

    png_path.parent.mkdir(parents=True, exist_ok=True)
    png_path.write_bytes(png_bytes)
    return GenerationResult(job.logical_name, png_path, ok=True)


async def _post_with_references(
    client: "httpx.AsyncClient",  # type: ignore[name-defined]
    cfg: Dict[str, Any],
    payload: Dict[str, Any],
    references: List[Path],
) -> "httpx.Response":  # type: ignore[name-defined]
    """POST to /images/edits with N reference images attached.

    Azure OpenAI image edits accepts multiple input images by repeating the
    ``image`` (or ``image[]``) multipart field. ``cfg["multi_image_field"]``
    controls the field name; defaults to ``image[]`` (most-compatible name).
    For a single-image call, the singular ``image`` field is more universal
    so we use that automatically.
    """
    headers = _build_auth_headers(cfg)
    form_data = {k: str(v) for k, v in payload.items()}
    field_name = "image" if len(references) == 1 else cfg["multi_image_field"]
    files = []
    handles = []
    try:
        for ref in references:
            fh = ref.open("rb")
            handles.append(fh)
            files.append((field_name, (ref.name, fh, _mime_type_for(ref))))
        return await client.post(
            _edits_endpoint(cfg["endpoint"]),
            headers=headers,
            data=form_data,
            files=files,
            timeout=600.0,
        )
    finally:
        for fh in handles:
            try:
                fh.close()
            except Exception:  # noqa: BLE001
                pass


async def _post_generations(
    client: "httpx.AsyncClient",  # type: ignore[name-defined]
    cfg: Dict[str, Any],
    payload: Dict[str, Any],
) -> "httpx.Response":  # type: ignore[name-defined]
    headers = _build_auth_headers(cfg)
    return await client.post(
        cfg["endpoint"],
        headers={**headers, "Content-Type": "application/json"},
        json=payload,
        timeout=600.0,
    )


async def _one(
    client: "httpx.AsyncClient",  # type: ignore[name-defined]
    sem: asyncio.Semaphore,
    job: GenerationJob,
    cfg: Dict[str, Any],
    out_dir: Path,
    dry_run: bool,
) -> GenerationResult:
    png_path = out_dir / f"{job.logical_name}.png"
    references = _reference_images_for(job.logical_name)
    use_edits = bool(references)

    if dry_run:
        endpoint = _edits_endpoint(cfg["endpoint"]) if use_edits else cfg["endpoint"]
        info(
            f"[dry-run] custom POST {endpoint} for {job.logical_name} "
            f"with {len(references)} reference(s)"
        )
        return GenerationResult(job.logical_name, png_path, ok=True)

    payload: Dict[str, Any] = {
        "prompt": job.prompt,
        "size": job.size,
        "quality": job.quality,
        "n": 1,
    }
    response_format = cfg.get("response_format")
    if response_format:
        payload["response_format"] = response_format
    if job.seed is not None:
        payload["seed"] = job.seed

    async with sem:
        for attempt in range(int(cfg.get("max_429_retries", 6)) + 1):
            try:
                if use_edits:
                    resp = await _post_with_references(client, cfg, payload, references)
                else:
                    resp = await _post_generations(client, cfg, payload)
            except Exception as exc:  # noqa: BLE001
                return GenerationResult(job.logical_name, png_path, ok=False, error=str(exc))

            if resp.status_code != 429:
                break

            # Honor Retry-After header if present, otherwise parse the
            # error body for "retry after N seconds", otherwise back off
            # exponentially (60s, 90s, 120s, ...). Default base = 60s
            # because gpt-image-2 quotas measure per-minute.
            wait = _parse_retry_after(resp, default=60 + attempt * 15)
            if attempt >= int(cfg.get("max_429_retries", 6)):
                break
            warn(
                f"  {job.logical_name}: HTTP 429 rate limit; "
                f"waiting {wait}s (attempt {attempt + 1}/{cfg.get('max_429_retries', 6)})"
            )
            await asyncio.sleep(wait)

    return _decode_image_response(resp, job, png_path)


async def _run(
    jobs: List[GenerationJob],
    cfg: Dict[str, Any],
    out_dir: Path,
    dry_run: bool,
) -> Dict[str, GenerationResult]:
    try:
        import httpx  # type: ignore
    except ImportError:
        die(
            "httpx is not installed. Run: "
            "pip install -r scripts/comic_factory/requirements.txt"
        )

    sem = asyncio.Semaphore(int(cfg.get("concurrency", 4)))
    results: Dict[str, GenerationResult] = {}
    async with httpx.AsyncClient() as client:
        tasks = [
            asyncio.create_task(_one(client, sem, job, cfg, out_dir, dry_run))
            for job in jobs
        ]
        for fut in asyncio.as_completed(tasks):
            res = await fut
            results[res.logical_name] = res
            status = "ok" if res.ok else f"FAILED: {res.error}"
            info(f"  {res.logical_name}: {status}")
    return results


def generate(
    jobs: List[GenerationJob],
    *,
    out_dir: Path,
    concurrency: Optional[int] = None,
    dry_run: bool = False,
    extra_args: Optional[List[str]] = None,
) -> Dict[str, GenerationResult]:
    if extra_args:
        warn(f"custom provider ignores extra args: {extra_args}")
    cfg = _load_config()
    if concurrency is not None:
        cfg["concurrency"] = concurrency

    refs_total = sum(1 for p in (_REF_CHARACTER, _REF_COVER_STYLE, _REF_PANEL_STYLE) if p.exists())
    auth_label = "AAD (Entra ID)" if cfg["auth_mode"] == "aad" else "api-key"
    info(f"custom provider: endpoint={cfg['endpoint']}")
    info(f"custom provider: auth_mode={auth_label}, concurrency={cfg['concurrency']}")
    info(f"custom provider: reference images on disk: {refs_total}/3 (character + cover-style + panel-style)")

    # Pre-mint AAD token once before fan-out so any credential failure surfaces
    # in a single readable error instead of N parallel ones.
    if cfg["auth_mode"] == "aad" and not dry_run:
        try:
            _get_aad_token(cfg["aad_scope"])
        except Exception as exc:  # noqa: BLE001
            die(
                f"custom provider: failed to mint AAD token for {cfg['aad_scope']}: {exc}.\n"
                "Make sure you've run `az login` and have a Cognitive Services User "
                "(or higher) role assignment on the target account."
            )

    out_dir.mkdir(parents=True, exist_ok=True)
    return asyncio.run(_run(jobs, cfg, out_dir, dry_run))
