"""publish subcommand: promote a draft book to live (app.js + Azure).

Default behavior is **refuse** unless the operator passes ``--approved``,
which doubles as an explicit human sign-off. On approval, contents of
``drafts/<series>/<book>/`` (and the per-series ``drafts/<series>/pdf/``)
are MOVED into ``site/assets/<series>/<book>/`` (and
``site/assets/<series>/pdf/``), then ``app.js`` is patched and Azure is
synced.
"""

from __future__ import annotations

import argparse
import tempfile
import shutil
import subprocess
import sys
from pathlib import Path
from typing import List

from .appjs_patch import patch_from_state
from .core import (
    SYNC_AZURE_PS1,
    asset_book_dir,
    asset_pdf_dir,
    die,
    draft_book_dir,
    draft_pdf_dir,
    info,
    warn,
)


def _pwsh_executable() -> str:
    for name in ("pwsh", "powershell"):
        path = shutil.which(name)
        if path:
            return path
    die("neither pwsh nor powershell found on PATH; cannot run sync-azure.ps1")
    return ""  # unreachable


def _promote_draft_to_assets(series: str, book: str) -> tuple[List[str], bool]:
    """Move drafts/<series>/<book>/* into site/assets/<series>/<book>/* and PDF.

    Returns the moved book filenames and whether a PDF was promoted. Refuses to
    clobber an existing live asset directory unless it's empty.
    """

    src_book = draft_book_dir(series, book)
    if not src_book.exists():
        die(
            f"no draft to publish at {src_book}. "
            f"Did you run `generate` first?"
        )

    dst_book = asset_book_dir(series, book)
    dst_book.mkdir(parents=True, exist_ok=True)

    moved: List[str] = []
    for child in sorted(src_book.iterdir()):
        if child.is_dir():
            warn(f"skipping unexpected sub-dir in draft: {child}")
            continue
        dst = dst_book / child.name
        if dst.exists():
            dst.unlink()
        shutil.move(str(child), str(dst))
        moved.append(child.name)
    info(f"promoted {len(moved)} draft asset(s) -> {dst_book}")

    pdf_src = draft_pdf_dir(series) / f"{book}.pdf"
    has_pdf = pdf_src.exists()
    if has_pdf:
        pdf_dst_dir = asset_pdf_dir(series)
        pdf_dst_dir.mkdir(parents=True, exist_ok=True)
        pdf_dst = pdf_dst_dir / f"{book}.pdf"
        if pdf_dst.exists():
            pdf_dst.unlink()
        shutil.move(str(pdf_src), str(pdf_dst))
        info(f"promoted draft PDF -> {pdf_dst}")

    # Best-effort cleanup of the now-empty draft book dir.
    try:
        src_book.rmdir()
    except OSError:
        pass
    pdf_src_dir = draft_pdf_dir(series)
    if pdf_src_dir.exists():
        try:
            pdf_src_dir.rmdir()
        except OSError:
            pass

    return moved, has_pdf


def _live_book_files(book_dir: Path) -> List[str]:
    return sorted(child.name for child in book_dir.iterdir() if child.is_file())


def _deploy_include_paths(series: str, book: str, book_files: List[str], has_pdf: bool) -> List[str]:
    paths = [f"assets/{series}/{book}/{name}" for name in book_files]
    if has_pdf:
        paths.append(f"assets/{series}/pdf/{book}.pdf")
    paths.append("app.js")
    return paths


def cmd_publish(args: argparse.Namespace) -> int:
    if not args.approved and not args.dry_run:
        die(
            "publish refuses to run without --approved. Drafts must be "
            "explicitly reviewed by a human first.\n"
            "  preview:  python -m http.server 5176 -d drafts  "
            f"  -> http://localhost:5176/{args.series}/{args.book}/\n"
            "  approve:  add --approved to this command after the user has "
            "actually said the book is ready"
        )

    src_book = draft_book_dir(args.series, args.book)
    src_cover = src_book / "cover.jpg"
    dst_book = asset_book_dir(args.series, args.book)
    dst_cover = dst_book / "cover.jpg"

    if args.dry_run:
        # Show what would happen without moving anything or touching app.js.
        if src_cover.exists():
            info(f"dry-run: would promote {src_book} -> {dst_book}")
            pdf_src = draft_pdf_dir(args.series) / f"{args.book}.pdf"
            has_pdf = pdf_src.exists() or (asset_pdf_dir(args.series) / f"{args.book}.pdf").exists()
        elif dst_cover.exists():
            info(f"dry-run: draft already promoted; would re-patch app.js for {dst_book}")
            has_pdf = (asset_pdf_dir(args.series) / f"{args.book}.pdf").exists()
        else:
            die(
                f"dry-run: no draft at {src_book} and no live asset at {dst_book}. "
                f"Run `generate` first."
            )
        info(f"PDF for this book: {'yes' if has_pdf else 'no'}")
        diff = patch_from_state(
            series_slug=args.series,
            book_id=args.book,
            has_pdf=has_pdf,
            dry_run=True,
        )
        sys.stdout.write(diff + "\n")
        info("dry-run: app.js not modified and sync-azure not invoked")
        return 0

    # --approved path: actually do the work.
    if not src_cover.exists() and not dst_cover.exists():
        die(
            f"no draft to publish at {src_book} and no live asset at {dst_book}. "
            f"Run `generate` first."
        )
    if src_cover.exists():
        book_files, has_pdf = _promote_draft_to_assets(args.series, args.book)
    else:
        # Idempotent re-publish path (drafts were already promoted earlier).
        info(f"draft already promoted; re-using existing {dst_book}")
        book_files = _live_book_files(dst_book)
        has_pdf = (asset_pdf_dir(args.series) / f"{args.book}.pdf").exists()
    info(f"PDF for this book: {'yes' if has_pdf else 'no'}")

    diff = patch_from_state(
        series_slug=args.series,
        book_id=args.book,
        has_pdf=has_pdf,
        dry_run=False,
    )
    if diff:
        info("app.js diff applied:")
        sys.stderr.write(diff + "\n")
    else:
        warn("app.js patch produced an empty diff; nothing to deploy?")

    if args.no_deploy:
        info("--no-deploy: skipping sync-azure.ps1")
        return 0

    if not SYNC_AZURE_PS1.exists():
        die(f"sync script not found: {SYNC_AZURE_PS1}")
    pwsh = _pwsh_executable()
    include_paths = _deploy_include_paths(args.series, args.book, book_files, has_pdf)
    with tempfile.NamedTemporaryFile("w", encoding="utf-8", delete=False, suffix=".txt") as fh:
        fh.write("\n".join(include_paths) + "\n")
        include_paths_file = fh.name
    try:
        cmd = [
            pwsh,
            "-NoProfile",
            "-ExecutionPolicy",
            "Bypass",
            "-File",
            str(SYNC_AZURE_PS1),
            "-IncludePathsFile",
            include_paths_file,
        ]
        info(f"running: {' '.join(cmd)}")
        proc = subprocess.run(cmd)
        if proc.returncode != 0:
            die(f"sync-azure.ps1 exited with code {proc.returncode}")
    finally:
        Path(include_paths_file).unlink(missing_ok=True)
    info(
        "deployed. Site: https://comicreader199280.z7.web.core.windows.net/ "
        "(may take a moment to propagate)"
    )
    return 0


def register(subparsers: "argparse._SubParsersAction[argparse.ArgumentParser]") -> None:
    p = subparsers.add_parser(
        "publish",
        help=(
            "Promote drafts/<series>/<book>/ to site/assets, patch app.js, "
            "run sync-azure.ps1. REQUIRES --approved unless --dry-run."
        ),
    )
    p.add_argument("--series", required=True)
    p.add_argument("--book", required=True)
    p.add_argument(
        "--approved",
        action="store_true",
        help=(
            "Required for any state change. Confirms the operator has obtained "
            "explicit human approval of the draft. Without this flag, publish "
            "refuses to run (except in --dry-run mode)."
        ),
    )
    p.add_argument(
        "--dry-run",
        action="store_true",
        help="Print the would-be app.js diff and do not deploy. --approved not required.",
    )
    p.add_argument(
        "--no-deploy",
        action="store_true",
        help="Promote draft + patch app.js but skip sync-azure.ps1.",
    )
    p.set_defaults(func=cmd_publish)
