// Shared by src/lib/posts.ts (what the site renders) and scripts/post-covers.mjs
// (which cover files exist at build time), so both always agree on the metadata.

/**
 * Reads the literal arguments of `#show: template.with(...)` in a post source.
 * Only literal top-level arguments count, so metadata-looking text in an example
 * block or a comment never becomes metadata.
 * @param {string} raw
 * @returns {Map<string, string>}
 */
export function isValidDate(value) {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(value ?? "")) return false;
  const date = new Date(`${value}T00:00:00Z`);
  return !Number.isNaN(date.valueOf()) && date.toISOString().slice(0, 10) === value;
}

function withoutComments(raw) {
  let result = "";
  let string = false;
  let escape = false;
  let lineComment = false;
  let blockComment = false;
  for (let i = 0; i < raw.length; i++) {
    const char = raw[i];
    const next = raw[i + 1];
    if (lineComment) {
      if (char === "\n") { lineComment = false; result += char; }
      else result += " ";
      continue;
    }
    if (blockComment) {
      if (char === "*" && next === "/") { blockComment = false; result += "  "; i++; }
      else result += char === "\n" ? "\n" : " ";
      continue;
    }
    if (string) {
      result += char;
      if (escape) escape = false;
      else if (char === "\\") escape = true;
      else if (char === '"') string = false;
      continue;
    }
    if (char === '"') { string = true; result += char; continue; }
    if (char === "/" && next === "/") { lineComment = true; result += "  "; i++; continue; }
    if (char === "/" && next === "*") { blockComment = true; result += "  "; i++; continue; }
    result += char;
  }
  return result;
}

export function readMetadata(raw) {
  const fields = new Map();
  const source = withoutComments(raw);
  const template = /^[ \t]*#show:\s*template\.with\s*\(/m.exec(source);
  if (!template) return fields;

  const args = source.slice(template.index + template[0].length);
  const tokens = /([\w-]+)\s*:\s*(?:"((?:[^"\\]|\\.)*)"|(true|false)(?=\s*[,\)])|datetime\(([^()]*)\))|"(?:[^"\\]|\\.)*"|\/\/[^\r\n]*|\/\*[\s\S]*?\*\/|[()[\]{}]/g;
  let depth = 1;
  for (const [token, key, text, flag, datetime] of args.matchAll(tokens)) {
    if (")]}".includes(token)) {
      if (--depth === 0) break;
    } else if ("([{".includes(token)) {
      depth++;
    } else if (depth === 1 && key) {
      if (datetime !== undefined) {
        const parts = Object.fromEntries([...datetime.matchAll(/(year|month|day)\s*:\s*(\d+)/g)].map(([, name, value]) => [name, value]));
        if (parts.year && parts.month && parts.day) {
          fields.set(key, `${parts.year.padStart(4, "0")}-${parts.month.padStart(2, "0")}-${parts.day.padStart(2, "0")}`);
        }
      } else {
        fields.set(key, text === undefined ? flag : text.replace(/\\(["\\])/g, "$1"));
      }
    }
  }
  return fields;
}
