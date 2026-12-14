# Product Requirements Document: Daily Poem (`trmnl-poetry`)

## 1. Overview
**Daily Poem** is a TRMNL e-ink plugin that delivers curated, public-domain English poetry directly to TRMNL displays using a clean, book-page typographic layout. Powered by the free, keyless [PoetryDB API](https://poetrydb.org), it brings daily literary moments to desks, living rooms, and classrooms without requiring user API keys or complex setup.

- **Categories:** `life` / `education`
- **Market Signal:** Reading and daily trivia/literary plugins perform strongly on TRMNL (*This Day in History*, *Useless Facts*, *Literature Clock*), yet there is no prominent "Poem of the Day" plugin among top recipes.

---

## 2. Goals & Non-Goals

### Goals
- **Zero-Friction Setup:** Works immediately out of the box using PoetryDB's public REST API (no API key required).
- **Multi-Device Excellence:** Adapts typography, column structure, and line budgets across all 4 TRMNL mashup views (`full`, `half_horizontal`, `half_vertical`, `quadrant`), device classes (TRMNL OG `800×480`, TRMNL X `1040×780`, Frame `2560×1440`, Kindle), orientations (`landscape` and `portrait`), and color depths (1-bit, 2-bit, 4-bit, color e-ink).
- **Line-Count-Safe Formatting:** Filters poems by line count via PoetryDB so poems fit cleanly on e-ink without awkward clipping or horizontal overflow.
- **Customization:** Allows users to filter by poet, choose maximum poem length, toggle metadata, and pick book-page (`left`) vs. `center` alignment.
- **Graceful Degradation:** Renders clean, emoji-free fallback states when an author/line-count filter returns 404 or when data is unavailable.

### Non-Goals
- User-submitted custom poem libraries or local database hosting.
- Multi-language translation (PoetryDB serves English public-domain poetry).
- External image fetching or heavy client-side JavaScript rendering.

---

## 3. Data Source & API Integration

### PoetryDB REST API
- **Base URL:** `https://poetrydb.org`
- **Authentication:** None required.
- **Endpoints Used:**
  - Any poet, filtered by max line count:
    `https://poetrydb.org/linecount,random/-{max_lines};1`
  - Specific poet, filtered by max line count:
    `https://poetrydb.org/author,linecount,random/{author};-{max_lines};1`
- **Polling URL (Liquid-interpolated in `src/settings.yml`):**
  ```yaml
  polling_url: "https://poetrydb.org/{% if author != blank %}author,{% endif %}linecount,random/{% if author != blank %}{{ author | strip | url_encode }};{% endif %}-{{ max_lines | default: 14 }};1"
  ```
- **Default Refresh Interval:** `1440` minutes (daily), with support for `60` minutes or `15` minutes in user settings.

### Expected Response Schema
PoetryDB returns a root JSON array (which TRMNL exposes as `data` in Liquid):
```json
[
  {
    "title": "To the Reader of These Sonnets",
    "author": "Michael Drayton",
    "lines": [
      "Into these Loves who but for Passion looks,",
      "..."
    ],
    "linecount": "14"
  }
]
```

### Error / Empty-State Handling
When no poem matches a user's `author` + `max_lines` combination, PoetryDB returns:
```json
{"status": 404, "reason": "Not found"}
```
Templates must check for a valid `title` and non-empty `lines` array, rendering an informative empty/error state (`empty_poem_state`) if missing.

---

## 4. Multi-Device & View Adaptation Strategy

Each of the 4 TRMNL views uses a purpose-built layout rather than naively scaling one layout:

| View | Dimensions (OG / X) | Layout Strategy |
| :--- | :--- | :--- |
| **`full`** | `800×480` / `1040×780` (Frame `2560×1440`) | **Landscape:** 12-column editorial split (`col--span-4` left sidebar for Title, Poet, divider, and optional metadata; `col--span-8` right reading pane for the full poem so lines get maximum vertical height).<br>**Portrait (`480×800` / `780×1040`):** Collapses to 1 column (`portrait:grid--cols-1 md:portrait:grid--cols-1 lg:portrait:grid--cols-1`) with header above the poem. |
| **`half_horizontal`** | `800×240` / `1040×390` | Wide/shallow `col--span-4` + `col--span-8` split. Left shows Title & Poet; right shows the opening lines with a device-aware line budget and a clean `N more lines` notice. No `data-clamp` ellipsis. |
| **`half_vertical`** | `400×480` / `520×780` | Vertical book-page column (`layout--col`): Title & Poet header, then poem lines sized to fit the column, with a continuation notice when the poem exceeds the budget. Portrait becomes a full-height poetry column. |
| **`quadrant`** | `400×240` / `520×390` | Landscape stays a compact postcard showing complete opening lines plus an author pill. Portrait becomes a mini poetry column with the poem title (when it differs from the first line), more complete lines, and the author. |

### Typography & E-Ink Compliance
- **Adaptive Font Scaling:** Step poem text sizes based on line count (`<= 6`, `7–14`, `> 14` lines), longest line length, device width (`trmnl.device.width`), and orientation. TRMNL Frame uses a dedicated large-type ramp because the Framework has no `xl:`/`frame:` prefix and `lg:` matches both X and Frame.
- **Complete-Stanza Excerpts:** `transform.js` emits `stanzas`, `first_stanza`, `stanza_count`, and `longest_line_length`. Compact views render complete lines and append `N more lines`; they never use `data-clamp` ellipsis or cut a word mid-glyph.
- **Overflow Prevention:** Apply `w--full w--max-full w--min-0` on flex/grid containers and text elements so long poetic lines wrap cleanly. Long-line poems get conservative per-view line budgets.
- **1-Bit Crispness:** Add `1bit:text--black` to small secondary labels (poet name, line count) so they remain legible on 1-bit e-ink displays.
- **Strict Framework 3.4 Rules:** Zero inline `style="..."` attributes, zero `<style>` blocks, zero emojis, and an inline 24×24 SVG icon using `image--adaptive`.

---

## 5. Custom Fields (`src/settings.yml`)

| Keyname | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `about` | `author_bio` | — | Marketplace bio (`category: life`), usage & refresh tips. |
| `max_lines` | `select` | `14` | Poem length preset: Short (`8`), Classic (`14`), Extended (`20`). |
| `author` | `string` | `""` | Optional poet filter (e.g., `Emily Dickinson`, `William Shakespeare`). |
| `text_alignment` | `select` | `center` | Centered (`center`) or Book Page (`left`). |
| `show_metadata` | `boolean` | `true` | Show or hide line-count / attribution details. |
| `custom_title` | `string` | `""` | Optional custom title bar label (defaults to `Daily Poem`). |

---

## 6. Implementation & File Plan
- `src/settings.yml`: Switch to `polling`, configure PoetryDB URL, update `custom_fields` and `author_bio`.
- `src/shared.liquid`: Poem data resolution (`data[0]`), 404/empty guards, responsive typography helpers, inline book/quill SVG icon, and reusable partials (`poem_header`, `poem_lines`, `empty_poem_state`).
- `src/full.liquid`, `src/half_horizontal.liquid`, `src/half_vertical.liquid`, `src/quadrant.liquid`: Responsive view templates.
- `.trmnlp.yml` & `assets/demo/sample-data.json`: Local preview and demo payload using real PoetryDB data.
- `tests/plugin_spec.rb`: RSpec + headless browser coverage across `og_png`, `og_bwry`, `v2`, `frame`, and `amazon_kindle_2024` (landscape & portrait, all 4 views), including 4-line, 8-line two-stanza, 14-line, 6-long-line, 20-line, unbreakable-word, no-author-bio, left-aligned, 404/no-match, unavailable/error, and toggled-metadata scenarios, plus a large text scale matrix (`text_scale: large`).

---

## 7. Acceptance Criteria & Verification
1. `./bin/trmnlp lint --format json` passes with 0 errors across all 36 official TRMNL checks.
2. `./bin/trmnlp test --report report` passes `it_behaves_like 'a publishable recipe'` and all custom device/orientation specs (`have_no_overflow`, `have_no_problems`, `have_no_cut_text`, `have_ink`).
3. `./bin/trmnlp build --png` generates clean renders with balanced whitespace, readable typography, and zero clipping across `_build/*.png`, `report/og-vs-x*.png`, and `v2` portrait renders.
