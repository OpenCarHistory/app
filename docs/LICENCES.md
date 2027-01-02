# Licences of the Flutter engine and the fonts

Review of 27 December 2026 for [#81](https://github.com/OpenCarHistory/app/issues/81), on Flutter 3.50.4 (engine `9cd60c2018612c4602571f959abc20236181c996`). **This is a technical reading of the texts, not legal advice.** The points listed under [For the maintainer](#for-the-maintainer) stay open.

**Result.** No licence found in the components distributed by the Web build forbids combining them with AGPL-3.0-only code. Each one asks for its notices to be kept. The engine's own list lacked two notices, Emscripten and musl. The build now adds them, together with the credit sentences required by FreeType and libjpeg-turbo.

## Method

- The SDK groups the engine notices in `bin/cache/pkg/sky_engine/LICENSE`. It holds 1,661 texts under 73 component names. Most belong to Android, desktop, Vulkan or development tools and are not in the Web build.
- [`tools/engine.py`](../tools/engine.py) sorts these texts by licence. It also reads the `.symbols` files that the SDK places next to each WebAssembly module and that list the functions it contains. Run `python3 -B tools/engine.py` after a build to print both lists again.
- [The notices check](../tools/notices.py) stops if the engine texts or the Emscripten version differ from those reviewed here. Repeat the review, then update the two values in `tools/engine.py`.

## Components in the Web build

| Files in `build/web` | Components found | Offline copy and private ZIP |
|---|---|---|
| `main.dart.js` | OpenCarHistory, Dart runtime libraries, Flutter framework and Web engine, `web_locale_keymap`, Dart packages | Yes |
| `flutter_bootstrap.js` | Flutter loader | Yes |
| `flutter.js` | Flutter loader | No |
| `canvaskit/canvaskit.*` | Skia, FreeType, HarfBuzz, ICU with its Burmese, Khmer, Lao and Thai dictionaries, libpng, zlib, libjpeg-turbo, libwebp, Wuffs, Brotli, Emscripten, musl, libc++ | Yes, without `.symbols` |
| `canvaskit/chromium/canvaskit.*` | Same list without libjpeg-turbo, libwebp and the ICU dictionaries | Yes, without `.symbols` |
| `canvaskit/skwasm.*`, `skwasm_heavy.*`, `wimp.*`, `webparagraph/` | Parts of the same list, plus Impeller. `wimp` adds Abseil and FlatBuffers | No |
| Shaders in `assets/` | Flutter | Yes |
| `assets/fonts/` | Material Icons subset, Roboto Regular | Yes |

The app loads only the two CanvasKit variants, but the Pages workflow uploads all of `build/web`, so the other modules are distributed too. The ICU licence file also covers a Chinese and Japanese dictionary (`cjdict`, with the IPADIC and ICOT terms). It was not found in the modules.

## Licences, obligations and compatibility

"Texts" counts the engine texts that mention the licence. One text can mention several. Bold names are components found in the Web build.

| Licence | Texts | Components | Obligations for a binary copy | With AGPL-3.0-only |
|---|---:|---|---|---|
| BSD-3-Clause, including short references to it | 103 + 218 | **Flutter, Dart, Skia, libwebp, libjpeg-turbo, ICU, parts of zlib, libpng, Brotli and HarfBuzz**, ANGLE, Expat and others | Reproduce the copyright, conditions and disclaimer. No endorsement. | Yes [A] [D] |
| BSD-2-Clause | 19 | xxHash, SwiftShader, glslang and others | Reproduce the copyright, conditions and disclaimer. | Yes [A] |
| MIT, with the Khronos and Open Group wordings | 113 + 15 + 1 | **Brotli, Emscripten, musl, web_locale_keymap, parts of HarfBuzz and FreeType**, Expat, GLFW and others | Keep the copyright and permission notice. | Yes [A] [D] |
| HarfBuzz ("Old MIT") | 140 | **HarfBuzz, part of FreeType** | Keep the copyright and the two disclaimers. | Yes [A] |
| ISC, HPND and similar | 1 + 4 | HarfBuzz, FreeType, libjpeg-turbo tools, RE2 | Keep the notice, also in the documentation for some. | Yes [A] |
| Apache-2.0 | 373 | **Wuffs, Abseil, FlatBuffers**, Vulkan tools, SPIR-V, BoringSSL and others | Give a copy of the licence, keep the notices and any `NOTICE` file, flag changes. | Yes [B] |
| Apache-2.0 with LLVM exception | 2 | **libc++, libc++abi and compiler runtime** | None for parts embedded by compilation, according to the exception. | Yes [B] |
| NCSA | 2 | **libc++, libc++abi** (older contributions) | Reproduce the copyright, conditions and disclaimers. No endorsement. | Yes [A] [D] |
| BSL-1.0 | 2 | libc++ (number conversion), Vulkan validation layers | None for machine-executable object code. | Yes [A] [D] |
| Zlib | 39 | **zlib, parts of FreeType and libjpeg-turbo**, GLFW, libtess2 | Do not misrepresent the origin. Mark altered sources. | Yes [A] [D] |
| libpng-2.0 | 2 | **libpng** | Same as Zlib. | Yes [A] |
| IJG | 77 | **libjpeg-turbo** | State in the documentation that the software is based in part on the work of the Independent JPEG Group. No use of the authors' names in advertising. | Yes [A] [D] |
| FTL | 1 | **FreeType** (also offered under GPL-2.0, not used here) | State in the documentation that the software is based in part of the work of the FreeType Team. No use of the names in advertising. | Yes [A] [D], unlike GPLv2 |
| Unicode-3.0, ICU and older Unicode terms | 1 + 548 + 1 | **ICU**, libc++ | Keep the copyright and permission notice with the copies or in the documentation. | Yes [A] [D] |
| SGI-B-2.0 | 1 | libtess2 | Keep the notice or a link to it. | Not needed, not found in the Web build |
| NVIDIA 2002 | 1 | glslang | Keep the notice. The grant is "personal" and excludes patents. | **Uncertain**, not found in the Web build |
| Public domain, CC0 | 4 | **Time zone notice in ICU**, SQLite, Ahem test font, part of FreeType | None. | Yes |

Nine texts contain no licence recognised by the script. Six give only a copyright line for files of ICU, zlib and one more component, whose full licence appears elsewhere in the file. The other three are a UTF-8 decoder by Bjoern Hoehrmann (ICU and a JSON library), a RapidJSON note and an ICU table generated from RFC 3454. The table's code was not found in the modules.

### Fonts

| Font | Evidence | Obligations | With AGPL-3.0-only |
|---|---|---|---|
| Roboto Regular 2.137 | The font's own licence field and `Roboto_LICENSE.txt` in the SDK both give Apache-2.0. The file is identical to the SDK's. | Give a copy of the licence and keep the copyright. | Yes [B] |
| Material Icons (2022-09-07), subset generated by Flutter | `MaterialIcons_LICENSE.txt` in the SDK gives CC BY 4.0. The font has no licence field. | Credit, link to the source and licence, mention of the change and disclaimer ([section 3(a)](https://creativecommons.org/licenses/by/4.0/legalcode.en)). | Yes, as a separate file [C] [D] |

### Basis of the conclusions

- **[A]** [Section 7 of the project's licence](../LICENSE) lists the extra terms that an AGPL work can carry: different disclaimers, notices to preserve, no misrepresentation of the origin, no publicity use of names, no trademark rights. The conditions of these licences fall within that list.
- **[B]** The [Apache Software Foundation](https://www.apache.org/licenses/GPL-compatibility.html) states that Apache 2.0 software can be included in GPLv3 projects, not the reverse. Applying this to the AGPLv3 is our reading: its sections 7 and 10 on extra terms and patents match those of the GPLv3. The LLVM exception, in the engine texts, only removes conditions.
- **[C]** The font is a separate data file that the app loads. It keeps its own licence.
- **[D]** The [Free Software Foundation's list](https://www.gnu.org/licenses/license-list.html) gives these licences as compatible with the GPLv3. The site closed our connections, so these entries were read through a search engine's summary on 27 December 2026 and must be checked on the page itself. The list concerns the GPLv3. [Section 13 of the AGPL](../LICENSE) allows combining AGPLv3 and GPLv3 works.
- The obligations come from the texts themselves, all present in `assets/NOTICES`.

## Check of `assets/NOTICES`

| Point | Result |
|---|---|
| Every `sky_engine` text and the texts of the 14 Dart dependencies | Present, compared on every build |
| Roboto and Material Icons | Present, with credits |
| Emscripten 3.1.70 runtime, linked into every module | **Was missing**, now added from [`tools/licences`](../tools/licences/emscripten.txt). Flutter's licence tool skips the `prebuilts` folder that holds this toolchain (`tools/licenses_cpp/data/exclude.txt`). |
| musl, the C library supplied by Emscripten | Only an older notice (2005-2014) from another component was present. The [2005-2020 notice](../tools/licences/musl.txt) is now added. |
| Sentences required by the FreeType and IJG licences | Only inside the licence texts. Now stated on their own. |
| Offline copy and private ZIP | Both include the same `assets/NOTICES`, protected by its checksum |

The Emscripten and musl texts come from the conda-forge packages of Emscripten 3.1.58 and 4.0.9. They are identical in both, which surround the 3.1.70 version used by Flutter. That exact package was not checked.

## For the maintainer

These points are uncertain and need a decision or a legal opinion before release.

1. **Source code of the engine.** Sections 6 and 13 of the AGPL concern the complete source of the covered work. This review does not settle whether CanvasKit is part of that work or a separate component shipped with it. The licences above do not oblige us to supply its source. Keeping the Flutter version pinned identifies the matching sources either way.
2. **Material Icons.** The SDK gives CC BY 4.0, while Google's [`material-design-icons` package](https://www.npmjs.com/package/material-design-icons) declares Apache-2.0. The build follows the SDK and credits the font under CC BY 4.0, the stricter of the two on attribution.
3. **`NOTICE` files.** Apache-2.0 requires any `NOTICE` file to be passed on. The Dart packages have none. The source trees of Wuffs, Abseil and FlatBuffers were not checked.
4. **Unused modules.** `skwasm`, `wimp` and `webparagraph` are published without being used. Removing them from the upload would reduce what has to be reviewed.
5. **App store permission.** The [permission](../APP_STORE_PERMISSION.md) was written without a lawyer on 29 December 2026 ([#119](https://github.com/OpenCarHistory/app/issues/119)). Before the first store release, have a lawyer check:
   - whether its wording covers the store's current terms, in particular Apple's end-user licence and developer agreement, which were not reviewed here;
   - whether it is valid under French law, and whether the notice in the README is enough for section 7 of the AGPL, which asks for a statement in the relevant source files;
   - who holds the rights to the code written with AI tools, since only a rights holder can grant this permission.

   Every contribution must carry the same permission. Accepting one under the AGPL alone would block a store release until its author agrees.
