"""Provider-neutral generation job + provider dispatch."""

from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path
from typing import Any, Dict, List, Optional


@dataclass(frozen=True)
class GenerationJob:
    """One image to generate, neutral across providers."""

    logical_name: str  # 'cover' or 'page-NN'
    prompt: str
    size: str
    quality: str
    seed: Optional[int]


@dataclass(frozen=True)
class GenerationResult:
    logical_name: str
    png_path: Path
    ok: bool
    error: Optional[str] = None


def jobs_from_storyboard(
    storyboard: Dict[str, Any],
    *,
    selected: Optional[List[str]] = None,
) -> List[GenerationJob]:
    """Build a job list from a validated storyboard.

    ``selected`` filters by logical_name (e.g. ['cover', 'page-03']).
    """

    default_size = storyboard.get("default_size", "1024x1536")
    default_quality = storyboard.get("default_quality", "medium")

    jobs: List[GenerationJob] = []
    cover = storyboard["cover"]
    jobs.append(
        GenerationJob(
            logical_name="cover",
            prompt=cover["prompt"],
            size=cover.get("size") or default_size,
            quality=cover.get("quality") or "high",
            seed=cover.get("seed"),
        )
    )
    for page in storyboard["pages"]:
        name = f"page-{page['index']:02d}"
        jobs.append(
            GenerationJob(
                logical_name=name,
                prompt=page["prompt"],
                size=page.get("size") or default_size,
                quality=page.get("quality") or default_quality,
                seed=page.get("seed"),
            )
        )
    if selected:
        wanted = set(selected)
        jobs = [j for j in jobs if j.logical_name in wanted]
        missing = wanted - {j.logical_name for j in jobs}
        if missing:
            from .core import warn

            warn(f"requested logical names not in storyboard: {sorted(missing)}")
    return jobs


def get_provider(name: str):
    if name == "codex":
        from .providers import codex as mod

        return mod
    if name == "codex-exec":
        from .providers import codex_exec as mod

        return mod
    if name == "custom":
        from .providers import custom as mod

        return mod
    raise ValueError(f"unknown provider: {name}")
