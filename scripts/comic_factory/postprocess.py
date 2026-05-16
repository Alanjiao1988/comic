"""PNG -> JPG conversion and optional PDF assembly."""

from __future__ import annotations

from pathlib import Path
from typing import Iterable, List, Optional

from .core import die, info, warn


def _require_pil():
    try:
        from PIL import Image  # type: ignore
    except ImportError:
        die(
            "Pillow is not installed. Run: "
            "pip install -r scripts/comic_factory/requirements.txt"
        )
    return Image


def png_to_jpg(png_path: Path, *, quality: int = 85, force: bool = True) -> Path:
    """Convert a PNG to a JPG sibling. Returns the JPG path.

    Transparent backgrounds are flattened to white because the comic-reader
    site renders against a light background.
    """

    Image = _require_pil()
    jpg_path = png_path.with_suffix(".jpg")
    if jpg_path.exists() and not force:
        return jpg_path
    with Image.open(png_path) as img:
        if img.mode in ("RGBA", "LA") or (img.mode == "P" and "transparency" in img.info):
            bg = Image.new("RGB", img.size, (255, 255, 255))
            rgba = img.convert("RGBA")
            bg.paste(rgba, mask=rgba.split()[-1])
            rgb = bg
        else:
            rgb = img.convert("RGB")
        rgb.save(
            jpg_path,
            "JPEG",
            quality=quality,
            optimize=True,
            progressive=True,
        )
    return jpg_path


def convert_dir(book_dir: Path, *, quality: int = 85) -> List[Path]:
    """Convert every PNG in ``book_dir`` to a JPG sibling. Returns JPG paths."""

    outs: List[Path] = []
    for png in sorted(book_dir.glob("*.png")):
        jpg = png_to_jpg(png, quality=quality)
        outs.append(jpg)
        info(f"  jpg: {jpg.name} ({jpg.stat().st_size // 1024} KB)")
    return outs


def assemble_pdf(jpg_paths: Iterable[Path], pdf_out: Path) -> Optional[Path]:
    """Combine JPGs (cover first, then page-01.. in name order) into a PDF."""

    paths = sorted(jpg_paths, key=_pdf_sort_key)
    if not paths:
        warn("no JPGs to assemble into PDF; skipping")
        return None
    Image = _require_pil()
    pdf_out.parent.mkdir(parents=True, exist_ok=True)
    first = Image.open(paths[0]).convert("RGB")
    rest = [Image.open(p).convert("RGB") for p in paths[1:]]
    first.save(pdf_out, "PDF", save_all=True, append_images=rest, resolution=150.0)
    info(f"pdf: {pdf_out} ({pdf_out.stat().st_size // 1024} KB)")
    return pdf_out


def _pdf_sort_key(path: Path) -> tuple:
    # cover first, then page-NN ascending
    stem = path.stem
    if stem == "cover":
        return (0, 0)
    if stem.startswith("page-"):
        try:
            return (1, int(stem.split("-", 1)[1]))
        except ValueError:
            return (2, stem)
    return (2, stem)
