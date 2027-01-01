# blink.blood Website Design System

Single-source reference for `blink.hellokaton.me` across `/`, `/docs/`, `/studies/`, `/changelog/`, `/kol-atlas/`, and future scenario pages.

## 1. Visual DNA & Tokens (`src/styles/tokens.css`)

All routes share one obsidian editorial palette inspired by `blood-lang.org` and monochrome precision instruments:

| Token | Value | Role |
| --- | --- | --- |
| `--bg` | `#090909` | Primary canvas |
| `--surface` (`--surface-1`) | `#101012` | Code boxes, spec chips, flat panels |
| `--surface-2` | `#17171B` | Elevated bars, table headers, hover fills |
| `--hairline` (`--border`) | `#222226` | 1px structural dividers & borders |
| `--hairline-strong` (`--border-strong`) | `#34343C` | Interactive / chip borders |
| `--ink` / `--ink-2` / `--ink-3` | `#ECECF0` / `#A6A6B2` / `#80808D` | Primary, body, metadata ink (all >= 4.5:1) |
| `--crimson` / `--crimson-hi` | `#E11D38` / `#FF2E4A` | Single focal stamp, active underline, primary CTA |
| `--amber` | `#D8A44A` | Escalation / gray-zone gate / WIP status |
| `--blue` | `#3B82F6` | External baseline / secondary comparison |
| `--sage` | `#7BC49E` | Confirmed copy / strong-fit / live-local state |
| `--font-mono` | `'JetBrains Mono', ...` | Editorial voice, tables, specs, topbar, code |
| `--font-display` | `'Inter Tight Variable', ...` | Wordmark (`BLINK`) & subpage `<h1>` |
| `--font-sans` | `'Inter Variable', ...` | Long-form prose in `/docs/` |
| `--max-w` / `--aside-w` | `1080px` / `230px` | Unified container width across all 5 routes & asymmetric `ed-grid` left column |

Browser surfaces are themed explicitly in `tokens.css`: crimson `::selection`, `caret-color: var(--crimson)`, `1.5px solid var(--crimson)` `:focus-visible`, `font-variant-numeric: tabular-nums`, and 6px dark scrollbars.

## 2. Shared Shell (`src/layouts/SiteLayout.astro`)

Every Astro page wraps in `SiteLayout.astro`, which guarantees:

- **Full social & icon metadata**: canonical URL, `og:*`, `twitter:*`, WeChat `itemprop`, `og-image.png` (or `og-atlas.png`), `apple-touch-icon.png`, `icon-512.png`, `favicon-32.png`, `favicon.svg`.
- **Unified balanced topbar** (`padding-inline` inherited from `.wrap`: `32px` desktop / `24px` mobile; NEVER use `padding: 16px 0` on `.topbar-inner` — always `padding-block`!) with a bottom `1px solid var(--hairline)` divider, 100% identical across ALL 5 routes (`/`, `/docs/`, `/studies/`, `/changelog/`, `/kol-atlas/`):
  - Desktop (`> 640px`): single balanced 3-column row (`//■ BLINK` left, `Docs  Studies  Changelog` centered with `gap: 22px`, `English / 中文` right).
  - Mobile (`<= 640px`): crisp 2-row header (Row 1 `//■ BLINK` + `English / 中文`, Row 2 horizontal nav strip with active crimson underline).
- **Unified footer**: Geek-3 `//■` mark + `Apache-2.0 · Blood · blink.blood v0.1.0` on left; `GitHub`, `Hugging Face`, `Docs`, `Studies`, `Changelog`, `SKILL.md`, `llms.txt` on right.

## 3. Editorial & Craft Rules

- **Asymmetric layout**: Prefer `.ed-section` + `.ed-grid` (`230px` uppercase mono aside + `1fr` content). Avoid generic icon-plus-text card grids and never nest cards.
- **Restraint with stamps**: Use `.stamp` sparingly (one crimson highlight per hero lead, crisp status badges like `SHIPPED`, `LIVE`, `IN PROGRESS`). Use `.spec-strip` / `.spec-chip` with 4px `.spec-pip` squares for multi-item technical facts so wrapped lines never leave orphan `·` dots.
- **Measurement tracks**: Use `.hatch-bar` / `.hatch-track` + `.hatch-fill` (`is-crimson`, `is-amber`, `is-steel`) for quantitative comparisons.
- **Hard bans**: Zero eyebrow kickers above headings, zero decorative `01 / 02 / 03` section numbers, zero gradient text, zero colored left-border callouts, zero ghost shadows under 1px borders.

## 4. Bilingual i18n Contract (`localStorage.blink_lang`)

`SiteLayout.astro` boots synchronously before page modules and provides:

- `window.blinkGetLang(): 'en' | 'zh'` — checks `?lang=en|zh` query param first, then `localStorage.blink_lang`, defaulting to `'en'`.
- `window.blinkSetLang(lang)` — persists to `localStorage.blink_lang`, updates shell chrome (`[data-shell-i18n]`, `html[lang]`, `html[data-lang]`, `[data-set-lang]`), and dispatches `blink:langchange` (`event.detail.lang`).
- Page scripts read `window.blinkGetLang()` on init and subscribe to `window.addEventListener('blink:langchange', ...)`.

## 5. Mounting a New Scenario Study (3 Steps)

1. **Create the route**: Add `website/src/pages/studies/<slug>.astro` (or a standalone static bundle under `website/public/<slug>/index.html` sharing the exact topbar/footer shell) using `SiteLayout.astro` with `activeNav="studies"`, `canonicalPath`, and optional custom `ogImage`.
2. **Register in the Studies Hub**: Add a summary row or featured block in `website/src/pages/studies.astro` with bilingual EN/ZH copy, exact sample size (`n=...`), and link to the new route.
3. **Wire the Release Gate**: Add the new page file to `public_files` (and its live route to `run_live_sync`) in `scripts/release_gate.blood`, then verify `bun run build` and `blood --db /tmp/rg-blood-db run --offline scripts/release_gate.blood`.
