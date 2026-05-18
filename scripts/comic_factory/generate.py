"""generate subcommand: storyboard.json -> image-2 -> PNG -> JPG (+ optional PDF).

Outputs go to ``drafts/<series>/<book>/`` (review-only). Approved books are
later promoted to ``site/assets/<series>/<book>/`` by ``publish --approved``.
"""

from __future__ import annotations

import argparse
import shutil
from pathlib import Path
from typing import Any, Dict, List, Optional

from .core import (
    asset_book_dir,
    asset_pdf_dir,
    die,
    draft_book_dir,
    draft_pdf_dir,
    info,
    read_json,
    state_storyboard_file,
    validate_or_die,
    warn,
)
from .jobs import GenerationResult, get_provider, jobs_from_storyboard
from .postprocess import assemble_pdf, convert_dir


def _parse_pages(spec: Optional[str]) -> Optional[List[str]]:
    if not spec:
        return None
    out: List[str] = []
    for token in spec.split(","):
        token = token.strip().lower()
        if not token:
            continue
        if token == "cover":
            out.append("cover")
            continue
        if token.startswith("page-"):
            out.append(token)
            continue
        # plain number -> page-NN
        try:
            n = int(token)
        except ValueError:
            die(f"--pages: cannot parse {token!r}; use 'cover', 'page-03', or '3'")
        out.append(f"page-{n:02d}")
    return out


def cmd_generate(args: argparse.Namespace) -> int:
    sb_path = state_storyboard_file(args.series, args.book)
    if not sb_path.exists():
        die(f"storyboard not found: {sb_path}. Run `book-init` first.")
    storyboard = read_json(sb_path)
    validate_or_die(storyboard, "storyboard.schema.json")

    selected: Optional[List[str]] = None
    if args.cover_only:
        selected = ["cover"]
    elif args.pages:
        selected = _parse_pages(args.pages)

    jobs = jobs_from_storyboard(storyboard, selected=selected)
    if not jobs:
        die("no jobs selected")

    out_dir = draft_book_dir(args.series, args.book)
    out_dir.mkdir(parents=True, exist_ok=True)
    info(f"output dir: {out_dir}  (DRAFT — not on website until `publish --approved`)")
    info(f"provider:   {args.provider}")
    info(f"jobs:       {len(jobs)} ({', '.join(j.logical_name for j in jobs)})")

    provider = get_provider(args.provider)
    results: Dict[str, GenerationResult] = provider.generate(
        jobs,
        out_dir=out_dir,
        concurrency=args.concurrency,
        dry_run=args.dry_run,
    )

    failed = [r for r in results.values() if not r.ok]
    for r in failed:
        warn(f"FAILED {r.logical_name}: {r.error}")
    if failed and not args.allow_partial:
        die(
            f"{len(failed)} job(s) failed. Re-run with "
            f"`--pages {','.join(r.logical_name for r in failed)}` after fixing, "
            f"or pass --allow-partial to convert + proceed anyway."
        )

    if args.no_jpg or args.dry_run:
        info("skipped JPG conversion (--no-jpg or --dry-run)")
    else:
        info("converting PNG -> JPG")
        jpgs = convert_dir(out_dir, quality=args.jpg_quality)
        if args.pdf:
            pdf_out = draft_pdf_dir(args.series) / f"{args.book}.pdf"
            assemble_pdf(jpgs, pdf_out)

    info("Gate 3 reached. Preview locally before publish:")
    info("  cd projects/comic-reader && python -m http.server 5176 -d drafts")
    info(f"  then browse /{args.series}/{args.book}/")
    info("When (and only when) the user has explicitly approved, run:")
    info(f"  python scripts/comicbook.py publish --series {args.series} --book {args.book} --approved")
    return 0 if not failed else 2


def register(subparsers: "argparse._SubParsersAction[argparse.ArgumentParser]") -> None:
    p = subparsers.add_parser(
        "generate",
        help="Call image-2 for a book's storyboard, write PNG + JPG into site/assets (gate 3).",
    )
    p.add_argument("--series", required=True)
    p.add_argument("--book", required=True)
    p.add_argument(
        "--provider",
        choices=["codex", "codex-exec", "custom"],
        default="codex",
        help=(
            "Image generator. 'codex' shells out to image_gen.py (needs OPENAI_API_KEY). "
            "'codex-exec' drives the built-in image_gen tool via `codex exec` "
            "(reuses ChatGPT login, ~5-10 min/image). 'custom' POSTs your endpoint."
        ),
    )
    p.add_argument("--concurrency", type=int, default=5)
    p.add_argument(
        "--pages",
        default=None,
        help=(
            "Comma-separated subset to (re)generate: 'cover', 'page-03', or "
            "plain '3'. Default: every cover + page in the storyboard."
        ),
    )
    p.add_argument(
        "--cover-only",
        action="store_true",
        help="Shortcut for --pages cover.",
    )
    p.add_argument("--no-jpg", action="store_true", help="Skip PNG -> JPG conversion.")
    p.add_argument("--jpg-quality", type=int, default=85)
    p.add_argument("--pdf", action="store_true", help="Also assemble a PDF under assets/<series>/pdf/.")
    p.add_argument(
        "--allow-partial",
        action="store_true",
        help="Continue even if some jobs fail.",
    )
    p.add_argument(
        "--dry-run",
        action="store_true",
        help="Do not call the image API or write JPG; print what would happen.",
    )
    p.set_defaults(func=cmd_generate)
