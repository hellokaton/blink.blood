# blink.blood Design System (`DESIGN.md`)

Single source of truth governing **every** route in the Astro site:
- `/` & `/zh/` — Homepage (`HomePage.astro`)
- `/kol-atlas/` & `/zh/kol-atlas/` — 60-KOL Bilingual Content Atlas (`KolAtlasPage.astro`)
- `/docs/` & `/zh/docs/` — Documentation (`docs.astro`)
- `/studies/` & `/zh/studies/` — Benchmark Studies & Proofs (`studies.astro`)
- `/changelog/` & `/zh/changelog/` — Release Changelog (`changelog.astro`)

---

## 1. Visual World & Surfaces

Three high-contrast architectural surfaces, alternating with deliberate editorial rhythm (zero generic SaaS dark-gray gradients):

| Surface Role | Light Mode (Default) | Dark Mode | Foreground Ink | Muted Ink | Hairline Rule |
| --- | --- | --- | --- | --- | --- |
| **Warm Bone Paper** (`--bg`) | `#F7F4ED` | `#150823` | `#140821` / `#F8F5EF` | `#5A4D69` / `#B2A2C4` | `rgba(20,8,33,0.11)` / `rgba(248,245,239,0.11)` |
| **Elevated Card** (`--surface`) | `#FFFFFF` | `#1C0C2E` | `#140821` / `#F8F5EF` | `#5A4D69` / `#B2A2C4` | `rgba(20,8,33,0.11)` / `rgba(248,245,239,0.11)` |
| **Deep Plum-Black Obsidian** (`--obs`) | `#11061D` | `#11061D` | `#F8F5EF` | `#A999BC` | `rgba(248,245,239,0.11)` |
| **Signature Bloodsaw Crimson** (`--crimson`) | `#D91438` | `#D91438` | `#FFFFFF` | `rgba(255,255,255,0.88)` | `rgba(255,255,255,0.22)` |

### Semantic Accents
- **Crimson (`#D91438` / `#FF244C`)**: Blink-4B / primary action / active indicator / reading progress hairline.
- **Cobalt (`#3B82F6`)**: TypeSafe Jev 1.16 / secondary series.
- **Ochre (`#D49B38`)**: Blink-2B / caution / ask-user state.
- **Emerald (`#22C55E`)**: Verified / live connected / copy success / allow state.
- **Slate (`#857894`)**: Gemini Decision 2 / neutral baseline.

---

## 2. Strict Radius Discipline (Zero Mixed Corners)

Only **three** radius tokens exist across the entire site. Any other pixel value (`1px`, `2px`, `3px`, `6px`, `8px`, `12px`, `99px`, `999px`) is **forbidden** and checked mechanically before build:

| Token | Value | Allowed Usage |
| --- | --- | --- |
| `--r-box` | `4px` | **Every** rectangular UI element: buttons, inputs, textareas, tabs, segmented groups, sliding pills, cards, panels, terminal slabs, code blocks, tags, badges, modals, progress bars, tables. |
| `--r-round` | `50%` | **Only** circular human avatars, live status dots, circular saw blades, and the cinema center play circle. |
| `--r-none` | `0px` | Full-bleed section bands, sticky topbar, hairline dividers. |

---

## 3. Typography

Self-hosted via `@fontsource` (zero system font fallbacks for display):
- **Display (`--font-display`)**: `Inter Tight Variable` (800 / 900, tight tracking `-0.03em`, `text-wrap: balance`). No uppercase eyebrow kickers above headings.
- **Body / UI (`--font-sans`)**: `Inter Variable` (400–700, `line-height: 1.62`, `text-wrap: pretty`).
- **Code & Metrics (`--font-mono`)**: `JetBrains Mono` (400 / 500 / 700, `font-variant-numeric: tabular-nums`) — used strictly for code, CLI commands, and numerical data, never as decorative prose.

---

## 4. Layout & Container Invariant

- **Single Container `.wrap`**: `max-width: 1180px; margin: 0 auto; padding-inline: 28px;` (`18px` at `<= 640px`).
- **Hard Invariant**: No child section (including `.masthead`, `.dock-inner`, `.stage-container`) may override `.wrap`'s horizontal `margin` or `padding-inline`. Every band's left and right content edges align to the exact same pixel at desktop (`1440px`) and mobile (`390px`).
- **Sticky Shell**: All 5 pages share the identical 60px `SiteHeader.astro` (`//■ blink.blood` + single-row primary nav + Astro i18n locale link + Dark/Light toggle + mobile horizontal subnav).

---

## 5. Motion & Interaction Rules

- **Easing**: `--ease-out: cubic-bezier(0.16, 1, 0.3, 1)` and `--ease-spring: cubic-bezier(0.22, 1, 0.36, 1)`.
- **Sliding Indicators**: Segmented controls glide via `transform` + `width` (`260ms var(--ease-spring)`).
- **Reduced Motion**: `@media (prefers-reduced-motion: reduce)` immediately collapses durations to `0.01ms` and keeps all content visible.
- **i18n**: Astro native static routing (`/` EN, `/zh/` 中文, `/kol-atlas/` & `/zh/kol-atlas/`, `/docs/` & `/zh/docs/`, `/studies/` & `/zh/studies/`, `/changelog/` & `/zh/changelog/`) backed by compile-time exhaustive `src/i18n/messages.ts`. Theme (`blink_theme`) persists via `localStorage` across every route switch with zero flash.
