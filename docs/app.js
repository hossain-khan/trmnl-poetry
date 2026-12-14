const FALLBACK_POEM = {
  title: "To the Reader of These Sonnets",
  author: "Michael Drayton",
  lines: [
    "Into these Loves who but for Passion looks,",
    "At this first sight here let him lay them by",
    "And seek elsewhere, in turning other books,",
    "Which better may his labor satisfy.",
    "No far-fetch'd sigh shall ever wound my breast,",
    "Love from mine eye a tear shall never wring,",
    "Nor in Ah me's my whining sonnets drest;",
    "A libertine, fantasticly I sing.",
    "My verse is the true image of my mind,",
    "Ever in motion, still desiring change,",
    "And as thus to variety inclin'd,",
    "So in all humours sportively I range.",
    "My Muse is rightly of the English strain,",
    "That cannot long one fashion entertain.",
  ],
  authorInfo: {
    lifespan: "1563–1631",
    nationality: "English",
    period: "English Renaissance",
    themes: ["love", "poetry"],
    summary:
      "Michael Drayton was an English poet of the Elizabethan and Jacobean eras, celebrated for his sonnet sequence Idea and historical verse.",
  },
};

const cardEl = document.getElementById("poem-card");
const titleEl = document.getElementById("poem-title");
const authorEl = document.getElementById("poem-author");
const lifespanEl = document.getElementById("poet-lifespan");
const periodEl = document.getElementById("poet-period");
const themesEl = document.getElementById("poet-themes");
const summaryEl = document.getElementById("poet-summary");
const statsEl = document.getElementById("poem-stats");
const linesEl = document.getElementById("poem-lines");
const statusEl = document.getElementById("poem-status");
const fontBadgeEl = document.getElementById("font-badge");
const maxLinesSelect = document.getElementById("max-lines-select");
const authorInput = document.getElementById("author-input");
const refreshBtn = document.getElementById("refresh-btn");

function chooseThemeFont(authorInfo) {
  const haystack = [
    authorInfo?.period || "",
    ...(authorInfo?.themes || []),
  ]
    .join(" ")
    .toLowerCase();

  if (/20th|modern|war|georgian/.test(haystack)) {
    return { key: "press", label: "Typewriter Press · Courier Prime & Lora" };
  }
  if (/romantic|19th|nature|pastoral|victorian/.test(haystack)) {
    return { key: "chapbook", label: "1800s Chapbook · IM Fell & Garamond" };
  }
  if (/love|beauty|desire|heart/.test(haystack) && !/renaissance/.test(haystack)) {
    return { key: "romantic", label: "Lyric Serif · Cormorant & Lora" };
  }
  return { key: "folio", label: "Folio Serif · Playfair & Baskerville" };
}

function extractYear(raw) {
  const str = String(raw || "").trim();
  const match = str.match(/\b(\d{4})\b/);
  return match ? match[1] : str;
}

function renderPoem(poem, authorInfo, statusMessage = "") {
  const theme = chooseThemeFont(authorInfo);
  cardEl.dataset.themeFont = theme.key;
  fontBadgeEl.textContent = theme.label;

  titleEl.textContent = poem.title;
  authorEl.textContent = `by ${poem.author}`;

  const lifeParts = [authorInfo?.lifespan, authorInfo?.nationality].filter(Boolean);
  lifespanEl.textContent = lifeParts.join(" · ");
  periodEl.textContent = authorInfo?.period || "";

  themesEl.replaceChildren();
  (authorInfo?.themes || []).slice(0, 3).forEach((t) => {
    const li = document.createElement("li");
    li.textContent = t;
    themesEl.appendChild(li);
  });

  if (authorInfo?.summary) {
    const summary = authorInfo.summary.trim();
    summaryEl.textContent = summary.length > 210 ? `${summary.slice(0, 207)}…` : summary;
  } else {
    summaryEl.textContent = "";
  }

  const nonBlankLines = poem.lines.filter((l) => String(l).trim() !== "");
  const wordCount = poem.lines
    .join(" ")
    .trim()
    .split(/\s+/)
    .filter(Boolean).length;
  statsEl.textContent = `${nonBlankLines.length} LINES · ${wordCount} WORDS`;

  linesEl.replaceChildren();
  poem.lines.forEach((line) => {
    if (String(line).trim() === "") {
      const spacer = document.createElement("div");
      spacer.className = "poem-stanza-break";
      spacer.setAttribute("aria-hidden", "true");
      linesEl.appendChild(spacer);
    } else {
      const p = document.createElement("p");
      p.className = "poem-line";
      p.textContent = line;
      linesEl.appendChild(p);
    }
  });

  if (statusMessage) {
    statusEl.textContent = statusMessage;
    statusEl.hidden = false;
  } else {
    statusEl.hidden = true;
  }
}

async function loadPoem() {
  refreshBtn.disabled = true;
  refreshBtn.textContent = "Loading…";

  const maxLines = maxLinesSelect.value || "14";
  const author = authorInput.value.trim();
  const url = author
    ? `https://poetrydb.org/author,linecount,random/${encodeURIComponent(author)};-${maxLines};1`
    : `https://poetrydb.org/linecount,random/-${maxLines};1`;

  try {
    const res = await fetch(url, { signal: AbortSignal.timeout(6000) });
    const data = await res.json();

    if (!Array.isArray(data) || !data[0]?.title) {
      renderPoem(
        FALLBACK_POEM,
        FALLBACK_POEM.authorInfo,
        `No poem matched "${author}" within ${maxLines} lines — showing sample sonnet.`
      );
      return;
    }

    const poem = data[0];
    let authorInfo = null;
    try {
      const infoRes = await fetch(
        `https://poetrydb.org/author/${encodeURIComponent(poem.author)}/info`,
        { signal: AbortSignal.timeout(3500) }
      );
      if (infoRes.ok) {
        const infoJson = await infoRes.json();
        const info = Array.isArray(infoJson) ? infoJson[0] : infoJson;
        if (info?.name) {
          const born = extractYear(info.born);
          const died = extractYear(info.died);
          authorInfo = {
            lifespan: born && died ? `${born}–${died}` : born ? `b. ${born}` : "",
            nationality: info.nationality || "",
            period: info.period || "",
            themes: Array.isArray(info.themes) ? info.themes.slice(0, 3) : [],
            summary: info.summary || "",
          };
        }
      }
    } catch {
      // Optional poet metadata fallback
    }

    renderPoem(poem, authorInfo);
  } catch {
    renderPoem(
      FALLBACK_POEM,
      FALLBACK_POEM.authorInfo,
      "PoetryDB is temporarily unreachable — showing sample sonnet."
    );
  } finally {
    refreshBtn.disabled = false;
    refreshBtn.textContent = "New Poem";
  }
}

refreshBtn.addEventListener("click", loadPoem);
maxLinesSelect.addEventListener("change", loadPoem);
authorInput.addEventListener("keydown", (event) => {
  if (event.key === "Enter") {
    loadPoem();
  }
});

loadPoem();
