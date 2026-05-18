"""Patch site/app.js LIBRARY to add or update a single book entry.

The site's app.js follows a very regular hand-written format. Rather than
parsing JS, we walk the file line-by-line, locate the matching series block,
then find any existing book object with the same id and replace it (or insert
a new one before the books array closer). updatedAt is bumped to today.
"""

from __future__ import annotations

import datetime as _dt
import difflib
import re
from pathlib import Path
from typing import Dict, List, Optional, Tuple

from .core import APP_JS, die, info


_BOOK_INDENT = "        "  # 8 spaces, matches existing app.js
_BOOK_PROP_INDENT = "          "  # 10 spaces


def _js_string(value: str) -> str:
    """Render a Python str as a JS single-quoted string with minimal escaping."""

    return "'" + value.replace("\\", "\\\\").replace("'", "\\'") + "'"


def _render_book_lines(
    *,
    series_slug: str,
    book_id: str,
    title: str,
    sequence: str,
    summary: str,
    page_count: int,
    has_pdf: bool,
) -> List[str]:
    cover_path = f"./assets/{series_slug}/{book_id}/cover.jpg"
    pdf_expr = (
        _js_string(f"./assets/{series_slug}/pdf/{book_id}.pdf") if has_pdf else "null"
    )
    return [
        f"{_BOOK_INDENT}{{",
        f"{_BOOK_PROP_INDENT}id: {_js_string(book_id)},",
        f"{_BOOK_PROP_INDENT}title: {_js_string(title)},",
        f"{_BOOK_PROP_INDENT}sequence: {_js_string(sequence)},",
        f"{_BOOK_PROP_INDENT}summary: {_js_string(summary)},",
        f"{_BOOK_PROP_INDENT}cover: {_js_string(cover_path)},",
        f"{_BOOK_PROP_INDENT}pdf: {pdf_expr},",
        f"{_BOOK_PROP_INDENT}pages: pagesWithCover({_js_string(cover_path)}, {_js_string(book_id)}, {page_count}, {_js_string(series_slug)}),",
        f"{_BOOK_INDENT}}},",
    ]


def _find_series_books_range(
    lines: List[str], series_slug: str
) -> Tuple[int, int]:
    """Return ``(books_open_lineno, books_close_lineno)`` 0-indexed.

    ``books_open_lineno`` is the line containing ``books: [``.
    ``books_close_lineno`` is the line containing the matching ``],``.
    """

    series_id_pat = re.compile(rf"^\s*id:\s*'{re.escape(series_slug)}'\s*,\s*$")
    series_line: Optional[int] = None
    for i, line in enumerate(lines):
        if series_id_pat.match(line):
            series_line = i
            break
    if series_line is None:
        die(
            f"could not find series block with id '{series_slug}' in {APP_JS}. "
            "Add the series scaffolding manually first, or use an existing slug."
        )

    books_open: Optional[int] = None
    for i in range(series_line, len(lines)):
        if re.match(r"^\s*books:\s*\[\s*$", lines[i]):
            books_open = i
            break
    if books_open is None:
        die(f"could not find 'books: [' after series '{series_slug}'")

    depth = 1
    for i in range(books_open + 1, len(lines)):
        line = lines[i]
        # count [ and ] occurrences while ignoring those inside single-quoted strings
        for ch in _strip_strings(line):
            if ch == "[":
                depth += 1
            elif ch == "]":
                depth -= 1
                if depth == 0:
                    return books_open, i
    die(f"could not find closing ']' of books array for series '{series_slug}'")
    return 0, 0  # unreachable


def _strip_strings(line: str) -> str:
    """Remove single-quoted string contents from a JS line for bracket counting."""

    return re.sub(r"'(?:\\.|[^'\\])*'", "''", line)


def _find_book_block(
    lines: List[str], books_open: int, books_close: int, book_id: str
) -> Optional[Tuple[int, int]]:
    """Return ``(start_lineno, end_lineno)`` 0-indexed for an existing book block, or None."""

    id_pat = re.compile(rf"^\s*id:\s*'{re.escape(book_id)}'\s*,\s*$")
    open_pat = re.compile(rf"^{_BOOK_INDENT}\{{\s*$")
    close_pat = re.compile(rf"^{_BOOK_INDENT}\}},\s*$")

    i = books_open + 1
    while i < books_close:
        if open_pat.match(lines[i]):
            block_start = i
            block_end: Optional[int] = None
            matched = False
            for j in range(i + 1, books_close):
                if id_pat.match(lines[j]):
                    matched = True
                if close_pat.match(lines[j]):
                    block_end = j
                    break
            if block_end is None:
                die(f"unbalanced book block starting at line {block_start + 1}")
            if matched:
                return block_start, block_end
            i = block_end + 1
        else:
            i += 1
    return None


_UPDATED_AT_PAT = re.compile(r"^(\s*updatedAt:\s*)'([^']*)'(\s*,?\s*)$")


def _bump_updated_at(lines: List[str]) -> None:
    today = _dt.date.today().isoformat()
    for i, line in enumerate(lines):
        m = _UPDATED_AT_PAT.match(line)
        if m:
            lines[i] = f"{m.group(1)}'{today}'{m.group(3)}"
            return


def patch_app_js(
    *,
    series_slug: str,
    book_id: str,
    title: str,
    sequence: str,
    summary: str,
    page_count: int,
    has_pdf: bool,
    dry_run: bool = False,
) -> str:
    """Patch APP_JS to insert/update the book. Returns the unified diff as text."""

    if not APP_JS.exists():
        die(f"{APP_JS} not found")
    original_text = APP_JS.read_text(encoding="utf-8")
    lines = original_text.splitlines(keepends=False)

    books_open, books_close = _find_series_books_range(lines, series_slug)
    block = _find_book_block(lines, books_open, books_close, book_id)

    new_block = _render_book_lines(
        series_slug=series_slug,
        book_id=book_id,
        title=title,
        sequence=sequence,
        summary=summary,
        page_count=page_count,
        has_pdf=has_pdf,
    )

    if block is not None:
        start, end = block
        info(f"replacing existing book '{book_id}' at lines {start + 1}-{end + 1}")
        new_lines = lines[:start] + new_block + lines[end + 1 :]
    else:
        insert_at = books_close
        info(f"inserting new book '{book_id}' before line {insert_at + 1}")
        new_lines = lines[:insert_at] + new_block + lines[insert_at:]

    _bump_updated_at(new_lines)

    new_text = "\n".join(new_lines)
    if original_text.endswith("\n") and not new_text.endswith("\n"):
        new_text += "\n"

    diff = difflib.unified_diff(
        original_text.splitlines(keepends=False),
        new_text.splitlines(keepends=False),
        fromfile=f"a/{APP_JS.name}",
        tofile=f"b/{APP_JS.name}",
        lineterm="",
    )
    diff_text = "\n".join(diff)

    if dry_run:
        return diff_text

    APP_JS.write_text(new_text, encoding="utf-8")
    info(f"wrote {APP_JS}")
    return diff_text


def patch_from_state(
    *,
    series_slug: str,
    book_id: str,
    has_pdf: bool,
    dry_run: bool = False,
) -> str:
    """Convenience: pull title/sequence/summary/page_count from state/series.json."""

    from .core import read_json, state_series_file

    series_path = state_series_file(series_slug)
    if not series_path.exists():
        die(f"series state not found: {series_path}")
    series = read_json(series_path)
    book: Optional[Dict] = None
    for b in series.get("books", []):
        if b.get("id") == book_id:
            book = b
            break
    if not book:
        die(f"book '{book_id}' not in series state {series_path}")
    return patch_app_js(
        series_slug=series_slug,
        book_id=book_id,
        title=book["title"],
        sequence=book.get("sequence", ""),
        summary=book.get("summary", ""),
        page_count=int(book["page_count"]),
        has_pdf=has_pdf,
        dry_run=dry_run,
    )
