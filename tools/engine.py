"""Review the licences of the Flutter engine and complete its notices.

Run without arguments after a build to print the figures of docs/LICENCES.md.
"""
import hashlib
import re
from pathlib import Path

RULE = "-" * 80
# Reviewed in docs/LICENCES.md. Repeat the review before changing these values.
REVIEWED = "0d5050142d6b4605704d8844fcd5656ac23e718cf8f7d1e41149950da5edb4ef"
EMSDK = "3.1.70"
TEXTS = Path(__file__).with_name("licences")

# A text can contain several licences. Matched on lower-case words.
LICENCES = (
    ("Apache-2.0 WITH LLVM-exception", r"llvm exceptions"),
    ("Apache-2.0", r"apache license version 2\.0|apache 2\.0"),
    ("BSD-2-Clause", r"redistribution and use in source and binary forms(?!.*endorse)"),
    ("BSD-3-Clause", r"redistribution and use in source and binary forms.*endorse"),
    ("BSD, by reference to a LICENSE file", r"(bsd|bd) ?style license that can"),
    ("MIT", r"permission is hereby granted free of charge to any person (or organization )?"
            r"obtaining a copy of this software and associated|licensed under the mit license"),
    ("MIT, Khronos wording", r"associated documentation files the materials"),
    ("MIT, Open Group wording", r"the open group shall not"),
    ("MIT, HarfBuzz wording", r"without written agreement and without license or royalty fees"),
    ("ISC", r"modify and or distribute this software for any purpose with or without fee"),
    ("HPND and similar", r"permission to use copy modify (and )?distribute (and sell )?this software"),
    ("Zlib", r"altered source versions must be plainly marked|the same than zlib"),
    ("libpng-2.0", r"png reference library license"),
    ("IJG", r"independent jpeg group"),
    ("FTL", r"the freetype project license"),
    ("Unicode-3.0", r"unicode license v3"),
    ("ICU and Unicode, by reference", r"unicode\.org copyright\.html|terms of the icu license"),
    ("Unicode data files, older text", r"unicode inc\. license agreement data files"),
    ("BSL-1.0", r"boost software license"),
    ("NCSA", r"university of illinois ncsa"),
    ("SGI-B-2.0", r"sgi free software license b"),
    ("NVIDIA 2002", r"nvidia grants you"),
    ("Public domain or CC0", r"public domain"),
)

# Function names kept by the engine build next to each WebAssembly module.
COMPONENTS = (
    ("Skia", r"^Sk|^Gr|^skgpu|^skia::"),
    ("Impeller", r"impeller::"),
    ("FreeType", r"^FT_|^ft_|^tt_|^cff_"),
    ("HarfBuzz", r"^hb_|^OT::"),
    ("ICU", r"^icu_\d|^ubidi_"),
    ("libpng", r"^png_|^skia_png_"),
    ("zlib", r"^Cr_z_"),
    ("libjpeg-turbo", r"^jpeg_"),
    ("libwebp", r"^WebP|^VP8"),
    ("Wuffs", r"^wuffs_"),
    ("Brotli", r"^Brotli"),
    ("Abseil", r"absl::"),
    ("FlatBuffers", r"flatbuffers::"),
    ("Emscripten", r"emscripten"),
    ("musl", r"^vfprintf$|^__towrite$"),
    ("libc++ and libc++abi", r"^std::__2::|^__cxxabiv1::"),
)


def blocks(text):
    """Yield the component names and the text of each notice."""
    for block in text.split(f"\n{RULE}\n"):
        names, _, licence = block.partition("\n\n")
        yield names.strip().splitlines(), licence.strip()


def classify(licence):
    words = " ".join(re.sub(r"[^a-z0-9.]+", " ", licence.lower()).split())
    return [name for name, pattern in LICENCES if re.search(pattern, words)]


def components(symbols):
    names = [line.partition(":")[2] for line in symbols.splitlines()]
    return [name for name, pattern in COMPONENTS if any(re.search(pattern, n) for n in names)]


def check(flutter):
    """Refuse an engine whose notices or toolchain have not been reviewed."""
    licence = (flutter / "bin/cache/pkg/sky_engine/LICENSE").read_bytes()
    script = (flutter / "engine/src/flutter/tools/activate_emsdk.py").read_text(encoding="utf-8")
    if hashlib.sha256(licence).hexdigest() != REVIEWED:
        raise ValueError("The engine notices changed, review docs/LICENCES.md")
    if f"EMSDK_VERSION = '{EMSDK}'" not in script:
        raise ValueError("The Emscripten version changed, review docs/LICENCES.md")


def extra_notices():
    """Notices that the engine's own list lacks, in the format of the NOTICES file."""
    entries = (
        # Sentences required by the FTL (section 2) and the IJG licence (condition 2).
        ("freetype2", "This software is based in part of the work of the FreeType Team.\n"
                      "https://freetype.org"),
        ("libjpeg-turbo", "This software is based in part on the work of the Independent JPEG Group."),
        # Linked into CanvasKit by the toolchain, which Flutter's licence tool skips.
        ("emscripten", (TEXTS / "emscripten.txt").read_text(encoding="utf-8").strip()),
        ("musl", (TEXTS / "musl.txt").read_text(encoding="utf-8").strip()),
    )
    return "".join(f"{RULE}\n{name}\n\n{text}\n" for name, text in entries)


def report(flutter, build):
    check(flutter)
    notices = list(blocks((flutter / "bin/cache/pkg/sky_engine/LICENSE").read_text(encoding="utf-8")))
    print(f"{len(notices)} texts, {len({n for names, _ in notices for n in names})} component names")
    found = [(names, classify(licence)) for names, licence in notices]
    for licence, _ in LICENCES:
        matches = [names for names, kinds in found if licence in kinds]
        print(f"{licence} | {len(matches)} | {', '.join(sorted({n for m in matches for n in m}))}")
    print("No licence recognised |", [names for names, kinds in found if not kinds])
    for path in sorted((build / "canvaskit").rglob("*.symbols")):
        print(path.relative_to(build), "|", ", ".join(components(path.read_text(encoding="utf-8"))))


if __name__ == "__main__":
    import json
    from urllib.parse import unquote, urlparse

    config = json.loads(Path(".dart_tool/package_config.json").read_text())
    package = next(p for p in config["packages"] if p["name"] == "flutter")
    report(Path(unquote(urlparse(package["rootUri"]).path)).parents[1], Path("build/web"))
