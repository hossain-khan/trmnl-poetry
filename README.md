# Daily Poem (`trmnl-poetry`)

A [TRMNL](https://trmnl.com) e-ink plugin that displays public-domain English poetry with an editorial book-page layout and poet biography metadata, powered by the free, keyless [PoetryDB API](https://poetrydb.org).

![Full View (TRMNL OG)](tests/images/sonnet_14-og_png-landscape-full.png)

## Features

- **Zero API Keys Required**: Polls the unified [`trmnl-proxy-gateway`](https://api.trmnl.us/poetry/v1/poem) endpoint for classic public-domain poems from [PoetryDB](https://poetrydb.org) in a single request.
- **Poet Metadata & Literary Stats**: The gateway enriches each poem with cached `/author/{name}/info` metadata (lifespan, nationality, literary period, and top themes) plus precomputed line, word, and stanza counts.
- **Multi-Device & Multi-View Layouts**: Tailored for all 4 TRMNL views (`full`, `half_horizontal`, `half_vertical`, `quadrant`), landscape & portrait orientations, and e-ink resolutions (TRMNL OG `800×480`, TRMNL X `1040×780`, Frame `2560×1440`, Kindle).
- **Stanza-Aware Excerpts**: The gateway splits poems into stanzas and adds `<wbr>` soft-breaks for long unbreakable tokens; compact views show complete lines followed by an honest “N more lines” notice instead of ellipsis clamping or mid-word cuts.
- **Device-Aware Typography**: Adapts verse size and line budgets by line count, device width (`trmnl.device.width`), and orientation. TRMNL Frame gets its own large-type ramp, and portrait `half_vertical`/`quadrant` slots become full poetry columns rather than squeezed postcards.
- **Line-Count-Safe Typography**: Automatically scales verse typography and line spacing by poem length and longest line while filtering by maximum line count.

## Custom Fields

| Field | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| **Maximum Poem Length** (`max_lines`) | `select` | `14` | Filter poems up to `8`, `14`, or `20` lines |
| **Filter by Poet** (`author`) | `string` | *(blank)* | Optional poet name (e.g., `Emily Dickinson`, `William Shakespeare`) |
| **Poem Alignment** (`text_alignment`) | `select` | `center` | Book Page (`left`) or `center` alignment |
| **Show Line Count** (`show_metadata`) | `boolean` | `true` | Show/hide poet metadata, line count, and word count |
| **Custom Plugin Title** (`custom_title`) | `string` | `Daily Poem` | Optional title bar override |

## Local Development & Verification

```bash
./bin/trmnlp serve               # Start local live preview
./bin/trmnlp lint --format json  # Run 36 official TRMNL lint checks
./bin/trmnlp test --report report # Run RSpec + headless browser suite
./bin/trmnlp build --png         # Render PNGs for all 4 views
npm run layout:report            # Regenerate tests/LAYOUT_TESTS.md & tests/images/
npm run layout:sheets            # Optional: tile 4 views into _build/contact-sheets/
npm run layout:audit             # Validate visual audit JSON & regenerate HTML report
./bin/trmnlp push                # Push to TRMNL
```

See [`docs/PRD.md`](docs/PRD.md) for the product specification, [`tests/LAYOUT_TESTS.md`](tests/LAYOUT_TESTS.md) for the full device/orientation visual test gallery, and [`docs/layout-audit/README.md`](docs/layout-audit/README.md) for the persistent visual layout audit system and [`trmnl-layout-audit`](.claude/skills/trmnl-layout-audit/SKILL.md) agent skill.

## License

[MIT](LICENSE)
