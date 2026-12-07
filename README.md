# EFL Championship — Glance LED Community Add-On

An open-source **Glance LED / Glance Scroll** (`192×32`) community add-on for the **EFL Championship** (English 2nd tier — home of Wolverhampton Wanderers, West Brom, Burnley, Southampton, West Ham, Wrexham, and all 24 Championship clubs), built with original pixel art, unlimited club customization, live match & **GOAL!** celebration alerts, goalscorers, standings, and a club spotlight card.

Powered by free, public **ESPN EFL Championship (`eng.2`) JSON feeds** — **zero API keys**, **zero paid tiers**, and **100% open source**.

![EFL Championship Glance LED Preview](apps/efl-championship/preview/preview.png)

## Features

- **5 Rotating `192×32` Scroll Pages** (all laid out inside the Glance Scroll safe zone `x 8..183`):
  1. **`live`** — Live match scoreboard with match clock, red cards, live goalscorers, **GOAL! celebration takeover banner** on fresh goals, or next upcoming fixture in your local timezone.
  2. **`scores`** — Multi-team matchday board filtered to your selected clubs (or all 24 clubs). Auto-rotates 4-match pages across refreshes with a `1/N (+M)` counter so every match gets screen time.
  3. **`results`** — Most recent final result with `WIN` / `DRAW` / `LOSS` pill, club pixel crests, scoreline, and actual goalscorers + minutes (including `(P)` and `(OG)`).
  4. **`table`** — Live 24-team EFL Championship standings with color-coded zones (**Green**: 1st–2nd Automatic Promotion, **Gold**: 3rd–6th Playoffs, **Red**: 22nd–24th Relegation) and your tracked clubs highlighted.
  5. **`club`** — Dedicated club spotlight (defaults to **Wolverhampton Wanderers**) with a `24×24` pixel-art crest, league rank & zone pill, `W-D-L` record, points & GD, 5-match form (`W`/`D`/`L`), and next fixture.
- **Unlimited Team Customization (No Cap)**:
  - Pick **1, 3, 10, or all 24** EFL Championship teams via the multi-select `teams` setting, or toggle `showall` to track the entire league.
- **Original Pixel-Art Club Crests**:
  - Zero trademarked logo assets — every club renders crisp, hard-edged pixel art using Starlark `c.sprite()` in authentic club kit patterns (including an Old Gold & Black hexagonal Wolf emblem for Wolves).
- **Live GOAL! Celebration Takeover**:
  - Automatically switches the `live` screen into a glowing club-colored **GOAL!** celebration banner with pixel starbursts, goal net art, scorer name, and minute when a tracked team scores live. Set `goalalert: always` to preview it anytime.

## Two Ways to Run It on Your Glance LED Board

### Option 1: Official Glance Developer Network (GDN) Community Add-On

`apps/efl-championship/` follows the official [Glance Developer Network](https://glance-led.dev) spec (`gdn: 1`, `manifest.yaml` + `app.star` + `preview/`) and passes `gdn check` and `gdn validate` with zero errors or warnings.

1. Clone the official GDN toolkit and copy `apps/efl-championship/` into its `apps/` directory:
   ```bash
   git clone https://github.com/glance-led-dev/glance-dev-network.git
   cd glance-dev-network
   pip install -e .
   cp -r /path/to/glance-efl-championship/apps/efl-championship apps/efl-championship
   ```
2. Preview and customize in Glance Dev Studio:
   ```bash
   gdn studio apps/efl-championship
   ```
3. Validate and submit to the public Glance community catalog:
   ```bash
   gdn validate apps/efl-championship
   gdn submit apps/efl-championship
   ```

### Option 2: Self-Hosted Glance Private App Server (Works Immediately — Faster Live Goals!)

Use Glance's built-in **Private Apps** feature right away on your own PC, Raspberry Pi, or Docker host — with stateful 20-second score polling for near-instant **GOAL!** takeovers and a built-in browser Scroll Simulator:

```bash
# With Python + GDN installed:
python server/app.py
```

Or with Docker:

```bash
docker build -f server/Dockerfile -t glance-efl-championship .
docker run -p 8090:8090 glance-efl-championship
```

Then open `http://localhost:8090` for the interactive LED Scroll Simulator, or add any of these PNG URLs in the **GLANCE Setup App → Apps → Private Apps → +** (width `192`, height `32`, plain `http://`):

- `http://<your-host>:8090/png/live?teams=WOL&spotlight=WOL`
- `http://<your-host>:8090/png/scores?showall=true`
- `http://<your-host>:8090/png/results?teams=WOL`
- `http://<your-host>:8090/png/table?teams=WOL,WXM,WHU`
- `http://<your-host>:8090/png/club?spotlight=WOL`

> **Hardware Note on Animations**: Glance LED hardware decodes still `192×32` PNG frames on a refresh timer (it does not play GIF/WebP/APNG animations). On the Glance Scroll, movement comes from horizontal ticker scrolling, while live events like goals are surfaced as instant high-contrast **GOAL! celebration takeover frames** (with subtle shimmer alternation across refreshes).

## Configuration Inputs

| Key | Control | Default | Description |
| --- | --- | --- | --- |
| `teams` | Multi-select (`selection`) | `WOL` | Pick any number of the 24 EFL Championship clubs (unlimited). |
| `showall` | Checkbox | `false` | Show all 24 EFL Championship clubs across matchday & standings. |
| `spotlight` | Dropdown | `WOL` | Featured club on the `club` page & priority for `live`/`GOAL!` alerts (`AUTO` uses first selected team). |
| `goalalert` | Dropdown | `live` | `live` (trigger on live goals), `always` (preview GOAL! banner on recent scoring match), or `off`. |
| `timezone` | Dropdown | `America/New_York` | Local timezone for fixture kickoffs (52 IANA zones with automatic DST). |

## Open Data Sources

All data is fetched directly from ESPN's public, unauthenticated soccer endpoints (no API key required):

- Live / active matchday scoreboard + live events (goals, scorers, minutes, red cards):
  `https://site.api.espn.com/apis/site/v2/sports/soccer/eng.2/scoreboard`
- Monthly fixture & result slate:
  `https://site.api.espn.com/apis/site/v2/sports/soccer/eng.2/scoreboard?dates=YYYYMM&limit=200`
- 24-team EFL Championship standings:
  `https://site.api.espn.com/apis/v2/sports/soccer/eng.2/standings`
- Club season schedule (5-match recent form):
  `https://site.api.espn.com/apis/site/v2/sports/soccer/eng.2/teams/{id}/schedule`

## Running Tests

```bash
python -m unittest discover -s tests -v
```

## License

MIT — see [LICENSE](LICENSE).
