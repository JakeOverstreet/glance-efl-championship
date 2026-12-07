"""Generate crisp, LED-matrix-optimized 16x16 and 26x26 PNG club crests for all
24 EFL Championship teams from ESPN's public team-logo CDN.

Design rules applied for physical Glance LED panels (pure #000000 black ground):
  1. Prefer ESPN's `500-dark` crest variant when available (lightened outlines
     for dark backgrounds), falling back to `500`.
  2. Trim transparent margins so every crest fills its target pixel budget.
  3. Preserve aspect ratio centered inside exact 16x16 and 26x26 canvases.
  4. Apply crisp binary alpha thresholding (0 or 255 — zero semi-transparent
     edge haze, matching GDN pixel-art guidelines).
  5. Boost saturation/contrast slightly for LED vibrancy, and add a subtle 1px
     light-slate keyline ONLY around opaque edge pixels that would otherwise
     disappear into #000000 black (e.g., dark navy or black crests).
"""
from __future__ import annotations

import io
import json
import urllib.request
from pathlib import Path
from PIL import Image, ImageEnhance

ROOT = Path(__file__).resolve().parent.parent
ASSETS_DIR = ROOT / "apps" / "efl-championship" / "assets"
TEAM_LIST_URL = "https://site.api.espn.com/apis/site/v2/sports/soccer/eng.2/teams"

# Per-club LED readability refinements (verified via 24-club black-ground visual audit):
# - QPR: ESPN's PNG leaves the crest's white interior transparent, so the thin
#   blue linework vanishes on black LED; filling the interior circle with white
#   restores QPR's authentic white-and-royal-blue roundel.
# - PNE, BOL, MIL, POR, BIR: Dark navy elements dim heavily on RGB LEDs; lift
#   navy blues for crisp visibility against #000000 without muddy gray halos.
WHITE_INTERIOR_CIRCLE = {"QPR"}
NAVY_LIFT_CLUBS = {"PNE", "BOL", "MIL", "POR", "BIR"}


def fetch_bytes(url: str) -> bytes | None:
    try:
        req = urllib.request.Request(url, headers={"User-Agent": "glance-efl-championship/0.2"})
        with urllib.request.urlopen(req, timeout=15) as r:
            if r.status == 200:
                return r.read()
    except Exception:
        return None
    return None


def mean_luma(im: Image.Image) -> float:
    rgba = im.convert("RGBA")
    px = rgba.load()
    w, h = rgba.size
    tot = 0.0
    cnt = 0
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a >= 96:
                tot += 0.2126 * r + 0.7152 * g + 0.0722 * b
                cnt += 1
    return (tot / cnt) if cnt else 0.0


def trim_alpha(im: Image.Image, thresh: int = 20) -> Image.Image:
    rgba = im.convert("RGBA")
    alpha = rgba.getchannel("A")
    mask = alpha.point(lambda p: 255 if p > thresh else 0)
    bbox = mask.getbbox()
    return rgba.crop(bbox) if bbox else rgba


def fill_white_roundel(raw: Image.Image) -> Image.Image:
    """For roundel crests like QPR whose white interior is transparent in ESPN's
    PNG, place a crisp white circular backing slightly inset inside the outer ring."""
    from PIL import ImageDraw

    trimmed = trim_alpha(raw)
    w, h = trimmed.size
    bg = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(bg)
    inset = max(2, int(min(w, h) * 0.03))
    draw.ellipse([inset, inset, w - 1 - inset, h - 1 - inset], fill=(245, 248, 255, 255))
    return Image.alpha_composite(bg, trimmed)


def lift_dark_navy(im: Image.Image) -> Image.Image:
    """Lift dark navy blue pixels so they glow cleanly on a pure black LED matrix."""
    out = im.copy()
    px = out.load()
    w, h = out.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 255:
                luma = 0.2126 * r + 0.7152 * g + 0.0722 * b
                if b >= r and b >= g and luma < 95:
                    # Brighten dark navy -> vivid royal blue for LED legibility.
                    nr = min(255, int(r * 1.4 + 28))
                    ng = min(255, int(g * 1.6 + 68))
                    nb = min(255, int(b * 1.7 + 120))
                    px[x, y] = (nr, ng, nb, 255)
    return out


def to_led_crest(
    raw: Image.Image,
    size: int,
    add_keyline: bool = False,
    white_roundel: bool = False,
    navy_lift: bool = False,
) -> Image.Image:
    if white_roundel:
        raw = fill_white_roundel(raw)
    trimmed = trim_alpha(raw)
    tw, th = trimmed.size
    # Leave 1px margin only if we will add a dark-crest keyline so it never clips.
    inner = (size - 2) if add_keyline else size
    scale = min(inner / tw, inner / th)
    nw = max(1, int(round(tw * scale)))
    nh = max(1, int(round(th * scale)))

    # Premultiply alpha before Lanczos resize to eliminate dark halo fringes.
    rgba = trimmed.convert("RGBA")
    r_ch, g_ch, b_ch, a_ch = rgba.split()
    rgb_pre = Image.merge("RGB", (
        Image.composite(r_ch, Image.new("L", rgba.size, 0), a_ch),
        Image.composite(g_ch, Image.new("L", rgba.size, 0), a_ch),
        Image.composite(b_ch, Image.new("L", rgba.size, 0), a_ch),
    ))
    rgb_sm = rgb_pre.resize((nw, nh), Image.Resampling.LANCZOS)
    a_sm = a_ch.resize((nw, nh), Image.Resampling.LANCZOS)

    # Un-premultiply RGB where alpha is solid enough, then apply hard binary alpha.
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    ox = (size - nw) // 2
    oy = (size - nh) // 2

    rgb_px = rgb_sm.load()
    a_px = a_sm.load()
    out_px = out.load()

    alpha_cut = 88 if size <= 16 else 96
    for y in range(nh):
        for x in range(nw):
            a = a_px[x, y]
            if a < alpha_cut:
                continue
            r, g, b = rgb_px[x, y]
            if a < 255:
                r = min(255, int(round(r * 255.0 / a)))
                g = min(255, int(round(g * 255.0 / a)))
                b = min(255, int(round(b * 255.0 / a)))
            out_px[ox + x, oy + y] = (r, g, b, 255)

    # Mild LED vibrancy boost on RGB channels while preserving binary alpha.
    alpha_final = out.getchannel("A")
    rgb_final = out.convert("RGB")
    rgb_final = ImageEnhance.Color(rgb_final).enhance(1.18)
    rgb_final = ImageEnhance.Contrast(rgb_final).enhance(1.08)
    out = Image.merge("RGBA", (*rgb_final.split(), alpha_final))

    if navy_lift:
        out = lift_dark_navy(out)

    # If the crest's perimeter pixels are very dark (so they vanish into black LED),
    # draw a 1px crisp dark-silver outline around only dark border pixels.
    if add_keyline:
        px = out.load()
        to_outline = []
        for y in range(size):
            for x in range(size):
                if px[x, y][3] != 0:
                    continue
                # Check 4-neighbors for dark opaque pixels.
                dark_neighbor = False
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < size and 0 <= ny < size:
                        nr, ng, nb, na = px[nx, ny]
                        if na == 255 and (0.2126 * nr + 0.7152 * ng + 0.0722 * nb) < 90:
                            dark_neighbor = True
                            break
                if dark_neighbor:
                    to_outline.append((x, y))
        for x, y in to_outline:
            px[x, y] = (155, 168, 190, 255)

    return out


def build_all(audit_sheet_path: Path | None = None) -> list[str]:
    ASSETS_DIR.mkdir(parents=True, exist_ok=True)
    req = urllib.request.Request(TEAM_LIST_URL, headers={"User-Agent": "glance-efl-championship/0.2"})
    data = json.loads(urllib.request.urlopen(req, timeout=15).read())
    teams = sorted(
        (item["team"] for item in data["sports"][0]["leagues"][0]["teams"]),
        key=lambda t: t["abbreviation"],
    )

    generated = []
    audit_items = []
    for t in teams:
        abbr = t["abbreviation"].upper()
        tid = t["id"]
        dark_url = f"https://a.espncdn.com/i/teamlogos/soccer/500-dark/{tid}.png"
        def_url = f"https://a.espncdn.com/i/teamlogos/soccer/500/{tid}.png"

        raw_dark = fetch_bytes(dark_url)
        raw_def = fetch_bytes(def_url)

        im_dark = Image.open(io.BytesIO(raw_dark)).convert("RGBA") if raw_dark else None
        im_def = Image.open(io.BytesIO(raw_def)).convert("RGBA") if raw_def else None

        # Choose whichever source variant has better visibility on pure black!
        if im_dark is not None and im_def is not None:
            ld = mean_luma(im_dark)
            lf = mean_luma(im_def)
            if ld >= lf:
                chosen = im_dark
                src_tag = f"dark({ld:.0f}>={lf:.0f})"
            else:
                chosen = im_def
                src_tag = f"default({lf:.0f}>{ld:.0f})"
        else:
            chosen = im_dark or im_def
            src_tag = "fallback"

        if chosen is None:
            raise RuntimeError(f"Failed to download ESPN crest for {abbr} (id={tid})")

        luma = mean_luma(chosen)
        use_roundel = abbr in WHITE_INTERIOR_CIRCLE
        use_navy = abbr in NAVY_LIFT_CLUBS
        needs_keyline = (luma < 72.0) and not use_navy and not use_roundel

        im16 = to_led_crest(chosen, 16, add_keyline=needs_keyline, white_roundel=use_roundel, navy_lift=use_navy)
        im26 = to_led_crest(chosen, 26, add_keyline=needs_keyline, white_roundel=use_roundel, navy_lift=use_navy)

        f16 = f"{abbr}16.png"
        f26 = f"{abbr}26.png"
        im16.save(ASSETS_DIR / f16, optimize=True)
        im26.save(ASSETS_DIR / f26, optimize=True)
        generated.extend([f16, f26])
        audit_items.append((abbr, im16, im26, src_tag, luma, needs_keyline))
        print(f"  {abbr:4s} id={tid:4s} src={src_tag:18s} luma={luma:5.1f} keyline={str(needs_keyline):5s} -> {f16}, {f26}")

    if audit_sheet_path is not None:
        from PIL import ImageDraw

        cols = 6
        rows = (len(audit_items) + cols - 1) // cols
        cell_w, cell_h = 200, 146
        sheet = Image.new("RGB", (cols * cell_w, rows * cell_h), (0, 0, 0))
        draw = ImageDraw.Draw(sheet)
        for idx, (abbr, im16, im26, src_tag, luma, kl) in enumerate(audit_items):
            r, c = divmod(idx, cols)
            x0, y0 = c * cell_w, r * cell_h
            draw.rectangle([x0 + 2, y0 + 2, x0 + cell_w - 3, y0 + cell_h - 3], outline=(32, 38, 52))
            draw.text((x0 + 10, y0 + 8), f"{abbr}  L={luma:.0f}" + (" [K]" if kl else ""), fill=(220, 228, 240))
            big26 = im26.resize((26 * 4, 26 * 4), Image.Resampling.NEAREST)
            big16 = im16.resize((16 * 4, 16 * 4), Image.Resampling.NEAREST)
            sheet.paste(big26, (x0 + 10, y0 + 28), big26)
            sheet.paste(big16, (x0 + 124, y0 + 48), big16)
        audit_sheet_path.parent.mkdir(parents=True, exist_ok=True)
        sheet.save(audit_sheet_path)
        print("Saved 24-club crest audit sheet ->", audit_sheet_path)

    return generated


if __name__ == "__main__":
    audit = ROOT / "build" / "crest_audit_24.png"
    files = build_all(audit)
    print(f"Generated {len(files)} crest PNGs in {ASSETS_DIR}")
