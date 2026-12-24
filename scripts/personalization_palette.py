"""Palette validation and synchronization for the Control Center.

The active palette lives in ``palette.toml``.  Applying a preset copies the
preset into that file and rewrites every configuration that stores literal
colors.  The operation is transactional: if any file cannot be updated, or if
``scripts/palette-check`` rejects the result, every touched file is restored.
"""

from __future__ import annotations

import json
import re
import subprocess
import tomllib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PALETTE_FILE = ROOT / "palette.toml"
PALETTE_DOC = ROOT / "PALETTE.md"

ANSI_SLOTS = ("black", "red", "green", "yellow", "blue", "magenta", "cyan", "white")
REQUIRED_COLORS = (
    "bg",
    "bg-alt",
    "bg-card",
    "bg-raised",
    "bg-gradient",
    "fg",
    "fg-muted",
    "fg-subtle",
    "accent",
    "accent-dim",
    "border",
    "match",
    "warning",
    "error",
)

PURPOSES = {
    "bg": "Main background of windows, panels and the terminal",
    "bg-alt": "Selection, inactive border, slider track",
    "bg-card": "Cards, calendar header, menus",
    "bg-raised": "Raised surfaces, volume track",
    "bg-gradient": "Middle point of the lock screen gradient",
    "fg": "Primary text and icons",
    "fg-muted": "Secondary text",
    "fg-subtle": "Inactive calendar days",
    "accent": "Focus, cursor, active elements",
    "accent-dim": "Dimmed accent and inactive elements",
    "border": "Borders, separators and selection background",
    "match": "Matching text in search",
    "warning": "Warnings",
    "error": "Errors",
}

TEXT_SURFACES = ("bg", "bg-alt", "bg-card", "bg-raised")
CONTRAST_RULES = (
    ("fg", TEXT_SURFACES, 7.0),
    ("fg-muted", TEXT_SURFACES, 4.5),
    ("fg-subtle", TEXT_SURFACES, 3.0),
    ("accent", TEXT_SURFACES, 3.0),
    ("accent", ("bg",), 4.5),
    ("warning", TEXT_SURFACES, 3.0),
    ("error", TEXT_SURFACES, 3.0),
)

HEX_RE = re.compile(r"#[0-9a-fA-F]{6}(?:[0-9a-fA-F]{2})?")
HEX_VALUE_RE = re.compile(r"#([0-9a-fA-F]{6})")
DEFINE_RE = re.compile(
    r"(@define-color\s+([A-Za-z0-9_-]+)\s+)(#[0-9a-fA-F]{6})([0-9a-fA-F]{2})?"
)

ALACRITTY_FILE = "configs/alacritty/.config/alacritty/alacritty.toml"
NIRI_FILE = "configs/niri/.config/niri/config.kdl"
FUZZEL_FILE = "configs/fuzzel/.config/fuzzel/fuzzel.ini"
MAKO_FILE = "configs/mako/.config/mako/config"
WAYBAR_FILE = "configs/waybar/.config/waybar/style.css"
NWG_BAR_FILE = "configs/nwg-bar/.config/nwg-bar/style.css"
GTKLOCK_FILE = "configs/gtklock/.config/gtklock/style.css"
CALENDAR_FILE = "modules/waybar/calendar-popup.c"
THEME_QML_FILE = (
    "configs/quickshell/.config/quickshell/control-center/theme/Theme.qml"
)
VSCODIUM_THEME_FILE = "modules/ash-theme/theme/themes/ash-color-theme.json"


class PaletteError(Exception):
    """A palette could not be read, validated or applied."""


class FileTransaction:
    """Back up files before an update and restore them on failure."""

    def __init__(self) -> None:
        self._backups: dict[Path, bytes | None] = {}

    def backup(self, path: Path, allow_missing: bool = False) -> None:
        path = Path(path)
        if path in self._backups:
            return
        if not path.exists():
            if allow_missing:
                self._backups[path] = None
                return
            raise PaletteError(f"file not found: {path}")
        self._backups[path] = path.read_bytes()

    def rollback(self) -> None:
        for path, data in self._backups.items():
            if data is None:
                path.unlink(missing_ok=True)
            else:
                path.write_bytes(data)

    def commit(self) -> None:
        self._backups.clear()


def read_text(path: Path) -> str:
    return path.read_text(encoding="utf-8")


def write_text(path: Path, text: str) -> None:
    path.write_text(text, encoding="utf-8")


def hex_base(raw: str) -> str:
    match = HEX_VALUE_RE.match(raw)
    return f"#{match.group(1).lower()}" if match is not None else ""


def blend_hex(first: str, second: str, amount: float) -> str:
    """Mix two #rrggbb colors in sRGB; 0 returns first and 1 second."""
    amount = max(0.0, min(1.0, float(amount)))
    left = [int(first[index : index + 2], 16) for index in (1, 3, 5)]
    right = [int(second[index : index + 2], 16) for index in (1, 3, 5)]
    mixed = [
        round(left[channel] + (right[channel] - left[channel]) * amount)
        for channel in range(3)
    ]
    return "#" + "".join(f"{value:02x}" for value in mixed)


def relative_luminance(value: str) -> float:
    """WCAG relative luminance of an opaque #rrggbb sRGB color."""
    channels = [int(value[index : index + 2], 16) / 255 for index in (1, 3, 5)]
    linear = [
        channel / 12.92
        if channel <= 0.04045
        else ((channel + 0.055) / 1.055) ** 2.4
        for channel in channels
    ]
    return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]


def contrast_ratio(first: str, second: str) -> float:
    """WCAG contrast ratio between two opaque #rrggbb colors."""
    lighter, darker = sorted(
        (relative_luminance(first), relative_luminance(second)), reverse=True
    )
    return (lighter + 0.05) / (darker + 0.05)


def contrast_errors(palette: dict, label: str) -> list[str]:
    """Return readability failures for a loaded palette's core pairs."""
    errors = []
    colors = palette["colors"]
    for foreground, backgrounds, minimum in CONTRAST_RULES:
        for background in backgrounds:
            ratio = contrast_ratio(colors[foreground], colors[background])
            if ratio + 1e-9 < minimum:
                errors.append(
                    f"{label}: contrast of {foreground} on {background} is "
                    f"{ratio:.2f}:1, minimum {minimum:.1f}:1"
                )
    return errors


def validate_palette_data(data: dict, label: str) -> dict:
    colors = data.get("colors")
    ansi_data = data.get("ansi")

    if not isinstance(colors, dict):
        raise PaletteError(f"{label}: missing [colors] table")
    if not isinstance(ansi_data, dict):
        raise PaletteError(f"{label}: missing [ansi] table")

    parsed_colors: dict[str, str] = {}
    for token, value in colors.items():
        if not isinstance(token, str) or re.fullmatch(r"[a-z0-9-]+", token) is None:
            raise PaletteError(f"{label}: invalid color token {token!r}")
        if not isinstance(value, str) or re.fullmatch(r"#[0-9a-f]{6}", value) is None:
            raise PaletteError(
                f"{label}: colors.{token}: expected lowercase HEX (#rrggbb)"
            )
        parsed_colors[token] = value

    for token in REQUIRED_COLORS:
        if token not in parsed_colors:
            raise PaletteError(f"{label}: missing required token {token}")

    seen: dict[str, str] = {}
    for token, value in parsed_colors.items():
        if value in seen:
            raise PaletteError(
                f"{label}: {token} and {seen[value]} have the same HEX"
            )
        seen[value] = token

    parsed_ansi: dict[tuple[str, str], str] = {}
    extra_slots = sorted(set(ansi_data) - set(ANSI_SLOTS))
    if extra_slots:
        raise PaletteError(
            f"{label}: unexpected ANSI slots: " + ", ".join(extra_slots)
        )

    for slot in ANSI_SLOTS:
        slot_data = ansi_data.get(slot)
        if not isinstance(slot_data, dict):
            raise PaletteError(f"{label}: missing [ansi.{slot}] table")
        extra_keys = sorted(set(slot_data) - {"normal", "bright"})
        if extra_keys:
            raise PaletteError(
                f"{label}: [ansi.{slot}]: unexpected keys: "
                + ", ".join(extra_keys)
            )
        for mode in ("normal", "bright"):
            value = slot_data.get(mode)
            if not isinstance(value, str) or re.fullmatch(
                r"#[0-9a-f]{6}", value
            ) is None:
                raise PaletteError(
                    f"{label}: ansi.{slot}.{mode}: expected lowercase HEX "
                    "(#rrggbb)"
                )
            parsed_ansi[(slot, mode)] = value

    name = data.get("name")
    description = data.get("description")
    if name is not None and not isinstance(name, str):
        raise PaletteError(f"{label}: name must be a string")
    if description is not None and not isinstance(description, str):
        raise PaletteError(f"{label}: description must be a string")

    return {
        "name": name or label,
        "description": description or "",
        "colors": parsed_colors,
        "ansi": parsed_ansi,
        "text": "",
    }


def load_palette(path: Path) -> dict:
    path = Path(path)
    try:
        text = read_text(path)
        data = tomllib.loads(text)
    except FileNotFoundError:
        raise PaletteError(f"palette not found: {path}")
    except tomllib.TOMLDecodeError as exc:
        raise PaletteError(f"{path}: invalid TOML: {exc}")

    palette = validate_palette_data(data, path.name)
    palette["text"] = text
    return palette


def ansi_nested(ansi: dict[tuple[str, str], str]) -> dict:
    return {
        slot: {"normal": ansi[(slot, "normal")], "bright": ansi[(slot, "bright")]}
        for slot in ANSI_SLOTS
    }


def palette_payload(palette: dict) -> dict:
    return {
        "colors": dict(palette["colors"]),
        "ansi": ansi_nested(palette["ansi"]),
    }


def build_replacements(old: dict, new: dict) -> dict[str, str]:
    """Map every old HEX value to its new value, preferring main tokens."""
    mapping: dict[str, str] = {}
    for token, value in old["colors"].items():
        if token in new["colors"]:
            mapping[value] = new["colors"][token]
    for slot in ANSI_SLOTS:
        for mode in ("normal", "bright"):
            old_value = old["ansi"][(slot, mode)]
            if old_value not in mapping:
                mapping[old_value] = new["ansi"][(slot, mode)]
    return mapping


def replace_hex_global(text: str, mapping: dict[str, str]) -> str:
    def replacement(match: re.Match) -> str:
        raw = match.group(0)
        base = hex_base(raw)
        if base not in mapping:
            return raw
        return mapping[base] + raw[7:]

    return HEX_RE.sub(replacement, text)


def replace_defines(
    text: str,
    name_to_token: dict[str, str],
    palette: dict,
) -> str:
    colors = palette["colors"]

    def replacement(match: re.Match) -> str:
        name = match.group(2)
        token = name_to_token.get(name)
        if token is None or token not in colors:
            return match.group(0)
        return match.group(1) + colors[token] + (match.group(4) or "")

    return DEFINE_RE.sub(replacement, text)


def role_value(token: str, palette: dict) -> str | None:
    if token.startswith("ansi:"):
        _, slot, mode = token.split(":", 2)
        return palette["ansi"].get((slot, mode))
    return palette["colors"].get(token)


def replace_toml_sections(
    text: str,
    section_roles: dict[str, dict[str, str]],
    palette: dict,
) -> str:
    lines = text.splitlines()
    section = None
    result: list[str] = []

    for line in lines:
        stripped = line.strip()
        if stripped.startswith("[") and stripped.endswith("]"):
            section = stripped[1:-1].strip()
            result.append(line)
            continue

        roles = section_roles.get(section or "")
        if roles:
            match = re.match(
                r'^(\s*([A-Za-z0-9_-]+)\s*=\s*)("?)#[0-9a-fA-F]{6}'
                r'([0-9a-fA-F]{2})?("?)(.*)$',
                line,
            )
            if match is not None:
                key = match.group(2)
                token = roles.get(key)
                value = role_value(token, palette) if token is not None else None
                if value is not None:
                    line = (
                        match.group(1)
                        + match.group(3)
                        + value
                        + (match.group(4) or "")
                        + match.group(5)
                        + match.group(6)
                    )
        result.append(line)

    return "\n".join(result) + ("\n" if text.endswith("\n") else "")


def replace_fuzzel(text: str, palette: dict) -> str:
    roles = {
        "background": "bg",
        "text": "fg",
        "message": "fg-muted",
        "prompt": "accent",
        "placeholder": "border",
        "input": "fg",
        "match": "accent",
        "selection": "bg-alt",
        "selection-text": "fg",
        "selection-match": "match",
        "counter": "fg-muted",
        "border": "border",
    }
    colors = palette["colors"]
    lines = text.splitlines()
    section = None
    result: list[str] = []

    for line in lines:
        stripped = line.strip()
        if stripped.startswith("[") and stripped.endswith("]"):
            section = stripped[1:-1].strip()
            result.append(line)
            continue

        if section == "colors":
            match = re.match(r"^(\s*([a-z-]+)\s*=\s*)([0-9a-fA-F]{6})([0-9a-fA-F]{2})?(.*)$", line)
            if match is not None:
                token = roles.get(match.group(2))
                if token is not None:
                    alpha = match.group(4) or "ff"
                    line = (
                        match.group(1)
                        + colors[token][1:]
                        + alpha
                        + match.group(5)
                    )
        result.append(line)

    return "\n".join(result) + ("\n" if text.endswith("\n") else "")


def replace_mako(text: str, palette: dict) -> str:
    roles = {
        (None, "background-color"): "bg",
        (None, "text-color"): "fg",
        (None, "border-color"): "border",
        (None, "progress-color"): "accent",
        ("urgency=low", "text-color"): "fg-muted",
        ("urgency=low", "border-color"): "accent-dim",
        ("urgency=critical", "background-color"): "bg-card",
        ("urgency=critical", "text-color"): "fg",
        ("urgency=critical", "border-color"): "error",
    }
    colors = palette["colors"]
    lines = text.splitlines()
    section = None
    result: list[str] = []

    for line in lines:
        stripped = line.strip()
        if stripped.startswith("[") and stripped.endswith("]"):
            section = stripped[1:-1].strip()
            result.append(line)
            continue

        match = re.match(r"^(\s*([a-z-]+)\s*=\s*)(.*)$", line)
        if match is not None:
            token = roles.get((section, match.group(2)))
            if token is not None:
                value = colors[token]
                rest = match.group(3)
                alpha_match = re.search(
                    r"#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?", rest
                )
                alpha = (
                    alpha_match.group(1)
                    if alpha_match is not None and alpha_match.group(1)
                    else ""
                )
                if match.group(2) == "progress-color" and rest.startswith("over "):
                    line = match.group(1) + "over " + value + alpha
                else:
                    line = match.group(1) + value + alpha
        result.append(line)

    return "\n".join(result) + ("\n" if text.endswith("\n") else "")


def replace_niri(text: str, palette: dict) -> str:
    colors = palette["colors"]

    def replace_key(key: str, token: str, source: str) -> str:
        return re.sub(
            rf'({key}\s+)"#[0-9a-fA-F]{{6}}"',
            lambda match: match.group(1) + '"' + colors[token] + '"',
            source,
        )

    text = replace_key("active-color", "accent", text)
    text = replace_key("inactive-color", "bg-alt", text)
    return text


def replace_theme_qml(text: str, palette: dict) -> str:
    roles = {
        "bg": "bg",
        "bgAlt": "bg-alt",
        "bgCard": "bg-card",
        "bgRaised": "bg-raised",
        "fg": "fg",
        "fgMuted": "fg-muted",
        "fgSubtle": "fg-subtle",
        "accent": "accent",
        "accentDim": "accent-dim",
        "border": "border",
        "warning": "warning",
        "error": "error",
    }
    colors = palette["colors"]

    for prop, token in roles.items():
        text = re.sub(
            rf'(property color {prop}:\s*)"#[0-9a-fA-F]{{6}}"',
            lambda match: match.group(1) + '"' + colors[token] + '"',
            text,
        )
    return text


VSCODIUM_ROLES = {
    "editor.background": "bg",
    "editor.foreground": "fg",
    "editorCursor.foreground": "accent",
    "editor.selectionBackground": "border",
    "editor.lineHighlightBackground": "bg-card",
    "editorLineNumber.foreground": "fg-subtle",
    "editorLineNumber.activeForeground": "fg",
    "focusBorder": "accent",
    "sideBar.background": "bg-alt",
    "activityBar.background": "bg-alt",
    "statusBar.background": "bg-alt",
    "titleBar.activeBackground": "bg-alt",
    "tab.activeBackground": "bg",
    "tab.inactiveBackground": "bg-alt",
    "panel.background": "bg-alt",
    "terminal.background": "bg",
    "terminal.foreground": "fg",
    "terminalCursor.foreground": "accent",
    "notifications.background": "bg-card",
    "notifications.border": "border",
    "button.background": "accent",
    "badge.background": "accent",
    "progressBar.background": "accent",
    "minimap.background": "bg",
    "scrollbarSlider.background": "border",
}


def find_json_object_bounds(text: str, key: str) -> tuple[int, int]:
    match = re.search(r'"' + re.escape(key) + r'"\s*:\s*\{', text)
    if match is None:
        raise PaletteError(f"{VSCODIUM_THEME_FILE}: missing {key!r} object")

    start = text.index("{", match.start())
    depth = 0
    in_string = False
    escaped = False

    for index in range(start, len(text)):
        char = text[index]
        if in_string:
            if escaped:
                escaped = False
            elif char == "\\":
                escaped = True
            elif char == '"':
                in_string = False
            continue
        if char == '"':
            in_string = True
        elif char == "{":
            depth += 1
        elif char == "}":
            depth -= 1
            if depth == 0:
                return start, index + 1

    raise PaletteError(f"{VSCODIUM_THEME_FILE}: unterminated {key!r} object")


def replace_json_color(block: str, key: str, value: str) -> str:
    pattern = re.compile(
        r'("' + re.escape(key) + r'"\s*:\s*)"#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?"'
    )

    def replacement(match: re.Match) -> str:
        return match.group(1) + '"' + value + (match.group(2) or "") + '"'

    updated, count = pattern.subn(replacement, block)
    if count == 0:
        raise PaletteError(f"{VSCODIUM_THEME_FILE}: missing color key {key!r}")
    return updated


def replace_vscodium_theme(text: str, palette: dict) -> str:
    colors = palette["colors"]
    ansi = palette["ansi"]

    start, end = find_json_object_bounds(text, "colors")
    block = text[start:end]

    for key, token in VSCODIUM_ROLES.items():
        block = replace_json_color(block, key, colors[token])

    for slot in ANSI_SLOTS:
        suffix = slot.capitalize()
        block = replace_json_color(
            block, "terminal.ansi" + suffix, ansi[(slot, "normal")]
        )
        block = replace_json_color(
            block, "terminal.ansiBright" + suffix, ansi[(slot, "bright")]
        )

    text = text[:start] + block + text[end:]

    try:
        theme = json.loads(text)
    except json.JSONDecodeError as exc:
        raise PaletteError(f"{VSCODIUM_THEME_FILE}: invalid JSON: {exc}")

    theme_colors = theme.get("colors")
    if not isinstance(theme_colors, dict):
        raise PaletteError(f"{VSCODIUM_THEME_FILE}: missing colors object")

    for key, token in VSCODIUM_ROLES.items():
        raw = theme_colors.get(key)
        if not isinstance(raw, str) or hex_base(raw) != colors[token]:
            raise PaletteError(
                f"{VSCODIUM_THEME_FILE}: {key} did not update to {token}"
            )

    for slot in ANSI_SLOTS:
        suffix = slot.capitalize()
        for key, expected in (
            ("terminal.ansi" + suffix, ansi[(slot, "normal")]),
            ("terminal.ansiBright" + suffix, ansi[(slot, "bright")]),
        ):
            raw = theme_colors.get(key)
            if not isinstance(raw, str) or hex_base(raw) != expected:
                raise PaletteError(
                    f"{VSCODIUM_THEME_FILE}: {key} did not update"
                )

    return text


def alias_for(value: str, palette: dict) -> str:
    for token, token_value in palette["colors"].items():
        if token_value == value:
            return token
    return ""


def palette_doc_tables(palette: dict) -> tuple[list[str], list[str]]:
    colors = palette["colors"]
    ansi = palette["ansi"]

    main_lines = [
        "| Token | HEX | Purpose |",
        "| --- | --- | --- |",
    ]
    main_order = list(REQUIRED_COLORS)
    main_order += sorted(set(colors) - set(main_order))
    for token in main_order:
        purpose = PURPOSES.get(token, "Custom color")
        main_lines.append(f"| `{token}` | `{colors[token]}` | {purpose} |")

    ansi_lines = [
        "| Slot | Normal | Bright |",
        "| --- | --- | --- |",
    ]
    for slot in ANSI_SLOTS:
        cells = []
        for mode in ("normal", "bright"):
            value = ansi[(slot, mode)]
            alias = alias_for(value, palette)
            cells.append(f"`{value}` (`{alias}`)" if alias else f"`{value}`")
        ansi_lines.append(f"| `{slot}` | {cells[0]} | {cells[1]} |")

    return main_lines, ansi_lines


def replace_table(text: str, heading: str, header: str, table: list[str]) -> str:
    lines = text.splitlines()
    marker = f"## {heading}"
    try:
        start = lines.index(marker)
    except ValueError:
        raise PaletteError(f"{PALETTE_DOC}: missing section {marker!r}")

    table_start = None
    for index in range(start + 1, len(lines)):
        if lines[index].startswith(header):
            table_start = index
            break
    if table_start is None:
        raise PaletteError(f"{PALETTE_DOC}: table not found under {marker!r}")

    table_end = table_start
    while table_end < len(lines) and lines[table_end].startswith("|"):
        table_end += 1

    lines[table_start:table_end] = table
    return "\n".join(lines) + ("\n" if text.endswith("\n") else "")


def update_palette_doc(text: str, palette: dict) -> str:
    main_table, ansi_table = palette_doc_tables(palette)
    text = replace_table(text, "Main colors", "| Token", main_table)
    text = replace_table(text, "ANSI palette", "| Slot", ansi_table)
    return text


def update_define_file(
    path: Path,
    text: str,
    name_to_token: dict[str, str],
    palette: dict,
    replacements: dict[str, str],
) -> str:
    text = replace_hex_global(text, replacements)
    return replace_defines(text, name_to_token, palette)


def apply_palette(target_path: Path, tx: FileTransaction) -> dict:
    old = load_palette(PALETTE_FILE)
    target = load_palette(target_path)
    replacements = build_replacements(old, target)

    for relpath in (
        ALACRITTY_FILE,
        NIRI_FILE,
        FUZZEL_FILE,
        MAKO_FILE,
        WAYBAR_FILE,
        NWG_BAR_FILE,
        GTKLOCK_FILE,
        CALENDAR_FILE,
        VSCODIUM_THEME_FILE,
        THEME_QML_FILE,
    ):
        tx.backup(ROOT / relpath)
    tx.backup(PALETTE_FILE)
    tx.backup(PALETTE_DOC)

    write_text(PALETTE_FILE, target["text"])
    write_text(
        PALETTE_DOC,
        update_palette_doc(read_text(PALETTE_DOC), target),
    )

    alacritty = read_text(ROOT / ALACRITTY_FILE)
    alacritty = replace_hex_global(alacritty, replacements)
    alacritty = replace_toml_sections(
        alacritty,
        {
            "colors.primary": {"background": "bg", "foreground": "fg"},
            "colors.cursor": {"text": "bg", "cursor": "accent"},
            "colors.selection": {"text": "fg", "background": "border"},
            "colors.normal": {slot: "ansi:" + slot + ":normal" for slot in ANSI_SLOTS},
            "colors.bright": {slot: "ansi:" + slot + ":bright" for slot in ANSI_SLOTS},
        },
        target,
    )
    write_text(ROOT / ALACRITTY_FILE, alacritty)

    niri = read_text(ROOT / NIRI_FILE)
    niri = replace_hex_global(niri, replacements)
    write_text(ROOT / NIRI_FILE, replace_niri(niri, target))

    fuzzel = read_text(ROOT / FUZZEL_FILE)
    write_text(ROOT / FUZZEL_FILE, replace_fuzzel(fuzzel, target))

    mako = read_text(ROOT / MAKO_FILE)
    mako = replace_hex_global(mako, replacements)
    write_text(ROOT / MAKO_FILE, replace_mako(mako, target))

    waybar_roles = {
        "pal_bg": "bg",
        "pal_bg_alt": "bg-alt",
        "pal_bg_raised": "bg-raised",
        "pal_fg": "fg",
        "pal_accent": "accent",
        "pal_accent_dim": "accent-dim",
        "pal_border": "border",
    }
    write_text(
        ROOT / WAYBAR_FILE,
        update_define_file(
            ROOT / WAYBAR_FILE,
            read_text(ROOT / WAYBAR_FILE),
            waybar_roles,
            target,
            replacements,
        ),
    )

    nwg_roles = {
        "bar_bg": "bg",
        "bar_card": "bg-card",
        "bar_fg": "fg",
        "bar_accent": "accent",
        "bar_border": "border",
    }
    write_text(
        ROOT / NWG_BAR_FILE,
        update_define_file(
            ROOT / NWG_BAR_FILE,
            read_text(ROOT / NWG_BAR_FILE),
            nwg_roles,
            target,
            replacements,
        ),
    )

    gtklock_roles = {
        "lock_bg": "bg",
        "lock_bg_alt": "bg-alt",
        "lock_card": "bg-card",
        "lock_fg": "fg",
        "lock_muted": "fg-muted",
        "lock_accent": "accent",
        "lock_accent_dim": "accent-dim",
        "lock_border": "border",
        "lock_warning": "warning",
        "lock_error": "error",
    }
    write_text(
        ROOT / GTKLOCK_FILE,
        update_define_file(
            ROOT / GTKLOCK_FILE,
            read_text(ROOT / GTKLOCK_FILE),
            gtklock_roles,
            target,
            replacements,
        ),
    )

    calendar_roles = {
        "cal_bg": "bg",
        "cal_bg_alt": "bg-alt",
        "cal_card": "bg-card",
        "cal_fg": "fg",
        "cal_fg_subtle": "fg-subtle",
        "cal_accent": "accent",
        "cal_border": "border",
    }
    write_text(
        ROOT / CALENDAR_FILE,
        update_define_file(
            ROOT / CALENDAR_FILE,
            read_text(ROOT / CALENDAR_FILE),
            calendar_roles,
            target,
            replacements,
        ),
    )

    theme_qml = read_text(ROOT / THEME_QML_FILE)
    theme_qml = replace_hex_global(theme_qml, replacements)
    write_text(ROOT / THEME_QML_FILE, replace_theme_qml(theme_qml, target))

    vscodium = read_text(ROOT / VSCODIUM_THEME_FILE)
    vscodium = replace_hex_global(vscodium, replacements)
    write_text(ROOT / VSCODIUM_THEME_FILE, replace_vscodium_theme(vscodium, target))

    return target


def run_palette_check() -> None:
    result = subprocess.run(
        [str(ROOT / "scripts" / "palette-check")],
        cwd=ROOT,
        text=True,
        capture_output=True,
    )
    if result.returncode != 0:
        message = (result.stderr or result.stdout).strip()
        raise PaletteError(
            "palette check failed after applying the palette:\n" + message
        )
