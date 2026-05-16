#!/usr/bin/env python3
"""Comic book factory CLI for projects/comic-reader.

5 subcommands map to the 3 review gates:

  outline-prompt   render the LLM prompt for the series outline (gate 1 input)
  series-init      validate the agent's series JSON, write state/<slug>/series.json
                   ★ Gate 1: review the JSON before continuing
  book-prompt      render the LLM prompt for one book's storyboard (gate 2 input)
  book-init        validate the agent's storyboard JSON, write state/.../storyboard.json
                   ★ Gate 2: review the storyboard before generating images
  generate         call image-2 (codex CLI or custom HTTP) and write PNG + JPG
                   ★ Gate 3: preview locally before publishing
  publish          patch site/app.js LIBRARY and run scripts/sync-azure.ps1

Run `python scripts/comicbook.py <subcommand> --help` for details.
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

# Allow `python scripts/comicbook.py` to import the sibling package.
_PKG_PARENT = Path(__file__).resolve().parent
if str(_PKG_PARENT) not in sys.path:
    sys.path.insert(0, str(_PKG_PARENT))

from comic_factory import outline as _outline  # noqa: E402
from comic_factory import generate as _generate  # noqa: E402
from comic_factory import publish as _publish  # noqa: E402


def _build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="comicbook",
        description=__doc__,
        formatter_class=argparse.RawDescriptionHelpFormatter,
    )
    subparsers = parser.add_subparsers(dest="command", required=True)
    _outline.register(subparsers)
    _generate.register(subparsers)
    _publish.register(subparsers)
    return parser


def main(argv: list[str] | None = None) -> int:
    parser = _build_parser()
    args = parser.parse_args(argv)
    return int(args.func(args) or 0)


if __name__ == "__main__":
    raise SystemExit(main())
