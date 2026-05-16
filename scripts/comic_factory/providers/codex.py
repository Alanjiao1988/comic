"""Codex CLI provider: shell out to ~/.codex/skills/.system/imagegen/scripts/image_gen.py."""

from __future__ import annotations

import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path
from typing import Dict, List, Optional

from ..core import die, info, warn
from ..jobs import GenerationJob, GenerationResult


def _resolve_codex_cli() -> Path:
    explicit = os.environ.get("IMAGE_GEN")
    if explicit:
        p = Path(explicit)
        if p.exists():
            return p
        warn(f"IMAGE_GEN={explicit} does not exist; falling back to default location")
    codex_home = Path(os.environ.get("CODEX_HOME", str(Path.home() / ".codex")))
    candidate = codex_home / "skills" / ".system" / "imagegen" / "scripts" / "image_gen.py"
    if not candidate.exists():
        die(
            f"codex image_gen.py not found at {candidate}. "
            "Set $CODEX_HOME or $IMAGE_GEN, or use --provider custom."
        )
    return candidate


def _python_executable() -> str:
    """Pick a Python interpreter for the subprocess.

    Prefer the current interpreter so dependencies (openai) match the env the
    user already configured for image_gen.py.
    """

    return sys.executable or shutil.which("python") or "python"


def generate(
    jobs: List[GenerationJob],
    *,
    out_dir: Path,
    concurrency: int = 5,
    dry_run: bool = False,
    extra_args: Optional[List[str]] = None,
) -> Dict[str, GenerationResult]:
    """Generate ``jobs`` via the codex image_gen.py CLI.

    Returns a mapping from ``job.logical_name`` to :class:`GenerationResult`.
    PNG outputs land under ``out_dir/<logical_name>.png``.
    """

    cli = _resolve_codex_cli()
    out_dir.mkdir(parents=True, exist_ok=True)

    if not dry_run and not os.environ.get("OPENAI_API_KEY"):
        die("OPENAI_API_KEY is not set (required by codex image_gen.py). "
            "Either export it, or run with --dry-run, or use --provider custom.")

    results: Dict[str, GenerationResult] = {}

    with tempfile.TemporaryDirectory(prefix="comic-factory-") as tmp:
        jsonl_path = Path(tmp) / "prompts.jsonl"
        with jsonl_path.open("w", encoding="utf-8") as fh:
            for job in jobs:
                entry = {
                    "prompt": job.prompt,
                    "size": job.size,
                    "quality": job.quality,
                    "out": f"{job.logical_name}.png",
                }
                if job.seed is not None:
                    # image_gen.py accepts arbitrary pass-through fields per job
                    entry["seed"] = job.seed
                fh.write(json.dumps(entry, ensure_ascii=False) + "\n")

        cmd: List[str] = [
            _python_executable(),
            str(cli),
            "generate-batch",
            "--input",
            str(jsonl_path),
            "--out-dir",
            str(out_dir),
            "--concurrency",
            str(concurrency),
            "--force",
        ]
        if dry_run:
            cmd.append("--dry-run")
        if extra_args:
            cmd.extend(extra_args)

        info(f"codex provider: running {' '.join(cmd[1:])}")
        proc = subprocess.run(cmd, capture_output=True, text=True)
        if proc.stdout:
            sys.stderr.write(proc.stdout)
        if proc.stderr:
            sys.stderr.write(proc.stderr)
        if proc.returncode != 0:
            die(f"codex image_gen.py exited with code {proc.returncode}")

        for job in jobs:
            png_path = out_dir / f"{job.logical_name}.png"
            if dry_run:
                results[job.logical_name] = GenerationResult(
                    logical_name=job.logical_name,
                    png_path=png_path,
                    ok=True,
                )
                continue
            if png_path.exists() and png_path.stat().st_size > 0:
                results[job.logical_name] = GenerationResult(
                    logical_name=job.logical_name,
                    png_path=png_path,
                    ok=True,
                )
            else:
                results[job.logical_name] = GenerationResult(
                    logical_name=job.logical_name,
                    png_path=png_path,
                    ok=False,
                    error="output file missing or empty",
                )
    return results
