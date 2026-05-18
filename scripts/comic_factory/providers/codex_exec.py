"""Codex CLI exec provider: drive the built-in image_gen tool via `codex exec`.

Reuses the user's existing ChatGPT OAuth login from `codex login`. No
OPENAI_API_KEY required. Much slower per image than the direct image_gen.py
path (5-10 min per call vs. 30-60s) because each call spins up a full codex
agent session, but it does not require any new credentials.

Implementation notes:
- The prompt is fed to ``codex exec`` via **stdin** (with the literal ``-``
  prompt argument), not as an argv positional. This avoids Windows
  cmd.exe argv quoting / Unicode mangling for long multilingual prompts.
- The agent's last message is captured via ``-o <file>`` (much more reliable
  than parsing JSONL stdout), and parsed for ``DONE <path>`` / ``FAILED ...``.
"""

from __future__ import annotations

import os
import shutil
import subprocess
import tempfile
import threading
import time
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path
from typing import Dict, List, Optional, Set

from ..core import REPO_DIR, die, info, warn
from ..jobs import GenerationJob, GenerationResult


_DEFAULT_TIMEOUT_SECONDS = 1500  # 25 min/job; overridable via COMIC_CODEX_EXEC_TIMEOUT
_MIN_PNG_BYTES = 50_000
_CODEX_CACHE_DIR = Path.home() / ".codex" / "generated_images"

# Concurrency-safety state for cache rescue. Codex writes each invocation's
# generated PNG into ``~/.codex/generated_images/<session-uuid>/ig_*.png``.
# When multiple `codex exec` subprocesses run in parallel and finish near the
# same time, naive "newest PNG since started_at" rescue can pick the SAME PNG
# for two different workers (we've seen identical MD5 across page-14 and
# page-16). The lock + claimed-set below serializes the *claim* phase so each
# session dir is mapped to at most one worker.
#
# NOTE: this still does not guarantee correct *story* mapping (if worker A
# enters the lock just before worker B and the candidates list contains both
# A's and B's UUID dirs, we pick by FIFO mtime, which may swap them). Visual
# review at Gate 3 must still catch wrong-page-content issues. The real win
# here is "no two workers ever overwrite their target_png with byte-identical
# data" — which IS the catastrophic bug.
_rescue_lock = threading.Lock()
_claimed_session_dirs: Set[Path] = set()

# Reference images that get attached to `codex exec` via `-i FILE` so the
# multimodal model can SEE them while it composes the image_gen prompt.
# Order matters: character poster is always first (most important = character
# consistency), then the layout/style reference for this job type.
#
# - `character-poster.png`: attached for EVERY job (cover + every page) so the
#   4 protagonists always match the same lineup sheet.
# - `cover-style.jpg`: attached only for `cover` jobs (cover composition).
# - `panel-style.jpg`: attached only for `page-NN` jobs (4-panel layout).
#
# These files live in <repo>/references/. Do not rename them — codex_exec
# looks them up by filename. To swap in updated references, overwrite the
# file in place.
_REFERENCES_DIR = REPO_DIR / "references"
_REF_CHARACTER = _REFERENCES_DIR / "character-poster.png"
_REF_COVER_STYLE = _REFERENCES_DIR / "cover-style.jpg"
_REF_PANEL_STYLE = _REFERENCES_DIR / "panel-style.jpg"


def _reference_images_for(logical_name: str) -> List[Path]:
    """Return the ordered list of reference images to attach for this job.

    Silently skips any reference that does not exist on disk — useful for
    older books or environments where references have not been set up yet.
    """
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


_PROMPT_TEMPLATE = """You are running headless inside `codex exec`. Do these steps in order and then stop. Do not deviate.

You have been given {num_refs} reference image(s) via `-i` attachments. They are, in order:
{ref_descriptions}

STEP 0 (study refs): Before calling image_gen, internalize the attached references. The output image MUST visually match:
- Character appearance, hair, skin tone, clothing colors, accessories, and ages from the CHARACTER POSTER reference — every protagonist (Simon / Mira / Toby / Nono-the-brown-poodle) must be instantly recognizable as the same person/dog across the whole series.
- Aspect ratio, panel layout, framing style, color palette, line-art treatment, speech-bubble shape, and chapter title woodblock from the {layout_ref_label} reference.
- If the prompt below describes a character differently from the poster, the poster wins.

STEP 1: Call the built-in image_gen tool exactly ONCE with these arguments:
- model: gpt-image-2
- size: {size}
- quality: {quality}
- prompt: the text between the markers <<<PROMPT and PROMPT>>> below, verbatim. Do not translate, paraphrase, summarize, or shorten it. Pass it character-for-character including any Chinese text. The attached reference images are your ground truth for visual style; the prompt text describes what should happen IN that style.

<<<PROMPT
{image_prompt}
PROMPT>>>

STEP 2: The image_gen tool returns a local PNG file path. Copy that file to this exact destination, overwriting if it exists:
{target_path}

STEP 3: As your final message, output exactly one line (and nothing else): DONE {target_path}

STEP 4: Stop. Do not call image_gen again. Do not list directories. Do not read other files. Do not summarize what you did.

If image_gen returns an error, your final message must be exactly one line: FAILED <reason>
"""


def _resolve_codex_cli() -> str:
    path = shutil.which("codex")
    if not path:
        die(
            "codex CLI not found on PATH. Install it (npm i -g @openai/codex), "
            "log in with `codex login`, then try again."
        )
    return path


def _verify_png(path: Path) -> Optional[str]:
    if not path.exists():
        return f"output PNG missing at {path}"
    size = path.stat().st_size
    if size < _MIN_PNG_BYTES:
        return f"output PNG too small ({size} bytes); likely truncated"
    try:
        with path.open("rb") as fh:
            magic = fh.read(8)
    except OSError as exc:
        return f"could not read output PNG: {exc}"
    if magic != b"\x89PNG\r\n\x1a\n":
        return "output file is not a valid PNG (bad magic bytes)"
    return None


def _rescue_from_cache(target_png: Path, since_mtime: float) -> Optional[Path]:
    """Scan codex's generated_images cache for a PNG produced after `since_mtime`.

    The codex agent sometimes successfully writes a PNG to its session cache
    (``~/.codex/generated_images/<session-uuid>/ig_<hash>.png``) but then
    reports failure in its final message (e.g. claims it could not get a
    local path back from the image_gen tool). In that case we can still
    salvage the real image by picking the newest PNG in the cache that was
    written after we kicked off the exec call.

    Concurrency safety: candidates are grouped by their containing session
    UUID directory, and the *claim* of a session_dir is done under
    ``_rescue_lock``. A session_dir that has already been claimed by another
    worker is skipped. This guarantees no two workers ever copy the same
    cache PNG to two different target paths (the catastrophic identical-MD5
    bug we observed with concurrency>1).

    Returns the rescued path (already copied to ``target_png``) on success,
    or ``None`` if no usable cached PNG was found.
    """
    if not _CODEX_CACHE_DIR.exists():
        return None

    # Phase 1 (under lock): find an unclaimed session dir whose newest PNG
    # was written after `since_mtime`, then atomically claim it.
    claimed_png: Optional[Path] = None
    with _rescue_lock:
        candidates: List[tuple] = []  # (session_dir, png, mtime)
        for session_dir in _CODEX_CACHE_DIR.iterdir():
            if not session_dir.is_dir():
                continue
            if session_dir in _claimed_session_dirs:
                continue
            best_png: Optional[Path] = None
            best_mtime = 0.0
            for png in session_dir.glob("*.png"):
                try:
                    st = png.stat()
                except OSError:
                    continue
                # Small grace window in case clocks drift between subprocess
                # start and the cache file's mtime being committed.
                if st.st_mtime + 5 < since_mtime:
                    continue
                if st.st_size < _MIN_PNG_BYTES:
                    continue
                if st.st_mtime > best_mtime:
                    best_mtime = st.st_mtime
                    best_png = png
            if best_png is not None:
                candidates.append((session_dir, best_png, best_mtime))

        if not candidates:
            return None

        # FIFO: oldest unclaimed PNG goes to this rescue call. Under
        # ThreadPoolExecutor, the worker that completed its subprocess first
        # also enters this lock first, so oldest-first preserves the
        # subprocess-completion ↔ rescue-call ordering reasonably well.
        candidates.sort(key=lambda x: x[2])
        chosen_session_dir, chosen_png, _ = candidates[0]
        _claimed_session_dirs.add(chosen_session_dir)
        claimed_png = chosen_png

    # Phase 2 (outside lock): verify PNG magic and copy to target.
    try:
        with claimed_png.open("rb") as fh:
            if fh.read(8) != b"\x89PNG\r\n\x1a\n":
                return None
    except OSError:
        return None

    try:
        target_png.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(claimed_png, target_png)
    except OSError as exc:
        warn(f"codex-exec rescue: failed to copy {claimed_png} -> {target_png}: {exc}")
        return None

    info(f"codex-exec rescue: recovered {target_png.name} from cache ({claimed_png})")
    return target_png


def _run_one(
    cli: str,
    job: GenerationJob,
    out_dir: Path,
    timeout_seconds: int,
) -> GenerationResult:
    target_png = out_dir / f"{job.logical_name}.png"
    # Delete any pre-existing file at the target so a stale image from an
    # earlier abandoned run cannot silently pass _verify_png and be reported
    # as "ok" when the agent didn't actually write anything this time.
    if target_png.exists():
        try:
            target_png.unlink()
        except OSError as exc:
            warn(f"codex-exec: could not remove stale {target_png}: {exc}")
    # Use forward slashes in the prompt body so backslash escapes don't bite
    # the agent on either OS.
    target_str = str(target_png).replace("\\", "/")

    refs = _reference_images_for(job.logical_name)
    is_cover = job.logical_name == "cover"
    layout_ref_label = "COVER-STYLE" if is_cover else "PANEL-STYLE (4-panel comic layout)"
    if refs:
        ref_lines: List[str] = []
        for idx, ref in enumerate(refs, start=1):
            if ref.name.startswith("character-poster"):
                label = "CHARACTER POSTER (definitive look of Simon / Mira / Toby + Nono the brown poodle)"
            elif ref.name.startswith("cover-style"):
                label = "COVER-STYLE (how a series cover should be composed)"
            elif ref.name.startswith("panel-style"):
                label = "PANEL-STYLE (4-panel 2x2 comic layout with woodblock title + cream speech bubbles)"
            else:
                label = ref.stem
            ref_lines.append(f"  {idx}. {ref.name} — {label}")
        ref_descriptions = "\n".join(ref_lines)
    else:
        ref_descriptions = "  (none — references/ directory is empty)"

    prompt = _PROMPT_TEMPLATE.format(
        size=job.size,
        quality=job.quality,
        image_prompt=job.prompt,
        target_path=target_str,
        num_refs=len(refs),
        ref_descriptions=ref_descriptions,
        layout_ref_label=layout_ref_label,
    )

    # Capture the agent's final message to a temp file (much more reliable than
    # parsing JSONL stdout).
    last_msg_file = Path(tempfile.mkstemp(prefix="codex-last-", suffix=".txt")[1])
    try:
        cmd = [
            cli,
            "exec",
            "--dangerously-bypass-approvals-and-sandbox",
            "--skip-git-repo-check",
            "--color",
            "never",
            "-C",
            str(REPO_DIR),
            "-o",
            str(last_msg_file),
        ]
        # Attach reference images BEFORE the prompt-from-stdin marker so the
        # agent sees them as part of the initial multimodal context.
        for ref in refs:
            cmd.extend(["-i", str(ref)])
        cmd.append("-")  # read prompt from stdin to bypass argv quoting issues

        ref_summary = ", ".join(r.name for r in refs) if refs else "no refs"
        info(
            f"codex-exec start: {job.logical_name} ({job.size} {job.quality}) "
            f"[refs: {ref_summary}]"
        )
        run_started_at = time.time()
        try:
            proc = subprocess.run(
                cmd,
                input=prompt,
                capture_output=True,
                text=True,
                encoding="utf-8",
                errors="replace",
                timeout=timeout_seconds,
            )
        except subprocess.TimeoutExpired:
            # Even on timeout the agent may have already produced a PNG in the
            # cache before being killed. Try a rescue before giving up.
            rescued = _rescue_from_cache(target_png, run_started_at)
            if rescued is not None and _verify_png(target_png) is None:
                info(f"codex-exec ok (rescued after timeout): {job.logical_name}")
                return GenerationResult(job.logical_name, target_png, ok=True)
            return GenerationResult(
                job.logical_name,
                target_png,
                ok=False,
                error=f"codex exec timed out after {timeout_seconds}s",
            )

        stderr_tail = (proc.stderr or "").strip()[-400:]
        last_msg = ""
        if last_msg_file.exists():
            try:
                last_msg = last_msg_file.read_text(encoding="utf-8", errors="replace").strip()
            except OSError:
                last_msg = ""

        # Policy: ALWAYS take the result from the codex cache, never from
        # whatever the agent may have written at target_png. We've observed
        # the agent reporting "DONE" while having copied the wrong file
        # (e.g. an earlier sibling page) to the destination. The cache,
        # filtered by mtime, is the only trustworthy source. The agent's
        # only real job is to trigger image_gen so a fresh PNG lands in
        # the cache. Remove any in-place copy from the agent first so a
        # genuine cache miss can't accidentally fall back to a stale file.
        if target_png.exists():
            try:
                target_png.unlink()
            except OSError:
                pass

        rescued = _rescue_from_cache(target_png, run_started_at)
        if rescued is not None:
            err = _verify_png(target_png)
            if err is None:
                info(
                    f"codex-exec ok:    {job.logical_name} "
                    f"({target_png.stat().st_size:,} bytes; from cache)"
                )
                return GenerationResult(job.logical_name, target_png, ok=True)
            return GenerationResult(
                job.logical_name,
                target_png,
                ok=False,
                error=f"rescued PNG failed verify: {err}",
            )

        # No fresh PNG in the cache. Treat this as a real failure regardless
        # of what the agent's final message claimed.
        if proc.returncode != 0:
            return GenerationResult(
                job.logical_name,
                target_png,
                ok=False,
                error=(
                    f"codex exec rc={proc.returncode}; no fresh cache PNG; "
                    f"last_msg={last_msg!r}; stderr_tail={stderr_tail!r}"
                ),
            )
        if last_msg.startswith("FAILED"):
            return GenerationResult(
                job.logical_name,
                target_png,
                ok=False,
                error=f"image_gen reported: {last_msg}; no fresh cache PNG",
            )
        return GenerationResult(
            job.logical_name,
            target_png,
            ok=False,
            error=(
                f"agent reported success but no fresh PNG in codex cache; "
                f"last_msg={last_msg!r}"
            ),
        )
    finally:
        try:
            last_msg_file.unlink()
        except OSError:
            pass


def generate(
    jobs: List[GenerationJob],
    *,
    out_dir: Path,
    concurrency: int = 1,
    dry_run: bool = False,
    extra_args: Optional[List[str]] = None,
) -> Dict[str, GenerationResult]:
    if extra_args:
        warn(f"codex-exec provider ignores extra args: {extra_args}")

    cli = _resolve_codex_cli()
    out_dir.mkdir(parents=True, exist_ok=True)
    timeout_seconds = int(os.environ.get("COMIC_CODEX_EXEC_TIMEOUT", str(_DEFAULT_TIMEOUT_SECONDS)))

    results: Dict[str, GenerationResult] = {}

    if dry_run:
        info(f"codex-exec dry-run: would run {len(jobs)} `codex exec` call(s) via {cli}")
        info(f"  repo dir (-C): {REPO_DIR}")
        info(f"  output dir:    {out_dir}")
        info(f"  timeout/job:   {timeout_seconds}s")
        info(f"  concurrency:   {concurrency}")
        for job in jobs:
            info(
                f"  [dry-run] {job.logical_name}: size={job.size} quality={job.quality} "
                f"prompt_chars={len(job.prompt)}"
            )
            results[job.logical_name] = GenerationResult(
                logical_name=job.logical_name,
                png_path=out_dir / f"{job.logical_name}.png",
                ok=True,
            )
        return results

    info(f"codex-exec: {len(jobs)} job(s), concurrency={concurrency}, timeout={timeout_seconds}s/job")
    info("note: each image takes ~5-10 minutes via codex agent overhead")

    if concurrency <= 1:
        for job in jobs:
            results[job.logical_name] = _run_one(cli, job, out_dir, timeout_seconds)
    else:
        with ThreadPoolExecutor(max_workers=concurrency) as pool:
            futures = {
                pool.submit(_run_one, cli, job, out_dir, timeout_seconds): job
                for job in jobs
            }
            for fut in as_completed(futures):
                res = fut.result()
                results[res.logical_name] = res

    return results

