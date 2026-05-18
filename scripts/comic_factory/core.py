"""Shared helpers: paths, slugs, schemas, prompt rendering, JSON I/O."""

from __future__ import annotations

import json
import re
import sys
import unicodedata
from pathlib import Path
from typing import Any, Dict, Iterable, Mapping, Optional


PKG_DIR = Path(__file__).resolve().parent
REPO_DIR = PKG_DIR.parent.parent  # projects/comic-reader/
SCHEMAS_DIR = PKG_DIR / "schemas"
PROMPTS_DIR = PKG_DIR / "prompts"
STATE_DIR = PKG_DIR / "state"
SITE_DIR = REPO_DIR / "site"
ASSETS_DIR = SITE_DIR / "assets"
APP_JS = SITE_DIR / "app.js"
SYNC_AZURE_PS1 = REPO_DIR / "scripts" / "sync-azure.ps1"


def die(msg: str, code: int = 1) -> "Any":
    print(f"comicbook: error: {msg}", file=sys.stderr)
    raise SystemExit(code)


def warn(msg: str) -> None:
    print(f"comicbook: warning: {msg}", file=sys.stderr)


def info(msg: str) -> None:
    print(f"comicbook: {msg}", file=sys.stderr)


def slugify(text: str, *, max_len: int = 40) -> str:
    """Produce a kebab-case ASCII slug suitable for paths and ids.

    Falls back to ``series`` if the text contains no ASCII-friendly tokens
    (e.g., pure CJK), so the caller can still pass an explicit --slug.
    """

    normalized = unicodedata.normalize("NFKD", text)
    ascii_only = normalized.encode("ascii", "ignore").decode("ascii").lower()
    ascii_only = re.sub(r"[^a-z0-9]+", "-", ascii_only).strip("-")
    if not ascii_only:
        return "series"
    return ascii_only[:max_len].rstrip("-") or "series"


def state_series_dir(slug: str) -> Path:
    return STATE_DIR / slug


def state_series_file(slug: str) -> Path:
    return state_series_dir(slug) / "series.json"


def state_book_dir(slug: str, book_id: str) -> Path:
    return state_series_dir(slug) / book_id


def state_storyboard_file(slug: str, book_id: str) -> Path:
    return state_book_dir(slug, book_id) / "storyboard.json"


def asset_book_dir(slug: str, book_id: str) -> Path:
    return ASSETS_DIR / slug / book_id


def asset_pdf_dir(slug: str) -> Path:
    return ASSETS_DIR / slug / "pdf"


# --- Drafts (review-only, never auto-deployed to Azure) -------------------
# Drafts live at repo root in `drafts/` so they show up nicely on GitHub for
# human review. After explicit human approval (`publish --approved`), their
# contents get *moved* to `site/assets/<series>/<book>/` and then synced.

DRAFTS_DIR = REPO_DIR / "drafts"


def draft_series_dir(slug: str) -> Path:
    return DRAFTS_DIR / slug


def draft_series_file(slug: str) -> Path:
    return draft_series_dir(slug) / "series.json"


def draft_book_dir(slug: str, book_id: str) -> Path:
    return draft_series_dir(slug) / book_id


def draft_storyboard_file(slug: str, book_id: str) -> Path:
    return draft_book_dir(slug, book_id) / "storyboard.json"


def draft_pdf_dir(slug: str) -> Path:
    return draft_series_dir(slug) / "pdf"


def read_json(path: Path) -> Any:
    if not path.exists():
        die(f"not found: {path}")
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except json.JSONDecodeError as exc:
        die(f"invalid JSON in {path}: {exc}")


def write_json(path: Path, data: Any) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(
        json.dumps(data, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )


def load_schema(name: str) -> Dict[str, Any]:
    return json.loads((SCHEMAS_DIR / name).read_text(encoding="utf-8"))


def validate_or_die(instance: Any, schema_name: str) -> None:
    try:
        import jsonschema  # type: ignore
    except ImportError:
        die(
            "jsonschema is not installed. Run: "
            "pip install -r scripts/comic_factory/requirements.txt"
        )
    schema = load_schema(schema_name)
    validator_cls = jsonschema.validators.validator_for(schema)
    validator = validator_cls(schema)
    errors = sorted(validator.iter_errors(instance), key=lambda e: e.path)
    if errors:
        for err in errors:
            location = "/".join(str(p) for p in err.absolute_path) or "<root>"
            print(
                f"comicbook: schema error at {location}: {err.message}",
                file=sys.stderr,
            )
        die(f"{len(errors)} schema error(s) in input")


def render_template(name: str, context: Mapping[str, Any]) -> str:
    """Tiny ``{{key}}`` substitution. Missing keys raise loudly."""

    text = (PROMPTS_DIR / name).read_text(encoding="utf-8")
    used: set[str] = set()

    def _sub(match: "re.Match[str]") -> str:
        key = match.group(1).strip()
        used.add(key)
        if key not in context:
            die(f"prompt template {name} requires '{key}' but it was not provided")
        value = context[key]
        return str(value)

    return re.sub(r"\{\{\s*([a-zA-Z0-9_]+)\s*\}\}", _sub, text)


def read_input_json(source: Optional[str]) -> Any:
    """Read JSON from a file path or '-' for stdin."""

    if source is None or source == "-":
        raw = sys.stdin.read()
        if not raw.strip():
            die("no JSON on stdin; pass --json <path> or pipe JSON in")
        try:
            return json.loads(raw)
        except json.JSONDecodeError as exc:
            die(f"invalid JSON on stdin: {exc}")
    path = Path(source)
    return read_json(path)


def list_existing_series() -> Iterable[str]:
    if not STATE_DIR.exists():
        return []
    return sorted(p.name for p in STATE_DIR.iterdir() if p.is_dir())
