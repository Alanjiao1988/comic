"""Comic book factory: pipeline tooling for projects/comic-reader.

Subcommands are exposed through the top-level entry point ``scripts/comicbook.py``.
This package never calls an LLM directly. It renders prompt templates for the
caller agent, validates JSON the agent writes back, drives the image-2 provider,
post-processes assets, patches site/app.js, and runs the existing sync script.
"""

__all__ = ["__version__"]
__version__ = "0.1.0"
