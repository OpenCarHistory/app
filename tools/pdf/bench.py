"""Essai hors application. Aucun document à fournir et aucun PDF écrit sur disque."""
import argparse
import base64
import gzip
import io
import json
import os
import random
import shutil
import threading
from pathlib import Path

import psutil
from PIL import Image, ImageDraw, ImageFont
from playwright.sync_api import sync_playwright
from reportlab.lib.utils import ImageReader
from reportlab.pdfgen.canvas import Canvas

MIB = 1024**2
ORIGIN = "http://localhost/"
MODULES = ("pdf.min.mjs", "pdf.worker.min.mjs")


def sample(pages=1, scan=False, protected=False, noise_side=0):
    output = io.BytesIO()
    canvas = Canvas(output, invariant=True, pageCompression=0,
                    encrypt="fictif" if protected else None)
    for _ in range(pages):
        if scan or noise_side:
            size = (noise_side, noise_side) if noise_side else (440, 90)
            if noise_side:
                # Une page blanche se comprime trop bien pour éprouver la limite.
                noise = random.Random(23).randbytes(3 * size[0] * size[1])
                image = Image.frombytes("RGB", size, noise)
            else:
                image = Image.new("RGB", size, "white")
            ImageDraw.Draw(image).text((12, 15), "TEMOIN FICTIF", fill="black",
                                       font=ImageFont.load_default(size=24))
            canvas.drawImage(ImageReader(image), 30, 320, width=440,
                             height=440 if noise_side else 90)
        else:
            canvas.drawString(40, 760, "TEMOIN FICTIF")
            canvas.drawString(40, 730, "09/03/2026    Favorable    143 800 km")
        canvas.showPage()
    canvas.save()
    return output.getvalue()


def cases():
    text = sample()
    yield "simple", text, "texte"
    yield "image", sample(scan=True), "sans texte"
    yield "protégé", sample(protected=True), "protégé"
    yield "tronqué", text[:16], "invalide"
    yield "cinq pages", sample(5), "texte"
    yield "six pages", sample(6), "pages"
    yield "image dense", sample(noise_side=720), "sans texte"
    yield "volumineux", sample(noise_side=1024), "poids"
    yield "attente simulée", text, "délai"


def rss():
    # Somme indicative qui peut compter plusieurs fois des pages partagées.
    total = 0
    for child in psutil.Process().children(recursive=True):
        try:
            if "chrom" in child.name().lower():
                total += child.memory_info().rss
        except psutil.NoSuchProcess:
            continue
    return total


def run(browser, assets, data, stall):
    if len(data) > 2 * MIB:
        return {"result": "poids"}
    context = browser.new_context(viewport={"width": 360, "height": 740},
                                  is_mobile=True, has_touch=True, service_workers="block")
    unexpected = []
    active = False

    def serve(route):
        url = route.request.url
        if active or url not in assets or route.request.method != "GET":
            unexpected.append("requête")
            route.abort()
            return
        route.fulfill(body=assets[url], content_type="text/html" if url == ORIGIN
                      else "text/javascript", headers={"Content-Security-Policy":
                      "default-src 'none'; script-src 'self'; worker-src 'self'"})

    context.route("**/*", serve)
    context.on("weberror", lambda _: unexpected.append("erreur navigateur"))
    page = context.new_page()
    page.on("websocket", lambda _: unexpected.append("WebSocket"))
    page.on("download", lambda _: unexpected.append("téléchargement"))
    page.on("popup", lambda _: unexpected.append("fenêtre"))
    page.goto(ORIGIN)
    page.wait_for_timeout(200)
    baseline = rss()
    samples = [baseline]
    stop = threading.Event()

    def measure():
        while not stop.wait(0.02):
            samples.append(rss())

    monitor = threading.Thread(target=measure)
    monitor.start()
    try:
        page.add_script_tag(url=ORIGIN + "probe.mjs", type="module")
        page.locator('html[data-ready]').wait_for(state='attached', timeout=10000)
        loaded = rss()
        samples.append(loaded)
        start = len(samples) - 1
        active = True
        context.set_offline(True)
        result = page.evaluate("params => window.probe(params)", {
            "encoded": base64.b64encode(data).decode("ascii"), "stall": stall})
        samples.append(rss())
        result["pic_depuis_page_vide_Mio"] = round((max(samples) - baseline) / MIB, 1)
        result["variation_lecture_Mio"] = round((max(samples[start:]) - loaded) / MIB, 1)
    finally:
        stop.set()
        monitor.join()
        context.close()
    if unexpected:
        raise RuntimeError(unexpected)
    return result


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("pdfjs", type=Path, help="Répertoire local du paquet pdfjs-dist")
    args = parser.parse_args()
    if json.loads((args.pdfjs / "package.json").read_text())["version"] != "6.5.438":
        raise ValueError("Version inattendue de PDF.js")
    assets = {ORIGIN: b'<!doctype html><title>Essai</title>',
              ORIGIN + "probe.mjs": Path(__file__).with_name("probe.mjs").read_bytes()}
    for name in MODULES:
        code = (args.pdfjs / "build" / name).read_bytes()
        assets[ORIGIN + name] = code
        print(name, len(code), "octets, gzip", len(gzip.compress(code, mtime=0)))
    with sync_playwright() as pw:
        browser = pw.chromium.launch(executable_path=os.getenv("CHROMIUM") or
                                     shutil.which("chromium"), headless=True)
        print("Chromium", browser.version)
        try:
            for label, data, expected in cases():
                result = run(browser, assets, data, label == "attente simulée")
                print(label, len(data), result, flush=True)
                if result["result"] != expected:
                    raise RuntimeError("Résultat inattendu pour " + label)
        finally:
            browser.close()


if __name__ == "__main__":
    main()
