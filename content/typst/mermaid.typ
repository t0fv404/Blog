// An HTML table label for a Mermaid node. Columns are separated by |.
// > highlights a row; * and + highlight individual cells (blue and purple).
// Use a space after each marker, and \n for a line break inside a cell.
#let source-text(value) = if type(value) == str { value } else { value.text }

#let escape-label(value) = {
  value
    .replace("&", "&amp;")
    .replace("<", "&lt;")
    .replace(">", "&gt;")
    .replace("\"", "&quot;")
    .replace("\\n", "<br/>")
}

#let mermaid-table(title, rows, header: true) = {
  let lines = source-text(rows).split("\n").map(line => line.trim()).filter(line => line != "")
  assert(lines.len() > 0, message: "A Mermaid table needs at least one row.")
  let columns = lines.first().split("|").len()
  let render-row(line, tag) = {
    let selected = line.starts-with("> ")
    let cells = (if selected { line.slice(2) } else { line }).split("|")
    assert(cells.len() == columns, message: "Mermaid table rows must have the same number of columns: " + line)
    let body = cells.map(cell => {
      let value = cell.trim()
      let style = if value.starts-with("* ") { "selected" } else if value.starts-with("+ ") { "mermaid-pht-select" }
      let attrs = if style == none { "" } else { " class='" + style + "'" }
      if style != none { value = value.slice(2) }
      "<" + tag + attrs + ">" + escape-label(value) + "</" + tag + ">"
    }).join()
    (if selected { "<tr class='selected'>" } else { "<tr>" }) + body + "</tr>"
  }
  let title-row = "<tr><th colspan='" + str(columns) + "'>" + escape-label(title) + "</th></tr>"
  let heading = if header { render-row(lines.first(), "th") } else { "" }
  let body = (if header { lines.slice(1) } else { lines }).map(line => render-row(line, "td")).join()
  "<table class='mermaid-structure'><thead>" + title-row + heading + "</thead><tbody>" + body + "</tbody></table>"
}

// A line containing @NAME@ becomes NAME["<table>…</table>"]. Edges still use NAME.
#let mermaid(source, ..tables) = {
  let labels = tables.named()
  let diagram = source-text(source).replace(regex("@([A-Za-z_][A-Za-z_0-9]*)@"), match => {
    let id = match.captures.first()
    assert(id in labels, message: "Missing Mermaid table: " + id)
    id + "[\"" + labels.at(id) + "\"]"
  })
  raw(diagram, lang: "mermaid", block: true)
}
