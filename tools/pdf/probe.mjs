// Laboratoire uniquement. Ni sélecteur de fichier ni données d’utilisateur.
import { getDocument, GlobalWorkerOptions } from "./pdf.min.mjs";

const port = new Worker("./pdf.worker.min.mjs", { type: "module" });
GlobalWorkerOptions.workerPort = port;

async function inspect(data) {
  const task = getDocument({
    data,
    stopAtErrors: true,
    disableWorkerRendering: true,
    disableFontFace: true,
    useSystemFonts: false,
    useWorkerFetch: false,
    useWasm: false,
    enableXfa: false,
    verbosity: 0,
  });
  try {
    const doc = await task.promise;
    if (doc.numPages > 5) return "pages";
    let text = "";
    for (let i = 1; i <= doc.numPages; i++) {
      const page = await doc.getPage(i);
      const content = await page.getTextContent();
      text += content.items.map(item => item.str).join(" ");
      page.cleanup();
    }
    // Reconnaître seulement le témoin du test, ne pas renvoyer de texte.
    if (!text.trim()) return "sans texte";
    return text.includes("TEMOIN FICTIF") ? "texte" : "sans témoin";
  } catch (error) {
    if (error.name === "PasswordException") return "protégé";
    if (error.name === "InvalidPDFException") return "invalide";
    throw error;
  } finally {
    await task.destroy();
  }
}

// Un contexte par essai. Attendre le démarrage du worker avant de couper le réseau.
port.addEventListener("message", event => {
  if (event.data.action !== "ready") return;
  document.documentElement.dataset.ready = "true";
  window.probe = async ({ encoded, stall }) => {
    const start = performance.now();
    let timer;
    try {
      const deadline = new Promise(resolve => {
        timer = setTimeout(() => resolve("délai"), 3000);
      });
      const data = Uint8Array.fromBase64(encoded);
      const work = stall ? new Promise(() => {}) : inspect(data);
      const result = await Promise.race([work, deadline]);
      return { result, ms: Math.round(performance.now() - start) };
    } finally {
      clearTimeout(timer);
      port.terminate();
      GlobalWorkerOptions.workerPort = null;
    }
  };
});
