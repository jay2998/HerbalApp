// These migrations contain quoted JSON, ENUMs and multi-clause ALTERs. Split
// only outside literals/comments (and outside parentheses for ALTER clauses).
export function splitSql(source, delimiter = ";") {
  const parts = [];
  let part = "";
  let quote = null;
  let depth = 0;
  for (let i = 0; i < source.length; i++) {
    const char = source[i];
    const next = source[i + 1];
    if (quote) {
      part += char;
      if (char === "\\") part += source[++i] || "";
      else if (char === quote) {
        if (next === quote) part += source[++i];
        else quote = null;
      }
      continue;
    }
    if ((char === "-" && next === "-" && /\s/.test(source[i + 2] || "\n")) || char === "#") {
      while (i < source.length && source[i] !== "\n") i++;
      part += "\n";
      continue;
    }
    if (char === "/" && next === "*") {
      const end = source.indexOf("*/", i + 2);
      if (end < 0) throw new Error("Unclosed SQL comment");
      if (source[i + 2] === "!") throw new Error("Executable SQL comments are not supported by the migration runner");
      i = end + 1;
      part += " ";
      continue;
    }
    if (char === "'" || char === '"' || char === "`") quote = char;
    if (char === "(") depth++;
    if (char === ")") depth--;
    if (char === delimiter && (delimiter !== "," || depth === 0)) {
      if (part.trim()) parts.push(part.trim());
      part = "";
    } else part += char;
  }
  if (quote || depth !== 0) throw new Error("Unclosed SQL literal or parentheses");
  if (part.trim()) parts.push(part.trim());
  return parts;
}

const identifier = "(`[^`]+`|[a-zA-Z_][a-zA-Z0-9_]*)";
const unquote = (value) => value.replace(/^`|`$/g, "");

export async function executeStatement(connection, statement) {
  // MariaDB accepts conditional ALTER clauses; MySQL does not. Check metadata
  // for only the explicitly conditional clauses, then execute standard SQL.
  const alter = statement.match(new RegExp(`^ALTER\\s+TABLE\\s+${identifier}\\s+([\\s\\S]+)$`, "i"));
  if (!alter || !/\bIF\s+(?:NOT\s+)?EXISTS\b/i.test(alter[2])) {
    await connection.query(statement);
    return;
  }
  const clauses = [];
  for (const clause of splitSql(alter[2], ",")) {
    const column = clause.match(new RegExp(`^ADD\\s+COLUMN\\s+IF\\s+NOT\\s+EXISTS\\s+${identifier}(?=\\s|$)`, "i"));
    const index = clause.match(new RegExp(`^ADD\\s+(?:UNIQUE\\s+)?(?:KEY|INDEX)\\s+IF\\s+NOT\\s+EXISTS\\s+${identifier}`, "i"));
    const dropIndex = clause.match(new RegExp(`^DROP\\s+(?:KEY|INDEX)\\s+IF\\s+EXISTS\\s+${identifier}`, "i"));
    const match = column || index || dropIndex;
    if (!match) {
      if (/\bIF\s+(?:NOT\s+)?EXISTS\b/i.test(clause)) throw new Error("Unsupported conditional ALTER clause");
      clauses.push(clause);
      continue;
    }
    const metadata = column ? "COLUMNS" : "STATISTICS";
    const nameField = column ? "COLUMN_NAME" : "INDEX_NAME";
    const [rows] = await connection.query(
      `SELECT 1 FROM information_schema.${metadata} WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = ? AND ${nameField} = ? LIMIT 1`,
      [unquote(alter[1]), unquote(match[1])],
    );
    if (dropIndex ? rows.length > 0 : rows.length === 0) {
      clauses.push(clause.replace(/\bIF\s+(?:NOT\s+)?EXISTS\s+/i, ""));
    }
  }
  if (clauses.length) await connection.query(`ALTER TABLE ${alter[1]} ${clauses.join(", ")}`);
}
