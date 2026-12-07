# DESIGN. EFL Championship ticker suite for a 192x32 GLANCE Scroll display.
# Black ground throughout, all content held inside the scroll safe zone
# (x 8..183) so neighboring apps in the ticker stream never bleed together.
# Original pixel-art club shields (including an Old Gold & Black wolf crest for
# Wolverhampton Wanderers) identify each club at a glance without external image
# fetches or trademarked files. Red is reserved for LIVE status and relegation,
# green for automatic promotion and upcoming kickoffs, and gold/amber for
# playoffs and GOAL! celebrations.
#
# Data: ESPN public EFL Championship (eng.2) feeds — free, open, no API key.
#   - Live / current matchday scoreboard: ttl 60s (kept tight for live goals)
#   - Monthly scoreboard (recent results, goalscorers, upcoming): ttl 300s
#   - League standings (24 clubs, W-D-L, GD, PTS): ttl 900s
# Refresh is 300s in manifest.yaml so users can pick any number of teams (1..24)
# via multi-select with zero combination cap.

BASE = "https://site.api.espn.com/apis/"
SCOREBOARD_URL = BASE + "site/v2/sports/soccer/eng.2/scoreboard"
STANDINGS_URL = BASE + "v2/sports/soccer/eng.2/standings"

# Safe zone for 192x32 GLANCE Scroll (8px buffer on each side).
X0 = 8
X1 = 183
SW = X1 - X0 + 1  # 176px usable width

# Palette tuned for crisp contrast on a physical RGB LED matrix.
INK = "#F4F7FF"
SOFT = "#B4BED2"
DIM = "#6E7A94"
STRUCT = "#262D3D"
OFFLINE = "#485060"
EFL_SKY = "#38BDF8"
GOLD = "#FDB913"
LIVE_RED = "#FF3B30"
PROMO_GREEN = "#00E676"
WARN_AMBER = "#F59E0B"

# 2026-27 EFL Championship clubs:
# abbr -> [espn_id, short_name, primary_hex, secondary_hex, crest_pattern]
CLUBS = {
    "BIR": ["392", "BIRMINGHAM", "#1E6BFF", "#FFFFFF", "halves"],
    "BLK": ["365", "BLACKBURN",  "#1E6BFF", "#FFFFFF", "halves"],
    "BOL": ["358", "BOLTON",     "#F4F7FF", "#2563EB", "solid"],
    "BRC": ["333", "BRISTOL C",  "#EF4444", "#FFFFFF", "solid"],
    "BUR": ["379", "BURNLEY",    "#A82858", "#6CD4FF", "halves"],
    "CAR": ["347", "CARDIFF",    "#1D70FF", "#FFFFFF", "solid"],
    "CHA": ["372", "CHARLTON",   "#E11D48", "#FFFFFF", "solid"],
    "DER": ["374", "DERBY",      "#F4F7FF", "#475569", "solid"],
    "LCN": ["314", "LINCOLN",    "#EF4444", "#FFFFFF", "stripes"],
    "MID": ["369", "BORO",       "#EF4444", "#FFFFFF", "hoops"],
    "MIL": ["391", "MILLWALL",   "#2563EB", "#FFFFFF", "solid"],
    "NOR": ["381", "NORWICH",    "#FFE600", "#00C853", "hoops"],
    "PNE": ["394", "PRESTON",    "#F4F7FF", "#2563EB", "solid"],
    "POR": ["385", "PORTSMOUTH", "#1D70FF", "#FDB913", "solid"],
    "QPR": ["334", "QPR",        "#1D70FF", "#FFFFFF", "hoops"],
    "SHU": ["398", "SHEFF UTD",  "#EF4444", "#FFFFFF", "stripes"],
    "SOU": ["376", "SOUTHAMPTON","#EF4444", "#FFFFFF", "stripes"],
    "STK": ["336", "STOKE",      "#EF4444", "#FFFFFF", "stripes"],
    "SWA": ["318", "SWANSEA",    "#F4F7FF", "#64748B", "solid"],
    "WAT": ["395", "WATFORD",    "#FFE600", "#EF4444", "hoops"],
    "WBA": ["383", "WEST BROM",  "#2563EB", "#FFFFFF", "stripes"],
    "WHU": ["371", "WEST HAM",   "#A83254", "#6CD4FF", "halves"],
    "WOL": ["380", "WOLVES",     "#FDB913", "#18181B", "wolf"],
    "WXM": ["352", "WREXHAM",    "#EF4444", "#00C853", "halves"],
}

ALL_CLUB_CODES = [
    "BIR", "BLK", "BOL", "BRC", "BUR", "CAR", "CHA", "DER",
    "LCN", "MID", "MIL", "NOR", "PNE", "POR", "QPR", "SHU",
    "SOU", "STK", "SWA", "WAT", "WBA", "WHU", "WOL", "WXM",
]

# ------------------------------------------------------------------ pixel art

# 8x8 pixel football for headers and goalscorers.
BALL_8 = """
..WWWW..
.WBWWBW.
WWBWWBWW
WBBBBBBW
WWBWWBWW
.WBWWBW.
..WWWW..
"""

# 11x11 Wolves iconic geometric wolf head inside Old Gold hexagon (P=Gold, B=Black).
CREST_WOLF_11 = """
..PPPPPPP..
.PBBBBBBBP.
PPBPPPPPBP.
PPBPPPPPBP.
PBPBPPPBPP.
PBPPPPPBPB.
PPBPPBPPBP.
.PPBPPPBPP.
..PPBBBPP..
...PPPPP...
....PPP....
"""

# 11x11 generic football shields in four kit patterns (P=primary, S=secondary, O=outline).
CREST_STRIPES_11 = """
..OOOOOOO..
.OPSPPSPSO.
.OPSPPSPSO.
.OPSPPSPSO.
.OPSPPSPSO.
.OPSPPSPSO.
.OPSPPSPSO.
..OPSPSPO..
...OPPSO...
....OPO....
.....O.....
"""

CREST_HOOPS_11 = """
..OOOOOOO..
.OPPPPPPPO.
.OSSSSSSSO.
.OPPPPPPPO.
.OSSSSSSSO.
.OPPPPPPPO.
.OSSSSSSSO.
..OPPPPPO..
...OSSSO...
....OPO....
.....O.....
"""

CREST_HALVES_11 = """
..OOOOOOO..
.OPPPSSSSO.
.OPPPSSSSO.
.OPPPSSSSO.
.OPPPSSSSO.
.OPPPSSSSO.
.OPPPSSSSO.
..OPPSSO...
...OPSO....
....OO.....
.....O.....
"""

CREST_SOLID_11 = """
..OOOOOOO..
.OPPPPPPPO.
.OPPSSSPPO.
.OPSPPPPSO.
.OPPPPPPPO.
.OPPPPPPPO.
.OPPSSSPPO.
..OPPPPPO..
...OPPPO...
....OPO....
.....O.....
"""

# 12x12 hero Wolves iconic hexagonal geometric wolf crest (scale=2 -> 24x24).
HERO_WOLF_12 = """
...PPPPPP...
..PBBBBBBP..
.PBPBBBBPBP.
PBBPPPPPPBBP
PBPPBPPBPPBP
PBPPBPPBPPBP
PBPPPPPPPPBP
PBBPPBBPPBBP
.PBBPPPPBBP.
..PBBBBBBP..
...PPPPPP...
............
"""

# 12x12 hero club shield for all other clubs (scale=2 -> 24x24 on spotlight).
HERO_SHIELD_12 = """
..OOOOOOOO..
.OPPPSSSSPO.
.OPPPSSSSPO.
.OPPPSSSSPO.
.OPPPSSSSPO.
.OPPPSSSSPO.
.OPPPSSSSPO.
.OPPPSSSSPO.
..OPPSSSSO..
...OPSSPO...
....OPPO....
.....OO.....
"""

# 11x9 pixel-art goal net + ball for GOAL! celebration banner.
GOAL_NET = """
WWWWWWWWWWW
W.G.G.G.G.W
WG.G.G.G.GW
W.G.BBG.G.W
WG.BBBB.GGW
W.G.BBG.G.W
WG.G.G.G.GW
W.G.G.G.G.W
WWWWWWWWWWW
"""

RED_CARD_4X6 = """
RRRR
RRRR
RRRR
RRRR
RRRR
RRRR
"""


def club_info(abbr):
    a = str(abbr).upper()
    if a in CLUBS:
        return CLUBS[a]
    return ["0", a[:10], EFL_SKY, "#FFFFFF", "solid"]


def draw_crest(c, abbr, x, y, hero = False):
    info = club_info(abbr)
    p = info[2]
    s = info[3]
    pat = info[4]
    if hero:
        if pat == "wolf":
            c.sprite(HERO_WOLF_12, x, y, legend = {"P": p, "B": "#0A0A0E"}, scale = 2)
        else:
            c.sprite(HERO_SHIELD_12, x, y, legend = {"O": "#E2E8F0", "P": p, "S": s}, scale = 2)
        return
    if pat == "wolf":
        c.sprite(CREST_WOLF_11, x, y, legend = {"P": p, "B": "#0A0A0E"})
    elif pat == "stripes":
        c.sprite(CREST_STRIPES_11, x, y, legend = {"O": "#CBD5E1", "P": p, "S": s})
    elif pat == "hoops":
        c.sprite(CREST_HOOPS_11, x, y, legend = {"O": "#CBD5E1", "P": p, "S": s})
    elif pat == "halves":
        c.sprite(CREST_HALVES_11, x, y, legend = {"O": "#CBD5E1", "P": p, "S": s})
    else:
        c.sprite(CREST_SOLID_11, x, y, legend = {"O": "#CBD5E1", "P": p, "S": s})


def draw_ball(c, x, y):
    c.sprite(BALL_8, x, y, legend = {"W": "#FFFFFF", "B": "#1E293B"})


# ------------------------------------------------------------------ house kit

ASCII_MAP = {
    "Á": "A", "À": "A", "Â": "A", "Ä": "A", "Ã": "A", "Å": "A",
    "É": "E", "È": "E", "Ê": "E", "Ë": "E",
    "Í": "I", "Ì": "I", "Î": "I", "Ï": "I",
    "Ó": "O", "Ò": "O", "Ô": "O", "Ö": "O", "Õ": "O", "Ø": "O",
    "Ú": "U", "Ù": "U", "Û": "U", "Ü": "U",
    "Ñ": "N", "Ç": "C", "Ý": "Y", "Š": "S", "Ž": "Z",
    "Ć": "C", "Č": "C", "Ł": "L", "Đ": "D", "Ğ": "G", "Ş": "S",
}


def ascii_upper(text):
    t = str(text).upper()
    out = ""
    for i in range(len(t)):
        ch = t[i]
        out = out + ASCII_MAP.get(ch, ch)
    return out


def clip(c, text, font, maxw):
    t = ascii_upper(text)
    if c.text_width(t, font) <= maxw:
        return t
    for k in range(len(t), 0, -1):
        if c.text_width(t[:k], font) <= maxw:
            return t[:k]
    return ""


def rail(c, col):
    c.rect(X0, 0, X0 + 1, 31, fill = col)


def chip(c, word, bg, x, y = 0, fg = "black"):
    w = c.badge(str(word).upper(), x, y, color = fg, bg = bg, font = "4x5")
    return x + w + 2


def draw_fallback(c, rail_col, tag, head, sub, head_col = WARN_AMBER):
    c.clear()
    rail(c, rail_col)
    draw_ball(c, X0 + 5, 1)
    chip(c, tag, rail_col, X0 + 15, 0, "black")
    c.text("EFL CHAMPIONSHIP", X1, 1, font = "4x5", color = DIM, align = "right")
    c.hline(X0 + 4, 8, SW - 4, STRUCT)
    cx = X0 + 4 + (SW - 4) // 2
    c.text(clip(c, head, "5x7", SW - 10), cx, 12, font = "5x7", color = head_col, align = "center")
    if sub != "":
        c.text(clip(c, sub, "4x5", SW - 10), cx, 23, font = "4x5", color = DIM, align = "center")


# ---------------------------------------------------------------- safe helpers

def dig(obj, path, fallback = None):
    cur = obj
    for k in path:
        if type(cur) == "dict" and k in cur:
            cur = cur[k]
        elif type(cur) == "list" and type(k) == "int" and k >= 0 and k < len(cur):
            cur = cur[k]
        else:
            return fallback
    return fallback if cur == None else cur


def to_int(val, fallback = 0):
    if val == None:
        return fallback
    if type(val) == "int":
        return val
    if type(val) == "float":
        return int(val)
    s = str(val).strip()
    if s == "":
        return fallback
    neg = False
    if s.startswith("-"):
        neg = True
        s = s[1:]
    elif s.startswith("+"):
        s = s[1:]
    acc = 0
    found = False
    for i in range(len(s)):
        ch = s[i]
        if ch >= "0" and ch <= "9":
            acc = acc * 10 + (ord(ch) - ord("0"))
            found = True
        else:
            break
    if not found:
        return fallback
    return -acc if neg else acc


def pad2(n):
    return fmt.pad(n, 2)


# ------------------------------------------------------------------ time & TZ

MONTH_NAMES = ["", "JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
DOW_NAMES = ["MON", "TUE", "WED", "THU", "FRI", "SAT", "SUN"]

TZ_RULES = {
    "Pacific/Honolulu": (-600, "none"),
    "America/Anchorage": (-540, "us"),
    "America/Los_Angeles": (-480, "us"),
    "America/Phoenix": (-420, "none"),
    "America/Denver": (-420, "us"),
    "America/Chicago": (-360, "us"),
    "America/Mexico_City": (-360, "none"),
    "America/New_York": (-300, "us"),
    "America/Bogota": (-300, "none"),
    "America/Halifax": (-240, "us"),
    "America/Sao_Paulo": (-180, "none"),
    "America/Argentina/Buenos_Aires": (-180, "none"),
    "UTC": (0, "none"),
    "Atlantic/Reykjavik": (0, "none"),
    "Europe/Lisbon": (0, "eu"),
    "Europe/Dublin": (0, "eu"),
    "Europe/London": (0, "eu"),
    "Europe/Madrid": (60, "eu"),
    "Europe/Paris": (60, "eu"),
    "Europe/Amsterdam": (60, "eu"),
    "Europe/Berlin": (60, "eu"),
    "Europe/Rome": (60, "eu"),
    "Europe/Stockholm": (60, "eu"),
    "Europe/Warsaw": (60, "eu"),
    "Africa/Lagos": (60, "none"),
    "Europe/Athens": (120, "eu"),
    "Europe/Helsinki": (120, "eu"),
    "Europe/Kyiv": (120, "eu"),
    "Africa/Johannesburg": (120, "none"),
    "Africa/Cairo": (120, "none"),
    "Asia/Jerusalem": (120, "none"),
    "Europe/Moscow": (180, "none"),
    "Europe/Istanbul": (180, "none"),
    "Africa/Nairobi": (180, "none"),
    "Asia/Dubai": (240, "none"),
    "Asia/Karachi": (300, "none"),
    "Asia/Kolkata": (330, "none"),
    "Asia/Dhaka": (360, "none"),
    "Asia/Bangkok": (420, "none"),
    "Asia/Jakarta": (420, "none"),
    "Asia/Shanghai": (480, "none"),
    "Asia/Singapore": (480, "none"),
    "Asia/Hong_Kong": (480, "none"),
    "Asia/Manila": (480, "none"),
    "Australia/Perth": (480, "none"),
    "Asia/Tokyo": (540, "none"),
    "Asia/Seoul": (540, "none"),
    "Australia/Adelaide": (570, "au"),
    "Australia/Brisbane": (600, "none"),
    "Australia/Sydney": (600, "au"),
    "Australia/Melbourne": (600, "au"),
    "Pacific/Auckland": (720, "nz"),
}


def days_from_civil(y, m, d):
    yr = y - (1 if m <= 2 else 0)
    era = yr // 400 if yr >= 0 else (yr - 399) // 400
    yoe = yr - era * 400
    mp = m + (9 if m <= 2 else -3)
    doy = (153 * mp + 2) // 5 + d - 1
    doe = yoe * 365 + yoe // 4 - yoe // 100 + doy
    return era * 146097 + doe - 719468


def civil_from_days(z):
    z2 = z + 719468
    era = z2 // 146097 if z2 >= 0 else (z2 - 146096) // 146097
    doe = z2 - era * 146097
    yoe = (doe - doe // 1460 + doe // 36524 - doe // 146096) // 365
    y = yoe + era * 400
    doy = doe - (365 * yoe + yoe // 4 - yoe // 100)
    mp = (5 * doy + 2) // 153
    d = doy - (153 * mp + 2) // 5 + 1
    m = mp + (3 if mp < 10 else -9)
    y = y + (1 if m <= 2 else 0)
    return [y, m, d]


def weekday_from_days(z):
    # 1970-01-01 (z=0) was Thursday (3) where Monday=0.
    return (z + 3) % 7


def nth_sunday(y, m, n):
    z1 = days_from_civil(y, m, 1)
    dow1 = weekday_from_days(z1)
    first_sun = 1 + ((6 - dow1) % 7)
    return first_sun + (n - 1) * 7


def last_sunday(y, m):
    ny = y + 1 if m == 12 else y
    nm = 1 if m == 12 else m + 1
    z_last = days_from_civil(ny, nm, 1) - 1
    dow = weekday_from_days(z_last)
    back = (dow - 6) % 7
    return civil_from_days(z_last - back)[2]


def tz_offset_minutes(ctx):
    tz = str(ctx.inputs.get("timezone", "America/New_York"))
    rule = TZ_RULES.get(tz, (-300, "us"))
    base = rule[0]
    kind = rule[1]
    if kind == "none":
        return base
    y = ctx.now.year
    now_min = ctx.now.unix // 60
    if kind == "us":
        start = days_from_civil(y, 3, nth_sunday(y, 3, 2)) * 1440 + 120 - base
        end = days_from_civil(y, 11, nth_sunday(y, 11, 1)) * 1440 + 60 - base
        return base + 60 if (now_min >= start and now_min < end) else base
    if kind == "eu":
        start = days_from_civil(y, 3, last_sunday(y, 3)) * 1440 + 60
        end = days_from_civil(y, 10, last_sunday(y, 10)) * 1440 + 60
        return base + 60 if (now_min >= start and now_min < end) else base
    if kind == "au":
        end = days_from_civil(y, 4, nth_sunday(y, 4, 1)) * 1440 + 180 - base
        start = days_from_civil(y, 10, nth_sunday(y, 10, 1)) * 1440 + 120 - base
        return base + 60 if (now_min < end or now_min >= start) else base
    if kind == "nz":
        end = days_from_civil(y, 4, nth_sunday(y, 4, 1)) * 1440 + 180 - base
        start = days_from_civil(y, 9, last_sunday(y, 9)) * 1440 + 120 - base
        return base + 60 if (now_min < end or now_min >= start) else base
    return base


def parse_iso_utc_minutes(s):
    # Parses "2026-12-05T15:00Z" or "2026-12-05T15:00:00Z" -> UTC minutes since epoch.
    t = str(s)
    if len(t) < 16:
        return 0
    y = to_int(t[0:4], 0)
    mo = to_int(t[5:7], 0)
    d = to_int(t[8:10], 0)
    hh = to_int(t[11:13], 0)
    mm = to_int(t[14:16], 0)
    if y < 2000 or mo < 1 or mo > 12 or d < 1 or d > 31:
        return 0
    return days_from_civil(y, mo, d) * 1440 + hh * 60 + mm


def format_local_kickoff(utc_min, off_min):
    loc = utc_min + off_min
    days = loc // 1440
    rem = loc - days * 1440
    hh = rem // 60
    mm = rem % 60
    ymd = civil_from_days(days)
    dow = DOW_NAMES[weekday_from_days(days)]
    mon = MONTH_NAMES[ymd[1]]
    day = ymd[2]
    ampm = "A" if hh < 12 else "P"
    h12 = hh % 12
    if h12 == 0:
        h12 = 12
    time_s = str(h12) + ":" + pad2(mm) + ampm
    date_s = dow + " " + mon + " " + str(day)
    return [date_s, time_s, dow + " " + time_s]


# ------------------------------------------------------------ user inputs

def is_truthy(val):
    s = str(val).strip().lower()
    return s in ["true", "1", "yes", "on"]


def parse_tracked_teams(ctx):
    show_all = is_truthy(ctx.inputs.get("showall", "false"))
    raw = ctx.inputs.get("teams", "WOL")
    picked = []
    if type(raw) == "list":
        for item in raw:
            code = str(item).strip().upper()
            if code in CLUBS and code not in picked:
                picked.append(code)
    else:
        txt = str(raw).upper().replace("|", ",").replace(";", ",").replace(" ", ",")
        for part in txt.split(","):
            code = part.strip()
            if code in CLUBS and code not in picked:
                picked.append(code)
    if show_all:
        return [ALL_CLUB_CODES, True]
    if len(picked) == 0:
        picked = ["WOL"]
    return [picked, False]


def resolve_spotlight(ctx, tracked):
    spot = str(ctx.inputs.get("spotlight", "WOL")).strip().upper()
    if spot in CLUBS:
        return spot
    if len(tracked) > 0:
        return tracked[0]
    return "WOL"


def goal_alert_mode(ctx):
    mode = str(ctx.inputs.get("goalalert", "live")).strip().lower()
    if mode in ["live", "always", "off"]:
        return mode
    return "live"


# --------------------------------------------------------------- ESPN feeds

def parse_event(ev):
    comp = dig(ev, ["competitions", 0], {})
    if type(comp) != "dict":
        return None
    comps = dig(comp, ["competitors"], [])
    if len(comps) < 2:
        return None
    home = None
    away = None
    for item in comps:
        if dig(item, ["homeAway"], "") == "home":
            home = item
        else:
            away = item
    if home == None or away == None:
        home = comps[0]
        away = comps[1]

    st = dig(comp, ["status", "type"], {})
    state = str(dig(st, ["state"], "pre")).lower()
    short_det = str(dig(st, ["shortDetail"], "")).upper()
    completed = dig(st, ["completed"], False) == True
    clock_disp = str(dig(comp, ["status", "displayClock"], "")).upper()
    clock_min = to_int(clock_disp, 0)

    h_abbr = str(dig(home, ["team", "abbreviation"], "HOM")).upper()
    a_abbr = str(dig(away, ["team", "abbreviation"], "AWY")).upper()
    h_id = str(dig(home, ["team", "id"], ""))
    a_id = str(dig(away, ["team", "id"], ""))
    h_score = to_int(dig(home, ["score"], 0), 0)
    a_score = to_int(dig(away, ["score"], 0), 0)

    # Parse live/final events: goals, own goals, penalties, red cards.
    goals = []
    h_reds = 0
    a_reds = 0
    for dt in dig(comp, ["details"], []):
        tid = str(dig(dt, ["team", "id"], ""))
        is_red = dig(dt, ["redCard"], False) == True
        if is_red:
            if tid == h_id:
                h_reds = h_reds + 1
            elif tid == a_id:
                a_reds = a_reds + 1
        if dig(dt, ["scoringPlay"], False) == True and dig(dt, ["shootout"], False) != True:
            clk = str(dig(dt, ["clock", "displayValue"], "")).upper()
            g_min = to_int(clk, 0)
            ath = dig(dt, ["athletesInvolved", 0], {})
            nm = str(dig(ath, ["shortName"], "") or dig(ath, ["displayName"], "GOAL")).upper()
            # Keep surname cleanly when formatted like "J. STRAND LARSEN" or "R. HATATE".
            parts = nm.split(" ")
            short_nm = parts[len(parts) - 1] if len(parts) > 1 else nm
            tag = ""
            if dig(dt, ["penaltyKick"], False) == True:
                tag = "(P)"
            elif dig(dt, ["ownGoal"], False) == True:
                tag = "(OG)"
            side = "home" if tid == h_id else "away"
            team_abbr = h_abbr if side == "home" else a_abbr
            goals.append({
                "team": team_abbr,
                "side": side,
                "name": short_nm,
                "full": nm,
                "clock": clk,
                "minute": g_min,
                "tag": tag,
            })

    return {
        "id": str(dig(ev, ["id"], "")),
        "utc": parse_iso_utc_minutes(dig(ev, ["date"], "")),
        "state": state,
        "completed": completed,
        "detail": short_det,
        "clock": clock_disp,
        "clock_min": clock_min,
        "home": h_abbr,
        "away": a_abbr,
        "h_id": h_id,
        "a_id": a_id,
        "h_score": h_score,
        "a_score": a_score,
        "goals": goals,
        "h_reds": h_reds,
        "a_reds": a_reds,
    }


def fetch_matches(ctx):
    # Call 1: Live / active matchday scoreboard (small payload, tight 60s cache).
    r_now = http.get(SCOREBOARD_URL, ttl_seconds = 60)
    ok_now = r_now["status_code"] == 200 and r_now["json"] != None

    # Call 2: Current month's Championship slate (past results w/ scorers + upcoming).
    ym = str(ctx.now.year) + pad2(ctx.now.month)
    r_mon = http.get(SCOREBOARD_URL, params = {"dates": ym, "limit": "200"}, ttl_seconds = 300)
    ok_mon = r_mon["status_code"] == 200 and r_mon["json"] != None

    if not ok_now and not ok_mon:
        return [None, False]

    by_id = {}
    order = []
    # Load monthly first, then overlay live matchday so live scores/clocks win.
    if ok_mon:
        for ev in dig(r_mon["json"], ["events"], []):
            m = parse_event(ev)
            if m != None and m["id"] != "":
                by_id[m["id"]] = m
                order.append(m["id"])
    if ok_now:
        for ev in dig(r_now["json"], ["events"], []):
            m = parse_event(ev)
            if m != None and m["id"] != "":
                if m["id"] not in by_id:
                    order.append(m["id"])
                by_id[m["id"]] = m

    out = [by_id[eid] for eid in order]
    out = sorted(out, key = lambda m: m["utc"])
    return [out, True]


def fetch_standings():
    r = http.get(STANDINGS_URL, ttl_seconds = 900)
    if r["status_code"] != 200 or r["json"] == None:
        return [None, False]
    entries = dig(r["json"], ["children", 0, "standings", "entries"], [])
    rows = []
    for e in entries:
        abbr = str(dig(e, ["team", "abbreviation"], "")).upper()
        stats = {}
        for s in dig(e, ["stats"], []):
            nm = str(dig(s, ["name"], ""))
            stats[nm] = dig(s, ["displayValue"], dig(s, ["value"], "0"))
        rank = to_int(stats.get("rank", len(rows) + 1), len(rows) + 1)
        gp = to_int(stats.get("gamesPlayed", 0), 0)
        wins = to_int(stats.get("wins", 0), 0)
        draws = to_int(stats.get("ties", 0), 0)
        losses = to_int(stats.get("losses", 0), 0)
        pts = to_int(stats.get("points", 0), 0)
        gd = to_int(stats.get("pointDifferential", 0), 0)
        rows.append({
            "rank": rank,
            "abbr": abbr,
            "gp": gp,
            "w": wins,
            "d": draws,
            "l": losses,
            "pts": pts,
            "gd": gd,
        })
    rows = sorted(rows, key = lambda x: x["rank"])
    return [rows, True]


def match_involves(m, team_list):
    return (m["home"] in team_list) or (m["away"] in team_list)


def latest_goal_event(m, tracked):
    # Returns the most recent goal in match m (preferring a tracked team's goal
    # if two happened in the same minute).
    gs = m["goals"]
    if len(gs) == 0:
        return None
    return gs[len(gs) - 1]


def is_fresh_live_goal(m, tracked):
    if m["state"] != "in":
        return False
    g = latest_goal_event(m, tracked)
    if g == None:
        return False
    # Trigger celebration if goal occurred within the last 6 match minutes.
    diff = m["clock_min"] - g["minute"]
    if diff >= -2 and diff <= 6:
        return True
    return False


def pick_hero_match(matches, tracked, spot):
    # Priority:
    # 1. Live match with a fresh goal (spotlight first, then any tracked)
    # 2. Live match (spotlight first, then any tracked)
    # 3. Upcoming match within 72h for spotlight, else next upcoming for tracked
    # 4. Most recent completed match (spotlight first, then any tracked)
    filtered = [m for m in matches if match_involves(m, tracked)]
    if len(filtered) == 0:
        filtered = matches
    if len(filtered) == 0:
        return None

    live_spot = [m for m in filtered if m["state"] == "in" and (m["home"] == spot or m["away"] == spot)]
    live_any = [m for m in filtered if m["state"] == "in"]
    for m in live_spot:
        if is_fresh_live_goal(m, tracked):
            return m
    for m in live_any:
        if is_fresh_live_goal(m, tracked):
            return m
    if len(live_spot) > 0:
        return live_spot[0]
    if len(live_any) > 0:
        return live_any[0]

    # Prefer spotlight's next fixture if upcoming, else spotlight's latest result.
    pre_spot = [m for m in filtered if m["state"] == "pre" and (m["home"] == spot or m["away"] == spot)]
    pre_any = [m for m in filtered if m["state"] == "pre"]
    post_spot = [m for m in filtered if m["state"] == "post" and (m["home"] == spot or m["away"] == spot)]
    post_any = [m for m in filtered if m["state"] == "post"]

    if len(pre_spot) > 0:
        return pre_spot[0]
    if len(pre_any) > 0:
        return pre_any[0]
    if len(post_spot) > 0:
        return post_spot[len(post_spot) - 1]
    if len(post_any) > 0:
        return post_any[len(post_any) - 1]
    return filtered[0]


# -------------------------------------------------------- GOAL! celebration

def draw_goal_banner(c, ctx, m, goal):
    # High-impact pixel-art GOAL! celebration takeover inside x 8..183.
    scorer_abbr = goal["team"]
    info = club_info(scorer_abbr)
    accent = info[2]
    alt = info[3]

    # Subtle pulsing/sparkle coordinates derived from ctx.now.unix so consecutive
    # refreshes shimmer like a live stadium LED ribbon!
    phase = (ctx.now.unix // 60) % 2
    c.clear()

    # Double-bar glowing frame in scoring club's colors.
    c.rect(X0, 0, X1, 1, fill = accent)
    c.rect(X0, 30, X1, 31, fill = accent)
    c.rect(X0, 0, X0 + 1, 31, fill = accent)
    c.rect(X1 - 1, 0, X1, 31, fill = accent)

    # Pixel starburst confetti sparkles near corners (clear of all text).
    sparks = [
        (X0 + 4, 4), (X0 + 30, 4),
        (X1 - 6, 4), (X1 - 6, 26),
    ]
    for i in range(len(sparks)):
        pt = sparks[i]
        col = "#FFFFFF" if ((i + phase) % 2 == 0) else accent
        c.pixel(pt[0], pt[1], col)
        c.pixel(pt[0] + 1, pt[1], col)

    # Left hero zone: scoring club crest + pixel goal net (2px gap from abbr).
    draw_crest(c, scorer_abbr, X0 + 5, 5, hero = False)
    c.text(scorer_abbr, X0 + 5, 20, font = "4x5", color = accent)
    c.sprite(GOAL_NET, X0 + 21, 18, legend = {"W": "#FFFFFF", "G": "#475569", "B": accent})

    # Center celebration zone: GOAL! pill + giant scoreline.
    c.badge("GOAL!", X0 + 38, 3, color = "black", bg = accent, font = "5x7")
    if m["state"] == "in":
        c.status_dot(X0 + 76, 7, "down")
        clk_s = m["clock"] if m["clock"] != "" else "LIVE"
        c.text(clip(c, clk_s, "4x5", 22), X0 + 81, 5, font = "4x5", color = LIVE_RED)
    else:
        c.text("ALERT", X0 + 76, 5, font = "4x5", color = GOLD)

    # Scoreline: HOME 2 - 1 AWAY with scoring club's number glowing in accent.
    h_col = accent if goal["side"] == "home" else SOFT
    a_col = accent if goal["side"] == "away" else SOFT
    c.text(m["home"], X0 + 38, 17, font = "5x7", color = h_col)
    c.text(str(m["h_score"]), X0 + 58, 15, font = "7x12", color = h_col)
    c.text("-", X0 + 69, 16, font = "6x8", color = DIM)
    c.text(str(m["a_score"]), X0 + 77, 15, font = "7x12", color = a_col)
    c.text(m["away"], X0 + 88, 17, font = "5x7", color = a_col)

    # Divider + right scorer callout zone.
    c.vline(X0 + 112, 4, 24, STRUCT)
    c.text("SCORER", X0 + 116, 4, font = "4x5", color = DIM)
    scorer_line = goal["name"] + goal["tag"]
    c.text(clip(c, scorer_line, "5x7", 58), X0 + 116, 11, font = "5x7", color = INK)
    min_line = goal["clock"] if goal["clock"] != "" else "GOAL"
    c.text(clip(c, min_line + " " + club_info(scorer_abbr)[1], "4x5", 58), X0 + 116, 21, font = "4x5", color = accent)


# --------------------------------------------------------- match detail card

def draw_match_detail(c, ctx, m, badge_text, badge_col, off_min):
    c.clear()
    rail(c, badge_col)

    # Header band (y 0..7): football icon + state chip + EFL CHAMPIONSHIP tag.
    draw_ball(c, X0 + 4, 0)
    nx = chip(c, badge_text, badge_col, X0 + 14, 0, "black")
    if m["state"] == "in" and m["clock"] != "":
        c.text(clip(c, m["clock"], "4x5", 26), nx + 1, 1, font = "4x5", color = LIVE_RED)
    c.text("CHAMPIONSHIP", X1, 1, font = "4x5", color = EFL_SKY, align = "right")
    c.hline(X0 + 4, 8, SW - 4, STRUCT)

    # Left hero zone (x 12..108): home shield + score + away shield.
    h_info = club_info(m["home"])
    a_info = club_info(m["away"])

    draw_crest(c, m["home"], X0 + 5, 11)
    c.text(m["home"], X0 + 5, 24, font = "4x5", color = h_info[2])
    if m["h_reds"] > 0:
        c.sprite(RED_CARD_4X6, X0 + 18, 23, legend = {"R": LIVE_RED})

    draw_crest(c, m["away"], X0 + 83, 11)
    c.text(m["away"], X0 + 82, 24, font = "4x5", color = a_info[2])
    if m["a_reds"] > 0:
        c.sprite(RED_CARD_4X6, X0 + 76, 23, legend = {"R": LIVE_RED})

    center_x = X0 + 50
    if m["state"] == "pre":
        c.text("VS", center_x, 15, font = "7x12", color = GOLD, align = "center")
    else:
        score_s = str(m["h_score"]) + "-" + str(m["a_score"])
        sc_font = "7x12" if c.text_width(score_s, "7x12") <= 44 else "6x8"
        sc_y = 13 if sc_font == "7x12" else 15
        c.text(score_s, center_x, sc_y, font = sc_font, color = INK, align = "center")
        st_sub = m["detail"] if m["detail"] != "" else ("LIVE" if m["state"] == "in" else "FT")
        c.text(clip(c, st_sub, "4x5", 42), center_x, 26, font = "4x5", color = LIVE_RED if m["state"] == "in" else DIM, align = "center")

    # Vertical divider between hero scoreboard and right event/kickoff pane.
    div_x = X0 + 100
    rz = div_x + 4
    rw = X1 - rz + 1  # 72px detail column
    c.vline(div_x, 10, 21, STRUCT)

    if m["state"] == "pre":
        ko = format_local_kickoff(m["utc"], off_min)
        c.text("KICKOFF", rz, 10, font = "4x5", color = DIM)
        c.text(clip(c, ko[0], "4x5", rw), rz, 17, font = "4x5", color = INK)
        c.text(clip(c, ko[1], "5x7", rw), rz, 24, font = "5x7", color = PROMO_GREEN)
    else:
        # Show up to 3 most recent goalscorers + minutes!
        gs = m["goals"]
        if len(gs) == 0:
            lbl = "NO GOALS YET" if m["state"] == "in" else "CLEAN SHEET"
            c.text(clip(c, lbl, "4x5", rw), rz, 17, font = "4x5", color = DIM)
        else:
            start = len(gs) - 3 if len(gs) > 3 else 0
            ry = 10
            for idx in range(start, len(gs)):
                g = gs[idx]
                gcol = club_info(g["team"])[2]
                c.rect(rz, ry + 1, rz + 1, ry + 4, fill = gcol)
                line_s = g["name"] + " " + g["clock"] + g["tag"]
                c.text(clip(c, line_s, "4x5", rw - 4), rz + 4, ry, font = "4x5", color = INK if idx == len(gs) - 1 else SOFT)
                ry = ry + 7


# ----------------------------------------------------------- page 1: live

def live(c, ctx):
    tracked_info = parse_tracked_teams(ctx)
    tracked = tracked_info[0]
    spot = resolve_spotlight(ctx, tracked)
    gmode = goal_alert_mode(ctx)
    off_min = tz_offset_minutes(ctx)

    res = fetch_matches(ctx)
    if not res[1]:
        draw_fallback(c, OFFLINE, "OFFLINE", "LIVE FEED UNAVAILABLE", "CHECK NETWORK CONNECTION")
        return

    matches = res[0]
    hero = pick_hero_match(matches, tracked, spot)
    if hero == None:
        draw_fallback(c, PROMO_GREEN, "EFL", "ALL CAUGHT UP", "NO SCHEDULED FIXTURES", PROMO_GREEN)
        return

    # Check if we should render the GOAL! celebration banner!
    if gmode == "live" and is_fresh_live_goal(hero, tracked):
        g = latest_goal_event(hero, tracked)
        if g != None:
            draw_goal_banner(c, ctx, hero, g)
            return
    elif gmode == "always":
        # Preview mode: showcase GOAL! celebration on the latest scoring match for tracked clubs.
        scoring_ms = [m for m in matches if match_involves(m, tracked) and len(m["goals"]) > 0]
        if len(scoring_ms) > 0:
            sm = scoring_ms[len(scoring_ms) - 1]
            # Prefer a goal scored by the spotlight or a tracked club.
            pick_g = sm["goals"][len(sm["goals"]) - 1]
            for g in sm["goals"]:
                if g["team"] == spot:
                    pick_g = g
            draw_goal_banner(c, ctx, sm, pick_g)
            return

    if hero["state"] == "in":
        draw_match_detail(c, ctx, hero, "LIVE", LIVE_RED, off_min)
    elif hero["state"] == "pre":
        draw_match_detail(c, ctx, hero, "NEXT", PROMO_GREEN, off_min)
    else:
        draw_match_detail(c, ctx, hero, "FINAL", EFL_SKY, off_min)


# ----------------------------------------------------------- page 2: scores

def scores(c, ctx):
    tracked_info = parse_tracked_teams(ctx)
    tracked = tracked_info[0]
    show_all = tracked_info[1]
    spot = resolve_spotlight(ctx, tracked)
    off_min = tz_offset_minutes(ctx)

    res = fetch_matches(ctx)
    if not res[1]:
        draw_fallback(c, OFFLINE, "OFFLINE", "MATCHDAY UNAVAILABLE", "RETRYING NEXT REFRESH")
        return

    matches = res[0]
    filtered = [m for m in matches if match_involves(m, tracked)]
    if len(filtered) == 0:
        draw_fallback(c, PROMO_GREEN, "SCORES", "NO MATCHES FOUND", "ALL CAUGHT UP", PROMO_GREEN)
        return

    # Order matches: LIVE first, then nearest upcoming/recent around today (spotlight pinned first).
    now_min = ctx.now.unix // 60
    live_ms = [m for m in filtered if m["state"] == "in"]
    # Matches within +/- 4 days of now form the active matchday slate.
    near_ms = [m for m in filtered if m["state"] != "in" and abs(m["utc"] - now_min) <= 5760]
    if len(near_ms) == 0:
        near_ms = filtered

    # Pin spotlight club's match first inside its group.
    ordered = []
    for grp in [live_ms, near_ms]:
        for m in grp:
            if (m["home"] == spot or m["away"] == spot) and m not in ordered:
                ordered.append(m)
        for m in grp:
            if m not in ordered:
                ordered.append(m)

    # Rotate 4-match pages across refreshes so even all 24 teams (12 matches) get full coverage!
    per_page = 4
    total = len(ordered)
    num_slices = (total + per_page - 1) // per_page
    slice_idx = (ctx.now.unix // 300) % num_slices if num_slices > 1 else 0
    start = slice_idx * per_page
    shown = ordered[start:start + per_page]

    has_live = len(live_ms) > 0
    rail_col = LIVE_RED if has_live else EFL_SKY

    c.clear()
    rail(c, rail_col)
    draw_ball(c, X0 + 4, 0)
    tag = "LIVE" if has_live else "EFL"
    nx = chip(c, tag, rail_col, X0 + 14, 0, "black")
    scope = "ALL 24" if show_all else (str(len(tracked)) + " CLUBS" if len(tracked) > 1 else tracked[0])
    c.text(clip(c, scope, "4x5", 46), nx + 1, 1, font = "4x5", color = SOFT)

    if num_slices > 1:
        pg_s = str(slice_idx + 1) + "/" + str(num_slices) + " (+" + str(total - len(shown)) + ")"
        c.text(pg_s, X1, 1, font = "4x5", color = GOLD, align = "right")
    else:
        c.text("MATCHDAY", X1, 1, font = "4x5", color = DIM, align = "right")
    c.hline(X0 + 4, 8, SW - 4, STRUCT)

    # 2 columns x 2 rows = 4 crisp match tiles inside x 12..183, y 10..31.
    col_x = [X0 + 4, X0 + 91]
    col_w = 84
    row_y = [11, 22]

    c.vline(X0 + 89, 10, 21, STRUCT)

    for i in range(len(shown)):
        m = shown[i]
        cx = col_x[i % 2]
        cy = row_y[i // 2]
        h_col = club_info(m["home"])[2]
        a_col = club_info(m["away"])[2]
        is_spot = (m["home"] == spot or m["away"] == spot)

        # Club kit bar on left of tile.
        c.rect(cx, cy, cx + 1, cy + 3, fill = h_col)
        c.rect(cx, cy + 4, cx + 1, cy + 7, fill = a_col)

        if m["state"] == "pre":
            ko = format_local_kickoff(m["utc"], off_min)
            pair = m["home"] + "-" + m["away"]
            c.text(clip(c, pair, "4x5", 44), cx + 4, cy + 1, font = "4x5", color = GOLD if is_spot else INK)
            c.text(clip(c, ko[1], "4x5", 34), cx + col_w, cy + 1, font = "4x5", color = PROMO_GREEN, align = "right")
        else:
            score_line = m["home"] + " " + str(m["h_score"]) + "-" + str(m["a_score"]) + " " + m["away"]
            c.text(clip(c, score_line, "4x5", 58), cx + 4, cy + 1, font = "4x5", color = GOLD if is_spot else INK)
            st_lbl = m["clock"] if m["state"] == "in" else "FT"
            if st_lbl == "":
                st_lbl = "LIVE"
            c.text(clip(c, st_lbl, "4x5", 22), cx + col_w, cy + 1, font = "4x5", color = LIVE_RED if m["state"] == "in" else DIM, align = "right")


# ---------------------------------------------------------- page 3: results

def results(c, ctx):
    tracked_info = parse_tracked_teams(ctx)
    tracked = tracked_info[0]
    spot = resolve_spotlight(ctx, tracked)
    off_min = tz_offset_minutes(ctx)

    res = fetch_matches(ctx)
    if not res[1]:
        draw_fallback(c, OFFLINE, "OFFLINE", "RESULTS UNAVAILABLE", "RETRYING NEXT REFRESH")
        return

    matches = res[0]
    done_spot = [m for m in matches if m["state"] == "post" and (m["home"] == spot or m["away"] == spot)]
    done_tracked = [m for m in matches if m["state"] == "post" and match_involves(m, tracked)]
    done_any = [m for m in matches if m["state"] == "post"]

    pick = None
    if len(done_spot) > 0:
        pick = done_spot[len(done_spot) - 1]
    elif len(done_tracked) > 0:
        pick = done_tracked[len(done_tracked) - 1]
    elif len(done_any) > 0:
        pick = done_any[len(done_any) - 1]

    if pick == None:
        draw_fallback(c, EFL_SKY, "RESULT", "NO RECENT RESULTS", "CHECK BACK AFTER MATCHDAY", EFL_SKY)
        return

    # Color the badge W/D/L from spotlight's perspective when spotlight played.
    badge_txt = "FINAL"
    badge_col = EFL_SKY
    if pick["home"] == spot or pick["away"] == spot:
        my_sc = pick["h_score"] if pick["home"] == spot else pick["a_score"]
        op_sc = pick["a_score"] if pick["home"] == spot else pick["h_score"]
        if my_sc > op_sc:
            badge_txt = "WIN"
            badge_col = PROMO_GREEN
        elif my_sc < op_sc:
            badge_txt = "LOSS"
            badge_col = LIVE_RED
        else:
            badge_txt = "DRAW"
            badge_col = WARN_AMBER

    draw_match_detail(c, ctx, pick, badge_txt, badge_col, off_min)


# ------------------------------------------------------------ page 4: table

def zone_color(rank):
    if rank <= 2:
        return PROMO_GREEN
    if rank <= 6:
        return GOLD
    if rank >= 22:
        return LIVE_RED
    return SOFT


def table(c, ctx):
    tracked_info = parse_tracked_teams(ctx)
    tracked = tracked_info[0]
    show_all = tracked_info[1]
    spot = resolve_spotlight(ctx, tracked)

    res = fetch_standings()
    if not res[1]:
        draw_fallback(c, OFFLINE, "OFFLINE", "TABLE UNAVAILABLE", "RETRYING NEXT REFRESH")
        return

    rows = res[0]
    if len(rows) == 0:
        draw_fallback(c, EFL_SKY, "TABLE", "NO STANDINGS YET", "SEASON NOT STARTED", EFL_SKY)
        return

    # Choose 6 rows to display cleanly in two 3-row columns.
    picked = []
    if show_all:
        # Rotate through top 12 or show top 6 promotion/playoff race.
        picked = rows[:6]
    else:
        # Always include Top 2 (automatic promotion spots) + tracked clubs (spotlight first).
        spot_row = [r for r in rows if r["abbr"] == spot]
        for r in spot_row:
            picked.append(r)
        for r in rows:
            if r["abbr"] in tracked and r not in picked and len(picked) < 6:
                picked.append(r)
        for r in rows:
            if r not in picked and len(picked) < 6:
                picked.append(r)
        picked = sorted(picked, key = lambda r: r["rank"])

    c.clear()
    rail(c, PROMO_GREEN)
    nx = chip(c, "TABLE", PROMO_GREEN, X0 + 4, 0, "black")
    c.text("EFL CHAMPIONSHIP", nx + 1, 1, font = "4x5", color = EFL_SKY)
    c.text("PTS", X1, 1, font = "4x5", color = DIM, align = "right")
    c.hline(X0 + 4, 8, SW - 4, STRUCT)

    col_x = [X0 + 4, X0 + 91]
    col_w = 84
    c.vline(X0 + 89, 10, 21, STRUCT)

    for idx in range(len(picked)):
        r = picked[idx]
        col = idx // 3
        row = idx % 3
        cx = col_x[col]
        cy = 10 + row * 7
        is_tracked = (r["abbr"] in tracked and not show_all) or (r["abbr"] == spot)
        zcol = zone_color(r["rank"])

        if r["abbr"] == spot:
            c.rect(cx, cy, cx + col_w, cy + 6, fill = "#1A1E2A")

        # Rank in zone color (green=1-2 promo, gold=3-6 playoff, red=22-24 relegation).
        rk_s = fmt.pad(r["rank"], 2) if r["rank"] < 10 else str(r["rank"])
        c.text(rk_s, cx + 1, cy + 1, font = "4x5", color = zcol)

        # Club kit dot + abbreviation.
        ccol = club_info(r["abbr"])[2]
        c.rect(cx + 12, cy + 2, cx + 14, cy + 4, fill = ccol)
        c.text(r["abbr"], cx + 17, cy + 1, font = "4x5", color = GOLD if is_tracked else INK)

        # Goal difference + points right-aligned.
        gd_s = ("+" + str(r["gd"])) if r["gd"] > 0 else str(r["gd"])
        c.text(gd_s, cx + 62, cy + 1, font = "4x5", color = DIM, align = "right")
        c.text(str(r["pts"]), cx + col_w - 1, cy + 1, font = "4x5", color = INK if is_tracked else SOFT, align = "right")


def fetch_club_form(espn_id, abbr):
    if espn_id == "" or espn_id == "0":
        return []
    url = BASE + "site/v2/sports/soccer/eng.2/teams/" + str(espn_id) + "/schedule"
    r = http.get(url, ttl_seconds = 900)
    if r["status_code"] != 200 or r["json"] == None:
        return []
    evs = dig(r["json"], ["events"], [])
    done = []
    for ev in evs:
        comp = dig(ev, ["competitions", 0], {})
        st = str(dig(comp, ["status", "type", "state"], "")).lower()
        if st != "post":
            continue
        comps = dig(comp, ["competitors"], [])
        if len(comps) < 2:
            continue
        my_sc = -1
        op_sc = -1
        for item in comps:
            ab = str(dig(item, ["team", "abbreviation"], "")).upper()
            sc_obj = dig(item, ["score"], 0)
            sc = to_int(dig(sc_obj, ["value"], sc_obj) if type(sc_obj) == "dict" else sc_obj, 0)
            if ab == abbr:
                my_sc = sc
            else:
                op_sc = sc
        if my_sc >= 0 and op_sc >= 0:
            res = "W" if my_sc > op_sc else ("L" if my_sc < op_sc else "D")
            done.append([parse_iso_utc_minutes(dig(ev, ["date"], "")), res])
    done = sorted(done, key = lambda x: x[0])
    form = [x[1] for x in done]
    if len(form) > 5:
        form = form[len(form) - 5:]
    return form


# ------------------------------------------------------------- page 5: club

def club(c, ctx):
    tracked_info = parse_tracked_teams(ctx)
    tracked = tracked_info[0]
    spot = resolve_spotlight(ctx, tracked)
    info = club_info(spot)
    off_min = tz_offset_minutes(ctx)

    st_res = fetch_standings()
    m_res = fetch_matches(ctx)

    if not st_res[1] and not m_res[1]:
        draw_fallback(c, OFFLINE, "OFFLINE", info[1], "FEED UNAVAILABLE")
        return

    row = None
    if st_res[1]:
        for r in st_res[0]:
            if r["abbr"] == spot:
                row = r
                break

    # Pull full 5-match form from season schedule (falls back to current month).
    form = fetch_club_form(info[0], spot)
    next_m = None
    if m_res[1]:
        club_ms = [m for m in m_res[0] if m["home"] == spot or m["away"] == spot]
        for m in club_ms:
            if m["state"] == "post" and len(form) == 0:
                my_sc = m["h_score"] if m["home"] == spot else m["a_score"]
                op_sc = m["a_score"] if m["home"] == spot else m["h_score"]
                if my_sc > op_sc:
                    form.append("W")
                elif my_sc < op_sc:
                    form.append("L")
                else:
                    form.append("D")
            elif m["state"] == "pre" and next_m == None:
                next_m = m
        if len(form) > 5:
            form = form[len(form) - 5:]

    accent = info[2]
    c.clear()
    rail(c, accent)

    # Left: 24x24 hero pixel-art club crest!
    draw_crest(c, spot, X0 + 5, 4, hero = True)

    # Center: Club name, rank/zone badge, record, points & GD.
    cx = X0 + 34
    c.text(clip(c, info[1], "5x7", 62), cx, 2, font = "5x7", color = accent)

    if row != None:
        rk = row["rank"]
        zcol = zone_color(rk)
        ztag = "PROMO" if rk <= 2 else ("PLAYOFF" if rk <= 6 else ("RELEG" if rk >= 22 else "EFL"))
        c.badge("#" + str(rk) + " " + ztag, cx, 11, color = "black", bg = zcol, font = "4x5")
        rec = str(row["w"]) + "W-" + str(row["d"]) + "D-" + str(row["l"]) + "L"
        gd_s = ("+" + str(row["gd"])) if row["gd"] > 0 else str(row["gd"])
        c.text(clip(c, rec, "4x5", 50), cx, 20, font = "4x5", color = INK)
        c.text(clip(c, str(row["pts"]) + " PTS  GD " + gd_s, "4x5", 76), cx, 26, font = "4x5", color = SOFT)
    else:
        c.text("EFL CHAMPIONSHIP", cx, 13, font = "4x5", color = EFL_SKY)

    # Right: Recent form dots + next match.
    div_x = X0 + 114
    rx = div_x + 4
    rw = X1 - rx + 1
    c.vline(div_x, 3, 26, STRUCT)

    c.text("FORM", rx, 2, font = "4x5", color = DIM)
    if len(form) == 0:
        c.text("---", rx, 9, font = "4x5", color = DIM)
    else:
        fx = rx
        for ch in form:
            fcol = PROMO_GREEN if ch == "W" else (LIVE_RED if ch == "L" else WARN_AMBER)
            c.rect(fx, 9, fx + 7, 15, fill = fcol)
            c.text(ch, fx + 2, 10, font = "4x5", color = "black")
            fx = fx + 9

    if next_m != None:
        opp = next_m["away"] if next_m["home"] == spot else next_m["home"]
        ha = "VS " if next_m["home"] == spot else "@ "
        ko = format_local_kickoff(next_m["utc"], off_min)
        c.text(clip(c, ha + opp, "4x5", rw), rx, 19, font = "4x5", color = INK)
        c.text(clip(c, ko[2], "4x5", rw), rx, 26, font = "4x5", color = PROMO_GREEN)
    else:
        c.text("NEXT: TBD", rx, 20, font = "4x5", color = DIM)
