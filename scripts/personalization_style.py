"""Theme style tokens and native style block rendering.

A theme manifest can contain a ``[style]`` table.  The table describes the
geometry and material of the look: corner radii, border widths, shadows, blur,
surface opacity, spacing and animation durations.  Active values are written
into ``Theme.qml`` for the Control Center and into marker-delimited blocks in
the native configs.  Applying a style is transactional together with the
palette and font: the caller supplies a shared ``FileTransaction`` and every
touched file is restored if validation fails.

Example marker blocks::

    /* BEGIN theme-style */
    ...
    /* END theme-style */

Blocks that sit inside a larger native section carry a name, for example
``theme-style:animations``.  The Ash defaults render empty override blocks (or
the original values) so resetting to Ash restores its square look exactly.
"""

from __future__ import annotations

import json
import os
import re
from dataclasses import dataclass
from pathlib import Path

import personalization_palette as pp

ROOT = pp.ROOT

QML_STYLE_FILE = pp.THEME_QML_FILE
ALACRITTY_FILE = pp.ALACRITTY_FILE
FUZZEL_FILE = pp.FUZZEL_FILE
MAKO_FILE = pp.MAKO_FILE
WAYBAR_FILE = pp.WAYBAR_FILE
WAYBAR_LAYOUT_FILE = "configs/waybar/.config/waybar/layout.jsonc"
WAYBAR_MODULE_CONFIG_NAME = "waybar-workspaces.jsonc"
NWG_BAR_FILE = pp.NWG_BAR_FILE
GTKLOCK_FILE = pp.GTKLOCK_FILE
CALENDAR_FILE = pp.CALENDAR_FILE
NIRI_FILE = pp.NIRI_FILE
VSCODIUM_SETTINGS_FILE = (
    "configs/vscodium/.config/VSCodium/User/settings.json"
)

STYLE_FILES = (
    QML_STYLE_FILE,
    ALACRITTY_FILE,
    FUZZEL_FILE,
    MAKO_FILE,
    WAYBAR_FILE,
    WAYBAR_LAYOUT_FILE,
    NWG_BAR_FILE,
    GTKLOCK_FILE,
    CALENDAR_FILE,
    NIRI_FILE,
    VSCODIUM_SETTINGS_FILE,
)

# Font sizes that native configs use as their base; the Mac theme adds the
# size delta in CSS pixels.  Fontconfig/Pango sizes are points (1pt = 4/3 px
# at 96 dpi), so the same pixel delta converts to 0.75 points.
FUZZEL_BASE_FONT_SIZE = 14
MAKO_BASE_FONT_SIZE = 11
CALENDAR_BASE_FONT_SIZE = 11
VSCODIUM_BASE_FONT_SIZE = 13
PX_TO_POINT = 0.75

# key, QML property, QML type, default, minimum, maximum.
# String tokens are enums; their accepted values live in STYLE_CHOICES.
STYLE_SPEC = (
    ("radius", "radius", "int", 0, 0, 40),
    ("radius_small", "radiusSmall", "int", 0, 0, 40),
    ("window_radius", "windowRadius", "int", 0, 0, 40),
    ("border_width", "borderWidth", "int", 2, 0, 4),
    ("card_border_width", "cardBorderWidth", "int", 1, 0, 4),
    ("control_border_width", "controlBorderWidth", "int", 1, 0, 4),
    ("shadow", "shadowEnabled", "bool", False, None, None),
    ("shadow_blur", "shadowBlur", "real", 0.0, 0.0, 80.0),
    ("shadow_opacity", "shadowOpacity", "real", 0.0, 0.0, 0.8),
    ("shadow_offset", "shadowOffset", "real", 0.0, -20.0, 20.0),
    ("blur", "blurEnabled", "bool", False, None, None),
    ("surface_opacity", "surfaceOpacity", "real", 1.0, 0.25, 1.0),
    ("window_opacity", "windowOpacity", "real", 1.0, 0.25, 1.0),
    ("terminal_opacity", "terminalOpacity", "real", 0.85, 0.5, 1.0),
    ("overlay_opacity", "overlayOpacity", "real", 0.55, 0.0, 0.9),
    ("accent_soft_opacity", "accentSoftOpacity", "real", 0.14, 0.0, 1.0),
    ("selection_tint", "selectionTint", "real", 0.0, 0.0, 0.5),
    ("fuzzel_transparent", "fuzzelTransparent", "bool", False, None, None),
    ("hover_opacity", "hoverOpacity", "real", 0.045, 0.0, 1.0),
    ("highlight_opacity", "highlightOpacity", "real", 0.0, 0.0, 0.5),
    ("bar_style", "barStyle", "string", "separated", None, None),
    ("bar_radius", "barRadius", "int", 0, 0, 40),
    ("bar_opacity", "barOpacity", "real", 1.0, 0.25, 1.0),
    ("bar_padding", "barPadding", "int", 0, 0, 32),
    ("bar_margin", "barMargin", "int", 0, 0, 48),
    ("module_spacing", "moduleSpacing", "int", 8, 0, 32),
    ("module_background", "moduleBackground", "bool", True, None, None),
    ("page_padding", "pagePadding", "int", 28, 16, 64),
    ("card_padding", "cardPadding", "int", 18, 8, 40),
    ("row_height", "rowHeight", "int", 44, 32, 72),
    ("spacing", "sectionSpacing", "int", 18, 8, 40),
    ("sidebar_width", "sidebarWidth", "int", 268, 200, 360),
    ("animation_ms", "animationDuration", "int", 120, 0, 1000),
    ("window_animation_ms", "windowAnimationDuration", "int", 300, 0, 2000),
    ("title_size", "titleSize", "int", 28, 18, 48),
    ("font_size_delta", "fontSizeDelta", "int", 0, 0, 8),
    ("pill_controls", "pillControls", "bool", False, None, None),
    ("monochrome_icons", "monochromeIcons", "bool", False, None, None),
    ("notification_padding", "notificationPadding", "int", 5, 0, 32),
    ("notification_margin", "notificationMargin", "int", 10, 0, 32),
    ("notification_outer_margin", "notificationOuterMargin", "int", 0, 0, 48),
    ("notification_opacity", "notificationOpacity", "real", 1.0, 0.25, 1.0),
    ("notification_width", "notificationWidth", "int", 300, 200, 640),
    ("notification_height", "notificationHeight", "int", 100, 60, 480),
    ("notification_icon_size", "notificationIconSize", "int", 64, 16, 128),
    ("notification_icon_radius", "notificationIconRadius", "int", 0, 0, 32),
    ("notification_body_style", "notificationBodyStyle", "string", "same", None, None),
    ("notification_low_border_role", "notificationLowBorderRole", "string", "accent-dim", None, None),
    ("notification_critical_opacity", "notificationCriticalOpacity", "real", 1.0, 0.25, 1.0),
    ("calendar_padding", "calendarPadding", "int", 8, 0, 32),
    ("calendar_gap", "calendarGap", "int", 4, 0, 32),
    # Control Center identity; defaults match the original Ash branding.
    ("control_center_style", "controlCenterStyle", "string", "classic", None, None),
    ("brand_name", "brandName", "string", "Ash", None, None),
    ("brand_mark", "brandMark", "string", "A", None, None),
    ("window_title", "windowTitle", "string", "Ash Control Center", None, None),
)

STYLE_CHOICES = {
    "bar_style": ("separated", "unified"),
    "control_center_style": ("classic", "refined"),
    "notification_body_style": ("same", "smaller"),
    "notification_low_border_role": ("accent-dim", "border"),
}

STYLE_TEXT_LIMITS = {
    "brand_name": 40,
    "brand_mark": 2,
    "window_title": 80,
}
WINDOW_TITLE_SUFFIX = " Control Center"

STYLE_DEFAULTS = {entry[0]: entry[3] for entry in STYLE_SPEC}
QML_PROPERTIES = {entry[1]: entry[0] for entry in STYLE_SPEC}
STYLE_TYPES = {entry[0]: entry[2] for entry in STYLE_SPEC}
STYLE_BOUNDS = {
    entry[0]: (entry[4], entry[5])
    for entry in STYLE_SPEC
    if entry[4] is not None
}

QML_BEGIN = "    // BEGIN theme-style"
QML_END = "    // END theme-style"


class StyleError(Exception):
    """A style manifest or rendered style block is invalid."""


@dataclass(frozen=True)
class Block:
    """One marker-delimited block in a native file."""

    name: str
    begin: str
    end: str
    body: str


def style_label(name: str) -> str:
    return "theme-style" if name == "" else f"theme-style:{name}"


def block_lines(block: Block) -> list[str]:
    lines = [block.begin]
    body = block.body
    if body:
        if not body.endswith("\n"):
            body += "\n"
        lines.extend(body.splitlines())
    lines.append(block.end)
    return lines


def render_block(block: Block) -> str:
    return "\n".join(block_lines(block))


def _find_block_range(lines: list[str], block: Block) -> tuple[int, int]:
    begins = [index for index, line in enumerate(lines) if line == block.begin]
    if len(begins) != 1:
        raise StyleError(
            f"expected exactly one {block.begin!r} marker, found {len(begins)}"
        )
    ends = [index for index, line in enumerate(lines) if line == block.end]
    if len(ends) != 1:
        raise StyleError(
            f"expected exactly one {block.end!r} marker, found {len(ends)}"
        )
    if ends[0] <= begins[0]:
        raise StyleError(f"{block.end!r} appears before {block.begin!r}")
    return begins[0], ends[0]


def extract_marker_block(text: str, block: Block) -> str:
    lines = text.splitlines()
    start, end = _find_block_range(lines, block)
    return "\n".join(lines[start : end + 1])


def replace_marker_block(text: str, block: Block) -> str:
    lines = text.splitlines()
    start, end = _find_block_range(lines, block)
    lines[start : end + 1] = block_lines(block)
    return "\n".join(lines) + ("\n" if text.endswith("\n") else "")


def _coerce_value(key: str, value, label: str):
    kind = STYLE_TYPES[key]
    if kind == "bool":
        if not isinstance(value, bool):
            raise StyleError(f"{label}: style.{key} must be a boolean")
        return value
    if kind == "string":
        choices = STYLE_CHOICES.get(key)
        if choices is not None:
            if not isinstance(value, str) or value not in choices:
                raise StyleError(
                    f"{label}: style.{key} must be one of: "
                    + ", ".join(choices)
                )
            return value
        if not isinstance(value, str):
            raise StyleError(f"{label}: style.{key} must be a string")
        if any(ord(ch) < 32 or ord(ch) == 127 for ch in value):
            raise StyleError(
                f"{label}: style.{key} must be a single-line string"
            )
        text = value.strip()
        if text == "" or len(text) > STYLE_TEXT_LIMITS[key]:
            raise StyleError(
                f"{label}: style.{key} must be a non-empty single-line "
                f"string up to {STYLE_TEXT_LIMITS[key]} characters"
            )
        if key == "brand_mark" and any(ch.isspace() for ch in text):
            raise StyleError(
                f"{label}: style.{key} must not contain whitespace"
            )
        if key == "window_title" and not text.endswith(WINDOW_TITLE_SUFFIX):
            raise StyleError(
                f"{label}: style.{key} must end with "
                f"{WINDOW_TITLE_SUFFIX!r}"
            )
        return text
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise StyleError(f"{label}: style.{key} must be a number")
    if kind == "int":
        if isinstance(value, float) and not value.is_integer():
            raise StyleError(f"{label}: style.{key} must be an integer")
        value = int(value)
    else:
        value = float(value)
    minimum, maximum = STYLE_BOUNDS[key]
    if value < minimum or value > maximum:
        raise StyleError(
            f"{label}: style.{key} must be between {minimum:g} and {maximum:g}"
        )
    return value


def validate_style_data(data, label: str) -> dict:
    if data is None:
        data = {}
    if not isinstance(data, dict):
        raise StyleError(f"{label}: style must be a table")

    known = set(STYLE_DEFAULTS)
    extra = sorted(set(data) - known)
    if extra:
        raise StyleError(
            f"{label}: unexpected style keys: " + ", ".join(extra)
        )

    style = {}
    for key, _prop, _kind, default, _minimum, _maximum in STYLE_SPEC:
        style[key] = _coerce_value(key, data.get(key, default), label)
    return style


def payload_style(style: dict) -> dict:
    return {
        prop: style[key]
        for key, prop, _kind, _default, _minimum, _maximum in STYLE_SPEC
    }


def style_equal(first: dict, second: dict) -> bool:
    return all(first.get(key) == second.get(key) for key in STYLE_DEFAULTS)


def format_qml_value(key: str, value) -> str:
    if STYLE_TYPES[key] == "bool":
        return "true" if value else "false"
    if STYLE_TYPES[key] == "string":
        return json.dumps(value, ensure_ascii=False)
    if STYLE_TYPES[key] == "int":
        return str(int(value))
    return repr(float(value))


def qml_style_body(style: dict) -> str:
    lines = []
    for key, prop, kind, _default, _minimum, _maximum in STYLE_SPEC:
        lines.append(
            f"    property {kind} {prop}: "
            f"{format_qml_value(key, style[key])}"
        )
    return "\n".join(lines) + "\n"


def parse_qml_style(text: str) -> dict:
    lines = text.splitlines()
    begins = [index for index, line in enumerate(lines) if line == QML_BEGIN]
    ends = [index for index, line in enumerate(lines) if line == QML_END]
    if len(begins) != 1 or len(ends) != 1 or ends[0] <= begins[0]:
        raise StyleError("Theme.qml: style block markers are missing")
    found = {}
    for line in lines[begins[0] + 1 : ends[0]]:
        if line.strip() == "":
            continue
        match = re.fullmatch(
            r"    property (int|real|bool|string) "
            r"([A-Za-z][A-Za-z0-9]*): (.+)",
            line,
        )
        if match is None:
            raise StyleError(f"Theme.qml: invalid style line: {line!r}")
        kind, prop, raw = match.groups()
        key = QML_PROPERTIES.get(prop)
        if key is None or STYLE_TYPES[key] != kind:
            raise StyleError(
                f"Theme.qml: unknown style property {prop!r} ({kind})"
            )
        if kind == "bool":
            if raw not in ("true", "false"):
                raise StyleError(
                    f"Theme.qml: invalid boolean for {prop}: {raw!r}"
                )
            found[key] = raw == "true"
        elif kind == "string":
            try:
                parsed = json.loads(raw)
            except json.JSONDecodeError as exc:
                raise StyleError(
                    f"Theme.qml: invalid string for {prop}: {raw!r}"
                ) from exc
            if not isinstance(parsed, str):
                raise StyleError(
                    f"Theme.qml: invalid string for {prop}: {raw!r}"
                )
            found[key] = parsed
        elif kind == "int":
            try:
                found[key] = int(raw)
            except ValueError as exc:
                raise StyleError(
                    f"Theme.qml: invalid integer for {prop}: {raw!r}"
                ) from exc
        else:
            try:
                found[key] = float(raw)
            except ValueError as exc:
                raise StyleError(
                    f"Theme.qml: invalid number for {prop}: {raw!r}"
                ) from exc
    missing = sorted(set(STYLE_DEFAULTS) - set(found))
    if missing:
        raise StyleError(
            "Theme.qml: style block is missing: " + ", ".join(missing)
        )
    return validate_style_data(found, "Theme.qml")


def read_style_from_qml(text: str) -> dict:
    try:
        return parse_qml_style(text)
    except (StyleError, ValueError):
        return dict(STYLE_DEFAULTS)


def alpha_hex(color: str, opacity: float) -> str:
    alpha = max(0, min(255, round(float(opacity) * 255)))
    if alpha == 255:
        return color
    return f"{color}{alpha:02x}"


def css_alpha(define: str, opacity: float) -> str:
    if opacity >= 0.999:
        return define
    return f"alpha({define}, {float(opacity):.2f})"


def css_shadow(style: dict, *, offset: float | None = None) -> str:
    if not style["shadow"]:
        return "none"
    if offset is None:
        offset = style["shadow_offset"]
    return (
        f"0 {int(round(offset))}px {int(round(style['shadow_blur']))}px "
        f"rgba(0, 0, 0, {style['shadow_opacity']:.2f})"
    )


def css_highlight(style: dict) -> str:
    if style["highlight_opacity"] <= 0:
        return ""
    return (
        "inset 0 1px 0 rgba(255, 255, 255, "
        f"{style['highlight_opacity']:.2f})"
    )


def css_box_shadow(style: dict, *, offset: float | None = None) -> str:
    parts = []
    highlight = css_highlight(style)
    if highlight:
        parts.append(highlight)
    shadow = css_shadow(style, offset=offset)
    if shadow != "none":
        parts.append(shadow)
    return ", ".join(parts) if parts else "none"


def native_style_needed(style: dict) -> bool:
    return (
        style["radius"] > 0
        or style["radius_small"] > 0
        or style["window_radius"] > 0
        or style["shadow"]
        or style["blur"]
        or style["surface_opacity"] < 0.999
        or style["border_width"] != 2
        or style["animation_ms"] != 120
        or style["font_size_delta"] != 0
        or style["pill_controls"]
        or abs(style["hover_opacity"] - 0.045) > 1e-9
        or style["highlight_opacity"] > 0
    )


def format_point_size(value: float) -> str:
    return f"{value:g}"


def font_size_px(base: int, style: dict) -> int:
    return base + style["font_size_delta"]


def font_size_pt(base: float, style: dict) -> str:
    return format_point_size(
        base + style["font_size_delta"] * PX_TO_POINT
    )


def _sub_once(text: str, pattern: str, replacement, label: str) -> str:
    updated, count = re.subn(pattern, replacement, text)
    if count == 0:
        raise StyleError(f"{label}: pattern not found")
    return updated


# ---------------------------------------------------------------- QML block


# ------------------------------------------------------------ Alacritty


def alacritty_style_body(style: dict) -> str:
    return f"opacity = {style['terminal_opacity']:.2f}\n"


# ---------------------------------------------------------------- Fuzzel

# Transparent mode keeps the live blurred backdrop visible, but a fully clear
# surface lets vivid wallpapers dominate.  A light graphite veil keeps the
# glass calm while preserving transparency.  Prompt and matches switch to
# high-contrast neutral/cyan palette roles, and the selection becomes a
# neutral frosted highlight readable over any wallpaper or window.
FUZZEL_TRANSPARENT_BACKGROUND = 0.45
FUZZEL_TRANSPARENT_SELECTION = 0.90
FUZZEL_BLUR_SATURATION = 0.65


def fuzzel_alpha_values(style: dict) -> dict[str, float]:
    if style["fuzzel_transparent"]:
        return {
            "background": FUZZEL_TRANSPARENT_BACKGROUND,
            "selection": FUZZEL_TRANSPARENT_SELECTION,
            "border": 0.85 if style["blur"] else 1.0,
        }
    return {
        "background": style["surface_opacity"],
        "selection": min(1.0, style["surface_opacity"] + 0.08),
        "border": 0.72 if style["blur"] else 1.0,
    }


def fuzzel_selection_color(style: dict, palette: dict) -> str:
    """Return Fuzzel's selection background color for the active style."""
    colors = palette["colors"]
    if style["fuzzel_transparent"]:
        return colors["border"]
    return pp.blend_hex(
        colors["bg-alt"], colors["accent"], style["selection_tint"]
    )


def fuzzel_text_roles(style: dict, palette: dict) -> dict[str, str]:
    """Return Fuzzel prompt and match colors for the active style."""
    colors = palette["colors"]
    if style["fuzzel_transparent"]:
        return {
            "prompt": colors["fg"],
            "match": colors["match"],
        }
    return {
        "prompt": colors["accent"],
        "match": colors["accent"],
    }


def fuzzel_border_body(style: dict) -> str:
    return (
        f"width={style['border_width']}\n"
        f"radius={style['radius']}\n"
        f"selection-radius={style['radius_small']}\n"
    )


def update_fuzzel_font_size(text: str, style: dict) -> str:
    size = font_size_pt(FUZZEL_BASE_FONT_SIZE, style)

    def replacement(match: re.Match) -> str:
        options = match.group(3)
        if options.startswith(":"):
            options = options[1:]
        original = options.split(":") if options != "" else []
        updated = []
        replaced = False
        for option in original:
            if re.match(r"^size(?:=|\d|\.)", option):
                if not replaced:
                    updated.append("size" + size)
                    replaced = True
            elif option != "":
                updated.append(option)
        if not replaced:
            updated.append("size" + size)
        return match.group(1) + match.group(2) + ":" + ":".join(updated)

    return _sub_once(
        text,
        r"(?m)^(font=)([^:\n]*)(.*)$",
        replacement,
        FUZZEL_FILE,
    )


def fuzzel_font_size_value(line: str) -> str | None:
    if not line.startswith("font="):
        return None
    for option in line.split(":")[1:]:
        if option.startswith("size="):
            return option[len("size=") :]
        match = re.fullmatch(r"size(\d+(?:\.\d+)?)", option)
        if match is not None:
            return match.group(1)
    return None


def apply_fuzzel_alphas(text: str, style: dict, palette: dict) -> str:
    values = fuzzel_alpha_values(style)
    roles = {
        key: color[1:]
        for key, color in {
            **fuzzel_text_roles(style, palette),
            "selection": fuzzel_selection_color(style, palette),
        }.items()
    }
    lines = text.splitlines()
    section = None
    result = []
    for line in lines:
        stripped = line.strip()
        if stripped.startswith("[") and stripped.endswith("]"):
            section = stripped[1:-1].strip()
            result.append(line)
            continue
        if section == "colors":
            match = re.match(
                r"^(\s*([a-z-]+)\s*=\s*)([0-9a-fA-F]{6})([0-9a-fA-F]{2})?(.*)$",
                line,
            )
            if match is not None and (
                match.group(2) in values or match.group(2) in roles
            ):
                key = match.group(2)
                base = roles.get(key, match.group(3).lower())
                if key in values:
                    alpha = max(
                        0, min(255, round(values[key] * 255))
                    )
                    alpha_text = f"{alpha:02x}"
                else:
                    alpha_text = match.group(4) or "ff"
                line = (
                    match.group(1)
                    + base
                    + alpha_text
                    + match.group(5)
                )
        result.append(line)
    return "\n".join(result) + ("\n" if text.endswith("\n") else "")


# ------------------------------------------------------------------ Mako


def update_mako_font_size(text: str, style: dict) -> str:
    size = font_size_pt(MAKO_BASE_FONT_SIZE, style)

    def replacement(match: re.Match) -> str:
        family = match.group(1).strip()
        parts = family.rsplit(None, 1)
        if len(parts) == 2 and re.fullmatch(
            r"\d+(?:\.\d+)?", parts[1]
        ):
            family = parts[0]
        return "font=" + family + " " + size

    return _sub_once(text, r"(?m)^font=(.*)$", replacement, MAKO_FILE)


def mako_font_size_value(text: str) -> str | None:
    for line in text.splitlines():
        if not line.startswith("font="):
            continue
        parts = line[len("font=") :].strip().rsplit(None, 1)
        if len(parts) == 2 and re.fullmatch(
            r"\d+(?:\.\d+)?", parts[1]
        ):
            return parts[1]
        return None
    return None


def update_vscodium_font_size(text: str, delta: int) -> str:
    try:
        data = json.loads(text)
    except json.JSONDecodeError as exc:
        raise StyleError(
            f"{VSCODIUM_SETTINGS_FILE}: invalid JSON: {exc}"
        ) from exc
    if not isinstance(data, dict):
        raise StyleError(
            f"{VSCODIUM_SETTINGS_FILE}: expected a JSON object"
        )
    if delta == 0:
        data.pop("workbench.experimental.fontSize", None)
    else:
        data["workbench.experimental.fontSize"] = (
            VSCODIUM_BASE_FONT_SIZE + delta
        )
    return json.dumps(data, indent=4, ensure_ascii=False) + "\n"


MAKO_DEFAULT_WIDTH = 300
MAKO_DEFAULT_HEIGHT = 100
MAKO_DEFAULT_ICON_SIZE = 64
MAKO_SMALLER_BODY_FORMAT = r'<b>%s</b>\n<span size="smaller">%b</span>'


def mako_style_body(style: dict, palette: dict) -> str:
    background = alpha_hex(
        palette["colors"]["bg"], style["notification_opacity"]
    )
    lines = [
        f"background-color={background}",
        f"border-size={style['border_width']}",
        f"border-radius={style['radius']}",
        f"padding={style['notification_padding']}",
        f"margin={style['notification_margin']}",
        f"outer-margin={style['notification_outer_margin']}",
    ]
    if style["notification_width"] != MAKO_DEFAULT_WIDTH:
        lines.append(f"width={style['notification_width']}")
    if style["notification_height"] != MAKO_DEFAULT_HEIGHT:
        lines.append(f"height={style['notification_height']}")
    if style["notification_icon_size"] != MAKO_DEFAULT_ICON_SIZE:
        lines.append(f"max-icon-size={style['notification_icon_size']}")
    if style["notification_icon_radius"] != 0:
        lines.append(f"icon-border-radius={style['notification_icon_radius']}")
    if style["notification_body_style"] == "smaller":
        lines.append(f"format={MAKO_SMALLER_BODY_FORMAT}")
    return "\n".join(lines) + "\n"


def mako_urgency_values(style: dict, palette: dict) -> dict[tuple[str, str], str]:
    return {
        ("urgency=low", "border-color"): palette["colors"][
            style["notification_low_border_role"]
        ],
        ("urgency=critical", "background-color"): alpha_hex(
            palette["colors"]["bg-card"],
            style["notification_critical_opacity"],
        ),
    }


def update_mako_urgency(text: str, style: dict, palette: dict) -> str:
    replacements = mako_urgency_values(style, palette)
    found = {key: 0 for key in replacements}
    section = None
    result = []
    for line in text.splitlines():
        stripped = line.strip()
        if stripped.startswith("[") and stripped.endswith("]"):
            section = stripped[1:-1].strip()
            result.append(line)
            continue
        match = re.match(r"^(\s*([a-z-]+)\s*=\s*)(.*)$", line)
        if match is not None:
            key = (section, match.group(2))
            if key in replacements:
                line = match.group(1) + replacements[key]
                found[key] += 1
        result.append(line)
    for (urgency, option), count in found.items():
        if count != 1:
            raise StyleError(
                f"{MAKO_FILE}: expected one [{urgency}] {option} line, "
                f"found {count}"
            )
    return "\n".join(result) + ("\n" if text.endswith("\n") else "")


# ---------------------------------------------------------------- Waybar


WAYBAR_MODULE_SELECTOR = (
    "#network,\n#wireplumber,\n#clock,\n#memory,\n#cpu,\n#tray,\n"
    "#custom-power,\n#custom-control-center,\n#workspaces,\n#volume"
)

WAYBAR_LAYOUT_SEPARATED = {
    "modules-left": [
        "niri/workspaces",
        "cpu",
        "memory",
        "tray",
    ],
    "modules-center": [
        "clock",
    ],
    "modules-right": [
        "network",
        "group/volume",
        "custom/power",
    ],
}

WAYBAR_WORKSPACES_MODULE = "cffi/workspaces#mac"
WAYBAR_WORKSPACES_ACTIONS = {
    "on-scroll-up": "scroll-up",
    "on-scroll-down": "scroll-down",
    "on-scroll-left": "scroll-up",
    "on-scroll-right": "scroll-down",
}

WAYBAR_LAYOUT_UNIFIED = {
    "modules-left": [
        WAYBAR_WORKSPACES_MODULE,
    ],
    "modules-center": [
        "clock",
    ],
    "modules-right": [
        "tray",
        "group/volume",
        "network",
        "custom/control-center",
        "custom/power",
    ],
}


def waybar_workspaces_module_path() -> str:
    cache_home = os.environ.get("XDG_CACHE_HOME", "").strip()
    base = (
        Path(cache_home).expanduser()
        if cache_home
        else Path.home() / ".cache"
    )
    return os.path.abspath(
        str(base / "waybar-workspaces" / "waybar-workspaces.so")
    )


def waybar_module_config_path() -> Path:
    config_home = os.environ.get("XDG_CONFIG_HOME", "").strip()
    base = (
        Path(config_home).expanduser()
        if config_home
        else Path.home() / ".config"
    )
    return base / "ash" / WAYBAR_MODULE_CONFIG_NAME


def waybar_module_config_body() -> str:
    config = {
        WAYBAR_WORKSPACES_MODULE: {
            "module_path": waybar_workspaces_module_path(),
        }
    }
    return json.dumps(config, indent=4, ensure_ascii=False) + "\n"


def write_waybar_module_config(
    tx: pp.FileTransaction | None = None,
) -> Path:
    path = waybar_module_config_path()
    if tx is not None:
        tx.backup(path, allow_missing=True)
    path.parent.mkdir(parents=True, exist_ok=True)
    pp.write_text(path, waybar_module_config_body())
    return path


def waybar_layout_body(style: dict) -> str:
    if style["bar_style"] == "unified":
        layout = dict(WAYBAR_LAYOUT_UNIFIED)
        layout[WAYBAR_WORKSPACES_MODULE] = {
            "actions": dict(WAYBAR_WORKSPACES_ACTIONS),
        }
    else:
        layout = dict(WAYBAR_LAYOUT_SEPARATED)
    margin = style["bar_margin"]
    if margin:
        layout = {
            "margin": f"{margin} {margin} 0 {margin}",
            **layout,
        }
    return json.dumps(layout, indent=4, ensure_ascii=False) + "\n"


def waybar_tokens_changed(style: dict) -> bool:
    return (
        style["bar_style"] != STYLE_DEFAULTS["bar_style"]
        or style["bar_radius"] != STYLE_DEFAULTS["bar_radius"]
        or abs(style["bar_opacity"] - STYLE_DEFAULTS["bar_opacity"]) > 1e-9
        or style["bar_padding"] != STYLE_DEFAULTS["bar_padding"]
        or style["bar_margin"] != STYLE_DEFAULTS["bar_margin"]
        or style["module_spacing"] != STYLE_DEFAULTS["module_spacing"]
        or style["module_background"] != STYLE_DEFAULTS["module_background"]
    )


def waybar_native_style_body(style: dict) -> str:
    surface = css_alpha("@pal_bg", style["surface_opacity"])
    border_color = (
        css_alpha("@pal_border", 0.72)
        if style["blur"]
        else "@pal_border"
    )
    border = style["border_width"]
    radius = style["radius"]
    radius_small = style["radius_small"]
    shadow = css_box_shadow(style, offset=min(style["shadow_offset"], 6.0))
    weight = "500" if style["pill_controls"] else "normal"
    font_px = font_size_px(14, style)
    active_background = "@pal_accent" if style["pill_controls"] else "@pal_bg"
    active_color = "@pal_bg" if style["pill_controls"] else "@pal_fg"
    hover = css_alpha("@pal_fg", style["hover_opacity"])
    duration = style["animation_ms"]
    track_radius = 999 if style["pill_controls"] else 5
    volume_track_radius = 999 if style["pill_controls"] else 0
    return (
        "tooltip {\n"
        f"\tbackground-color: {surface};\n"
        f"\tborder-width: {border}px;\n"
        "\tborder-style: solid;\n"
        f"\tborder-color: {border_color};\n"
        f"\tborder-radius: {radius}px;\n"
        f"\tbox-shadow: {shadow};\n"
        "}\n"
        "\n"
        "tooltip label {\n"
        f"\tfont-size: {font_px}px;\n"
        "}\n"
        "\n"
        f"{WAYBAR_MODULE_SELECTOR} {{\n"
        f"\tbackground-color: {surface};\n"
        f"\tborder-width: {border}px;\n"
        "\tborder-style: solid;\n"
        f"\tborder-color: {border_color};\n"
        f"\tborder-radius: {radius}px;\n"
        f"\tbox-shadow: {shadow};\n"
        f"\tfont-weight: {weight};\n"
        f"\tfont-size: {font_px}px;\n"
        f"\ttransition: background-color {duration}ms ease-out, "
        f"border-color {duration}ms ease-out;\n"
        "}\n"
        "\n"
        "#workspaces button {\n"
        f"\tborder-radius: {radius_small}px;\n"
        f"\tfont-size: {font_px}px;\n"
        "\ttransition: background-color "
        f"{duration}ms ease-out, color {duration}ms ease-out;\n"
        "}\n"
        "\n"
        "#workspaces button:hover {\n"
        f"\tbackground-color: {hover};\n"
        "}\n"
        "\n"
        "#workspaces button.focused,\n"
        "#workspaces button.active {\n"
        f"\tbackground-color: {active_background};\n"
        f"\tcolor: {active_color};\n"
        f"\tborder-radius: {radius_small}px;\n"
        "}\n"
        "\n"
        "#pulseaudio-slider trough {\n"
        f"\tborder-radius: {track_radius}px;\n"
        "}\n"
        "\n"
        "#pulseaudio-slider highlight {\n"
        f"\tborder-radius: {track_radius}px;\n"
        "}\n"
        "\n"
        "#volume #pulseaudio-slider trough {\n"
        f"\tborder-radius: {volume_track_radius}px;\n"
        "}\n"
        "\n"
        "#volume #pulseaudio-slider highlight {\n"
        f"\tborder-radius: {volume_track_radius}px;\n"
        "}\n"
    )


def waybar_bar_style_body(style: dict) -> str:
    if not waybar_tokens_changed(style):
        return ""
    parts = []
    if style["bar_style"] == "unified":
        surface = css_alpha("@pal_bg", style["bar_opacity"])
        border_color = (
            css_alpha("@pal_border", 0.72)
            if style["blur"]
            else "@pal_border"
        )
        shadow = css_box_shadow(style, offset=min(style["shadow_offset"], 6.0))
        parts.append(
            "window#waybar {\n"
            f"\tbackground-color: {surface};\n"
            f"\tborder-width: {style['border_width']}px;\n"
            "\tborder-style: solid;\n"
            f"\tborder-color: {border_color};\n"
            f"\tborder-radius: {style['bar_radius']}px;\n"
            f"\tbox-shadow: {shadow};\n"
            "}\n"
        )
        parts.append(
            "window#waybar > box {\n"
            f"\tpadding: {style['bar_padding']}px;\n"
            "}\n"
        )
        module_padding = style["bar_padding"] // 2
        parts.append(
            f"{WAYBAR_MODULE_SELECTOR} {{\n"
            "\tmargin-top: 0;\n"
            "\tmargin-bottom: 0;\n"
            f"\tmargin-left: {style['module_spacing']}px;\n"
            f"\tpadding-left: {module_padding}px;\n"
            f"\tpadding-right: {module_padding}px;\n"
            "}\n"
        )
        parts.append(
            "#workspaces,\n#tray,\n#clock {\n"
            "\tmargin-left: 0;\n"
            "}\n"
        )
        parts.append(
            "#custom-power {\n"
            "\tmargin-right: 0;\n"
            "}\n"
        )
        parts.append(
            "#workspaces button {\n"
            "\tmin-width: 30px;\n"
            "\tmin-height: 30px;\n"
            "\tpadding: 0;\n"
            "\tfont-feature-settings: \"tnum\";\n"
            "}\n"
            "\n"
            "#workspaces .workspace-dot {\n"
            "\tmin-width: 16px;\n"
            "\tcolor: alpha(@pal_fg, 0.55);\n"
            "}\n"
        )
    elif style["module_spacing"] != STYLE_DEFAULTS["module_spacing"]:
        parts.append(
            f"{WAYBAR_MODULE_SELECTOR} {{\n"
            f"\tmargin-left: {style['module_spacing']}px;\n"
            "}\n"
        )
    if not style["module_background"]:
        parts.append(
            f"{WAYBAR_MODULE_SELECTOR} {{\n"
            "\tbackground-color: transparent;\n"
            "\tborder-color: transparent;\n"
            "\tbox-shadow: none;\n"
            "}\n"
        )
    return "\n".join(parts)


def waybar_style_body(style: dict) -> str:
    native = waybar_native_style_body(style) if native_style_needed(style) else ""
    bar = waybar_bar_style_body(style)
    if native == "":
        return bar
    if bar == "":
        return native
    return native + "\n" + bar


# ---------------------------------------------------------------- nwg-bar


def nwg_bar_style_body(style: dict) -> str:
    if not native_style_needed(style):
        return ""
    radius = style["radius"]
    radius_small = style["radius_small"]
    border = style["border_width"]
    card = css_alpha(
        "@bar_card", min(1.0, style["surface_opacity"] + 0.06)
    )
    border_color = (
        css_alpha("@bar_border", 0.72)
        if style["blur"]
        else "@bar_border"
    )
    hover = css_alpha("@bar_fg", style["hover_opacity"])
    shadow = css_box_shadow(style, offset=min(style["shadow_offset"], 12.0))
    duration = style["animation_ms"]
    return (
        "window,\nwindow.background {\n"
        "\tbackground-color: transparent;\n"
        f"\tborder-radius: {radius}px;\n"
        "\tbox-shadow: none;\n"
        "}\n"
        "\n"
        "#inner-box {\n"
        f"\tbackground-color: {card};\n"
        f"\tborder-width: {border}px;\n"
        "\tborder-style: solid;\n"
        f"\tborder-color: {border_color};\n"
        f"\tborder-radius: {radius}px;\n"
        f"\tbox-shadow: {shadow};\n"
        "\tpadding: 12px;\n"
        "}\n"
        "\n"
        "#inner-box button {\n"
        f"\tborder-width: {border}px;\n"
        "\tborder-style: solid;\n"
        "\tborder-color: transparent;\n"
        f"\tborder-radius: {radius_small}px;\n"
        f"\tfont-size: {font_size_px(14, style)}px;\n"
        "\tpadding: 10px 16px;\n"
        f"\ttransition-duration: {duration}ms;\n"
        "}\n"
        "\n"
        "#inner-box button:hover {\n"
        f"\tbackground-color: {hover};\n"
        f"\tborder-color: {css_alpha('@bar_border', 0.62)};\n"
        "}\n"
        "\n"
        "#inner-box button:active,\n"
        "#inner-box button:checked {\n"
        "\tbackground-color: @bar_accent;\n"
        "\tborder-color: @bar_accent;\n"
        "\tcolor: @bar_bg;\n"
        "}\n"
        "\n"
        "#inner-box button:focus {\n"
        f"\tborder-color: {css_alpha('@bar_accent', 0.8)};\n"
        "}\n"
    )


# ---------------------------------------------------------------- gtklock


def gtklock_style_body(style: dict) -> str:
    if not native_style_needed(style):
        return ""
    radius = style["radius"]
    radius_small = style["radius_small"]
    border = style["border_width"]
    card = css_alpha(
        "@lock_card", min(1.0, style["surface_opacity"] + 0.06)
    )
    border_color = (
        css_alpha("@lock_border", 0.72)
        if style["blur"]
        else "@lock_border"
    )
    shadow = css_box_shadow(style, offset=min(style["shadow_offset"], 16.0))
    duration = style["animation_ms"]
    font_sizes = ""
    if style["font_size_delta"] != 0:
        delta = style["font_size_delta"]
        font_rules = [
            ("#clock-label", 72),
            ("#date-label", 14),
            ("#info-user", 20),
            ("#input-label", 13),
            ("#input-field", 16),
            ("#info-layout", 12),
            ("#unlock-button", 14),
            ("#warning-label,\n#error-label", 12),
        ]
        font_sizes = "\n" + "\n".join(
            f"{selector} {{\n"
            f"\tfont-size: {base + delta}px;\n"
            "}\n"
            for selector, base in font_rules
        )
    return (
        "* {\n"
        f"\tborder-radius: {radius_small}px;\n"
        "}\n"
        "\n"
        "#window-box > revealer > grid {\n"
        f"\tbackground-color: {card};\n"
        f"\tborder-width: {border}px;\n"
        "\tborder-style: solid;\n"
        f"\tborder-color: {border_color};\n"
        f"\tborder-radius: {radius}px;\n"
        f"\tbox-shadow: {shadow};\n"
        "\tpadding: 26px 30px;\n"
        "}\n"
        "\n"
        "#input-field {\n"
        f"\tborder-width: {border}px;\n"
        "\tborder-style: solid;\n"
        f"\tborder-radius: {radius_small}px;\n"
        "\tpadding: 10px 13px;\n"
        f"\ttransition-duration: {duration}ms;\n"
        "}\n"
        "\n"
        "#unlock-button {\n"
        f"\tborder-width: {border}px;\n"
        "\tborder-style: solid;\n"
        f"\tborder-radius: {radius_small}px;\n"
        "\tpadding: 9px 24px;\n"
        "\tfont-weight: 600;\n"
        f"\ttransition-duration: {duration}ms;\n"
        "}\n"
        "\n"
        "#clock-label {\n"
        "\tfont-weight: 600;\n"
        "\tletter-spacing: 0px;\n"
        "}\n"
        "\n"
        "#date-label,\n#info-user,\n#input-label,\n#info-layout {\n"
        "\tletter-spacing: 0px;\n"
        "}\n"
        "\n"
        "#info-user {\n"
        "\tfont-weight: 500;\n"
        "}\n"
        "\n"
        "infobar {\n"
        f"\tborder-width: {border}px;\n"
        "\tborder-style: solid;\n"
        f"\tborder-radius: {radius_small}px;\n"
        "}\n"
        f"{font_sizes}"
    )


# --------------------------------------------------------------- calendar


def c_string_lines(css: str) -> str:
    lines = []
    for line in css.splitlines():
        escaped = line.replace("\\", "\\\\").replace('"', '\\"')
        lines.append(f'    "{escaped}"')
    return "\n".join(lines) + ("\n" if lines else "")


def calendar_layout_body(style: dict) -> str:
    # Waybar's centered clock carries margin-left equal to module_spacing in
    # the separated bar and zero in the unified bar. A centered GtkBox child
    # shifts by half of its start margin, so reusing the clock's margin
    # reproduces the same visible center in both layouts.
    clock_offset = (
        0 if style["bar_style"] == "unified" else style["module_spacing"]
    )
    return (
        f"#define CALENDAR_TOP_MARGIN {style['calendar_gap']}\n"
        f"#define CALENDAR_CLOCK_OFFSET {clock_offset}\n"
    )


def calendar_style_body(style: dict) -> str:
    radius = style["radius"]
    radius_small = style["radius_small"]
    border = style["border_width"]
    padding = style["calendar_padding"]
    surface = css_alpha(
        "@cal_bg", min(1.0, style["surface_opacity"] + 0.06)
    )
    header = css_alpha(
        "@cal_card", min(1.0, style["surface_opacity"] + 0.1)
    )
    border_color = (
        css_alpha("@cal_border", 0.72)
        if style["blur"]
        else "@cal_border"
    )
    hover = (
        "@cal_bg_alt"
        if abs(style["hover_opacity"] - STYLE_DEFAULTS["hover_opacity"])
        <= 1e-9
        else css_alpha("@cal_fg", style["hover_opacity"])
    )
    shadow = css_box_shadow(style, offset=min(style["shadow_offset"], 12.0))
    header_pad_y = max(2, padding // 2 + 2)
    header_pad_x = max(2, padding // 2)
    day_pad_y = max(1, padding // 4)
    day_pad_x = max(1, (padding + 1) // 3)
    calendar_font = (
        f"  font-size: {font_size_pt(CALENDAR_BASE_FONT_SIZE, style)}pt;\n"
        if style["font_size_delta"] != 0
        else ""
    )
    css = (
        ".calendar-frame {\n"
        f"  background-color: {surface};\n"
        f"  border-width: {border}px;\n"
        "  border-style: solid;\n"
        f"  border-color: {border_color};\n"
        f"  border-radius: {radius}px;\n"
        f"  box-shadow: {shadow};\n"
        "}\n"
        "calendar,\n"
        "calendar.view {\n"
        "  background-color: transparent;\n"
        "}\n"
        "calendar.view {\n"
        f"  border-color: {border_color};\n"
        "}\n"
        "calendar {\n"
        f"  border-radius: {radius}px;\n"
        f"  padding: {padding}px;\n"
        "  color: @cal_fg;\n"
        f"{calendar_font}"
        "}\n"
        "calendar.header {\n"
        f"  background-color: {header};\n"
        "  color: @cal_fg;\n"
        f"  border-color: {border_color};\n"
        f"  border-top-left-radius: {radius}px;\n"
        f"  border-top-right-radius: {radius}px;\n"
        f"  border-bottom-width: {style['card_border_width']}px;\n"
        "  border-bottom-style: solid;\n"
        f"  border-bottom-color: {border_color};\n"
        f"  padding: {header_pad_y}px {header_pad_x}px;\n"
        "}\n"
        "calendar.button {\n"
        "  background-color: transparent;\n"
        "  color: @cal_fg;\n"
        f"  border-radius: {radius_small}px;\n"
        "}\n"
        "calendar.button:hover {\n"
        f"  background-color: {hover};\n"
        "}\n"
        "calendar.highlight {\n"
        f"  background-color: {header};\n"
        "  color: @cal_accent;\n"
        "  font-weight: bold;\n"
        f"  border-radius: {radius_small}px;\n"
        "}\n"
        "calendar:active {\n"
        "  color: @cal_accent;\n"
        "  font-weight: bold;\n"
        "}\n"
        "calendar:selected {\n"
        "  background-color: @cal_accent;\n"
        "  color: @cal_bg;\n"
        f"  border-radius: {radius_small}px;\n"
        "}\n"
        "calendar:indeterminate {\n"
        "  color: @cal_fg_subtle;\n"
        "}\n"
        "calendar.day-number {\n"
        f"  padding: {day_pad_y}px {day_pad_x}px;\n"
        "}\n"
    )
    return c_string_lines(css)


# ------------------------------------------------------------------ niri


def niri_shadow_text(style: dict, palette: dict, indent: str) -> str:
    if not style["shadow"]:
        return ""
    color = alpha_hex(palette["colors"]["bg"], style["shadow_opacity"])
    return (
        f"{indent}shadow {{\n"
        f"{indent}    on\n"
        f"{indent}    softness {int(round(style['shadow_blur']))}\n"
        f"{indent}    spread 0\n"
        f"{indent}    offset x=0 y={int(round(style['shadow_offset']))}\n"
        f'{indent}    color "{color}"\n'
        f"{indent}}}\n"
    )


def niri_background_effect_lines(
    indent: str,
    *,
    xray: bool = True,
    saturation: float | None = None,
) -> list[str]:
    # Xray samples only the wallpaper, which makes a transparent layer-shell
    # panel look static. Layer surfaces overlap windows, so they disable it;
    # windows keep niri's cheaper xray blur path (which matches tiled layouts).
    lines = [
        f"{indent}background-effect {{",
        f"{indent}    blur true",
    ]
    if not xray:
        lines.append(f"{indent}    xray false")
    if saturation is not None:
        lines.append(f"{indent}    saturation {saturation:g}")
    lines.append(f"{indent}}}")
    return lines


def niri_animations_body(style: dict) -> str:
    return (
        "    window-open {\n"
        f"        duration-ms {style['window_animation_ms']}\n"
        '        curve "ease-out-cubic"\n'
        "    }\n"
    )


def niri_focus_ring_body(style: dict) -> str:
    width = style["border_width"]
    if width == 1:
        # Niri scales windows down in the overview; a 1 px ring becomes a
        # sub-pixel stroke and loses its top and left edges there.
        width = 2
    return f"        width {width}\n"


def niri_layout_body(style: dict, palette: dict) -> str:
    return niri_shadow_text(style, palette, "    ")


def niri_window_rules_body(style: dict, palette: dict) -> str:
    if not (
        style["window_radius"] > 0
        or style["shadow"]
        or style["blur"]
        or style["radius_small"] > 0
    ):
        return ""
    lines = [
        "window-rule {",
    ]
    if style["window_radius"] > 0:
        lines.append(
            f"    geometry-corner-radius {style['window_radius']}"
        )
        lines.append("    clip-to-geometry true")
    if style["shadow"]:
        lines.extend(
            niri_shadow_text(style, palette, "    ").rstrip("\n").splitlines()
        )
    if style["blur"]:
        lines.extend(niri_background_effect_lines("    "))
    if style["radius_small"] > 0 or style["blur"]:
        lines.append("    popups {")
        if style["radius_small"] > 0:
            lines.append(
                f"        geometry-corner-radius {style['radius_small']}"
            )
        if style["blur"]:
            lines.extend(niri_background_effect_lines("        "))
        lines.append("    }")
    lines.append("}")
    return "\n".join(lines) + "\n"


def niri_layer_rule(
    style: dict,
    palette: dict,
    namespace: str,
    radius: int,
    *,
    popups_radius: int | None = None,
    popups_only: bool = False,
    saturation: float | None = None,
    layer_blur: bool = True,
    layer_shadow: bool = True,
) -> str:
    shadow = style["shadow"] and layer_shadow
    blur = style["blur"] and layer_blur
    has_popups = popups_radius is not None and (
        popups_radius > 0 or blur
    )
    if popups_only:
        if not has_popups:
            return ""
        lines = ["layer-rule {", f'    match namespace="{namespace}"']
    else:
        if radius <= 0 and not shadow and not blur:
            return ""
        lines = ["layer-rule {", f'    match namespace="{namespace}"']
        if radius > 0:
            lines.append(f"    geometry-corner-radius {radius}")
        if shadow:
            lines.extend(
                niri_shadow_text(style, palette, "    ")
                .rstrip("\n")
                .splitlines()
            )
        if blur:
            lines.extend(
                niri_background_effect_lines(
                    "    ", xray=False, saturation=saturation
                )
            )
    if has_popups:
        lines.append("    popups {")
        if popups_radius > 0:
            lines.append(
                f"        geometry-corner-radius {popups_radius}"
            )
        if blur:
            lines.extend(
                niri_background_effect_lines("        ", xray=False)
            )
        lines.append("    }")
    lines.append("}")
    return "\n".join(lines) + "\n"


def niri_layer_rules_body(style: dict, palette: dict) -> str:
    unified_bar = style["bar_style"] == "unified"
    waybar_radius = style["bar_radius"] if unified_bar else 0
    waybar_surface = unified_bar and (
        waybar_radius > 0 or style["shadow"] or style["blur"]
    )
    rules = [
        niri_layer_rule(
            style,
            palette,
            "^waybar$",
            waybar_radius,
            popups_radius=style["radius_small"],
            popups_only=not waybar_surface,
        ),
        niri_layer_rule(
            style,
            palette,
            "^launcher$",
            style["radius"],
            popups_radius=style["radius_small"],
            saturation=(
                FUZZEL_BLUR_SATURATION
                if style["fuzzel_transparent"]
                else None
            ),
        ),
        # Mako's layer surface includes transparent margins around each card,
        # so niri's layer blur/shadow would paint a blurred backdrop outside
        # the card; keep only the compositor radius/popup metadata.
        niri_layer_rule(
            style,
            palette,
            "^notifications$",
            style["radius"],
            popups_radius=style["radius_small"],
            layer_blur=False,
            layer_shadow=False,
        ),
        niri_layer_rule(
            style,
            palette,
            "^gtk-layer-shell$",
            style["radius"],
            popups_radius=style["radius_small"],
        ),
    ]
    return "\n".join(rule for rule in rules if rule != "")


# ------------------------------------------------------------ block wiring


def render_blocks(style: dict, palette: dict) -> dict[str, list[Block]]:
    blocks: dict[str, list[Block]] = {}

    blocks[QML_STYLE_FILE] = [
        Block("", QML_BEGIN, QML_END, qml_style_body(style))
    ]

    blocks[ALACRITTY_FILE] = [
        Block(
            "",
            "# BEGIN theme-style",
            "# END theme-style",
            alacritty_style_body(style),
        )
    ]

    blocks[FUZZEL_FILE] = [
        Block(
            "border",
            "# BEGIN theme-style:border",
            "# END theme-style:border",
            fuzzel_border_body(style),
        ),
    ]

    blocks[MAKO_FILE] = [
        Block(
            "",
            "# BEGIN theme-style",
            "# END theme-style",
            mako_style_body(style, palette),
        )
    ]

    blocks[WAYBAR_FILE] = [
        Block(
            "",
            "/* BEGIN theme-style */",
            "/* END theme-style */",
            waybar_style_body(style),
        )
    ]

    blocks[NWG_BAR_FILE] = [
        Block(
            "",
            "/* BEGIN theme-style */",
            "/* END theme-style */",
            nwg_bar_style_body(style),
        )
    ]

    blocks[GTKLOCK_FILE] = [
        Block(
            "",
            "/* BEGIN theme-style */",
            "/* END theme-style */",
            gtklock_style_body(style),
        )
    ]

    blocks[CALENDAR_FILE] = [
        Block(
            "calendar-layout",
            "/* BEGIN theme-style:calendar-layout */",
            "/* END theme-style:calendar-layout */",
            calendar_layout_body(style),
        ),
        Block(
            "",
            '    "/* BEGIN theme-style */"',
            '    "/* END theme-style */";',
            calendar_style_body(style),
        ),
    ]

    blocks[NIRI_FILE] = [
        Block(
            "animations",
            "    // BEGIN theme-style:animations",
            "    // END theme-style:animations",
            niri_animations_body(style),
        ),
        Block(
            "focus-ring",
            "        // BEGIN theme-style:focus-ring",
            "        // END theme-style:focus-ring",
            niri_focus_ring_body(style),
        ),
        Block(
            "layout",
            "    // BEGIN theme-style:layout",
            "    // END theme-style:layout",
            niri_layout_body(style, palette),
        ),
        Block(
            "window-rules",
            "// BEGIN theme-style:window-rules",
            "// END theme-style:window-rules",
            niri_window_rules_body(style, palette),
        ),
        Block(
            "layer-rules",
            "// BEGIN theme-style:layer-rules",
            "// END theme-style:layer-rules",
            niri_layer_rules_body(style, palette),
        ),
    ]

    return blocks


def apply_style(style: dict, palette: dict, tx: pp.FileTransaction) -> None:
    """Write every style block using the shared transaction."""
    style = validate_style_data(style, "style")
    for relpath, file_blocks in render_blocks(style, palette).items():
        path = ROOT / relpath
        tx.backup(path)
        text = pp.read_text(path)
        for block in file_blocks:
            text = replace_marker_block(text, block)
        if relpath == FUZZEL_FILE:
            text = apply_fuzzel_alphas(text, style, palette)
            text = update_fuzzel_font_size(text, style)
        elif relpath == MAKO_FILE:
            text = update_mako_font_size(text, style)
            text = update_mako_urgency(text, style, palette)
        pp.write_text(path, text)

    layout = ROOT / WAYBAR_LAYOUT_FILE
    tx.backup(layout)
    pp.write_text(layout, waybar_layout_body(style))
    write_waybar_module_config(tx)

    settings = ROOT / VSCODIUM_SETTINGS_FILE
    tx.backup(settings)
    pp.write_text(
        settings,
        update_vscodium_font_size(
            pp.read_text(settings), style["font_size_delta"]
        ),
    )


def _validate_fuzzel_alphas(
    text: str, style: dict, palette: dict
) -> list[str]:
    values = fuzzel_alpha_values(style)
    errors = []
    section = None
    found = {}
    for line in text.splitlines():
        stripped = line.strip()
        if stripped.startswith("[") and stripped.endswith("]"):
            section = stripped[1:-1].strip()
            continue
        if section != "colors":
            continue
        match = re.match(
            r"^([a-z-]+)\s*=\s*([0-9a-fA-F]{6})([0-9a-fA-F]{2})?$",
            stripped,
        )
        if match is not None:
            found[match.group(1)] = (
                match.group(2).lower(),
                match.group(3),
            )
    expected_selection = fuzzel_selection_color(style, palette)[1:]
    actual_selection = found.get("selection", (None, None))[0]
    if actual_selection != expected_selection:
        errors.append(
            f"{FUZZEL_FILE}: [colors] selection color is "
            f"{actual_selection or 'missing'}, expected {expected_selection}"
        )
    for key, color in fuzzel_text_roles(style, palette).items():
        actual = found.get(key, (None, None))[0]
        if actual != color[1:]:
            errors.append(
                f"{FUZZEL_FILE}: [colors] {key} color is "
                f"{actual or 'missing'}, expected {color[1:]}"
            )
    for key, opacity in values.items():
        expected = f"{max(0, min(255, round(opacity * 255))):02x}"
        actual = found.get(key, (None, None))[1]
        if actual != expected:
            errors.append(
                f"{FUZZEL_FILE}: [colors] {key} alpha is "
                f"{actual or 'missing'}, expected {expected}"
            )
    return errors


def _validate_fuzzel_font_size(text: str, style: dict) -> list[str]:
    expected = font_size_pt(FUZZEL_BASE_FONT_SIZE, style)
    lines = [
        line for line in text.splitlines() if line.startswith("font=")
    ]
    if len(lines) != 1:
        return [
            f"{FUZZEL_FILE}: expected one font= line, found {len(lines)}"
        ]
    actual = fuzzel_font_size_value(lines[0])
    if actual != expected:
        return [
            f"{FUZZEL_FILE}: font size is {actual or 'missing'}, "
            f"expected {expected}"
        ]
    return []


def _validate_mako_font_size(text: str, style: dict) -> list[str]:
    expected = font_size_pt(MAKO_BASE_FONT_SIZE, style)
    lines = [
        line for line in text.splitlines() if line.startswith("font=")
    ]
    if len(lines) != 1:
        return [
            f"{MAKO_FILE}: expected one font= line, found {len(lines)}"
        ]
    actual = mako_font_size_value(text)
    if actual != expected:
        return [
            f"{MAKO_FILE}: font size is {actual or 'missing'}, "
            f"expected {expected}"
        ]
    return []


def _validate_mako_urgency(text: str, style: dict, palette: dict) -> list[str]:
    expected = mako_urgency_values(style, palette)
    found: dict[tuple[str, str], list[str]] = {key: [] for key in expected}
    section = None
    for line in text.splitlines():
        stripped = line.strip()
        if stripped.startswith("[") and stripped.endswith("]"):
            section = stripped[1:-1].strip()
            continue
        if stripped == "" or stripped.startswith("#") or "=" not in stripped:
            continue
        option, value = stripped.split("=", 1)
        key = (section, option.strip())
        if key in found:
            found[key].append(value.strip())
    errors = []
    for (urgency, option), expected_value in expected.items():
        values = found[(urgency, option)]
        if len(values) != 1:
            errors.append(
                f"{MAKO_FILE}: expected one [{urgency}] {option} line, "
                f"found {len(values)}"
            )
        elif values[0] != expected_value:
            errors.append(
                f"{MAKO_FILE}: [{urgency}] {option} is {values[0]}, "
                f"expected {expected_value}"
            )
    return errors


def _validate_vscodium_font_size(text: str, style: dict) -> list[str]:
    try:
        data = json.loads(text)
    except json.JSONDecodeError as exc:
        return [f"{VSCODIUM_SETTINGS_FILE}: invalid JSON: {exc}"]
    if not isinstance(data, dict):
        return [f"{VSCODIUM_SETTINGS_FILE}: expected a JSON object"]
    key = "workbench.experimental.fontSize"
    delta = style["font_size_delta"]
    if delta == 0:
        if key in data:
            return [
                f"{VSCODIUM_SETTINGS_FILE}: unexpected {key} = "
                f"{data[key]!r}"
            ]
        return []
    expected = VSCODIUM_BASE_FONT_SIZE + delta
    actual = data.get(key)
    if actual != expected:
        return [
            f"{VSCODIUM_SETTINGS_FILE}: {key} is {actual!r}, "
            f"expected {expected}"
        ]
    return []


def validate_style_files(style: dict, palette: dict) -> None:
    """Raise StyleError when a native style block is missing or stale."""
    errors = []
    blocks = render_blocks(style, palette)
    for relpath, file_blocks in blocks.items():
        path = ROOT / relpath
        try:
            text = pp.read_text(path)
        except OSError as exc:
            errors.append(f"{relpath}: {exc}")
            continue
        for block in file_blocks:
            try:
                actual = extract_marker_block(text, block)
            except StyleError as exc:
                errors.append(f"{relpath}: {exc}")
                continue
            if actual != render_block(block):
                errors.append(
                    f"{relpath}: {style_label(block.name)} block is stale"
                )
        if relpath == FUZZEL_FILE:
            errors.extend(_validate_fuzzel_alphas(text, style, palette))
            errors.extend(_validate_fuzzel_font_size(text, style))
        elif relpath == MAKO_FILE:
            errors.extend(_validate_mako_font_size(text, style))
            errors.extend(_validate_mako_urgency(text, style, palette))
    layout_path = ROOT / WAYBAR_LAYOUT_FILE
    try:
        layout_text = pp.read_text(layout_path)
    except OSError as exc:
        errors.append(f"{WAYBAR_LAYOUT_FILE}: {exc}")
    else:
        if layout_text != waybar_layout_body(style):
            errors.append(
                f"{WAYBAR_LAYOUT_FILE}: Waybar layout is stale"
            )
    module_config_path = waybar_module_config_path()
    if style["bar_style"] == "unified" and module_config_path.is_file():
        try:
            module_config_text = pp.read_text(module_config_path)
        except OSError as exc:
            errors.append(f"{module_config_path}: {exc}")
        else:
            if module_config_text != waybar_module_config_body():
                errors.append(
                    f"{module_config_path}: Waybar module config is stale"
                )
    settings_path = ROOT / VSCODIUM_SETTINGS_FILE
    try:
        settings_text = pp.read_text(settings_path)
    except OSError as exc:
        errors.append(f"{VSCODIUM_SETTINGS_FILE}: {exc}")
    else:
        errors.extend(_validate_vscodium_font_size(settings_text, style))
    if errors:
        raise StyleError("\n".join(errors))
