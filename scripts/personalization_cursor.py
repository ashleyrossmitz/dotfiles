"""Render cursor theme previews for the Control Center.

Xcursor files store a table of images in ARGB premultiplied format.  The
Control Center needs a small PNG per installed cursor theme; this module picks
the largest image from the theme's default cursor and composites it onto a
neutral checkerboard so both light and dark cursors stay visible.
"""

from __future__ import annotations

import binascii
import re
import struct
import zlib
from pathlib import Path

CURSOR_NAMES = ("default", "left_ptr", "arrow", "top_left_arrow")
PREVIEW_SIZE = 96
CHECKER_LIGHT = (96, 96, 96)
CHECKER_DARK = (64, 64, 64)
CHECKER_CELL = 8
XCURSOR_IMAGE_TYPE = 0xFFFD0002


class CursorPreviewError(Exception):
    """A cursor file could not be parsed or rendered."""


def find_cursor_file(theme_dir: Path) -> Path | None:
    cursors = Path(theme_dir) / "cursors"
    for name in CURSOR_NAMES:
        candidate = cursors / name
        if candidate.is_file():
            return candidate
    if cursors.is_dir():
        for candidate in sorted(cursors.iterdir()):
            if candidate.is_file():
                return candidate
    return None


def read_xcursor(path: Path) -> tuple[int, int, bytes]:
    """Return width, height and RGBA pixels for the largest image."""
    try:
        data = path.read_bytes()
    except OSError as exc:
        raise CursorPreviewError(f"cannot read {path}: {exc}") from exc

    if len(data) < 16:
        raise CursorPreviewError(f"{path}: file is too small")

    magic, header, _version, ntoc = struct.unpack_from("<4sIII", data, 0)
    if magic != b"Xcur":
        raise CursorPreviewError(f"{path}: not an Xcursor file")

    toc_offset = header if 16 <= header <= len(data) else 16
    images: list[tuple[int, int, int, int]] = []

    for index in range(ntoc):
        entry_offset = toc_offset + index * 12
        if entry_offset + 12 > len(data):
            break
        image_type, _subtype, position = struct.unpack_from("<III", data, entry_offset)
        if image_type != XCURSOR_IMAGE_TYPE:
            continue
        if position + 36 > len(data):
            continue

        (
            _chunk_header,
            chunk_type,
            _chunk_subtype,
            _chunk_version,
            width,
            height,
            _xhot,
            _yhot,
            _delay,
        ) = struct.unpack_from("<IIIIIIIII", data, position)
        if chunk_type != XCURSOR_IMAGE_TYPE:
            continue
        if width <= 0 or height <= 0 or width > 512 or height > 512:
            continue

        pixel_start = position + 36
        if pixel_start + width * height * 4 > len(data):
            continue
        images.append((width * height, width, height, pixel_start))

    if not images:
        raise CursorPreviewError(f"{path}: no cursor images found")

    _area, width, height, pixel_start = max(images)
    pixels = data[pixel_start : pixel_start + width * height * 4]
    return width, height, pixels


def unpremultiply(pixel: bytes) -> tuple[int, int, int, int]:
    alpha, red, green, blue = pixel
    if alpha == 0:
        return 0, 0, 0, 0
    if alpha != 255:
        red = min(255, red * 255 // alpha)
        green = min(255, green * 255 // alpha)
        blue = min(255, blue * 255 // alpha)
    return red, green, blue, alpha


def preview_rows(width: int, height: int, pixels: bytes) -> tuple[int, int, bytes]:
    scale = PREVIEW_SIZE / max(width, height)
    output_width = max(1, round(width * scale))
    output_height = max(1, round(height * scale))
    offset_x = (PREVIEW_SIZE - output_width) // 2
    offset_y = (PREVIEW_SIZE - output_height) // 2

    rows: list[bytes] = []
    for y in range(PREVIEW_SIZE):
        row = bytearray([0])
        for x in range(PREVIEW_SIZE):
            source_x = (x - offset_x) * width // output_width
            source_y = (y - offset_y) * height // output_height
            inside = (
                offset_x <= x < offset_x + output_width
                and offset_y <= y < offset_y + output_height
            )
            if inside and 0 <= source_x < width and 0 <= source_y < height:
                start = (source_y * width + source_x) * 4
                red, green, blue, alpha = unpremultiply(
                    pixels[start : start + 4]
                )
            else:
                red = green = blue = alpha = 0

            light = ((x // CHECKER_CELL) + (y // CHECKER_CELL)) % 2 == 0
            base = CHECKER_LIGHT if light else CHECKER_DARK
            if alpha == 255:
                out = (red, green, blue)
            elif alpha == 0:
                out = base
            else:
                out = (
                    (red * alpha + base[0] * (255 - alpha)) // 255,
                    (green * alpha + base[1] * (255 - alpha)) // 255,
                    (blue * alpha + base[2] * (255 - alpha)) // 255,
                )
            row += bytes((out[0], out[1], out[2], 255))
        rows.append(bytes(row))

    return PREVIEW_SIZE, PREVIEW_SIZE, b"".join(rows)


def png_chunk(tag: bytes, payload: bytes) -> bytes:
    return (
        struct.pack(">I", len(payload))
        + tag
        + payload
        + struct.pack(">I", binascii.crc32(tag + payload) & 0xFFFFFFFF)
    )


def write_png(path: Path, width: int, height: int, rows: bytes) -> None:
    png = b"\x89PNG\r\n\x1a\n"
    png += png_chunk(
        b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    )
    png += png_chunk(b"IDAT", zlib.compress(rows, 9))
    png += png_chunk(b"IEND", b"")
    path.parent.mkdir(parents=True, exist_ok=True)
    temporary = path.with_name(path.name + ".tmp")
    temporary.write_bytes(png)
    temporary.replace(path)


def render_preview(theme_dir: Path, output: Path) -> bool:
    """Render one cursor theme preview.  Returns False when it is unavailable."""
    source = find_cursor_file(theme_dir)
    if source is None:
        return False

    try:
        if (
            output.is_file()
            and output.stat().st_size > 0
            and output.stat().st_mtime >= source.stat().st_mtime
        ):
            return True
        width, height, pixels = read_xcursor(source)
        output_width, output_height, rows = preview_rows(width, height, pixels)
        write_png(output, output_width, output_height, rows)
    except (CursorPreviewError, OSError, struct.error):
        return False
    return True


def preview_filename(name: str) -> str:
    slug = re.sub(r"[^A-Za-z0-9_.-]+", "_", name).strip("._") or "cursor"
    return slug + ".png"
