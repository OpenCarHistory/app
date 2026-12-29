// Car files on this device. Nothing here uses the network.
(() => {
  // Every site published under the same domain shares this storage, so the key
  // carries the path of the app.
  const key = "och-files:" + new URL(document.baseURI).pathname;
  const name = "OpenCarHistory.json";
  const maxSize = 1024 * 1024;

  function read() {
    return localStorage.getItem(key);
  }

  function write(text) {
    if (text == null) localStorage.removeItem(key);
    else localStorage.setItem(key, text);
  }

  async function saveCopy(text) {
    const file = new File([text], name, { type: "application/json" });
    // An app opened from the iPhone home screen may ignore downloads (WebKit
    // bug 209407). There, the system sheet offers "Enregistrer dans Fichiers".
    if (navigator.standalone === true && navigator.canShare?.({ files: [file] })) {
      try {
        await navigator.share({ files: [file] });
        return true;
      } catch (error) {
        if (error.name === "AbortError") return false;
        throw error;
      }
    }
    const url = URL.createObjectURL(file);
    const link = document.createElement("a");
    link.href = url;
    link.download = name;
    document.body.appendChild(link);
    link.click();
    link.remove();
    // Safari reads the address after the click.
    setTimeout(() => URL.revokeObjectURL(url), 10000);
    return true;
  }

  function openCopy() {
    return new Promise((resolve, reject) => {
      const input = document.createElement("input");
      input.type = "file";
      input.accept = ".json,application/json";
      input.style.display = "none";
      const finish = () => {
        const file = input.files[0];
        input.remove();
        if (!file) return resolve(null);
        if (file.size > maxSize) return reject(new Error("File too large"));
        file.text().then(resolve, reject);
      };
      input.addEventListener("change", finish);
      input.addEventListener("cancel", finish);
      document.body.appendChild(input);
      input.click();
    });
  }

  window.ochFiles = { read, write, saveCopy, openCopy };
})();
