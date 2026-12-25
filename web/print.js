// Le document temporaire existe seulement après confirmation. Il ne reprend
// aucun élément de l’interface Flutter et ne contient ni image ni lien.
(() => {
  let report;
  function clear() {
    report?.remove();
    report = null;
  }
  window.addEventListener("afterprint", clear);
  window.addEventListener("pagehide", clear);

  function add(parent, tag, text) {
    const node = document.createElement(tag);
    if (text !== undefined) node.textContent = text;
    parent.appendChild(node);
    return node;
  }

  window.ochPrint = (payload) => {
    clear();
    if (payload === null) return;
    if (typeof window.print !== "function") throw new Error("Impression indisponible");

    const { date, model, warning, sections } = JSON.parse(payload);
    report = document.createElement("article");
    report.id = "och-report";
    add(report, "style", `
      #och-report { display: none }
      @media print {
        @page { margin: 14mm }
        html, body {
          position: static !important; overflow: visible !important;
          height: auto !important; width: auto !important;
          margin: 0 !important; padding: 0 !important;
          background: white !important; transform: none !important;
        }
        body > :not(#och-report) { display: none !important }
        #och-report { display: block; font: 10pt/1.35 sans-serif; color: #112f35 }
        #och-report table { border-collapse: collapse; width: 100%; table-layout: fixed }
        #och-report thead { display: table-header-group }
        #och-report tr { break-inside: avoid }
        #och-report td, #och-report th {
          vertical-align: top; text-align: left; padding: 6pt 5pt;
          white-space: pre-line; overflow-wrap: anywhere;
        }
        #och-report td { border-bottom: 0.6pt solid #9cb3ac }
        #och-report th { color: #006857; padding-top: 12pt; font-size: 12pt }
        #och-report h1 { margin: 4pt 0; font-size: 16pt }
        #och-report strong { display: block; margin-bottom: 4pt }
      }
    `);
    const table = add(report, "table");
    const head = add(add(add(table, "thead"), "tr"), "td");
    head.colSpan = 2;
    add(head, "strong", "OpenCarHistory · Synthèse du " + date);
    add(head, "h1", model);
    add(head, "div", warning);
    for (const section of sections) {
      const group = add(table, "tbody");
      const heading = add(add(group, "tr"), "th", section.heading);
      heading.colSpan = 2;
      heading.scope = "rowgroup";
      heading.parentElement.style.breakAfter = "avoid";
      for (const [title, detail] of section.lines) {
        const row = add(group, "tr");
        add(row, "td", title);
        add(row, "td", detail);
      }
    }
    document.body.appendChild(report);
    try {
      window.print();
    } catch (error) {
      clear();
      throw error;
    }
  };
})();
