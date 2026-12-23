# Palette

The shared palette for all configurations. The machine-readable source of
truth is [`palette.toml`](palette.toml), and this file is its documentation:
token descriptions, ANSI slots and usage. The values in the tables below must
match `palette.toml`; `scripts/palette-check` verifies this. Built-in presets
are stored as TOML in `palettes/` (`ash.toml` and `mac.toml`); applying a
preset copies it into `palette.toml` and regenerates these tables.

Programs can read the palette directly from TOML, for example with `tomllib`
in Python. File structure:

```toml
[colors]
bg = "#1c171d"

[ansi.black]
normal = "#2a1d33"
bright = "#6b5a52"
```

Check synchronization:

```bash
./scripts/palette-check
```

## Main colors

| Token | HEX | Purpose |
| --- | --- | --- |
| `bg` | `#1c171d` | Main background of windows, panels and the terminal |
| `bg-alt` | `#2a1d33` | Selection, inactive border, slider track |
| `bg-card` | `#241a2b` | Cards, calendar header, menus |
| `bg-raised` | `#2a2330` | Raised surfaces, volume track |
| `bg-gradient` | `#211725` | Middle point of the lock screen gradient |
| `fg` | `#e6dcb4` | Primary text and icons |
| `fg-muted` | `#a3ad95` | Secondary text |
| `fg-subtle` | `#8a7a8f` | Inactive calendar days |
| `accent` | `#d4857a` | Focus, cursor, active elements |
| `accent-dim` | `#8a5a6b` | Dimmed accent and inactive elements |
| `border` | `#5c3d6b` | Borders, separators and selection background |
| `match` | `#8f3f6c` | Matching text in search |
| `warning` | `#b79a6a` | Warnings |
| `error` | `#b5628f` | Errors |

## ANSI palette

| Slot | Normal | Bright |
| --- | --- | --- |
| `black` | `#2a1d33` (`bg-alt`) | `#6b5a52` |
| `red` | `#d4857a` (`accent`) | `#e8a095` |
| `green` | `#7a8579` | `#a3ad95` (`fg-muted`) |
| `yellow` | `#b79a6a` (`warning`) | `#d9bf8a` |
| `blue` | `#80508a` | `#a98ab5` |
| `magenta` | `#8f3f6c` (`match`) | `#b5628f` (`error`) |
| `cyan` | `#6f8f8c` | `#9fbcb6` |
| `white` | `#c9c3a3` | `#e6dcb4` (`fg`) |

## Usage

| File | Tokens |
| --- | --- |
| Alacritty | `bg`, `fg`, `accent`, `border`; normal and bright ANSI slots |
| Niri | `accent` for the active border, `bg-alt` for the inactive one |
| Waybar | `@pal_bg`, `@pal_bg_alt`, `@pal_bg_raised`, `@pal_fg`, `@pal_accent`, `@pal_accent_dim`, `@pal_border` |
| Fuzzel | `bg`, `bg-alt`, `fg`, `fg-muted`, `accent`, `border`, `match`; alphas from style opacity tokens; selection blends `bg-alt` toward `accent` by `selection_tint`; rounded corners follow `radius_small` |
| nwg-bar | `@bar_bg`, `@bar_card`, `@bar_fg`, `@bar_accent`, `@bar_border` |
| gtklock | `@lock_bg`, `@lock_bg_alt`, `@lock_card`, `@lock_fg`, `@lock_muted`, `@lock_accent`, `@lock_accent_dim`, `@lock_border`, `@lock_warning`, `@lock_error`, `bg-gradient` |
| Waybar calendar | `@cal_bg`, `@cal_bg_alt`, `@cal_card`, `@cal_fg`, `@cal_fg_subtle`, `@cal_accent`, `@cal_border` |
| Mako | `bg`, `bg-card`, `fg`, `fg-muted`, `accent`, `accent-dim`, `border`, `error` |
| VSCodium | `bg`, `bg-alt`, `bg-card`, `bg-raised`, `fg`, `fg-muted`, `fg-subtle`, `accent`, `accent-dim`, `border`, `match`, `warning`, `error`; ANSI slots |
| Fish | ANSI color names (`brblack`, `green`, `red`, `yellow`, `cyan`, `white`) from the terminal |

## Synchronization

- A new color is first added to `palette.toml` and to the tables in this
  file, then used in the configs.
- `./scripts/palette-check` verifies that every hex value in Alacritty, Niri,
  Waybar, Fuzzel, nwg-bar, gtklock, the calendar, Mako and the `Ash` theme for
  VSCodium exists in the palette, and that the `PALETTE.md` tables match
  `palette.toml`.
- For key places it checks not only the value but also the token: the main
  Alacritty pair, ANSI slots, the Niri border, Fuzzel colors, Mako, the `Ash`
  theme and `@define-color` in GTK CSS.
- The check requires `python3` with the `tomllib` module (Python 3.11+).
