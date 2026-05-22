"""Custom HTTP provider for user-supplied image-2 endpoints (e.g. Azure OpenAI)."""

from __future__ import annotations

import asyncio
import base64
import json
import os
from pathlib import Path
from typing import Any, Dict, List, Optional

from ..core import PKG_DIR, die, info, warn
from ..jobs import GenerationJob, GenerationResult


def _load_config() -> Dict[str, Any]:
    cfg_path = PKG_DIR / "providers.json"
    if not cfg_path.exists():
        die(
            f"{cfg_path} not found. Copy providers.json.example to providers.json "
            "and fill in your endpoint + key (or set COMIC_IMAGE2_URL / COMIC_IMAGE2_KEY)."
        )
    raw = json.loads(cfg_path.read_text(encoding="utf-8"))
    if not isinstance(raw, dict) or "custom" not in raw:
        die(f"{cfg_path} must contain a top-level 'custom' object")
    cfg = dict(raw["custom"])
    if env_url := os.environ.get("COMIC_IMAGE2_URL"):
        cfg["endpoint"] = env_url
    if env_key := os.environ.get("COMIC_IMAGE2_KEY"):
        cfg["api_key"] = env_key
    if not cfg.get("endpoint") or not cfg.get("api_key"):
        die(
            "custom provider missing endpoint or api_key. "
            "Fill providers.json or export COMIC_IMAGE2_URL / COMIC_IMAGE2_KEY."
        )
    cfg.setdefault("auth_header", "api-key")
    cfg.setdefault("concurrency", 5)
    return cfg


async def _one(
    client: "httpx.AsyncClient",  # type: ignore[name-defined]
    sem: asyncio.Semaphore,
    job: GenerationJob,
    cfg: Dict[str, Any],
    out_dir: Path,
    dry_run: bool,
) -> GenerationResult:
    png_path = out_dir / f"{job.logical_name}.png"
    if dry_run:
        info(f"[dry-run] custom POST {cfg['endpoint']} for {job.logical_name}")
        return GenerationResult(job.logical_name, png_path, ok=True)

    payload: Dict[str, Any] = {
        "prompt": job.prompt,
        "size": job.size,
        "quality": job.quality,
        "n": 1,
    }
    response_format = cfg.get("response_format", "b64_json")
    if response_format:
        payload["response_format"] = response_format
    if job.seed is not None:
        payload["seed"] = job.seed

    headers = {cfg["auth_header"]: cfg["api_key"], "Content-Type": "application/json"}

    async with sem:
        try:
            resp = await client.post(
                cfg["endpoint"], headers=headers, json=payload, timeout=300.0
            )
        except Exception as exc:  # noqa: BLE001
            return GenerationResult(job.logical_name, png_path, ok=False, error=str(exc))

    if resp.status_code != 200:
        return GenerationResult(
            job.logical_name,
            png_path,
            ok=False,
            error=f"HTTP {resp.status_code}: {resp.text[:300]}",
        )
    try:
        data = resp.json()
    except json.JSONDecodeError as exc:
        return GenerationResult(job.logical_name, png_path, ok=False, error=f"bad JSON: {exc}")

    items = data.get("data") or []
    if not items or "b64_json" not in items[0]:
        return GenerationResult(
            job.logical_name,
            png_path,
            ok=False,
            error="response missing data[0].b64_json",
        )
    png_bytes = base64.b64decode(items[0]["b64_json"])
    png_path.parent.mkdir(parents=True, exist_ok=True)
    png_path.write_bytes(png_bytes)
    return GenerationResult(job.logical_name, png_path, ok=True)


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

    sem = asyncio.Semaphore(int(cfg.get("concurrency", 5)))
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
    out_dir.mkdir(parents=True, exist_ok=True)
    return asyncio.run(_run(jobs, cfg, out_dir, dry_run))
