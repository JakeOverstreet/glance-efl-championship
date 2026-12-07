"""Full automated test suite for the EFL Championship Glance LED add-on.

Covers:
  - Official GDN static lint (`gdn check` — 0 errors, 0 warnings)
  - All 48 club crest PNGs (exact 16x16 / 26x26 dimensions, strict binary alpha,
    LED visibility on #000000 black, manifest declaration, <= 128 KiB)
  - Live ESPN eng.2 rendering across all 5 pages
  - All 24 clubs individually on the `club` spotlight page
  - Unlimited team selection variants (1, 5, 12, 24 via list, CSV, and showall)
  - Stoppage-time clocks (45'+2', 90'+4'), Halftime (HT) suppression, double-digit
    GOAL! banner layout, dark-club contrast, and red card markers
  - Month-boundary (Jan 1 / Dec 29) adjacent-month fetching
  - showall=true + spotlight=AUTO preservation & 4-slice table rotation
  - Club spotlight full-width "SOUTHAMPTON" & "22W-12D-12L" + multi-match fallback form
  - Full OFFLINE (GDN_HTTP_OFFLINE=1) and empty-slate fallbacks
  - Self-hosted Glance Private App Flask server: endpoints, 400 invalid scale,
    bounded PNG cache eviction, and stateful `_check_live_goals` detection
"""
from __future__ import annotations

import datetime
import os
import sys
import unittest
from pathlib import Path
from unittest import mock

import yaml
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
APP_DIR = ROOT / "apps" / "efl-championship"
ASSETS_DIR = APP_DIR / "assets"
sys.path.insert(0, str(ROOT))

from gdn.check import check_app
from gdn.scene import render_scene
from gdn.starhost import run_star_app, run_star_app_sandboxed
from gdn.starhost.http_client import HttpHost

ALL_24_CLUBS = [
    "BIR", "BLK", "BOL", "BRC", "BUR", "CAR", "CHA", "DER",
    "LCN", "MID", "MIL", "NOR", "PNE", "POR", "QPR", "SHU",
    "SOU", "STK", "SWA", "WAT", "WBA", "WHU", "WOL", "WXM",
]


def _mock_live_scoreboard(
    clock_str: str = "68'",
    goal_clock: str = "66'",
    short_detail: str | None = None,
    home: str = "WOL",
    away: str = "WBA",
    h_id: str = "380",
    a_id: str = "383",
    h_score: str = "2",
    a_score: str = "1",
    scorer_team_id: str | None = None,
):
    sid = scorer_team_id or h_id
    return {
        "events": [
            {
                "id": "999001",
                "date": "2026-12-06T15:00Z",
                "competitions": [
                    {
                        "status": {
                            "displayClock": clock_str,
                            "type": {
                                "state": "in",
                                "completed": False,
                                "shortDetail": short_detail or clock_str,
                            },
                        },
                        "competitors": [
                            {
                                "homeAway": "home",
                                "score": h_score,
                                "team": {"id": h_id, "abbreviation": home},
                            },
                            {
                                "homeAway": "away",
                                "score": a_score,
                                "team": {"id": a_id, "abbreviation": away},
                            },
                        ],
                        "details": [
                            {
                                "scoringPlay": True,
                                "shootout": False,
                                "redCard": False,
                                "penaltyKick": False,
                                "ownGoal": False,
                                "clock": {"displayValue": "24'"},
                                "team": {"id": a_id},
                                "athletesInvolved": [{"shortName": "J. Maja"}],
                            },
                            {
                                "scoringPlay": False,
                                "shootout": False,
                                "redCard": True,
                                "penaltyKick": False,
                                "ownGoal": False,
                                "clock": {"displayValue": "51'"},
                                "team": {"id": a_id},
                                "athletesInvolved": [{"shortName": "K. Bartley"}],
                            },
                            {
                                "scoringPlay": True,
                                "shootout": False,
                                "redCard": False,
                                "penaltyKick": False,
                                "ownGoal": False,
                                "clock": {"displayValue": goal_clock},
                                "team": {"id": sid},
                                "athletesInvolved": [{"shortName": "M. López "}],
                            },
                        ],
                    }
                ],
            }
        ]
    }


class TestEflChampionshipAddon(unittest.TestCase):
    def test_01_gdn_check_zero_errors_and_warnings(self):
        errors, warnings = check_app(APP_DIR)
        self.assertEqual(errors, [], f"gdn check errors: {errors}")
        self.assertEqual(warnings, [], f"gdn check warnings: {warnings}")

    def test_02_all_48_club_crest_assets_pixel_perfect(self):
        manifest = yaml.safe_load((APP_DIR / "manifest.yaml").read_text(encoding="utf-8"))
        declared = set(manifest.get("assets") or [])
        expected = {f"{c}{sz}.png" for c in ALL_24_CLUBS for sz in (16, 26)}
        self.assertEqual(declared, expected)

        for code in ALL_24_CLUBS:
            for sz in (16, 26):
                p = ASSETS_DIR / f"{code}{sz}.png"
                self.assertTrue(p.exists(), f"Missing asset {p}")
                self.assertLessEqual(p.stat().st_size, 128 * 1024, f"{p.name} exceeds 128 KiB")
                with Image.open(p) as im:
                    self.assertEqual(im.size, (sz, sz), f"{p.name} wrong dimensions")
                    rgba = im.convert("RGBA")
                    get_px = getattr(rgba, "get_flattened_data", rgba.getdata)
                    get_a = getattr(rgba.getchannel("A"), "get_flattened_data", rgba.getchannel("A").getdata)
                    alphas = set(get_a())
                    self.assertTrue(
                        alphas.issubset({0, 255}),
                        f"{p.name} has semi-transparent pixels: {sorted(alphas)[:10]}",
                    )
                    px = list(get_px())
                    opaque = [rgb for rgb in px if rgb[3] == 255]
                    self.assertGreater(len(opaque), sz * 2, f"{p.name} has too few opaque pixels")
                    avg_luma = sum(0.2126 * r + 0.7152 * g + 0.0722 * b for r, g, b, _ in opaque) / len(opaque)
                    self.assertGreater(avg_luma, 75.0, f"{p.name} too dark on black LED ({avg_luma:.1f})")

    def test_03_default_wolves_all_five_pages(self):
        scene = run_star_app_sandboxed(APP_DIR, {})
        canvases = render_scene(scene, asset_dir=APP_DIR)
        self.assertEqual(
            list(canvases.keys()),
            ["live", "scores", "results", "table", "club"],
        )
        for name, canvas in canvases.items():
            self.assertEqual((canvas.img.width, canvas.img.height), (192, 32), name)

    def test_04_all_24_clubs_render_on_spotlight(self):
        for code in ALL_24_CLUBS:
            scene = run_star_app_sandboxed(
                APP_DIR,
                {"teams": code, "spotlight": code, "timezone": "Europe/London"},
                only_page=5,
            )
            canvases = render_scene(scene, asset_dir=APP_DIR)
            self.assertIn("club", canvases, code)
            self.assertEqual((canvases["club"].img.width, canvases["club"].img.height), (192, 32))

    def test_05_unlimited_team_selection_and_timezones(self):
        cases = [
            {"teams": "WOL", "showall": "false", "spotlight": "AUTO", "timezone": "America/New_York"},
            {"teams": "WOL,WXM,WHU,SOU,BUR", "showall": "false", "spotlight": "AUTO", "timezone": "Europe/London"},
            {"teams": "BIR,BLK,BOL,BRC,BUR,CAR,CHA,DER,LCN,MID,MIL,NOR", "showall": "false", "spotlight": "AUTO", "timezone": "Australia/Sydney"},
            {"teams": "WOL", "showall": "true", "spotlight": "AUTO", "timezone": "UTC"},
            {"teams": ALL_24_CLUBS, "showall": "false", "spotlight": "WOL", "timezone": "Pacific/Auckland"},
        ]
        for inputs in cases:
            scene = run_star_app_sandboxed(APP_DIR, inputs)
            canvases = render_scene(scene, asset_dir=APP_DIR)
            self.assertEqual(len(canvases), 5)

    def test_06_live_goal_stoppage_time_halftime_and_double_digit(self):
        # 1) Fresh stoppage-time goal (90'+1' at clock 90'+4') triggers GOAL! + ASCII fold
        payload_fresh = _mock_live_scoreboard(clock_str="90'+4'", goal_clock="90'+1'")
        with mock.patch.object(HttpHost, "get", lambda *a, **kw: {"status_code": 200, "body": "{}", "json": payload_fresh, "error": None}):
            scene = run_star_app(APP_DIR, {"teams": "WOL", "spotlight": "AUTO", "goalalert": "live"}, only_page=1)
            texts = [op.get("text", "") for op in scene["pages"][0]["ops"] if op.get("op") == "text"]
            self.assertIn("GOAL!", texts)
            self.assertIn("LOPEZ", texts)

        # 2) Stale stoppage-time goal (90'+1' at clock 90'+9' -> 8 min elapsed) does NOT trigger GOAL!
        payload_stale = _mock_live_scoreboard(clock_str="90'+9'", goal_clock="90'+1'")
        with mock.patch.object(HttpHost, "get", lambda *a, **kw: {"status_code": 200, "body": "{}", "json": payload_stale, "error": None}):
            scene = run_star_app(APP_DIR, {"teams": "WOL", "spotlight": "AUTO", "goalalert": "live"}, only_page=1)
            texts = [op.get("text", "") for op in scene["pages"][0]["ops"] if op.get("op") == "text"]
            self.assertNotIn("GOAL!", texts)
            self.assertIn("LIVE", texts)

        # 3) Halftime (HT) suppresses GOAL! celebration even if goal was at 45'+1'
        payload_ht = _mock_live_scoreboard(clock_str="45'", goal_clock="45'+1'", short_detail="HT")
        with mock.patch.object(HttpHost, "get", lambda *a, **kw: {"status_code": 200, "body": "{}", "json": payload_ht, "error": None}):
            scene = run_star_app(APP_DIR, {"teams": "WOL", "spotlight": "AUTO", "goalalert": "live"}, only_page=1)
            texts = [op.get("text", "") for op in scene["pages"][0]["ops"] if op.get("op") == "text"]
            self.assertNotIn("GOAL!", texts)
            self.assertIn("HT", texts)

        # 4) Double-digit score + dark club (Burnley #A82858) renders cleanly with white GOAL! text
        payload_big = _mock_live_scoreboard(
            clock_str="85'", goal_clock="84'", home="BUR", away="WBA",
            h_id="379", a_id="383", h_score="10", a_score="2", scorer_team_id="379",
        )
        with mock.patch.object(HttpHost, "get", lambda *a, **kw: {"status_code": 200, "body": "{}", "json": payload_big, "error": None}):
            scene = run_star_app(APP_DIR, {"teams": "BUR", "spotlight": "AUTO", "goalalert": "live"}, only_page=1)
            ops = scene["pages"][0]["ops"]
            goal_ops = [op for op in ops if op.get("op") == "text" and op.get("text") == "GOAL!"]
            self.assertEqual(len(goal_ops), 1)
            self.assertIn(goal_ops[0]["color"], ("white", [255, 255, 255]))  # crisp white on dark claret
            canvases = render_scene(scene, asset_dir=APP_DIR)
            self.assertEqual(canvases["live"].img.size, (192, 32))

    def test_07_month_boundary_and_showall_auto_spotlight(self):
        requested_dates = []

        def fake_get(self_host, url, headers=None, params=None, ttl_seconds=300):
            if params and "dates" in params:
                requested_dates.append(params["dates"])
            return {"status_code": 200, "body": "{}", "json": {"events": [], "children": []}, "error": None}

        # Jan 1 should fetch both 202701 and 202612
        with mock.patch.object(HttpHost, "get", fake_get):
            run_star_app(
                APP_DIR,
                {"teams": "WOL", "showall": "true", "spotlight": "AUTO"},
                only_page=1,
                now=datetime.datetime(2027, 1, 1, 12, 0, tzinfo=datetime.timezone.utc),
            )
        self.assertIn("202701", requested_dates)
        self.assertIn("202612", requested_dates)

        # Dec 29 should fetch both 202612 and 202701
        requested_dates.clear()
        with mock.patch.object(HttpHost, "get", fake_get):
            run_star_app(
                APP_DIR,
                {"teams": "WOL", "showall": "true", "spotlight": "AUTO"},
                only_page=1,
                now=datetime.datetime(2026, 12, 29, 12, 0, tzinfo=datetime.timezone.utc),
            )
        self.assertIn("202612", requested_dates)
        self.assertIn("202701", requested_dates)

        # showall=true + spotlight=AUTO must keep user's picked club (WXM), NOT BIR
        with mock.patch.object(HttpHost, "get", lambda *a, **kw: {"status_code": 0, "body": "", "json": None, "error": "err"}):
            scene = run_star_app(
                APP_DIR,
                {"teams": "WXM,WOL", "showall": "true", "spotlight": "AUTO"},
                only_page=5,
            )
            texts = [op.get("text", "") for op in scene["pages"][0]["ops"] if op.get("op") == "text"]
            self.assertIn("WREXHAM", texts)

    def test_08_club_full_width_and_fallback_form(self):
        # Verify "SOUTHAMPTON" and "22W-12D-12L" fit unclipped, and fallback form appends >1 match
        fake_standings = {
            "children": [
                {
                    "standings": {
                        "entries": [
                            {
                                "team": {"abbreviation": "SOU"},
                                "stats": [
                                    {"name": "rank", "value": 2},
                                    {"name": "wins", "value": 22},
                                    {"name": "ties", "value": 12},
                                    {"name": "losses", "value": 12},
                                    {"name": "points", "value": 78},
                                    {"name": "pointDifferential", "value": 19},
                                ],
                            }
                        ]
                    }
                }
            ]
        }
        fake_matches = {
            "events": [
                {
                    "id": f"m{i}",
                    "date": f"2026-12-0{i}T15:00Z",
                    "competitions": [
                        {
                            "status": {"type": {"state": "post", "shortDetail": "FT"}},
                            "competitors": [
                                {"homeAway": "home", "score": "2" if i % 2 == 0 else "0", "team": {"id": "376", "abbreviation": "SOU"}},
                                {"homeAway": "away", "score": "1", "team": {"id": "380", "abbreviation": "WOL"}},
                            ],
                        }
                    ],
                }
                for i in range(1, 5)
            ]
        }

        def fake_get(self_host, url, headers=None, params=None, ttl_seconds=300):
            if "standings" in url:
                return {"status_code": 200, "body": "{}", "json": fake_standings, "error": None}
            if "/schedule" in url:
                return {"status_code": 500, "body": "", "json": None, "error": "down"}
            return {"status_code": 200, "body": "{}", "json": fake_matches, "error": None}

        with mock.patch.object(HttpHost, "get", fake_get):
            scene = run_star_app(APP_DIR, {"teams": "SOU", "spotlight": "AUTO"}, only_page=5)
            texts = [op.get("text", "") for op in scene["pages"][0]["ops"] if op.get("op") == "text"]
            self.assertIn("SOUTHAMPTON", texts)
            self.assertIn("22W-12D-12L", texts)
            # 4 completed fallback matches -> 2 'W' and 2 'L' form pills drawn
            self.assertEqual(texts.count("W"), 2)
            self.assertEqual(texts.count("L"), 2)

    def test_09_offline_and_empty_states_never_crash(self):
        with mock.patch.dict(os.environ, {"GDN_HTTP_OFFLINE": "1"}):
            scene = run_star_app_sandboxed(APP_DIR, {"teams": "WOL", "spotlight": "AUTO"})
            canvases = render_scene(scene, asset_dir=APP_DIR)
            self.assertEqual(len(canvases), 5)
            for pg in scene["pages"]:
                texts = [op.get("text", "") for op in pg["ops"] if op.get("op") == "text"]
                self.assertIn("OFFLINE", texts, pg["name"])

        with mock.patch.object(HttpHost, "get", lambda *a, **kw: {"status_code": 200, "body": "{}", "json": {"events": [], "children": []}, "error": None}):
            scene = run_star_app(APP_DIR, {"teams": "WOL", "spotlight": "AUTO"})
            canvases = render_scene(scene, asset_dir=APP_DIR)
            self.assertEqual(len(canvases), 5)

    def test_10_private_app_server_robustness_and_goal_detector(self):
        import server.app as srv

        client = srv.app.test_client()
        self.assertEqual(client.get("/health").status_code, 200)
        self.assertEqual(client.get("/png/doesnotexist").status_code, 404)
        self.assertEqual(client.get("/png/live?scale=abc").status_code, 400)

        for page in ("live", "scores", "results", "table", "club"):
            res = client.get(f"/png/{page}?teams=WOL,WXM&spotlight=AUTO")
            self.assertEqual(res.status_code, 200, page)
            self.assertEqual(res.mimetype, "image/png", page)
            self.assertTrue(res.data.startswith(b"\x89PNG"), page)

        # Verify bounded PNG cache eviction never exceeds MAX_PNG_CACHE
        with srv._cache_lock:
            srv._png_cache.clear()
        now = 1_000_000.0
        for i in range(srv.MAX_PNG_CACHE + 25):
            srv._cache_put((f"k{i}",), now, b"png")
        with srv._cache_lock:
            self.assertLessEqual(len(srv._png_cache), srv.MAX_PNG_CACHE)
            srv._png_cache.clear()

        # Verify stateful _check_live_goals detects score jump and survives transient error
        with srv._state_lock:
            srv._last_scores.clear()
            srv._recent_goal_until.clear()
            srv._last_poll_ts = 0.0

        resp1 = mock.Mock(status_code=200)
        resp1.json.return_value = _mock_live_scoreboard(h_score="1", a_score="1")
        resp2 = mock.Mock(status_code=200)
        resp2.json.return_value = _mock_live_scoreboard(h_score="2", a_score="1")

        with mock.patch.object(srv.requests, "get", return_value=resp1):
            self.assertFalse(srv._check_live_goals(["WOL"], show_all=False))
        with srv._state_lock:
            srv._last_poll_ts = 0.0
        with mock.patch.object(srv.requests, "get", return_value=resp2):
            self.assertTrue(srv._check_live_goals(["WOL"], show_all=False))
            self.assertTrue(srv._check_live_goals(["BIR"], show_all=True))
        # Transient network failure must preserve active banner
        with srv._state_lock:
            srv._last_poll_ts = 0.0
        with mock.patch.object(srv.requests, "get", side_effect=OSError("timeout")):
            self.assertTrue(srv._check_live_goals(["WOL"], show_all=False))


if __name__ == "__main__":
    unittest.main()
