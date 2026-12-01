// All collapsible content uses the browser's own summary, focus and open state.
export function createDisclosure(label: string | Node, open = false) {
  const details = document.createElement("details");
  details.className = "fold";
  details.open = open;
  const summary = document.createElement("summary");
  summary.append(label);
  const body = document.createElement("div");
  body.className = "fold-body";
  details.append(summary, body);
  return { details, summary, body };
}
