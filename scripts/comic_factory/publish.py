"""publish subcommand: patch app.js then call sync-azure.ps1."""

from __future__ import annotations

import argparse
import shutil
import subprocess
import sys
from pathlib import Path

from .appjs_patch import patch_from_state
from .core import (
    SYNC_AZURE_PS1,
    asset_book_dir,
    asset_pdf_dir,
    die,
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


def cmd_publish(args: argparse.Namespace) -> int:
    book_dir = asset_book_dir(args.series, args.book)
    if not book_dir.exists():
        die(f"asset folder missing: {book_dir}. Run `generate` first.")
    cover_jpg = book_dir / "cover.jpg"
    if not cover_jpg.exists() and not args.dry_run:
        die(f"missing {cover_jpg}; run `generate` (without --no-jpg) first.")

    pdf_path = asset_pdf_dir(args.series) / f"{args.book}.pdf"
    has_pdf = pdf_path.exists()
    info(f"PDF for this book: {'yes (' + str(pdf_path) + ')' if has_pdf else 'no'}")

    diff = patch_from_state(
        series_slug=args.series,
        book_id=args.book,
        has_pdf=has_pdf,
        dry_run=args.dry_run,
    )
    if args.dry_run:
        sys.stdout.write(diff + "\n")
        info("dry-run: app.js not modified and sync-azure not invoked")
        return 0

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
    cmd = [pwsh, "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", str(SYNC_AZURE_PS1)]
    info(f"running: {' '.join(cmd)}")
    proc = subprocess.run(cmd)
    if proc.returncode != 0:
        die(f"sync-azure.ps1 exited with code {proc.returncode}")
    info(
        "deployed. Site: https://comicreader199280.z7.web.core.windows.net/ "
        "(may take a moment to propagate)"
    )
    return 0


def register(subparsers: "argparse._SubParsersAction[argparse.ArgumentParser]") -> None:
    p = subparsers.add_parser(
        "publish",
        help="Patch site/app.js for the book then run scripts/sync-azure.ps1.",
    )
    p.add_argument("--series", required=True)
    p.add_argument("--book", required=True)
    p.add_argument(
        "--dry-run",
        action="store_true",
        help="Print the would-be app.js diff and do not deploy.",
    )
    p.add_argument(
        "--no-deploy",
        action="store_true",
        help="Patch app.js but skip sync-azure.ps1.",
    )
    p.set_defaults(func=cmd_publish)
