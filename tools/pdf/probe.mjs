// Laboratory use only. No file picker and no user data.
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
    // Recognise only the test marker, do not return any text.
    if (!text.trim()) return "no text";
    return text.includes("TEMOIN FICTIF") ? "text" : "no marker";
  } catch (error) {
    if (error.name === "PasswordException") return "protected";
    if (error.name === "InvalidPDFException") return "invalid";
    throw error;
  } finally {
    await task.destroy();
  }
}

// One context per test. Wait for the worker to start before cutting the network.
port.addEventListener("message", event => {
  if (event.data.action !== "ready") return;
  document.documentElement.dataset.ready = "true";
  window.probe = async ({ encoded, stall }) => {
    const start = performance.now();
    let timer;
    try {
      const deadline = new Promise(resolve => {
        timer = setTimeout(() => resolve("timeout"), 3000);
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
