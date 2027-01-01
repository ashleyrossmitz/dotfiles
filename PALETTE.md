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
| `bg` | `#1c1c1e` | Main background of windows, panels and the terminal |
| `bg-alt` | `#242426` | Selection, inactive border, slider track |
| `bg-card` | `#2c2c2e` | Cards, calendar header, menus |
| `bg-raised` | `#3a3a3c` | Raised surfaces, volume track |
| `bg-gradient` | `#000000` | Middle point of the lock screen gradient |
| `fg` | `#ffffff` | Primary text and icons |
| `fg-muted` | `#a4a4ab` | Secondary text |
| `fg-subtle` | `#8e8e93` | Inactive calendar days |
| `accent` | `#0a84ff` | Focus, cursor, active elements |
| `accent-dim` | `#0e6ac7` | Dimmed accent and inactive elements |
| `border` | `#48484a` | Borders, separators and selection background |
| `match` | `#64d2ff` | Matching text in search |
| `warning` | `#ffd60a` | Warnings |
| `error` | `#ff453a` | Errors |

## ANSI palette

| Slot | Normal | Bright |
| --- | --- | --- |
| `black` | `#2c2c2e` (`bg-card`) | `#636366` |
| `red` | `#ff453a` (`error`) | `#ff746b` |
| `green` | `#30d158` | `#64dc82` |
| `yellow` | `#ffd60a` (`warning`) | `#ffe047` |
| `blue` | `#0a84ff` (`accent`) | `#47a3ff` |
| `magenta` | `#bf5af2` | `#cf83f5` |
| `cyan` | `#40c8e0` | `#70d6e8` |
| `white` | `#d1d1d6` | `#ffffff` (`fg`) |

## Contrast

Text and state colors must stay readable on all four opaque surfaces (`bg`,
`bg-alt`, `bg-card` and `bg-raised`). `scripts/personalization validate`
checks every built-in palette, and `scripts/palette-check` checks the active
palette, using WCAG relative luminance:

| Foreground | Backgrounds | Minimum |
| --- | --- | --- |
| `fg` | all four surfaces | 7.0:1 |
| `fg-muted` | all four surfaces | 4.5:1 |
| `fg-subtle` | all four surfaces | 3.0:1 |
| `accent` | all four surfaces | 3.0:1 |
| `accent` | `bg` | 4.5:1 |
| `warning` | all four surfaces | 3.0:1 |
| `error` | all four surfaces | 3.0:1 |

Borders and decorative separators are intentionally subtle and are not
covered by these rules. The checks use opaque tokens; translucent theme
surfaces composite with the wallpaper behind them.

## Built-in Mac palette

`palettes/mac.toml` uses Apple's dark-mode system colors: `systemGray6`,
`systemGray5` and `systemGray4` for the background, card and raised
surfaces, `systemGray3` for borders, `systemBlue` for the accent,
`systemCyan` for search matches and `systemRed`/`systemYellow`/`systemGreen`
for status colors. Tokens without a direct Apple role use the derivations
noted in the file: `bg-alt` mixes `systemGray6` and `systemGray5` 50/50;
`fg-muted` flattens Apple's `secondaryLabel` over `bg-raised`; `fg-subtle`
uses opaque `systemGray`; `accent-dim` is `systemBlue` mixed 25% toward
`bg`; and bright ANSI colors mix the system colors 25% toward white, with
cyan using `systemTeal` and its 25% white mix for bright.

## Usage

| File | Tokens |
| --- | --- |
| Alacritty | `bg`, `fg`, `accent`, `border`; normal and bright ANSI slots |
| Niri | `accent` for the active border, `bg-alt` for the inactive one |
| Waybar | `@pal_bg`, `@pal_bg_alt`, `@pal_bg_raised`, `@pal_fg`, `@pal_accent`, `@pal_accent_dim`, `@pal_border` |
| Fuzzel | `bg`, `bg-alt`, `fg`, `fg-muted`, `accent`, `border`, `match`; alphas from style opacity tokens; in normal mode selection blends `bg-alt` toward `accent` by `selection_tint`; in transparent mode (`fuzzel_transparent`) a 45% `bg` graphite veil keeps the live blur visible, prompt/match use `fg`/`match`, selection uses `border` at 90% and border uses `border`; rounded corners follow `radius_small` |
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
  VSCodium exists in the palette, that the active palette meets the contrast
  thresholds above, and that the `PALETTE.md` tables match `palette.toml`.
  `./scripts/personalization validate` applies the same contrast thresholds
  to every built-in preset.
- For key places it checks not only the value but also the token: the main
  Alacritty pair, ANSI slots, the Niri border, Fuzzel colors, Mako, the `Ash`
  theme and `@define-color` in GTK CSS.
- The check requires `python3` with the `tomllib` module (Python 3.11+).
