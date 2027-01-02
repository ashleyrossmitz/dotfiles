"""State, discovery and apply logic for the Personalization section.

The Control Center talks to this module through ``scripts/personalization``.
All file writes that belong to one action share a transaction: if any step or
``scripts/palette-check`` fails, every touched file is restored.
"""

from __future__ import annotations

import filecmp
import json
import os
import re
import shutil
import subprocess
import sys
import time
import tomllib
from functools import lru_cache
from pathlib import Path
from xml.sax.saxutils import escape as xml_escape

import personalization_cursor
import personalization_palette as pp
import personalization_style as ps

ROOT = pp.ROOT
_CONFIG_HOME = os.environ.get("XDG_CONFIG_HOME", "").strip()
CONFIG_DIR = (
    Path(_CONFIG_HOME).expanduser()
    if _CONFIG_HOME
    else Path.home() / ".config"
) / "ash"
STATE_FILE = CONFIG_DIR / "personalization.json"
CURSOR_INCLUDE = CONFIG_DIR / "cursor.kdl"
USER_THEME_DIR = CONFIG_DIR / "themes"
USER_PALETTE_DIR = CONFIG_DIR / "palettes"
DATA_DIR = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local/share")) / "ash"
USER_WALLPAPER_DIR = DATA_DIR / "wallpapers"
CACHE_DIR = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache")) / "ash"
CURSOR_CACHE_DIR = CACHE_DIR / "cursors"
BUILTIN_THEME_DIR = ROOT / "themes"
BUILTIN_PALETTE_DIR = ROOT / "palettes"
BUILTIN_WALLPAPER_DIR = ROOT / "assets" / "Pictures" / "Wallpapers"

WALLPAPER_EXTENSIONS = (".png", ".jpg", ".jpeg", ".webp", ".bmp", ".gif")
FIT_MODES = {
    "fill": "Fill",
    "fit": "Fit",
    "stretch": "Stretch",
    "center": "Center",
    "tile": "Tile",
}
CURSOR_SIZE_PRESETS = (24, 32, 48)
BUNDLED_FONT_FAMILIES = ("Inter",)
DEFAULT_STATE = {
    "palette": "ash",
    "font": "Departure Mono",
    "mono_font": "Departure Mono",
    "wallpaper": "lain-wallpaper.png",
    "wallpaper_fit": "fill",
    "cursor": "Adwaita",
    "cursor_size": 24,
}

FONT_FILES = (
    "configs/alacritty/.config/alacritty/alacritty.toml",
    "configs/fontconfig/.config/fontconfig/fonts.conf",
    "configs/fuzzel/.config/fuzzel/fuzzel.ini",
    "configs/gtklock/.config/gtklock/style.css",
    "configs/mako/.config/mako/config",
    "configs/nwg-bar/.config/nwg-bar/style.css",
    "configs/quickshell/.config/quickshell/control-center/theme/Theme.qml",
    "configs/vscodium/.config/VSCodium/User/settings.json",
    "configs/waybar/.config/waybar/style.css",
    "modules/waybar/calendar-popup.c",
)


class PersonalizationError(Exception):
    """A personalization setting could not be read, validated or applied."""


def safe_id(value: str) -> str:
    value = str(value).strip()
    if (
        re.fullmatch(r"[A-Za-z0-9._-]+", value) is None
        or value in (".", "..")
    ):
        raise PersonalizationError(f"invalid identifier: {value!r}")
    return value


def load_state() -> dict:
    state = dict(DEFAULT_STATE)
    if not STATE_FILE.exists():
        return state
    try:
        data = json.loads(STATE_FILE.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        raise PersonalizationError(f"{STATE_FILE}: {exc}") from exc
    if not isinstance(data, dict):
        raise PersonalizationError(f"{STATE_FILE}: expected a JSON object")

    for key, default in DEFAULT_STATE.items():
        value = data.get(key, default)
        if isinstance(default, int):
            if isinstance(value, bool) or not isinstance(value, int):
                value = default
        elif not isinstance(value, str) or value == "":
            value = default
        state[key] = value
    return state


def save_state(state: dict) -> None:
    CONFIG_DIR.mkdir(parents=True, exist_ok=True)
    text = json.dumps(state, indent=2, ensure_ascii=False) + "\n"
    if STATE_FILE.is_file():
        try:
            if STATE_FILE.read_text(encoding="utf-8") == text:
                return
        except OSError:
            pass
    temporary = STATE_FILE.with_name(STATE_FILE.name + ".tmp")
    temporary.write_text(text, encoding="utf-8")
    temporary.replace(STATE_FILE)


def write_state(state: dict, tx: pp.FileTransaction) -> None:
    tx.backup(STATE_FILE, allow_missing=True)
    save_state(state)


def read_theme_font() -> str:
    path = ROOT / pp.THEME_QML_FILE
    try:
        text = pp.read_text(path)
    except OSError:
        return ""
    match = re.search(r'property string fontFamily:\s*"([^"]*)"', text)
    return match.group(1) if match is not None else ""


def read_alacritty_font() -> str:
    path = ROOT / "configs/alacritty/.config/alacritty/alacritty.toml"
    try:
        data = tomllib.loads(pp.read_text(path))
    except (OSError, tomllib.TOMLDecodeError):
        return ""
    font = data.get("font")
    if not isinstance(font, dict):
        return ""
    normal = font.get("normal")
    if not isinstance(normal, dict):
        return ""
    family = normal.get("family", "")
    return family if isinstance(family, str) else ""


def read_theme_style() -> dict:
    try:
        text = pp.read_text(ROOT / pp.THEME_QML_FILE)
    except OSError:
        return dict(ps.STYLE_DEFAULTS)
    try:
        return ps.parse_qml_style(text)
    except ps.StyleError as exc:
        raise PersonalizationError(str(exc)) from exc


def read_cursor_include() -> tuple[str, int] | None:
    if not CURSOR_INCLUDE.is_file():
        return None
    try:
        text = CURSOR_INCLUDE.read_text(encoding="utf-8")
    except OSError:
        return None
    theme_match = re.search(r'xcursor-theme\s+"([^"]+)"', text)
    size_match = re.search(r"xcursor-size\s+(\d+)", text)
    if theme_match is None or size_match is None:
        return None
    size = int(size_match.group(1))
    if size <= 0:
        return None
    return theme_match.group(1), size


def palette_presets() -> list[dict]:
    presets: list[dict] = []
    seen: set[str] = set()
    for directory, builtin in (
        (BUILTIN_PALETTE_DIR, True),
        (USER_PALETTE_DIR, False),
    ):
        if not directory.is_dir():
            continue
        for path in sorted(directory.glob("*.toml")):
            palette_id = path.stem
            if palette_id in seen:
                continue
            try:
                palette = pp.load_palette(path)
            except (pp.PaletteError, OSError):
                continue
            seen.add(palette_id)
            presets.append(
                {
                    "id": palette_id,
                    "path": path,
                    "palette": palette,
                    "builtin": builtin,
                }
            )
    return presets


def palette_path_by_id(palette_id: str) -> tuple[Path, bool] | None:
    palette_id = safe_id(palette_id)
    for directory, builtin in (
        (BUILTIN_PALETTE_DIR, True),
        (USER_PALETTE_DIR, False),
    ):
        path = directory / (palette_id + ".toml")
        if path.is_file():
            return path, builtin
    return None


def require_palette(palette_id: str) -> dict:
    found = palette_path_by_id(palette_id)
    if found is None:
        raise PersonalizationError(f"unknown palette: {palette_id}")
    path, builtin = found
    palette = pp.load_palette(path)
    return {
        "id": safe_id(palette_id),
        "path": path,
        "palette": palette,
        "builtin": builtin,
    }


def read_active_palette() -> dict:
    active = pp.load_palette(pp.PALETTE_FILE)
    for preset in palette_presets():
        palette = preset["palette"]
        if (
            palette["name"] == active["name"]
            and palette["colors"] == active["colors"]
            and palette["ansi"] == active["ansi"]
        ):
            return {
                "id": preset["id"],
                "path": preset["path"],
                "palette": active,
                "builtin": preset["builtin"],
            }
    return {
        "id": "custom",
        "path": pp.PALETTE_FILE,
        "palette": active,
        "builtin": False,
    }


def load_theme(path: Path) -> dict:
    try:
        data = tomllib.loads(pp.read_text(path))
    except FileNotFoundError as exc:
        raise PersonalizationError(f"theme not found: {path}") from exc
    except tomllib.TOMLDecodeError as exc:
        raise PersonalizationError(f"{path}: invalid TOML: {exc}") from exc

    def require_string(key: str) -> str:
        value = data.get(key)
        if not isinstance(value, str) or value.strip() == "":
            raise PersonalizationError(
                f"{path}: {key} must be a non-empty string"
            )
        return value.strip()

    description = data.get("description", "")
    if not isinstance(description, str):
        raise PersonalizationError(f"{path}: description must be a string")

    cursor_size = data.get("cursor_size", 24)
    if (
        isinstance(cursor_size, bool)
        or not isinstance(cursor_size, int)
        or not 8 <= cursor_size <= 128
    ):
        raise PersonalizationError(
            f"{path}: cursor_size must be an integer between 8 and 128"
        )

    fit = data.get("fit", "fill")
    if fit not in FIT_MODES:
        raise PersonalizationError(
            f"{path}: fit must be one of {', '.join(FIT_MODES)}"
        )

    style = ps.validate_style_data(data.get("style"), f"{path}: style")
    font = require_string("font")
    mono_font = data.get("mono_font", font)
    if not isinstance(mono_font, str) or mono_font.strip() == "":
        raise PersonalizationError(
            f"{path}: mono_font must be a non-empty string"
        )

    return {
        "name": require_string("name"),
        "description": description,
        "palette": require_string("palette"),
        "font": font,
        "mono_font": mono_font.strip(),
        "wallpaper": require_string("wallpaper"),
        "cursor": require_string("cursor"),
        "cursor_size": cursor_size,
        "fit": fit,
        "style": style,
    }


def theme_presets() -> list[dict]:
    presets: list[dict] = []
    seen: set[str] = set()
    for directory, builtin in (
        (BUILTIN_THEME_DIR, True),
        (USER_THEME_DIR, False),
    ):
        if not directory.is_dir():
            continue
        for path in sorted(directory.glob("*/theme.toml")):
            theme_id = path.parent.name
            if theme_id in seen:
                continue
            try:
                theme = load_theme(path)
            except (PersonalizationError, OSError):
                continue
            seen.add(theme_id)
            presets.append(
                {
                    "id": theme_id,
                    "path": path,
                    "theme": theme,
                    "builtin": builtin,
                }
            )
    return presets


def theme_path_by_id(theme_id: str) -> tuple[Path, bool] | None:
    theme_id = safe_id(theme_id)
    for directory, builtin in (
        (BUILTIN_THEME_DIR, True),
        (USER_THEME_DIR, False),
    ):
        path = directory / theme_id / "theme.toml"
        if path.is_file():
            return path, builtin
    return None


def require_theme(theme_id: str) -> dict:
    found = theme_path_by_id(theme_id)
    if found is None:
        raise PersonalizationError(f"unknown theme: {theme_id}")
    path, builtin = found
    return {
        "id": safe_id(theme_id),
        "path": path,
        "theme": load_theme(path),
        "builtin": builtin,
    }


@lru_cache(maxsize=1)
def installed_font_families() -> tuple[str, ...]:
    try:
        result = subprocess.run(
            ["fc-list", "--format=%{family[0]}\\n"],
            text=True,
            capture_output=True,
            check=False,
        )
    except FileNotFoundError:
        return ()
    families = {
        line.strip()
        for line in result.stdout.splitlines()
        if line.strip() != ""
    }
    return tuple(sorted(families, key=str.casefold))


@lru_cache(maxsize=1)
def mono_font_families() -> tuple[str, ...]:
    try:
        result = subprocess.run(
            ["fc-list", "--format=%{family[0]}\\n", ":spacing=mono"],
            text=True,
            capture_output=True,
            check=False,
        )
    except FileNotFoundError:
        return ()
    families = set()
    for line in result.stdout.splitlines():
        family = line.strip()
        if family == "":
            continue
        if re.search(r"Emoji|SignWriting|Symbols|Math", family, re.IGNORECASE):
            continue
        families.add(family)
    return tuple(sorted(families, key=str.casefold))


def require_font(family: str) -> str:
    family = str(family).strip()
    if family == "":
        raise PersonalizationError("font family must not be empty")
    if family not in installed_font_families():
        raise PersonalizationError(f"font is not installed: {family}")
    return family


def qml_string(value: str) -> str:
    return json.dumps(value, ensure_ascii=False)


def toml_string(value: str) -> str:
    return json.dumps(value, ensure_ascii=False)


def css_string(value: str) -> str:
    return value.replace("\\", "\\\\").replace('"', '\\"')


def c_string(value: str) -> str:
    return value.replace("\\", "\\\\").replace('"', '\\"')


def replace_once(text: str, pattern: str, replacement, label: str) -> str:
    updated, count = re.subn(pattern, replacement, text)
    if count == 0:
        raise PersonalizationError(f"{label}: pattern not found")
    return updated


def replace_font_in_css(text: str, family: str, label: str) -> str:
    pattern = r'(font-family:\s*")[^"]*(")'
    return replace_once(
        text,
        pattern,
        lambda match: match.group(1) + css_string(family) + match.group(2),
        label,
    )


def replace_font_in_c(text: str, family: str, label: str) -> str:
    pattern = r'(font-family: \\")[^"\\]*(\\")'
    return replace_once(
        text,
        pattern,
        lambda match: match.group(1) + c_string(family) + match.group(2),
        label,
    )


def replace_font_in_mako(text: str, family: str) -> str:
    def replacement(match: re.Match) -> str:
        rest = match.group(0)[len("font=") :]
        parts = rest.rsplit(None, 1)
        if len(parts) == 2 and re.fullmatch(r"\d+(?:\.\d+)?", parts[1]):
            return "font=" + family + " " + parts[1]
        return "font=" + family

    return replace_once(text, r"(?m)^font=.*$", replacement, "mako")


def replace_font_in_fuzzel(text: str, family: str) -> str:
    return replace_once(
        text,
        r"(?m)^(font=)([^:\n]*)(.*)$",
        lambda match: match.group(1) + family + match.group(3),
        "fuzzel",
    )


def fontconfig_text(ui_family: str, mono_family: str) -> str:
    if ui_family == mono_family:
        return (
            '<?xml version="1.0"?>\n'
            '<!DOCTYPE fontconfig SYSTEM "fonts.dtd">\n'
            "<fontconfig>\n"
            "    <!--\n"
            "        The selected Ash font is the primary font for all applications.\n"
            "\n"
            "        The rule applies to every fontconfig pattern, so this family takes\n"
            "        priority even over a family that the application requested explicitly.\n"
            "        This is intentional: the font should be the same in all applications.\n"
            "        Change it from the Personalization section of the Control Center.\n"
            "\n"
            '        mode="prepend" adds the family to the start of the list without removing\n'
            "        the original fonts. They stay in the fallback and are used for glyphs\n"
            "        missing from the selected font (Nerd Font icons, emoji, etc.).\n"
            "    -->\n"
            '    <match target="pattern">\n'
            '        <edit name="family" mode="prepend" binding="strong">\n'
            f"            <string>{xml_escape(ui_family)}</string>\n"
            "        </edit>\n"
            "    </match>\n"
            "</fontconfig>\n"
        )
    return (
        '<?xml version="1.0"?>\n'
        '<!DOCTYPE fontconfig SYSTEM "fonts.dtd">\n'
        "<fontconfig>\n"
        "    <!--\n"
        "        Two font roles are active: a proportional interface family and a\n"
        "        monospace family for terminals, editors and code.\n"
        "\n"
        "        Each rule applies to every matching fontconfig pattern, so the active\n"
        "        family takes priority over the generic system fonts. The monospace\n"
        "        rule inserts the monospace family before any family whose name mentions\n"
        "        Mono (an explicit Mono family or the generic monospace); the UI rule\n"
        "        applies only when no family mentions Mono and prepends the UI family.\n"
        "\n"
        '        mode="prepend" keeps the original families in the fallback list for\n'
        "        glyphs missing from the selected font (Nerd Font icons, emoji, etc.).\n"
        "    -->\n"
        '    <match target="pattern">\n'
        '        <test name="family" compare="contains">\n'
        "            <string>Mono</string>\n"
        "        </test>\n"
        '        <edit name="family" mode="prepend" binding="strong">\n'
        f"            <string>{xml_escape(mono_family)}</string>\n"
        "        </edit>\n"
        "    </match>\n"
        '    <match target="pattern">\n'
        '        <test name="family" qual="all" compare="not_contains">\n'
        "            <string>Mono</string>\n"
        "        </test>\n"
        '        <edit name="family" mode="prepend" binding="strong">\n'
        f"            <string>{xml_escape(ui_family)}</string>\n"
        "        </edit>\n"
        "    </match>\n"
        "</fontconfig>\n"
    )


def update_vscodium_settings(
    text: str,
    ui_family: str,
    mono_family: str,
    font_size_delta: int = 0,
) -> str:
    try:
        data = json.loads(text)
    except json.JSONDecodeError as exc:
        raise PersonalizationError(
            f"VSCodium settings: invalid JSON before font update: {exc}"
        ) from exc
    if not isinstance(data, dict):
        raise PersonalizationError("VSCodium settings: expected a JSON object")

    mono_editor = (
        "'"
        + mono_family.replace("\\", "\\\\").replace("'", "\\'")
        + "', monospace"
    )
    data["editor.fontFamily"] = mono_editor
    data["chat.editor.fontFamily"] = mono_editor
    for key in (
        "terminal.integrated.fontFamily",
        "debug.console.fontFamily",
        "notebook.output.fontFamily",
    ):
        data[key] = mono_family
    for key in ("markdown.preview.fontFamily", "scm.inputFontFamily"):
        data[key] = ui_family

    if ui_family != mono_family:
        data["workbench.experimental.fontFamily"] = ui_family
    else:
        data.pop("workbench.experimental.fontFamily", None)

    rendered = json.dumps(data, indent=4, ensure_ascii=False) + "\n"
    return ps.update_vscodium_font_size(rendered, font_size_delta)


def write_font_files(
    ui_family: str,
    mono_family: str,
    tx: pp.FileTransaction,
    font_size_delta: int = 0,
) -> None:
    paths = {relpath: ROOT / relpath for relpath in FONT_FILES}
    for path in paths.values():
        tx.backup(path)

    theme_qml = paths[pp.THEME_QML_FILE]
    text = pp.read_text(theme_qml)
    text = replace_once(
        text,
        r'(property string fontFamily:\s*)"[^"]*"',
        lambda match: match.group(1) + qml_string(ui_family),
        pp.THEME_QML_FILE,
    )
    pp.write_text(theme_qml, text)

    alacritty = paths[
        "configs/alacritty/.config/alacritty/alacritty.toml"
    ]
    text = pp.read_text(alacritty)
    text = replace_once(
        text,
        r'(?m)^(\s*family\s*=\s*)"[^"]*"',
        lambda match: match.group(1) + toml_string(mono_family),
        "Alacritty",
    )
    pp.write_text(alacritty, text)

    fontconfig = paths[
        "configs/fontconfig/.config/fontconfig/fonts.conf"
    ]
    pp.write_text(fontconfig, fontconfig_text(ui_family, mono_family))

    fuzzel = paths["configs/fuzzel/.config/fuzzel/fuzzel.ini"]
    pp.write_text(
        fuzzel,
        replace_font_in_fuzzel(pp.read_text(fuzzel), ui_family),
    )

    mako = paths["configs/mako/.config/mako/config"]
    pp.write_text(
        mako,
        replace_font_in_mako(pp.read_text(mako), ui_family),
    )

    for relpath, label in (
        ("configs/gtklock/.config/gtklock/style.css", "gtklock"),
        ("configs/nwg-bar/.config/nwg-bar/style.css", "nwg-bar"),
        ("configs/waybar/.config/waybar/style.css", "Waybar"),
    ):
        path = paths[relpath]
        pp.write_text(
            path,
            replace_font_in_css(pp.read_text(path), ui_family, label),
        )

    calendar = paths["modules/waybar/calendar-popup.c"]
    pp.write_text(
        calendar,
        replace_font_in_c(pp.read_text(calendar), ui_family, "calendar"),
    )

    settings = paths[
        "configs/vscodium/.config/VSCodium/User/settings.json"
    ]
    pp.write_text(
        settings,
        update_vscodium_settings(
            pp.read_text(settings),
            ui_family,
            mono_family,
            font_size_delta,
        ),
    )


def cursor_search_dirs() -> list[Path]:
    dirs: list[Path] = []
    for entry in os.environ.get("XCURSOR_PATH", "").split(":"):
        if entry != "":
            dirs.append(Path(entry).expanduser())
    dirs += [
        Path.home() / ".local/share/icons",
        Path.home() / ".icons",
        Path("/usr/share/icons"),
    ]
    result: list[Path] = []
    seen: set[Path] = set()
    for directory in dirs:
        if not directory.is_dir():
            continue
        try:
            resolved = directory.resolve()
        except OSError:
            continue
        if resolved in seen:
            continue
        seen.add(resolved)
        result.append(directory)
    return result


def has_cursor_files(directory: Path) -> bool:
    cursors = directory / "cursors"
    if not cursors.is_dir():
        return False
    for name in personalization_cursor.CURSOR_NAMES:
        if (cursors / name).is_file():
            return True
    return any(path.is_file() for path in cursors.iterdir())


def cursor_themes() -> dict[str, Path]:
    themes: dict[str, Path] = {}
    for parent in cursor_search_dirs():
        candidates: list[Path] = []
        if has_cursor_files(parent):
            candidates.append(parent)
        if parent.is_dir():
            for child in sorted(parent.iterdir()):
                if child.is_dir() and has_cursor_files(child):
                    candidates.append(child)
        for candidate in candidates:
            name = candidate.name
            if name not in themes:
                themes[name] = candidate
    return themes


def find_cursor_dir(name: str) -> Path | None:
    return cursor_themes().get(str(name))


def require_cursor(name: str, size: int) -> tuple[str, int]:
    name = str(name).strip()
    if name == "":
        raise PersonalizationError("cursor theme must not be empty")
    if find_cursor_dir(name) is None:
        raise PersonalizationError(f"cursor theme is not installed: {name}")
    if (
        isinstance(size, bool)
        or not isinstance(size, int)
        or not 8 <= size <= 128
    ):
        raise PersonalizationError("cursor size must be between 8 and 128")
    return name, size


def cursor_preview(name: str, theme_dir: Path) -> Path | None:
    output = CURSOR_CACHE_DIR / personalization_cursor.preview_filename(name)
    if personalization_cursor.render_preview(theme_dir, output):
        return output
    return None


def cursor_items(current: str) -> list[dict]:
    items: list[dict] = []
    themes = cursor_themes()
    for name in sorted(themes, key=str.casefold):
        preview = cursor_preview(name, themes[name])
        items.append(
            {
                "value": name,
                "name": name,
                "preview": str(preview) if preview is not None else "",
            }
        )
    if current not in themes:
        items.append({"value": current, "name": current, "preview": ""})
    return items


def write_cursor_include(
    theme: str, size: int, tx: pp.FileTransaction
) -> None:
    tx.backup(CURSOR_INCLUDE, allow_missing=True)
    CURSOR_INCLUDE.parent.mkdir(parents=True, exist_ok=True)
    text = (
        "// Managed by the Ash Control Center.\n"
        "cursor {\n"
        f"    xcursor-theme {json.dumps(theme, ensure_ascii=False)}\n"
        f"    xcursor-size {int(size)}\n"
        "}\n"
    )
    CURSOR_INCLUDE.write_text(text, encoding="utf-8")


def is_wallpaper_file(path: Path) -> bool:
    if path.suffix.lower() not in WALLPAPER_EXTENSIONS:
        return False
    try:
        head = path.read_bytes()[:16]
    except OSError:
        return False
    return (
        head.startswith(b"\x89PNG\r\n\x1a\n")
        or head.startswith(b"\xff\xd8\xff")
        or (head.startswith(b"RIFF") and head[8:12] == b"WEBP")
        or head.startswith(b"GIF87a")
        or head.startswith(b"GIF89a")
        or head.startswith(b"BM")
    )


def find_wallpaper(name: str) -> Path | None:
    name = str(name).strip()
    if name == "" or Path(name).name != name:
        return None
    for directory in (BUILTIN_WALLPAPER_DIR, USER_WALLPAPER_DIR):
        path = directory / name
        if path.is_file() and is_wallpaper_file(path):
            return path
    return None


def humanize_wallpaper(name: str) -> str:
    stem = Path(name).stem
    text = re.sub(r"[-_]+", " ", stem).strip()
    if text == "":
        return name
    return text[:1].upper() + text[1:]


def list_wallpapers() -> list[dict]:
    items: list[dict] = []
    seen: set[str] = set()
    for directory, builtin in (
        (BUILTIN_WALLPAPER_DIR, True),
        (USER_WALLPAPER_DIR, False),
    ):
        if not directory.is_dir():
            continue
        for path in sorted(directory.iterdir()):
            if path.name in seen or not is_wallpaper_file(path):
                continue
            seen.add(path.name)
            items.append(
                {
                    "value": path.name,
                    "name": humanize_wallpaper(path.name),
                    "path": str(path),
                    "builtin": builtin,
                }
            )
    return items


def default_wallpaper() -> str:
    theme_found = theme_path_by_id("ash")
    if theme_found is not None:
        try:
            theme = load_theme(theme_found[0])
        except PersonalizationError:
            theme = None
        if theme is not None and find_wallpaper(theme["wallpaper"]) is not None:
            return theme["wallpaper"]
    for item in list_wallpapers():
        return item["value"]
    return DEFAULT_STATE["wallpaper"]


def sync_state(state: dict) -> dict:
    state = dict(state)
    active = read_active_palette()
    state["palette"] = active["id"]

    font = read_theme_font()
    if font != "":
        state["font"] = font

    mono_font = read_alacritty_font()
    if mono_font != "":
        state["mono_font"] = mono_font

    cursor = read_cursor_include()
    if cursor is not None:
        state["cursor"], state["cursor_size"] = cursor

    if find_wallpaper(state["wallpaper"]) is None:
        state["wallpaper"] = default_wallpaper()
    if state["wallpaper_fit"] not in FIT_MODES:
        state["wallpaper_fit"] = "fill"
    if (
        isinstance(state["cursor_size"], bool)
        or not isinstance(state["cursor_size"], int)
        or state["cursor_size"] <= 0
    ):
        state["cursor_size"] = 24
    return state


def build_payload() -> dict:
    state = sync_state(load_state())
    save_state(state)

    active = read_active_palette()
    active_style = read_theme_style()
    palettes = palette_presets()
    palette_by_id = {preset["id"]: preset for preset in palettes}

    palette_items = []
    for preset in palettes:
        palette = preset["palette"]
        palette_items.append(
            {
                "value": preset["id"],
                "name": palette["name"],
                "description": palette["description"],
                "colors": palette["colors"],
                "builtin": preset["builtin"],
                "active": preset["id"] == active["id"],
            }
        )

    theme_items = []
    active_theme = None
    for preset in theme_presets():
        theme = preset["theme"]
        palette_preset = palette_by_id.get(theme["palette"])
        colors = (
            palette_preset["palette"]["colors"]
            if palette_preset is not None
            else active["palette"]["colors"]
        )
        is_active = (
            theme["palette"] == active["id"]
            and theme["font"] == state["font"]
            and theme["mono_font"] == state["mono_font"]
            and theme["wallpaper"] == state["wallpaper"]
            and theme["cursor"] == state["cursor"]
            and theme["cursor_size"] == state["cursor_size"]
            and theme["fit"] == state["wallpaper_fit"]
            and ps.style_equal(theme["style"], active_style)
        )
        item = {
            "value": preset["id"],
            "name": theme["name"],
            "description": theme["description"],
            "palette": theme["palette"],
            "font": theme["font"],
            "monoFont": theme["mono_font"],
            "wallpaper": theme["wallpaper"],
            "cursor": theme["cursor"],
            "cursorSize": theme["cursor_size"],
            "fit": theme["fit"],
            "style": ps.payload_style(theme["style"]),
            "colors": colors,
            "builtin": preset["builtin"],
            "active": is_active,
        }
        theme_items.append(item)
        if is_active and active_theme is None:
            active_theme = item

    available_fonts = set(installed_font_families())
    font_families = set(mono_font_families())
    font_families.update(
        family
        for family in BUNDLED_FONT_FAMILIES
        if family in available_fonts
    )
    font_families.add(state["font"])
    font_families.add(state["mono_font"])
    fonts = sorted(font_families, key=str.casefold)

    wallpaper_path = find_wallpaper(state["wallpaper"])
    payload = {
        "theme": active_theme["value"] if active_theme is not None else "",
        "themeName": (
            active_theme["name"] if active_theme is not None else "Custom"
        ),
        "palette": state["palette"],
        "paletteName": active["palette"]["name"],
        "font": state["font"],
        "monoFont": state["mono_font"],
        "wallpaper": state["wallpaper"],
        "wallpaperName": humanize_wallpaper(state["wallpaper"]),
        "wallpaperPath": str(wallpaper_path) if wallpaper_path else "",
        "wallpaperFit": state["wallpaper_fit"],
        "cursor": state["cursor"],
        "cursorSize": state["cursor_size"],
        "style": ps.payload_style(active_style),
        "colors": active["palette"]["colors"],
        "themes": theme_items,
        "palettes": palette_items,
        "fonts": [
            {"value": family, "label": family} for family in fonts
        ],
        "wallpapers": list_wallpapers(),
        "cursors": cursor_items(state["cursor"]),
        "fits": [
            {"value": value, "label": label}
            for value, label in FIT_MODES.items()
        ],
        "cursorSizes": list(CURSOR_SIZE_PRESETS),
        "customWallpaperDir": str(USER_WALLPAPER_DIR),
    }
    return payload


def apply_transaction(operation) -> None:
    tx = pp.FileTransaction()
    try:
        operation(tx)
    except Exception:
        try:
            tx.rollback()
        except Exception:
            pass
        raise
    tx.commit()


def run_quiet(command: list[str]) -> None:
    if shutil.which(command[0]) is None:
        return
    try:
        subprocess.run(
            command,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=False,
            timeout=5,
        )
    except (OSError, subprocess.TimeoutExpired):
        pass


def sync_installed_theme() -> None:
    source = ROOT / pp.VSCODIUM_THEME_FILE
    if not source.is_file():
        return
    try:
        resolved_source = source.resolve()
    except OSError:
        return
    for base in (
        Path.home() / ".vscode-oss" / "extensions",
        Path.home() / ".vscode" / "extensions",
    ):
        if not base.is_dir():
            continue
        for target in base.glob("*/themes/ash-color-theme.json"):
            try:
                if target.resolve() == resolved_source:
                    continue
                shutil.copy2(source, target)
            except OSError:
                pass


def process_running(name: str) -> bool:
    if shutil.which("pkill") is None:
        return False
    try:
        result = subprocess.run(
            ["pkill", "-0", "-x", name],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=False,
            timeout=2,
        )
    except (OSError, subprocess.TimeoutExpired):
        return False
    return result.returncode == 0


def spawn_helper(name: str) -> None:
    if shutil.which("niri") is not None:
        try:
            result = subprocess.run(
                ["niri", "msg", "action", "spawn", "--", name],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                check=False,
                timeout=5,
            )
        except (OSError, subprocess.TimeoutExpired):
            result = None
        if result is not None and result.returncode == 0:
            return
    if shutil.which(name) is None:
        return
    try:
        subprocess.Popen(
            [name],
            stdin=subprocess.DEVNULL,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            start_new_session=True,
        )
    except OSError:
        pass


def ensure_waybar_workspaces_module(style: dict) -> None:
    if style.get("bar_style") != "unified":
        return
    script = ROOT / "scripts/waybar-workspaces"
    if not script.is_file():
        raise PersonalizationError(
            "Waybar workspaces module builder is missing"
        )
    try:
        result = subprocess.run(
            [str(script)],
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
            check=False,
            timeout=60,
        )
    except (OSError, subprocess.TimeoutExpired) as exc:
        raise PersonalizationError(
            f"failed to build Waybar workspaces module: {exc}"
        ) from exc
    if result.returncode != 0:
        detail = (result.stderr or result.stdout).strip()
        message = "failed to build Waybar workspaces module"
        if detail:
            message += f": {detail}"
        raise PersonalizationError(message)


def restart_helper(name: str) -> None:
    """Restart a running helper so it reloads the Fontconfig rule.

    Pango and Fontconfig keep the configuration loaded at process start.
    Sending Waybar SIGUSR2 or calling ``makoctl reload`` re-reads the
    helper's own config/CSS, but not ``fonts.conf``, so the previous
    family would stay in effect. Only helpers that were already running
    are restarted.
    """
    if not process_running(name):
        return
    run_quiet(["pkill", "-TERM", "-x", name])
    deadline = time.monotonic() + 2.0
    while time.monotonic() < deadline and process_running(name):
        time.sleep(0.05)
    if process_running(name):
        return
    spawn_helper(name)


def reload_desktop(*, refresh_fonts: bool = False) -> None:
    if refresh_fonts:
        restart_helper("waybar")
        restart_helper("mako")
    else:
        run_quiet(["pkill", "-SIGUSR2", "-x", "waybar"])
        run_quiet(["makoctl", "reload"])
    reload_niri()


def reload_niri() -> None:
    run_quiet(["niri", "msg", "action", "load-config-file"])


def apply_gsettings_cursor(theme: str, size: int) -> None:
    if shutil.which("gsettings") is None:
        return
    run_quiet(
        [
            "gsettings",
            "set",
            "org.gnome.desktop.interface",
            "cursor-theme",
            theme,
        ]
    )
    run_quiet(
        [
            "gsettings",
            "set",
            "org.gnome.desktop.interface",
            "cursor-size",
            str(size),
        ]
    )


def require_fit(fit: str) -> str:
    fit = str(fit).strip()
    if fit not in FIT_MODES:
        raise PersonalizationError(f"unknown wallpaper fit: {fit}")
    return fit


def restart_wallpaper(path: Path, fit: str) -> None:
    if shutil.which("swaybg") is None:
        raise PersonalizationError("swaybg is not installed")
    if shutil.which("pkill") is None:
        raise PersonalizationError("pkill is not installed")
    subprocess.run(
        ["pkill", "-x", "swaybg"],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        check=False,
    )
    time.sleep(0.15)
    process = subprocess.Popen(
        ["swaybg", "-m", fit, "-i", str(path)],
        stdin=subprocess.DEVNULL,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        start_new_session=True,
    )
    time.sleep(0.3)
    status = process.poll()
    if status is not None:
        raise PersonalizationError(
            f"swaybg exited immediately with status {status}"
        )


def apply_palette(palette_id: str) -> dict:
    preset = require_palette(palette_id)
    state = sync_state(load_state())
    style = read_theme_style()
    ensure_waybar_workspaces_module(style)

    def write(tx: pp.FileTransaction) -> None:
        pp.apply_palette(preset["path"], tx)
        ps.apply_style(style, preset["palette"], tx)
        state["palette"] = preset["id"]
        write_state(state, tx)
        pp.run_palette_check()
        ps.validate_style_files(style, preset["palette"])

    apply_transaction(write)
    sync_installed_theme()
    reload_desktop()
    return build_payload()


def apply_theme(theme_id: str) -> dict:
    preset = require_theme(theme_id)
    theme = preset["theme"]
    palette = require_palette(theme["palette"])
    font = require_font(theme["font"])
    mono_font = require_font(theme["mono_font"])
    wallpaper = find_wallpaper(theme["wallpaper"])
    if wallpaper is None:
        raise PersonalizationError(
            f"wallpaper is not installed: {theme['wallpaper']}"
        )
    cursor, cursor_size = require_cursor(
        theme["cursor"], theme["cursor_size"]
    )
    state = sync_state(load_state())
    ensure_waybar_workspaces_module(theme["style"])

    def write(tx: pp.FileTransaction) -> None:
        pp.apply_palette(palette["path"], tx)
        write_font_files(
            font, mono_font, tx, theme["style"]["font_size_delta"]
        )
        ps.apply_style(theme["style"], palette["palette"], tx)
        write_cursor_include(cursor, cursor_size, tx)
        state.update(
            {
                "palette": palette["id"],
                "font": font,
                "mono_font": mono_font,
                "wallpaper": wallpaper.name,
                "wallpaper_fit": theme["fit"],
                "cursor": cursor,
                "cursor_size": cursor_size,
            }
        )
        write_state(state, tx)
        pp.run_palette_check()
        ps.validate_style_files(theme["style"], palette["palette"])

    apply_transaction(write)
    sync_installed_theme()
    reload_desktop(refresh_fonts=True)
    apply_gsettings_cursor(cursor, cursor_size)
    restart_wallpaper(wallpaper, theme["fit"])
    return build_payload()


def apply_font(family: str) -> dict:
    family = require_font(family)
    state = sync_state(load_state())
    style = read_theme_style()
    palette = read_active_palette()["palette"]
    ensure_waybar_workspaces_module(style)

    def write(tx: pp.FileTransaction) -> None:
        write_font_files(
            family, family, tx, style["font_size_delta"]
        )
        state["font"] = family
        state["mono_font"] = family
        write_state(state, tx)
        ps.validate_style_files(style, palette)

    apply_transaction(write)
    reload_desktop(refresh_fonts=True)
    return build_payload()


def apply_cursor(name: str, size: int) -> dict:
    try:
        size = int(size)
    except (TypeError, ValueError) as exc:
        raise PersonalizationError("cursor size must be an integer") from exc
    name, size = require_cursor(name, size)
    state = sync_state(load_state())

    def write(tx: pp.FileTransaction) -> None:
        write_cursor_include(name, size, tx)
        state["cursor"] = name
        state["cursor_size"] = size
        write_state(state, tx)

    apply_transaction(write)
    apply_gsettings_cursor(name, size)
    reload_niri()
    return build_payload()


def apply_cursor_name(name: str) -> dict:
    state = sync_state(load_state())
    return apply_cursor(name, state["cursor_size"])


def apply_cursor_size(size: int) -> dict:
    state = sync_state(load_state())
    return apply_cursor(state["cursor"], size)


def apply_wallpaper(name: str, fit: str | None = None) -> dict:
    path = find_wallpaper(name)
    if path is None:
        raise PersonalizationError(f"unknown wallpaper: {name}")
    state = sync_state(load_state())
    if fit is None:
        fit = state["wallpaper_fit"]
    fit = require_fit(fit)

    def write(tx: pp.FileTransaction) -> None:
        state["wallpaper"] = path.name
        state["wallpaper_fit"] = fit
        write_state(state, tx)

    apply_transaction(write)
    restart_wallpaper(path, fit)
    return build_payload()


def apply_fit(fit: str) -> dict:
    fit = require_fit(fit)
    state = sync_state(load_state())
    path = find_wallpaper(state["wallpaper"])
    if path is None:
        raise PersonalizationError(
            f"unknown wallpaper: {state['wallpaper']}"
        )

    def write(tx: pp.FileTransaction) -> None:
        state["wallpaper_fit"] = fit
        write_state(state, tx)

    apply_transaction(write)
    restart_wallpaper(path, fit)
    return build_payload()


def import_wallpaper(source: str) -> dict:
    source_path = Path(source).expanduser()
    if not source_path.is_file():
        raise PersonalizationError(f"file not found: {source}")
    if not is_wallpaper_file(source_path):
        raise PersonalizationError(
            "unsupported image format (use PNG, JPEG, WebP, BMP or GIF)"
        )

    stem = re.sub(r"[^A-Za-z0-9._-]+", "-", source_path.stem).strip("-._")
    if stem == "":
        stem = "wallpaper"
    extension = source_path.suffix.lower()
    USER_WALLPAPER_DIR.mkdir(parents=True, exist_ok=True)
    candidate = USER_WALLPAPER_DIR / (stem + extension)
    index = 2
    while candidate.exists():
        try:
            same = filecmp.cmp(candidate, source_path, shallow=False)
        except OSError:
            same = False
        if same:
            return apply_wallpaper(candidate.name)
        candidate = USER_WALLPAPER_DIR / f"{stem}-{index}{extension}"
        index += 1
    shutil.copy2(source_path, candidate)
    return apply_wallpaper(candidate.name)


def reset() -> dict:
    return apply_theme("ash")


def wallpaper_start() -> None:
    try:
        state = sync_state(load_state())
    except Exception:
        state = dict(DEFAULT_STATE)

    path = find_wallpaper(state["wallpaper"])
    if path is None:
        path = find_wallpaper(default_wallpaper())
    if path is None:
        for item in list_wallpapers():
            path = Path(item["path"])
            break
    if path is None:
        raise PersonalizationError("no wallpaper found")

    fit = state["wallpaper_fit"]
    if fit not in FIT_MODES:
        fit = "fill"
    if shutil.which("swaybg") is None:
        raise PersonalizationError("swaybg is not installed")
    os.execvp("swaybg", ["swaybg", "-m", fit, "-i", str(path)])


def validate_builtin() -> tuple[list[str], int, int]:
    errors: list[str] = []
    palettes: dict[str, dict] = {}

    for path in sorted(BUILTIN_PALETTE_DIR.glob("*.toml")):
        try:
            palette = pp.load_palette(path)
            palettes[path.stem] = palette
            errors.extend(
                pp.contrast_errors(palette, f"palettes/{path.name}")
            )
        except (pp.PaletteError, OSError) as exc:
            errors.append(str(exc))

    theme_count = 0
    for path in sorted(BUILTIN_THEME_DIR.glob("*/theme.toml")):
        theme_count += 1
        try:
            theme = load_theme(path)
        except (PersonalizationError, OSError) as exc:
            errors.append(str(exc))
            continue
        palette = palettes.get(theme["palette"])
        if palette is None:
            errors.append(
                f"{path}: unknown palette {theme['palette']!r}"
            )
        else:
            try:
                ps.render_blocks(theme["style"], palette)
                layout = json.loads(ps.waybar_layout_body(theme["style"]))
                if not isinstance(layout, dict):
                    raise ValueError("Waybar layout must be a JSON object")
            except (ps.StyleError, KeyError, ValueError) as exc:
                errors.append(f"{path}: cannot render style: {exc}")
        if not (BUILTIN_WALLPAPER_DIR / theme["wallpaper"]).is_file():
            errors.append(
                f"{path}: unknown wallpaper {theme['wallpaper']!r}"
            )

    if not (BUILTIN_PALETTE_DIR / "ash.toml").is_file():
        errors.append("palettes/ash.toml: missing")
    if not (BUILTIN_THEME_DIR / "ash" / "theme.toml").is_file():
        errors.append("themes/ash/theme.toml: missing")

    try:
        active = read_active_palette()
        errors.extend(pp.contrast_errors(active["palette"], "palette.toml"))
        ps.validate_style_files(read_theme_style(), active["palette"])
    except (PersonalizationError, ps.StyleError, pp.PaletteError) as exc:
        errors.append(f"active style files: {exc}")

    return errors, len(palettes), theme_count


def main(argv: list[str]) -> int:
    if not argv:
        print(
            "Usage: personalization <state|validate|theme|palette|font|"
            "wallpaper|fit|cursor|cursor-size|import-wallpaper|reset|"
            "wallpaper-start|waybar-module-config> [args]",
            file=sys.stderr,
        )
        return 2

    command = argv[0]
    try:
        if command == "state" and len(argv) == 1:
            print(json.dumps(build_payload(), ensure_ascii=False))
        elif command == "validate" and len(argv) == 1:
            errors, palette_count, theme_count = validate_builtin()
            if errors:
                for error in errors:
                    print(f"error: {error}", file=sys.stderr)
                return 1
            print(f"OK: {palette_count} palettes, {theme_count} themes")
        elif command == "theme" and len(argv) == 2:
            print(json.dumps(apply_theme(argv[1]), ensure_ascii=False))
        elif command == "palette" and len(argv) == 2:
            print(json.dumps(apply_palette(argv[1]), ensure_ascii=False))
        elif command == "font" and len(argv) == 2:
            print(json.dumps(apply_font(argv[1]), ensure_ascii=False))
        elif command == "wallpaper" and len(argv) == 2:
            print(json.dumps(apply_wallpaper(argv[1]), ensure_ascii=False))
        elif command == "fit" and len(argv) == 2:
            print(json.dumps(apply_fit(argv[1]), ensure_ascii=False))
        elif command == "cursor" and len(argv) == 2:
            print(
                json.dumps(
                    apply_cursor_name(argv[1]), ensure_ascii=False
                )
            )
        elif command == "cursor-size" and len(argv) == 2:
            print(
                json.dumps(
                    apply_cursor_size(argv[1]), ensure_ascii=False
                )
            )
        elif command == "import-wallpaper" and len(argv) == 2:
            print(
                json.dumps(
                    import_wallpaper(argv[1]), ensure_ascii=False
                )
            )
        elif command == "reset" and len(argv) == 1:
            print(json.dumps(reset(), ensure_ascii=False))
        elif command == "wallpaper-start" and len(argv) == 1:
            wallpaper_start()
        elif command == "waybar-module-config" and len(argv) == 1:
            ps.write_waybar_module_config()
        else:
            print(f"error: unknown command: {' '.join(argv)}", file=sys.stderr)
            return 2
    except (PersonalizationError, pp.PaletteError) as exc:
        print(f"error: {exc}", file=sys.stderr)
        return 1
    except Exception as exc:
        print(f"error: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
