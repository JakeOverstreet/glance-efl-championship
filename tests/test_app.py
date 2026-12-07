"""Automated verification suite for the EFL Championship Glance LED add-on."""
from __future__ import annotations

import sys
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parent.parent
APP_DIR = ROOT / "apps" / "efl-championship"
sys.path.insert(0, str(ROOT))

from gdn.check import check_app
from gdn.scene import render_scene
from gdn.starhost import run_star_app_sandboxed


class TestEflChampionshipAddon(unittest.TestCase):
    def test_gdn_check_zero_errors_and_warnings(self):
        errors, warnings = check_app(APP_DIR)
        self.assertEqual(errors, [], f"gdn check errors: {errors}")
        self.assertEqual(warnings, [], f"gdn check warnings: {warnings}")

    def test_default_wolves_all_five_pages(self):
        scene = run_star_app_sandboxed(APP_DIR, {})
        canvases = render_scene(scene, asset_dir=APP_DIR)
        self.assertEqual(
            list(canvases.keys()),
            ["live", "scores", "results", "table", "club"],
        )
        for name, canvas in canvases.items():
            self.assertEqual((canvas.img.width, canvas.img.height), (192, 32), name)

    def test_unlimited_team_selection_variants(self):
        # Single club, 5 clubs, 12 clubs, and all 24 clubs via showall=true.
        cases = [
            {"teams": "WOL", "showall": "false", "spotlight": "WOL"},
            {"teams": "WOL,WXM,WHU,SOU,BUR", "showall": "false", "spotlight": "AUTO"},
            {
                "teams": "BIR,BLK,BOL,BRC,BUR,CAR,CHA,DER,LCN,MID,MIL,NOR",
                "showall": "false",
                "spotlight": "AUTO",
            },
            {"teams": "WOL", "showall": "true", "spotlight": "WOL"},
            {
                "teams": [
                    "BIR", "BLK", "BOL", "BRC", "BUR", "CAR", "CHA", "DER",
                    "LCN", "MID", "MIL", "NOR", "PNE", "POR", "QPR", "SHU",
                    "SOU", "STK", "SWA", "WAT", "WBA", "WHU", "WOL", "WXM",
                ],
                "showall": "false",
                "spotlight": "WOL",
            },
        ]
        for inputs in cases:
            scene = run_star_app_sandboxed(APP_DIR, inputs)
            canvases = render_scene(scene, asset_dir=APP_DIR)
            self.assertEqual(len(canvases), 5)

    def test_goal_celebration_banner_mode(self):
        scene = run_star_app_sandboxed(
            APP_DIR,
            {"teams": "WOL", "spotlight": "WOL", "goalalert": "always"},
            only_page=1,
        )
        canvases = render_scene(scene, asset_dir=APP_DIR)
        img = canvases["live"].img
        self.assertEqual((img.width, img.height), (192, 32))
        # Top frame border inside safe zone should glow in Wolves Old Gold (#FDB913).
        r, g, b = img.getpixel((10, 0))
        self.assertGreater(r, 200)
        self.assertGreater(g, 150)

    def test_private_app_flask_server(self):
        from server.app import app as flask_app

        client = flask_app.test_client()
        h = client.get("/health")
        self.assertEqual(h.status_code, 200)
        self.assertTrue(h.get_json()["ok"])

        for page in ("live", "scores", "results", "table", "club"):
            res = client.get(f"/png/{page}?teams=WOL,WXM&spotlight=WOL")
            self.assertEqual(res.status_code, 200, page)
            self.assertEqual(res.mimetype, "image/png", page)
            self.assertTrue(res.data.startswith(b"\x89PNG"), page)

        bad = client.get("/png/doesnotexist")
        self.assertEqual(bad.status_code, 404)

        ui = client.get("/")
        self.assertEqual(ui.status_code, 200)
        self.assertIn(b"EFL Championship", ui.data)


if __name__ == "__main__":
    unittest.main()
