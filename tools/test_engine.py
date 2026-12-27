"""Synthetic cases for the engine licence review and the added notices."""
import unittest
from hashlib import sha256
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch

import engine
import notices


class EngineTests(unittest.TestCase):
    def test_blocks(self):
        text = f"skia\nzlib\n\nTexte A\n{engine.RULE}\nicu\n\nTexte B\n"
        self.assertEqual(list(engine.blocks(text)), [(["skia", "zlib"], "Texte A"), (["icu"], "Texte B")])

    def test_classification(self):
        bsd = "Redistribution and use in source and binary forms, with or without\nmodification"
        self.assertEqual(engine.classify(bsd), ["BSD-2-Clause"])
        self.assertEqual(engine.classify(bsd + "\n// used to endorse or promote"), ["BSD-3-Clause"])
        self.assertEqual(engine.classify("SPDX-License-Identifier: Apache-2.0"), ["Apache-2.0"])
        self.assertEqual(engine.classify("Texte inconnu"), [])

    def test_components(self):
        self.assertEqual(engine.components("0:hb_blob_destroy\n1:FT_DivFix\n2:autre"), ["FreeType", "HarfBuzz"])

    def test_review(self):
        with TemporaryDirectory() as folder:
            root = Path(folder)
            licence = root / "bin/cache/pkg/sky_engine/LICENSE"
            script = root / "engine/src/flutter/tools/activate_emsdk.py"
            for path in (licence, script):
                path.parent.mkdir(parents=True)
            licence.write_bytes(b"moteur")
            script.write_text(f"EMSDK_VERSION = '{engine.EMSDK}'\n")
            with self.assertRaises(ValueError):
                engine.check(root)
            with patch.object(engine, "REVIEWED", sha256(b"moteur").hexdigest()):
                engine.check(root)
                script.write_text("EMSDK_VERSION = '0.0.0'\n")
                with self.assertRaises(ValueError):
                    engine.check(root)

    def test_extra_notices(self):
        with TemporaryDirectory() as folder:
            fonts = Path(folder)
            (fonts / "MaterialIcons_LICENSE.txt").write_text("Attribution 4.0 International")
            (fonts / "Roboto_LICENSE.txt").write_text("Apache License")
            result = notices.supplement("flutter\n\nApache License", fonts)
        entries = dict((names[0], text) for names, text in engine.blocks(result))
        # The app and Flutter read the file block by block, so each name stands alone.
        self.assertEqual(
            list(entries),
            ["flutter", "Polices distribuées avec OpenCarHistory", "freetype2", "libjpeg-turbo", "emscripten", "musl"],
        )
        self.assertIn("in part of the work of the FreeType Team", entries["freetype2"])
        self.assertIn("in part on the work of the Independent JPEG Group", entries["libjpeg-turbo"])
        self.assertIn("Copyright (c) 2010-2014 Emscripten authors", entries["emscripten"])
        self.assertIn("Copyright © 2005-2020 Rich Felker", entries["musl"])


if __name__ == "__main__":
    unittest.main()
