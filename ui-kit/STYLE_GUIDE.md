# UI kit style guide

A small, framework-free kit: shadcn/ui's look in plain CSS, with anime.js motion presets. Open `index.html` to see every component; it is also the reference for markup.

## Use it in a project

1. Copy the whole `ui-kit/` folder in (for this repo's FastAPI app, under `src/web/static/`).
2. Load the files in this order and put `class="ui"` on `<body>`:

```html
<link rel="stylesheet" href="ui-kit/tokens.css">
<link rel="stylesheet" href="ui-kit/components.css">
<!-- end of body -->
<script src="ui-kit/kit.js"></script>
<script src="ui-kit/vendor/anime.umd.min.js"></script>
<script src="ui-kit/motion.js"></script>
```

3. To have Claude follow it, add this line to the project's `CLAUDE.md`:
   `For any UI work, read ui-kit/STYLE_GUIDE.md and use its classes and tokens.`

Leave out the last two scripts if you want no animation. To avoid a flash when a saved theme differs from the system one, copy the one-line script from the `<head>` of `index.html`.

| File | Holds |
|---|---|
| `tokens.css` | Colors, type, spacing, radius, shadows, dark mode |
| `components.css` | All `ui-` classes |
| `kit.js` | Theme toggle, tabs, dialogs |
| `motion.js` | Animation presets |

## Rebrand

Set these after `tokens.css`; everything else follows. Check that text on the primary color has at least 4.5:1 contrast in both themes.

```css
:root {
  --primary: light-dark(oklch(0.45 0.15 255), oklch(0.78 0.11 250));
  --primary-foreground: light-dark(white, oklch(0.2 0.03 255));
  --radius: 0.375rem;
}
```

## Rules

- **Color:** use tokens, never raw values. The page is neutral; color means status. Always pair status color with a word.
- **Buttons:** one primary button per view or form. Others are outline, secondary or ghost. Destructive is only for actions that remove or cancel something.
- **Type:** 14px body, weights 400, 500 and 600 only. Sentence case. Use `ui-muted` for supporting text, not smaller sizes.
- **Spacing:** use `--space-*`. 24px inside and between cards, 48px between page sections, 8px between a label and its field.
- **Cards:** group related content. Don't put cards inside cards.
- **Numbers:** add `ui-num` for even digit widths; in tables it also right-aligns.
- **Forms:** every input has a `ui-label`. For errors set `aria-invalid="true"`, link the message with `aria-describedby`, and say how to fix it.
- **Tables:** wrap in `ui-table-wrap` so they scroll on phones.
- **Icon buttons:** need an `aria-label`.

## Components

| Component | Classes and variants |
|---|---|
| Layout | `ui-container`, `ui-stack`, `ui-row` (`--between`), `ui-grid`; set `--ui-gap` or `--ui-min` on the element itself to adjust |
| Header | `ui-topbar`, `ui-brand`, `ui-nav` (current link: `aria-current="page"`) |
| Button | `ui-btn` + `--secondary --outline --ghost --destructive`, `--sm --lg --icon` |
| Card | `ui-card`, `__header __title __desc __footer` |
| Stat | `ui-card ui-stat`, `ui-stat__label __value __note` |
| Badge | `ui-badge` + `--secondary --outline --success --warning --info --destructive` |
| Form | `ui-form`, `ui-field`, `ui-label`, `ui-input`, `ui-select` (wrapper), `ui-check`, `ui-checkbox`, `ui-switch`, `ui-hint`, `ui-error` |
| Table | `ui-table-wrap` > `ui-table` |
| Tabs | `ui-tabs__list` > `ui-tab`, then `ui-tabs__panel`; copy the ARIA attributes from `index.html` |
| Alert | `ui-alert` (`--destructive`), `__title __desc` |
| Bar | `ui-bar` > `span` with a width |
| Dialog | `<dialog class="ui-dialog" id="x">`, opened by `data-ui-open="x"` |
| Theme toggle | any button with `data-ui-theme-toggle` |

## Motion

| Preset | Use on |
|---|---|
| `data-motion="fade-up"` | A page heading or one block |
| `data-motion="stagger"` | A parent; its direct children arrive in turn |
| `data-motion="count"` | One number (US formatting, such as 1,284.50) |
| `data-motion="bars"` | A parent of `ui-bar` elements |
| `UIMotion.shake(el)` | A field that failed validation |

Presets play once and are skipped when the visitor prefers reduced motion. Call `UIMotion.scan(container)` after adding content with JavaScript. Use motion for arrival and feedback only: no loops, and nothing that delays reading.

## Browser support

Uses `light-dark()`, `color-mix()` and `@property`: Chrome/Edge 123+, Safari 17.5+, Firefox 128+. Older browsers lose the colors.

## Credits

Colors and component styling are adapted from [shadcn/ui](https://ui.shadcn.com), MIT. Animation is [anime.js](https://animejs.com) 5.1.0, MIT. License texts are in `vendor/`; keep them when you copy the folder. The Geist font is used if installed, not bundled.
