# Layout Render Audit System

A persistent, repeatable visual quality audit for every rendered layout screenshot in [`tests/images/`](../../tests/images/) and [`tests/LAYOUT_TESTS.md`](../../tests/LAYOUT_TESTS.md).

## File Map

| File | Role |
|---|---|
| [`layout-render-assessments.json`](layout-render-assessments.json) | **Source of truth** — audit metadata, device/view/variation catalogues, reusable findings with TRMNL Framework 3.4 fixes, and one assessment record per PNG in `tests/images/` |
| [`layout-audit-report.html`](layout-audit-report.html) | **Generated static report** — self-contained HTML with filters, search, variation jump links, findings catalog, and click-to-zoom lightbox. **Do not hand-edit.** |
| [`README.md`](README.md) | This workflow guide, rubric, schema reference, and copy-paste AI reviewer prompt |
| [`scripts/generate-layout-audit-report.py`](../../scripts/generate-layout-audit-report.py) | Python 3 stdlib validator & HTML report generator (`npm run layout:audit`) |
| [`scripts/generate-contact-sheets.py`](../../scripts/generate-contact-sheets.py) | Optional Pillow helper that tiles 4 views per `(variation, device, orientation)` into `_build/contact-sheets/` for fast visual inspection |
| [`.claude/skills/trmnl-layout-audit/SKILL.md`](../../.claude/skills/trmnl-layout-audit/SKILL.md) | Invocable AI agent skill (`/trmnl-layout-audit`) that runs this entire audit workflow end-to-end |

## Current Coverage

- **Matrix**: `11 variations × 5 devices × 2 orientations × 4 views = 440 renderings`
- **Variations**: `empty_404`, `short_poem`, `sonnet_14`, `long_lines`, `twenty_lines`, `eight_lines_two_stanzas`, `no_author_info`, `unavailable_error`, `unbreakable_word`, `left_aligned`, `centered_toggled`
- **Devices**: `og_png`, `og_bwry`, `v2`, `frame`, `amazon_kindle_2024`
- **Source**: [`tests/LAYOUT_TESTS.md`](../../tests/LAYOUT_TESTS.md) & [`tests/images/`](../../tests/images/)
- **Guarantee**: `scripts/generate-layout-audit-report.py` scans every `tests/images/*.png` on disk and exits non-zero if any screenshot is missing an assessment, has an invalid status, or references an unknown finding.

## Status Rubric

Status is **strictly derived** from `issue_ids` and each finding's `severity` (`"warning"` or `"broken"`):

- **`pass` (✅)**: `issue_ids` is empty (`[]`).
- **`warning` (⚠️)**: `issue_ids` has one or more `"warning"` findings and zero `"broken"` findings.
- **`broken` (❌)**: `issue_ids` contains at least one `"broken"` finding.

### What Counts as `broken`, `warning`, or `pass`

| Status | Criteria for this Plugin |
|---|---|
| **❌ Broken** | Horizontal or vertical overflow past the view slot; cut/clipped glyphs; overlapping title, verse, or author metadata; blank/unrendered view; missing poem text where data exists; missing required setup/error state prompt. |
| **⚠️ Warning** | Functional and overflow-free, but visibly imperfect: under-scaled typography/whitespace on TRMNL Frame (`2560×1440`), misaligned or unbalanced verse columns, custom field toggles (`text_alignment`, `show_metadata`, `custom_title`) ignored by a view, metadata/author block leaking into an empty/error state, premature `...` clamping or title-bar truncation where usable space exists, or weak contrast on 1-bit, 4-bit, BWRY (`color-4bwry`), or 6-color (`color-6a`) panels. |
| **✅ Pass** | Clean visual hierarchy, crisp alignment, readable e-ink contrast (1-bit, 4-bit, BWRY, 6-color), intentional wrapping/clamping only where space is genuinely exhausted, and accurate behavior for toggles, multi-stanza excerpts, long lines, unbreakable words, and empty/error states. |

> **Note on intentional behavior**: Do not invent a warning for deliberate product decisions (e.g. a compact view showing a stanza with an honest “N more lines” notice, omitting poet metadata when `author_info` is unavailable, or hiding metadata when `show_metadata` is `false`). Record those as neutral observations in `assessment`.

## TRMNL Framework 3.4 Constraints for Fixes

Before proposing any fix in `findings.*.fix` or editing templates in `src/`, **always consult the bundled official references**:
- [`.claude/skills/trmnl/references/agent_prompt.md`](../../.claude/skills/trmnl/references/agent_prompt.md)
- [`.claude/skills/trmnl/references/template_guide.md`](../../.claude/skills/trmnl/references/template_guide.md)
- [`.claude/skills/trmnl/references/framework_v3_guide.md`](../../.claude/skills/trmnl/references/framework_v3_guide.md)

Every recorded fix must respect these hard rules:
1. **No custom CSS, `<style>` blocks, or inline `style="..."`** (sole exception: `style="width: X%"` on `.fill` inside `.progress-bar`).
2. **Framework 3.4 classes and Liquid only — zero emojis** (use semantic labels like `label--success` / `label--warning` / `label--error` or `image--adaptive` monochrome SVGs).
3. **Responsive prefixes & clamping**: Use `sm:`, `md:`, `lg:`, `portrait:`, `md:portrait:`, `lg:portrait:`, `1bit:`, `2bit:`, `4bit:`, plus `data-clamp`, `data-clamp-lg`, `data-clamp-portrait`, `data-clamp-md-portrait`, `data-clamp-lg-portrait`, and `data-fit-value="true"` where appropriate.
4. **Device-prefix rule (critical for Frame)**:
   - `sm:` targets Kindle
   - `md:` targets TRMNL OG **and** TRMNL Frame (`screen--frame` + `screen--md`)
   - `lg:` targets TRMNL X (`screen--lg`)
   - **There is no `frame:` or `xl:` CSS prefix.** Frame-specific typography or spacing must branch in Liquid on `trmnl.device.model == 'frame'` or `trmnl.device.width`.
5. **Preserve intentional fallback/placeholder behavior** (`error_state` when `has_data` is false, `resolved_title` fallback chain).

## AI Agent Workflow (Future Runs)

Run this loop after any template change, new test scenario, or before submitting a PR:

```bash
# 1. Static lint (36 official TRMNL checks)
./bin/trmnlp lint

# 2. Headless browser test suite (generates report/report.json & screenshots)
./bin/trmnlp test --report report tests/plugin_spec.rb

# 3. Copy scenario PNGs into tests/images/ and rebuild tests/LAYOUT_TESTS.md
npm run layout:report

# 4. (Optional, recommended) Build 2x2 contact sheets in _build/contact-sheets/
python3 scripts/generate-contact-sheets.py
```

5. **Visually inspect every rendering** across all variations, devices, orientations, and views (via `_build/contact-sheets/*.png` or individual `tests/images/*.png`). Never mark renderings `pass` without inspecting them.
6. **Update [`layout-render-assessments.json`](layout-render-assessments.json)**:
   - Refresh `updated_at` (`YYYY-MM-DD`) and `audited_commit` (`git rev-parse --short HEAD`).
   - Add, update, or remove reusable entries in `findings` (referencing valid Framework 3.4 + Liquid fixes).
   - Update each rendering's `status`, `issue_ids`, and one-line `assessment` (and add entries for any new scenarios/devices/views).
7. **Validate and regenerate the HTML report**:
   ```bash
   npm run layout:audit
   # equivalent to: python3 scripts/generate-layout-audit-report.py
   ```
8. **Verify locally**: Open `docs/layout-audit/layout-audit-report.html` in a browser and confirm thumbnails, filters, search, reset, and lightbox work cleanly.
9. **Commit together**: Commit `docs/layout-audit/layout-render-assessments.json`, `docs/layout-audit/layout-audit-report.html`, any generator/README updates, and refreshed `tests/images/` + `tests/LAYOUT_TESTS.md`. Include total counts, new/resolved findings, and validation commands in the PR description.

## One-Step Audit (Agent Skill)

Invoke `/trmnl-layout-audit` (or tell your AI agent *"run the `trmnl-layout-audit` skill"*). The bundled skill at [`.claude/skills/trmnl-layout-audit/SKILL.md`](../../.claude/skills/trmnl-layout-audit/SKILL.md) automatically regenerates screenshots, builds contact sheets, visually inspects every PNG, updates `layout-render-assessments.json`, and runs `npm run layout:audit`.

If your AI harness does not auto-load `.claude/skills/`, paste the **Copy-Paste AI Reviewer Prompt** below into your agent.

## JSON Schema Quick Reference (v1)

```json
{
  "schema_version": 1,
  "title": "Daily Poem — Layout Render Audit",
  "updated_at": "2026-12-16",
  "audited_commit": "d1907fe",
  "source_gallery": "tests/LAYOUT_TESTS.md / tests/images/",
  "status_legend": {
    "pass": { "icon": "✅", "label": "Pass", "description": "..." },
    "warning": { "icon": "⚠️", "label": "Warning", "description": "..." },
    "broken": { "icon": "❌", "label": "Broken", "description": "..." }
  },
  "devices": {
    "og_png": { "label": "TRMNL OG (Monochrome)", "dimensions": "800×480 / 480×800" }
  },
  "views": {
    "full": { "label": "Full", "dimensions": "Full screen (100% × 100%)" }
  },
  "variations": {
    "short_poem": { "label": "Short 4-line poem (Emily Dickinson)", "description": "..." }
  },
  "findings": {
    "example-finding": {
      "severity": "warning",
      "title": "Short visible issue",
      "description": "Exact visible symptom and where it appears.",
      "fix": "Concrete TRMNL Framework 3.4 + Liquid fix and verification command."
    }
  },
  "renderings": [
    {
      "id": "short_poem-og_png-landscape-half_horizontal",
      "variation": "short_poem",
      "device": "og_png",
      "orientation": "landscape",
      "view": "half_horizontal",
      "image": "tests/images/short_poem-og_png-landscape-half_horizontal.png",
      "status": "pass",
      "issue_ids": [],
      "assessment": "Four-line poem fits cleanly with title, author, and metadata."
    }
  ]
}
```

## Copy-Paste AI Reviewer Prompt

```text
Perform a thorough visual layout audit of this TRMNL plugin repository.

1. Read the official TRMNL references first:
   - .claude/skills/trmnl/references/agent_prompt.md
   - .claude/skills/trmnl/references/template_guide.md
   - .claude/skills/trmnl/references/framework_v3_guide.md
   - docs/layout-audit/README.md

2. Regenerate and refresh the test screenshots:
   ./bin/trmnlp lint
   ./bin/trmnlp test --report report tests/plugin_spec.rb
   npm run layout:report
   python3 scripts/generate-contact-sheets.py

3. Visually inspect EVERY rendering in tests/images/ (via _build/contact-sheets/*.png or individual PNGs) across all variations, devices (og_png, og_bwry, v2, frame, amazon_kindle_2024), orientations (landscape, portrait), and views (full, half_horizontal, half_vertical, quadrant). Do not mark renderings pass without inspecting them.

4. Judge each rendering for:
   - overflow, clipped glyphs, overlapping text, blank output (broken)
   - Frame (2560x1440) under-scaling / excess whitespace (remember: frame is screen--md + screen--frame, no frame:/xl: prefix)
   - premature ... truncation where vertical/horizontal space exists
   - verse alignment, portrait reflow, custom-field toggle accuracy, empty/error-state metadata leaks, and e-ink contrast

5. Update docs/layout-audit/layout-render-assessments.json:
   - update updated_at and audited_commit
   - maintain reusable findings with concrete Framework 3.4 + Liquid fixes (no custom CSS, no inline styles, no emojis)
   - update status, issue_ids, and per-rendering assessment for all PNGs

6. Validate and regenerate the HTML report:
   npm run layout:audit
   ./bin/trmnlp lint

7. Do NOT modify src/*.liquid templates unless explicitly asked. Report total renderings, pass/warning/broken counts, new/resolved findings, and the validation commands you ran.
```
