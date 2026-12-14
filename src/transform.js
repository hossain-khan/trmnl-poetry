// Serverless Transform (Node 24) for Daily Poem
// Enriches PoetryDB's random poem with poet biography/metadata from `/author/{name}/info`
// and derived literary metrics (word_count, stanza_count).

const WORD_BREAK_CHUNK = 16;

// Long unbreakable tokens (unusual words, URLs) can exceed a narrow view's
// text box. Insert <wbr> at safe boundaries for display; metrics stay based on
// the raw line so line lengths and word counts remain accurate.
function breakLongTokens(line) {
  return String(line).replace(/\S+/g, (token) => {
    if (token.length <= WORD_BREAK_CHUNK) {
      return token;
    }
    const parts = [];
    for (let index = 0; index < token.length; index += WORD_BREAK_CHUNK) {
      parts.push(token.slice(index, index + WORD_BREAK_CHUNK));
    }
    return parts.join("<wbr>");
  });
}

async function run(input) {
  if (!input || typeof input !== "object") {
    return input;
  }

  if (input.status === 404) {
    return input;
  }

  const rawPoem =
    Array.isArray(input.data) && input.data[0]
      ? input.data[0]
      : input.title && Array.isArray(input.lines)
        ? input
        : null;

  if (!rawPoem || !rawPoem.title || !Array.isArray(rawPoem.lines) || rawPoem.lines.length === 0) {
    return input;
  }

  const lines = rawPoem.lines;
  const lineCount = Number(rawPoem.linecount) || lines.length;
  const wordCount = lines
    .join(" ")
    .trim()
    .split(/\s+/)
    .filter(Boolean).length;

  // Split the poem on blank lines so views can show complete stanzas instead of
  // clamping at an arbitrary character or line boundary.
  const stanzas = [];
  let currentStanza = [];
  for (const line of lines) {
    if (String(line).trim() === "") {
      if (currentStanza.length > 0) {
        stanzas.push(currentStanza);
        currentStanza = [];
      }
    } else {
      currentStanza.push(line);
    }
  }
  if (currentStanza.length > 0) {
    stanzas.push(currentStanza);
  }
  if (stanzas.length === 0) {
    stanzas.push([]);
  }

  const longestLineLength = lines.reduce(
    (longest, line) => Math.max(longest, String(line).trim().length),
    0
  );
  const displayLines = lines.map(breakLongTokens);
  const displayStanzas = stanzas.map((stanza) => stanza.map(breakLongTokens));

  let authorInfo = input.author_info || null;

  if (!authorInfo && rawPoem.author && typeof fetch === "function") {
    try {
      const url = `https://poetrydb.org/author/${encodeURIComponent(rawPoem.author)}/info`;
      const res = await fetch(url, { signal: AbortSignal.timeout(2500) });
      if (res.ok) {
        const json = await res.json();
        const info = Array.isArray(json) ? json[0] : json;
        if (info && info.name) {
          const bornRaw = info.born ? String(info.born).trim() : "";
          const diedRaw = info.died ? String(info.died).trim() : "";
          const born = (bornRaw.match(/\b(\d{4})\b/) || [])[1] || bornRaw;
          const died = (diedRaw.match(/\b(\d{4})\b/) || [])[1] || diedRaw;
          const lifespan = born && died ? `${born}–${died}` : born ? `b. ${born}` : "";
          authorInfo = {
            name: info.name,
            lifespan,
            nationality: info.nationality || "",
            period: info.period || "",
            themes: Array.isArray(info.themes) ? info.themes.slice(0, 2) : [],
            forms: Array.isArray(info.forms) ? info.forms.slice(0, 2) : [],
            poem_count: info.poem_count || null,
            summary: info.summary || "",
          };
        }
      }
    } catch (_err) {
      // Gracefully fall back without author_info if PoetryDB /info is slow or unavailable
    }
  }

  return {
    ...input,
    poem: {
      title: rawPoem.title,
      author: rawPoem.author || "Unknown Poet",
      lines: displayLines,
      linecount: lineCount,
      word_count: wordCount,
      stanza_count: stanzas.length,
      stanzas: displayStanzas,
      first_stanza: displayStanzas[0],
      longest_line_length: longestLineLength,
    },
    author_info: authorInfo,
  };
}
