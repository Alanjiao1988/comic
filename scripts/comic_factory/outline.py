"""Subcommands: outline-prompt, series-init, book-prompt, book-init."""

from __future__ import annotations

import argparse
import json
from typing import Any, Dict, List

from .core import (
    die,
    info,
    read_input_json,
    render_template,
    slugify,
    state_book_dir,
    state_series_dir,
    state_series_file,
    state_storyboard_file,
    validate_or_die,
    write_json,
)


# --- gate 1 -----------------------------------------------------------------


def cmd_outline_prompt(args: argparse.Namespace) -> int:
    slug = args.slug or slugify(args.topic)
    if not slug:
        die("could not derive slug from topic; pass --slug")
    context: Dict[str, Any] = {
        "topic": args.topic,
        "slug": slug,
        "target_age": args.age,
        "book_count": args.books,
        "default_page_count": args.page_count,
        "language": args.language,
        "style_hint": args.style or "(no extra hint provided; pick your own coherent style)",
    }
    print(render_template("series_outline.md", context))
    info(f"derived slug: {slug}")
    return 0


def cmd_series_init(args: argparse.Namespace) -> int:
    payload = read_input_json(args.json)
    if not isinstance(payload, dict):
        die("series JSON must be an object at the top level")

    if args.slug and payload.get("slug") != args.slug:
        die(
            f"--slug={args.slug!r} but JSON has slug={payload.get('slug')!r}; "
            "fix the JSON or drop --slug"
        )
    if args.topic and payload.get("topic") != args.topic:
        die(
            f"--topic={args.topic!r} but JSON has topic={payload.get('topic')!r}; "
            "fix one of them"
        )

    validate_or_die(payload, "series.schema.json")

    slug = payload["slug"]
    ids = [b["id"] for b in payload["books"]]
    if len(ids) != len(set(ids)):
        die(f"book ids are not unique: {ids}")

    target = state_series_file(slug)
    if target.exists() and not args.force:
        die(f"{target} already exists; pass --force to overwrite")
    write_json(target, payload)
    info(f"wrote {target}")
    info(f"books in this series: {', '.join(ids)}")
    info("Gate 1 reached. Review the JSON, then run `book-prompt`.")
    return 0


# --- gate 2 -----------------------------------------------------------------


def _format_character_bible(entries: List[Dict[str, Any]] | None) -> str:
    if not entries:
        return "  (none)"
    lines: List[str] = []
    for ent in entries:
        anchor = ent.get("anchor", "")
        anchor_part = f" [anchor: {anchor}]" if anchor else ""
        lines.append(f"  - **{ent['name']}**{anchor_part}: {ent['description']}")
    return "\n".join(lines)


def _load_series_or_die(slug: str) -> Dict[str, Any]:
    path = state_series_file(slug)
    if not path.exists():
        die(f"series state not found: {path}. Run `series-init` first.")
    data = read_input_json(str(path))
    validate_or_die(data, "series.schema.json")
    return data


def _book_entry_or_die(series: Dict[str, Any], book_id: str) -> Dict[str, Any]:
    for book in series["books"]:
        if book["id"] == book_id:
            return book
    available = ", ".join(b["id"] for b in series["books"])
    die(f"book {book_id!r} not in series {series['slug']!r}. Available: {available}")
    return {}  # unreachable


def cmd_book_prompt(args: argparse.Namespace) -> int:
    series = _load_series_or_die(args.series)
    book = _book_entry_or_die(series, args.book)

    context: Dict[str, Any] = {
        "series_slug": series["slug"],
        "series_title": series["title"],
        "target_age": series.get("target_age", "kid"),
        "art_style": series["art_style"],
        "negative_style": series.get(
            "negative_style", "no on-image text, no logos, no scary faces"
        ),
        "character_bible_block": _format_character_bible(series.get("character_bible")),
        "book_id": book["id"],
        "sequence": book.get("sequence", ""),
        "book_title": book["title"],
        "summary": book.get("summary", ""),
        "plot_synopsis": book.get("plot_synopsis", "(none provided)"),
        "page_count": book["page_count"],
        "default_size": args.default_size,
        "default_quality": args.default_quality,
    }
    print(render_template("book_storyboard.md", context))
    return 0


def cmd_book_init(args: argparse.Namespace) -> int:
    series = _load_series_or_die(args.series)
    book = _book_entry_or_die(series, args.book)

    payload = read_input_json(args.json)
    if not isinstance(payload, dict):
        die("storyboard JSON must be an object at the top level")

    if payload.get("series_slug") != series["slug"]:
        die(
            f"storyboard.series_slug={payload.get('series_slug')!r} does not match "
            f"series {series['slug']!r}"
        )
    if payload.get("book_id") != book["id"]:
        die(
            f"storyboard.book_id={payload.get('book_id')!r} does not match book "
            f"{book['id']!r}"
        )

    validate_or_die(payload, "storyboard.schema.json")

    expected_count = book["page_count"]
    pages = payload["pages"]
    if len(pages) != expected_count:
        die(
            f"page_count mismatch: series says {expected_count}, "
            f"storyboard has {len(pages)} pages"
        )
    indexes = [p["index"] for p in pages]
    if indexes != list(range(1, expected_count + 1)):
        die(
            f"page indexes must be 1..{expected_count} in order; got {indexes}"
        )

    target = state_storyboard_file(series["slug"], book["id"])
    if target.exists() and not args.force:
        die(f"{target} already exists; pass --force to overwrite")
    write_json(target, payload)
    info(f"wrote {target}")
    info(
        f"Gate 2 reached. Review {target} then run `generate "
        f"--series {series['slug']} --book {book['id']}`."
    )
    return 0


# --- argparse wiring --------------------------------------------------------


def register(subparsers: "argparse._SubParsersAction[argparse.ArgumentParser]") -> None:
    p = subparsers.add_parser(
        "outline-prompt",
        help="Render the LLM prompt for the series outline (gate 1 input).",
    )
    p.add_argument("--topic", required=True, help="Series topic, e.g. 世界七大奇迹")
    p.add_argument("--books", type=int, default=7, help="Target number of books in the series.")
    p.add_argument("--age", default="6-8", help="Target age band (default: 6-8).")
    p.add_argument(
        "--page-count",
        type=int,
        default=20,
        help="Default page count per book the LLM should aim for.",
    )
    p.add_argument(
        "--language",
        default="Chinese (Simplified)",
        help="Language for prose fields (default: Chinese (Simplified)).",
    )
    p.add_argument("--style", default=None, help="Optional style hint passed into the prompt.")
    p.add_argument(
        "--slug",
        default=None,
        help="Override derived slug. Required if topic has no ASCII chars.",
    )
    p.set_defaults(func=cmd_outline_prompt)

    p = subparsers.add_parser(
        "series-init",
        help="Validate the LLM's series JSON and write it to state/<slug>/series.json (gate 1).",
    )
    p.add_argument("--json", default="-", help="Path to JSON file or '-' for stdin (default).")
    p.add_argument("--slug", default=None, help="Optional consistency check.")
    p.add_argument("--topic", default=None, help="Optional consistency check.")
    p.add_argument("--force", action="store_true", help="Overwrite existing series.json.")
    p.set_defaults(func=cmd_series_init)

    p = subparsers.add_parser(
        "book-prompt",
        help="Render the LLM prompt for a single book's storyboard (gate 2 input).",
    )
    p.add_argument("--series", required=True, help="Series slug.")
    p.add_argument("--book", required=True, help="Book id from series.books[].id.")
    p.add_argument(
        "--default-size",
        default="1024x1536",
        help="Default image size suggested to the LLM (default: 1024x1536 portrait).",
    )
    p.add_argument(
        "--default-quality",
        default="medium",
        choices=["low", "medium", "high", "auto"],
    )
    p.set_defaults(func=cmd_book_prompt)

    p = subparsers.add_parser(
        "book-init",
        help="Validate the LLM's storyboard JSON and write it to state/<slug>/<book>/storyboard.json (gate 2).",
    )
    p.add_argument("--series", required=True)
    p.add_argument("--book", required=True)
    p.add_argument("--json", default="-")
    p.add_argument("--force", action="store_true")
    p.set_defaults(func=cmd_book_init)
