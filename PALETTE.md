# Палитра

Единая палитра для конфигураций. Машиночитаемый источник истины —
[`palette.toml`](palette.toml), а этот файл — документация к нему: описание
токенов, ANSI-слотов и мест использования. Значения в таблицах ниже должны
совпадать с `palette.toml`, это проверяет `scripts/palette-check`.

Программы могут читать палитру напрямую из TOML, например через `tomllib` в
Python. Структура файла:

```toml
[colors]
bg = "#1c171d"

[ansi.black]
normal = "#2a1d33"
bright = "#6b5a52"
```

Проверка синхронизации:

```bash
./scripts/palette-check
```

## Основные цвета

| Токен | HEX | Назначение |
| --- | --- | --- |
| `bg` | `#1c171d` | Основной фон окон, панелей и терминала |
| `bg-alt` | `#2a1d33` | Выделение, неактивная рамка, трек слайдера |
| `bg-card` | `#241a2b` | Карточки, заголовки календаря, меню |
| `bg-raised` | `#2a2330` | Приподнятые поверхности, трек громкости |
| `bg-gradient` | `#211725` | Средняя точка градиента экрана блокировки |
| `fg` | `#e6dcb4` | Основной текст и иконки |
| `fg-muted` | `#a3ad95` | Вторичный текст |
| `fg-subtle` | `#8a7a8f` | Неактивные дни календаря |
| `accent` | `#d4857a` | Фокус, курсор, активные элементы |
| `accent-dim` | `#8a5a6b` | Приглушённый акцент и неактивные элементы |
| `border` | `#5c3d6b` | Рамки, разделители и фон выделения |
| `match` | `#8f3f6c` | Совпадающий текст в поиске |
| `warning` | `#b79a6a` | Предупреждения |
| `error` | `#b5628f` | Ошибки |

## ANSI-палитра

| Слот | Обычный | Яркий |
| --- | --- | --- |
| `black` | `#2a1d33` (`bg-alt`) | `#6b5a52` |
| `red` | `#d4857a` (`accent`) | `#e8a095` |
| `green` | `#7a8579` | `#a3ad95` (`fg-muted`) |
| `yellow` | `#b79a6a` (`warning`) | `#d9bf8a` |
| `blue` | `#80508a` | `#a98ab5` |
| `magenta` | `#8f3f6c` (`match`) | `#b5628f` (`error`) |
| `cyan` | `#6f8f8c` | `#9fbcb6` |
| `white` | `#c9c3a3` | `#e6dcb4` (`fg`) |

## Где используются

| Файл | Токены |
| --- | --- |
| Alacritty | `bg`, `fg`, `accent`, `border`; обычные и яркие ANSI-слоты |
| Niri | `accent` для активной рамки, `bg-alt` для неактивной |
| Waybar | `@pal_bg`, `@pal_bg_alt`, `@pal_bg_raised`, `@pal_fg`, `@pal_accent`, `@pal_accent_dim`, `@pal_border` |
| Fuzzel | `bg`, `bg-alt`, `fg`, `fg-muted`, `accent`, `border`, `match`; альфа `ff` |
| nwg-bar | `@bar_bg`, `@bar_card`, `@bar_fg`, `@bar_accent`, `@bar_border` |
| gtklock | `@lock_bg`, `@lock_bg_alt`, `@lock_card`, `@lock_fg`, `@lock_muted`, `@lock_accent`, `@lock_accent_dim`, `@lock_border`, `@lock_warning`, `@lock_error`, `bg-gradient` |
| Календарь Waybar | `@cal_bg`, `@cal_bg_alt`, `@cal_card`, `@cal_fg`, `@cal_fg_subtle`, `@cal_accent`, `@cal_border` |
| Mako | `bg`, `bg-card`, `fg`, `fg-muted`, `accent`, `accent-dim`, `border`, `error` |
| VSCodium | `bg`, `bg-alt`, `bg-card`, `bg-raised`, `fg`, `fg-muted`, `fg-subtle`, `accent`, `accent-dim`, `border`, `match`, `warning`, `error`; ANSI-слоты |
| Fish | Имена ANSI-цветов (`brblack`, `green`, `red`, `yellow`, `cyan`, `white`) из терминала |

## Синхронизация

- Новый цвет сначала добавляется в `palette.toml` и в таблицы этого файла,
  затем используется в конфигах.
- `./scripts/palette-check` проверяет, что все hex-значения в Alacritty, Niri,
  Waybar, Fuzzel, nwg-bar, gtklock, календаре, Mako и теме `Ash` для VSCodium
  есть в палитре, а таблицы `PALETTE.md` совпадают с `palette.toml`.
- Для ключевых мест проверяется не только значение, но и токен: основная пара
  Alacritty, ANSI-слоты, рамка Niri, цвета Fuzzel, Mako, тема `Ash` и
  `@define-color` в GTK CSS.
- Для запуска проверки нужен `python3` с модулем `tomllib` (Python 3.11+).
