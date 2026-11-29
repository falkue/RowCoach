#!/usr/bin/env python3
"""Mockups v2 „Kennzahlen“ nach den Gutachten (docs/design/metriken-ux-review.md, -medizin-review.md,
-sport-review.md) und docs/metriken/BENCHMARKS.md.

Änderungen gegenüber v1: je Screen eine Hauptaussage oben, höchstens drei Kacheln, Ansicht je Fahrtyp (Grundlage /
Intervalle), Diagramme je Gerät neu gezeichnet (keine verkleinerten SVGs), konsistente Beispieldaten aus EINER
Zonenfunktion, Begriffe „Leistung je Herzschlag“ (J), „Puls-Drift“, „Trainingsstand / Ermüdung / Frische“,
Leistungskurve mit 2000-m-Prognose, „Bereit für den Test?“, Erholungspuls nur nach harter Belastung, fester
Sicherheitshinweis, Altersvergleich nur als altersbereinigte Leistung (Fair 2025) und Band.

Aufruf: python3 design/metriken/build_mockups_v3.py   → design/metriken/v3/ (Runde-2-Befunde eingearbeitet) *.html, *-ipad.png, *-iphone.png
"""
import math
import random
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = Path(__file__).resolve().parent / "v3"
FONT_DISPLAY = ROOT / "App/RowCoach/Resources/Fonts/ArchivoExpandedDisplay-Italic.ttf"
FONT_TEXT = Path("/home/falkue/.local/share/fonts/firn/Inter.ttf")

C = dict(bg="#080F1A", card="#121A29", raised="#1C2638", stroke="rgba(255,255,255,0.07)", text="#FFFFFF",
         text2="rgba(255,255,255,0.68)", text3="rgba(255,255,255,0.45)", accent="#FFD60A", link="#9AA8FF",
         brand="#2340FF", ok="#4DD973", warn="#FACC40", bad="#F24D4D",
         z1="#8CA6BF", z2="#4DA6F2", z3="#4DCC73", z4="#FAA633", z5="#F24D4D",
         power="#E8ECF4", hr="#FF7A9A", easy="#4DA6F2", mid="#4DCC73", hard="#FAA633")

# ---------------------------------------------------------------- Profil und eine Zonenfunktion
T = 121.0          # Schwelle W
HRMAX, HRREST = 170, 48


def power_zone3(w):
    """locker < 75 % T, mittel 75–95 %, hart > 95 % (3 Bereiche nach Leistung, Sport-Review Nr. 4)"""
    p = w / T
    return "locker" if p < 0.75 else ("mittel" if p <= 0.95 else "hart")


def hr_zone(bpm):
    """Concept2 % HFmax: 1 <60, 2 60–70, 3 70–80, 4 80–90, 5 >90"""
    p = bpm / HRMAX
    return 1 if p < 0.6 else 2 if p < 0.7 else 3 if p < 0.8 else 4 if p < 0.9 else 5


random.seed(11)


def pace_s(w):
    """Concept2: W = 2,80 / (s/m)^3 → s/500 m"""
    return 500 * (2.80 / w) ** (1 / 3)


def fmt_pace(sec, tenths=False):
    m, r = divmod(sec, 60)
    return f"{int(m)}:{r:04.1f}".replace(".", ",") if tenths else f"{int(m)}:{int(round(r)):02d}"


def fmt_time(sec):
    m, r = divmod(int(round(sec)), 60)
    return f"{m}:{r:02d}"


# ---------------------------------------------------------------- SVG-Helfer (Breite je Gerät, Schrift fest)
def P(points):
    return " ".join(("M" if i == 0 else "L") + f"{x:.1f},{y:.1f}" for i, (x, y) in enumerate(points))


def T_(x, y, s, size=13, col=None, anchor="start", weight=400):
    return (f'<text x="{x:.1f}" y="{y:.1f}" fill="{col or C["text2"]}" font-size="{size}" '
            f'text-anchor="{anchor}" font-weight="{weight}">{s}</text>')


def svg(w, h, body):
    return f'<svg viewBox="0 0 {w} {h}" width="{w}" height="{h}" style="max-width:100%;height:auto">{body}</svg>'


# ---------------------------------------------------------------- Beispielfahrt Grundlage (konsistent)
def base_ride():
    """60 min Grundlage: 84 W (69 % T, locker), Puls 112 → 117 (Zone 2), Einrudern 10 min, keine Pause."""
    random.seed(21)
    secs = 60 * 60
    pw, hr = [], []
    for i in range(secs):
        m = i / 60
        p = 60 + 24 * min(1, m / 10) + random.gauss(0, 3)
        pw.append(p)
        h = 95 + 17 * (1 - math.exp(-i / 240)) + 5 * max(0, (m - 10) / 50) + random.gauss(0, 0.8)
        hr.append(h)
    seg = range(10 * 60, secs)            # ausgewertet: ab Minute 10
    half = (seg.start + seg.stop) // 2
    ef1 = sum(pw[i] for i in range(seg.start, half)) / sum(hr[i] for i in range(seg.start, half))
    ef2 = sum(pw[i] for i in range(half, seg.stop)) / sum(hr[i] for i in range(half, seg.stop))
    drift = (ef1 - ef2) / ef1 * 100
    avg_p = sum(pw[i] for i in seg) / len(seg)
    avg_h = sum(hr[i] for i in seg) / len(seg)
    joule = avg_p * 60 / avg_h
    dist = sum(500 / pace_s(max(p, 10)) for p in pw)
    return dict(pw=pw, hr=hr, seg=seg, half=half, drift=drift, avg_p=avg_p, avg_h=avg_h, joule=joule, dist=dist,
                load=round(1.0 * (avg_p / T) ** 2 * 100))


def base_chart(r, w, h, compact):
    pad_l, pad_r, pad_t, pad_b = (48, 56, 18, 30) if not compact else (46, 52, 16, 28)
    iw, ih = w - pad_l - pad_r, h - pad_t - pad_b
    n = len(r["pw"])
    def sx(i): return pad_l + iw * i / (n - 1)
    def sp(v): return pad_t + ih * (1 - v / 120)
    def sh(v): return pad_t + ih * (1 - (v - 80) / 60)
    def smooth(a, k=30):
        out, acc = [], 0
        for i in range(len(a)):
            lo = max(0, i - k); hi = min(len(a), i + k + 1)
            out.append(sum(a[lo:hi]) / (hi - lo))
        return out
    step = 15
    pws, hrs = smooth(r["pw"])[::step], smooth(r["hr"])[::step]
    b = []
    x0, x1, xm = sx(r["seg"].start), sx(r["seg"].stop - 1), sx(r["half"])
    b.append(f'<rect x="{pad_l}" y="{pad_t}" width="{x0 - pad_l}" height="{ih}" fill="rgba(255,255,255,0.04)"/>')
    b.append(T_((pad_l + x0) / 2, pad_t + 16, "Einrudern", 12, C["text3"], "middle"))
    b.append(f'<line x1="{xm}" x2="{xm}" y1="{pad_t}" y2="{pad_t + ih}" stroke="{C["text3"]}" stroke-dasharray="3 4"/>')
    for v in (40, 80):
        b.append(f'<line x1="{pad_l}" x2="{w - pad_r}" y1="{sp(v)}" y2="{sp(v)}" stroke="rgba(255,255,255,0.06)"/>')
        b.append(T_(pad_l - 6, sp(v) + 4, f"{v} W", 12, C["power"], "end"))
    for v in (100, 120):
        b.append(T_(w - pad_r + 6, sh(v) + 4, f"{v}/min", 12, C["hr"]))
    b.append(f'<path d="{P([(sx(i * step), sp(v)) for i, v in enumerate(pws)])}" fill="none" stroke="{C["power"]}" stroke-width="2"/>')
    b.append(f'<path d="{P([(sx(i * step), sh(v)) for i, v in enumerate(hrs)])}" fill="none" stroke="{C["hr"]}" stroke-width="2.5"/>')
    for m in (0, 15, 30, 45, 60):
        b.append(T_(pad_l + iw * m / 60, h - 8, f"{m} min" if m == 0 else f"{m}", 12, C["text3"], "start" if m == 0 else ("end" if m == 60 else "middle")))
    return svg(w, h, "".join(b))


def three_bar(shares, labels=("locker", "mittel", "hart"), cols=(C["easy"], C["mid"], C["hard"])):
    segs = "".join(f'<div style="flex:{s};background:{c}"></div>' for s, c in zip(shares, cols) if s > 0)
    legend = "".join(f'<span class="lg"><i style="background:{c}"></i>{l}&nbsp;{s}&nbsp;%</span>'
                     for s, c, l in zip(shares, cols, labels))
    return f'<div class="zbar">{segs}</div><div class="legend">{legend}</div>'


# ---------------------------------------------------------------- Intervalle
INTERVALS = [(w, fmt_pace(pace_s(w), True), r, h) for w, r, h in
             ((148, 26, 151), (147, 26, 155), (145, 27, 157), (141, 27, 159))]
HISTORY = [("15.11.", 139), ("22.11.", 142), ("heute", 145)]   # Schnitt Watt derselben Einheit


def interval_compare(w, h):
    pad_l, pad_b, pad_t = 44, 30, 16
    bw = (w - pad_l - 10) / len(HISTORY)
    b = []
    for v in (50, 100, 150):
        y = pad_t + (h - pad_b - pad_t) * (1 - v / 170)
        b.append(f'<line x1="{pad_l}" x2="{w - 10}" y1="{y}" y2="{y}" stroke="rgba(255,255,255,0.06)"/>')
        b.append(T_(pad_l - 6, y + 4, f"{v} W", 12, C["text3"], "end"))
    for i, (d, v) in enumerate(HISTORY):
        hh = (h - pad_b - pad_t) * v / 170
        x = pad_l + i * bw + bw * 0.25
        y = h - pad_b - hh
        col = C["accent"] if d == "heute" else C["text3"]
        b.append(f'<rect x="{x}" y="{y}" width="{bw * 0.5}" height="{hh}" rx="5" fill="{col}" opacity="{1 if d == "heute" else 0.55}"/>')
        b.append(T_(x + bw * 0.25, y - 6, f"{v}", 14, C["text"], "middle", 600))
        b.append(T_(x + bw * 0.25, h - 8, d, 13, C["text3"], "middle"))
    return svg(w, h, "".join(b))


# ---------------------------------------------------------------- Verlauf
CURVE_D = [10, 30, 60, 120, 240, 600, 1200, 1800, 3600]
CURVE_NOW = [290, 228, 196, 172, 150, 133, 124, 119, 108]


def curve_power(d):
    """log-lineare Interpolation der Leistungskurve"""
    for (d0, p0), (d1, p1) in zip(zip(CURVE_D, CURVE_NOW), zip(CURVE_D[1:], CURVE_NOW[1:])):
        if d0 <= d <= d1:
            f = (math.log(d) - math.log(d0)) / (math.log(d1) - math.log(d0))
            return p0 + (p1 - p0) * f
    return CURVE_NOW[-1]


def predict_2k():
    """Dauer t mit 2000 m = t · Geschwindigkeit(Leistungskurve(t)) – Fixpunkt"""
    t = 540.0
    for _ in range(50):
        v = 500 / pace_s(curve_power(t))
        t = 2000 / v
    return t, curve_power(t)


PRED2K = predict_2k()
PRED_LO, PRED_HI = PRED2K[0] * 0.95, PRED2K[0] * 1.05


def power_curve(w, h, compact):
    """Beste mittlere Leistung 10 s … 60 min (log-x), Bestwerte 3 Monate gegen Vorjahr gleicher Zeitraum."""
    pad_l, pad_r, pad_t, pad_b = 44, 14, 16, 30
    iw, ih = w - pad_l - pad_r, h - pad_t - pad_b
    durs = [10, 30, 60, 120, 240, 600, 1200, 1800, 3600]
    labs = ["10 s", "30 s", "1 min", "2 min", "4 min", "10 min", "20 min", "30 min", "60 min"]
    now = [290, 228, 196, 172, 150, 133, 124, 119, 108]
    prev = [275, 214, 184, 163, 143, 128, 118, 112, 101]
    def sx(d): return pad_l + iw * (math.log(d) - math.log(10)) / (math.log(3600) - math.log(10))
    def sy(v): return pad_t + ih * (1 - (v - 80) / 230)
    b = []
    for v in (100, 150, 200, 250, 300):
        b.append(f'<line x1="{pad_l}" x2="{w - pad_r}" y1="{sy(v)}" y2="{sy(v)}" stroke="rgba(255,255,255,0.06)"/>')
        b.append(T_(pad_l - 6, sy(v) + 4, f"{v}", 12, C["text3"], "end"))
    b.append(f'<line x1="{pad_l}" x2="{w - pad_r}" y1="{sy(T)}" y2="{sy(T)}" stroke="{C["text2"]}" stroke-dasharray="5 5" opacity="0.7"/>')
    b.append(T_(pad_l + 6, sy(T) + 16, "Schwelle 121 W", 12, C["text2"]))
    b.append(f'<path d="{P([(sx(d), sy(v)) for d, v in zip(durs, prev)])}" fill="none" stroke="{C["text3"]}" stroke-width="2" stroke-dasharray="2 4"/>')
    b.append(f'<path d="{P([(sx(d), sy(v)) for d, v in zip(durs, now)])}" fill="none" stroke="{C["power"]}" stroke-width="3"/>')
    for d, v in zip(durs, now):
        b.append(f'<circle cx="{sx(d)}" cy="{sy(v)}" r="4" fill="{C["power"]}"/>')
    sel = [0, 2, 5, 8] if compact else [0, 1, 2, 3, 4, 5, 6, 8]
    for i in sel:
        b.append(T_(sx(durs[i]), h - 8, labs[i], 12, C["text3"], "start" if i == 0 else ("end" if i == len(durs) - 1 else "middle")))
    x2k = sx(PRED2K[0])
    b.append(f'<line x1="{x2k}" x2="{x2k}" y1="{pad_t}" y2="{pad_t + ih}" stroke="{C["text3"]}" stroke-dasharray="2 3"/>')
    b.append(T_(x2k + 5, pad_t + 14, "2000 m", 12, C["text2"]))
    return svg(w, h, "".join(b))


def freshness(w, h, compact):
    """Trainingsstand (Linie), Ermüdung (Linie gestrichelt), Frische als Band mit Skala müde/im Training/frisch."""
    pad_l, pad_r, pad_t, pad_b = 40, 14, 14, 30
    iw, ih = w - pad_l - pad_r, h - pad_t - pad_b
    days = 90
    random.seed(5)
    load = []
    for d in range(days):
        l = [45, 0, 62, 28, 0, 78, 36][d % 7] * (0.75 + 0.35 * d / days)
        if 56 <= d < 63: l *= 0.5
        load.append(max(0, l + random.uniform(-6, 6)) if l else 0)
    ctl = atl = 30.0; cs, as_ = [], []
    for l in load:
        ctl += (l - ctl) / 42; atl += (l - atl) / 7; cs.append(ctl); as_.append(atl)
    def sx(i): return pad_l + iw * i / (days - 1)
    def sy(v): return pad_t + ih * (1 - (v - 10) / 50)
    b = []
    for v in (20, 40, 60):
        b.append(f'<line x1="{pad_l}" x2="{w - pad_r}" y1="{sy(v)}" y2="{sy(v)}" stroke="rgba(255,255,255,0.06)"/>')
        b.append(T_(pad_l - 6, sy(v) + 4, f"{v}", 12, C["text3"], "end"))
    b.append(f'<path d="{P([(sx(i), sy(v)) for i, v in enumerate(cs)])}" fill="none" stroke="{C["power"]}" stroke-width="3"/>')
    b.append(f'<path d="{P([(sx(i), sy(v)) for i, v in enumerate(as_)])}" fill="none" stroke="{C["text2"]}" stroke-width="1.5" stroke-dasharray="4 3"/>')
    for i, lab in ((0, "Sep"), (30, "Okt"), (61, "Nov"), (days - 1, "heute")):
        b.append(T_(sx(i), h - 8, lab, 12, C["text3"], "end" if i == days - 1 else "middle"))
    return svg(w, h, "".join(b)), round(cs[-1]), round(as_[-1]), round(cs[-1] - as_[-1]), round(cs[-1] - cs[-8], 1)


def scale(value, lo=-30, hi=25):
    """Skala müde · im Training · frisch mit Markierung"""
    pos = (min(max(value, lo), hi) - lo) / (hi - lo) * 100
    return f'''<div class="scale"><div class="seg s1">müde</div><div class="seg s2">im Training</div><div class="seg s3">frisch</div>
      <div class="mark" style="left:{pos:.0f}%"></div></div>'''


def weekly_points(w, h, compact):
    weeks = 13
    pad_l, pad_b, pad_t = 40, 30, 12
    bw = (w - pad_l - 10) / weeks
    random.seed(9)
    b = []
    for v in (100, 200, 300):
        y = pad_t + (h - pad_b - pad_t) * (1 - v / 340)
        b.append(f'<line x1="{pad_l}" x2="{w - 10}" y1="{y}" y2="{y}" stroke="rgba(255,255,255,0.06)"/>')
        b.append(T_(pad_l - 6, y + 4, f"{v}", 12, C["text3"], "end"))
    for i in range(weeks):
        parts = [random.uniform(110, 170), random.uniform(15, 40), random.uniform(25, 60)]
        if i == 8: parts = [p * 0.5 for p in parts]
        y = h - pad_b
        for p, c in zip(parts, (C["easy"], C["mid"], C["hard"])):
            hh = (h - pad_b - pad_t) * p / 340
            y -= hh
            b.append(f'<rect x="{pad_l + i * bw + bw * 0.18}" y="{y}" width="{bw * 0.64}" height="{hh}" fill="{c}"/>')
        if i == weeks - 1:
            b.append(f'<rect x="{pad_l + i * bw + bw * 0.1}" y="{y - 4}" width="{bw * 0.8}" height="{h - pad_b - y + 8}" fill="none" stroke="{C["accent"]}" stroke-width="2" rx="4"/>')
        step = 3 if compact else 2
        if i % step == 0 or i == weeks - 1:
            b.append(T_(pad_l + i * bw + bw / 2, h - 8, "jetzt" if i == weeks - 1 else f"KW {36 + i}", 12, C["text3"], "middle"))
    return svg(w, h, "".join(b))


def trend(w, h, values, lo, hi, color, fmt, good=None):
    pad_l, pad_r, pad_t, pad_b = 44, 12, 12, 26
    iw, ih = w - pad_l - pad_r, h - pad_t - pad_b
    n = len(values)
    def sx(i): return pad_l + iw * i / (n - 1)
    def sy(v): return pad_t + ih * (1 - (v - lo) / (hi - lo))
    b = []
    for v in (lo, (lo + hi) / 2, hi):
        b.append(f'<line x1="{pad_l}" x2="{w - pad_r}" y1="{sy(v)}" y2="{sy(v)}" stroke="rgba(255,255,255,0.06)"/>')
        b.append(T_(pad_l - 6, sy(v) + 4, fmt(v), 12, C["text3"], "end"))
    if good is not None:
        b.append(f'<line x1="{pad_l}" x2="{w - pad_r}" y1="{sy(good)}" y2="{sy(good)}" stroke="{C["ok"]}" stroke-dasharray="4 4"/>')
    mx = (n - 1) / 2; my = sum(values) / n
    k = sum((i - mx) * (v - my) for i, v in enumerate(values)) / sum((i - mx) ** 2 for i in range(n))
    a = my - k * mx
    b.append(f'<line x1="{sx(0)}" y1="{sy(a)}" x2="{sx(n - 1)}" y2="{sy(a + k * (n - 1))}" stroke="{color}" stroke-width="3"/>')
    for i, v in enumerate(values):
        b.append(f'<circle cx="{sx(i)}" cy="{sy(v)}" r="4.5" fill="{color}" opacity="0.55"/>')
    b.append(T_(pad_l, h - 6, "vor 3 Monaten", 12, C["text3"]))
    b.append(T_(w - pad_r, h - 6, "heute", 12, C["text3"], "end"))
    return svg(w, h, "".join(b))


# ---------------------------------------------------------------- Bausteine
def chip(text, kind):
    sym = {"ok": "✓", "warn": "!", "info": "•", "na": "–"}[kind]
    col = {"ok": C["ok"], "warn": C["warn"], "info": C["text2"], "na": C["text3"]}[kind]
    return f'<span class="chip" style="color:{col};border-color:{col}">{sym}&nbsp;{text}</span>'


def tile(title, value, unit, note, rating=""):
    return f'''<div class="card tile tap"><div class="ct">{title}<span class="chev">›</span></div>
      <div class="val">{value}<span class="unit">{unit}</span></div><div class="note">{note}</div>{rating}</div>'''


def card(title, body, info=None, tap=False, cls=""):
    i = f'<div class="info">{info}</div>' if info else ""
    chev = '<span class="chev">›</span>' if tap else ""
    return f'<div class="card {cls} {"tap" if tap else ""}"><div class="ct">{title}{chev}</div>{body}{i}</div>'


def row(label, value, tap=True):
    return f'<div class="row"><span>{label}</span><span><b>{value}</b>{"<span class=chev>›</span>" if tap else ""}</span></div>'


SAFETY_SHORT = "Trainingshilfe, keine medizinische Auswertung. Bei Brustschmerz, Atemnot, Herzstolpern oder Schwindel: Training abbrechen, ärztlich abklären; bei anhaltendem Brustschmerz Notruf 144 / 112."
SAFETY = ("Kennzahlen sind Trainingshilfen, keine medizinische Auswertung. Brich das Training ab und lass dich "
          "ärztlich untersuchen bei Brustschmerz, Atemnot, die nicht zur Belastung passt, Herzstolpern, Schwindel "
          "oder Ohnmachtsgefühl. Bei anhaltendem Brustschmerz den Notruf wählen (144 / 112).")


def css():
    return f"""
@font-face {{ font-family: Archivo; src: url('file://{FONT_DISPLAY}'); }}
@font-face {{ font-family: InterL; src: url('file://{FONT_TEXT}'); }}
* {{ box-sizing: border-box; margin: 0; padding: 0; }}
body {{ background:{C["bg"]}; color:{C["text"]}; font-family: InterL, -apple-system, sans-serif; }}
.nav {{ display:flex; align-items:center; justify-content:space-between; padding: 30px 24px 10px; font-size:17px; }}
.nav .back, .nav .act {{ color:{C["link"]}; }} .nav .title {{ font-weight:600; }}
.page {{ padding: 4px 24px 40px; }}
.kick {{ color:{C["accent"]}; font-weight:700; letter-spacing:2px; font-size:14px; text-transform:uppercase; display:flex; align-items:center; gap:8px; }}
.kick::before {{ content:''; width:18px; height:4px; background:{C["accent"]}; border-radius:2px; transform:skewX(-20deg); }}
h1 {{ font-family: Archivo; font-size: 30px; margin: 6px 0 2px; }}
.sub {{ color:{C["text2"]}; font-size:15px; margin-bottom: 14px; }}
.lead {{ background:{C["raised"]}; border-radius:18px; padding:16px 20px; font-size:20px; line-height:1.4; margin-bottom:14px; border-left:4px solid {C["accent"]}; }}
.lead .small {{ display:block; color:{C["text2"]}; font-size:15px; margin-top:4px; }}
.g3 {{ display:grid; grid-template-columns: repeat(3, 1fr); gap:12px; margin-bottom:12px; }}
.g2 {{ display:grid; grid-template-columns: 1.25fr 1fr; gap:12px; margin-bottom:12px; }}
.g2e {{ display:grid; grid-template-columns: 1fr 1fr; gap:12px; margin-bottom:12px; }}
.card {{ background:{C["card"]}; border:1px solid {C["stroke"]}; border-radius:18px; padding:16px 18px; }}
.ct {{ color:{C["text2"]}; font-size:14px; font-weight:700; letter-spacing:1px; text-transform:uppercase; margin-bottom:8px; display:flex; justify-content:space-between; }}
.chev {{ color:{C["text3"]}; font-size:20px; line-height:14px; margin-left:8px; font-weight:400; }}
.val {{ font-size:40px; font-weight:700; font-variant-numeric: tabular-nums; letter-spacing:-0.5px; }}
.unit {{ font-size:16px; color:{C["text2"]}; font-weight:500; margin-left:6px; }}
.note {{ color:{C["text2"]}; font-size:15px; margin:4px 0 10px; line-height:1.35; }}
.chip {{ display:inline-block; border:1px solid; border-radius:99px; font-size:14px; font-weight:600; padding:3px 11px; }}
.info {{ color:{C["text2"]}; font-size:14px; line-height:1.4; margin-top:10px; }}
.keys {{ display:flex; flex-wrap:wrap; gap:6px 16px; font-size:14px; color:{C["text2"]}; margin-bottom:6px; }}
.keys i {{ display:inline-block; width:16px; height:3px; border-radius:2px; margin-right:6px; vertical-align:middle; }}
.zbar {{ display:flex; height:16px; border-radius:8px; overflow:hidden; gap:2px; margin:6px 0 8px; }}
.legend {{ display:flex; flex-wrap:wrap; gap:6px 16px; font-size:14px; color:{C["text2"]}; }}
.lg i {{ display:inline-block; width:10px; height:10px; border-radius:2px; margin-right:6px; }}
.row {{ display:flex; justify-content:space-between; align-items:center; padding:11px 0; border-bottom:1px solid {C["stroke"]}; font-size:16px; gap:12px; }}
.row:last-child {{ border-bottom:none; }} .row b {{ font-variant-numeric: tabular-nums; font-weight:600; }}
.seg-c {{ display:inline-flex; background:{C["raised"]}; border-radius:10px; padding:3px; margin-bottom:14px; }}
.seg-c span {{ padding:7px 16px; font-size:15px; border-radius:8px; color:{C["text2"]}; }}
.seg-c span.on {{ background:{C["brand"]}; color:#fff; font-weight:600; }}
.big {{ font-size:24px; font-weight:700; margin-bottom:6px; }} .big .m {{ color:{C["text2"]}; font-size:16px; font-weight:500; }}
.scale {{ position:relative; display:flex; height:30px; border-radius:8px; overflow:hidden; margin:8px 0 12px; font-size:13px; }}
.scale .seg {{ display:flex; align-items:center; justify-content:center; color:#0E1236; font-weight:600; }}
.s1 {{ flex:20; background:#C9D3E3; }} .s2 {{ flex:20; background:#8FA2C4; color:#fff !important; }} .s3 {{ flex:15; background:#4DD973; }}
.scale .mark {{ position:absolute; top:-3px; width:4px; height:36px; background:{C["accent"]}; border-radius:2px; box-shadow:0 0 0 2px {C["bg"]}; }}
table.iv {{ width:100%; border-collapse:collapse; font-size:16px; font-variant-numeric: tabular-nums; }}
table.iv th {{ color:{C["text2"]}; font-size:13px; font-weight:600; text-align:right; padding:6px 4px; text-transform:uppercase; letter-spacing:0.5px; }}
table.iv td {{ text-align:right; padding:9px 4px; border-top:1px solid {C["stroke"]}; }}
table.iv th:first-child, table.iv td:first-child {{ text-align:left; }}
.na {{ color:{C["text2"]}; font-size:14px; margin-top:10px; font-style:italic; }}
.safety {{ color:{C["text2"]}; font-size:14px; line-height:1.45; padding:14px 4px 0; }}
.badge {{ display:inline-block; background:{C["raised"]}; color:{C["text2"]}; border-radius:8px; font-size:13px; padding:3px 8px; margin-left:6px; }}
.compact .g3 {{ grid-template-columns: 1fr; }} .compact .g2, .compact .g2e {{ grid-template-columns: 1fr; }}
.compact .val {{ font-size:34px; }} .compact h1 {{ font-size:25px; }} .compact .lead {{ font-size:18px; }}
.compact .page, .compact .nav {{ padding-left:16px; padding-right:16px; }}
.compact .tile {{ display:grid; grid-template-columns: 1fr auto; align-items:center; }}
.compact .tile .ct {{ grid-column:1 / 3; }} .compact .tile .chip {{ justify-self:start; grid-column:1 / 3; }} .compact .tile .note {{ grid-column:1 / 3; margin-bottom:6px; }}
"""


# ---------------------------------------------------------------- Screens
def screen_base(compact):
    r = base_ride()
    W = 340 if compact else 1100
    drift = r["drift"]
    joule = r["joule"]
    rel = 5
    tiles = "".join([
        tile("Belastungspunkte", f'{r["load"]}', "", f'60 min bei {r["avg_p"] / T * 100:.0f} % deiner Schwelle. Eine Stunde an der Schwelle = 100.', chip("locker", "info")),
        tile("Leistung je Herzschlag", f"+{rel} %", "", f'{joule:.0f} Joule je Schlag · dein Schnitt aus 6 ähnlichen Fahrten: {joule / 1.05:.0f} J', chip("besser als üblich", "ok")),
        tile("Puls-Drift", f"{drift:.1f}".replace(".", ","), "%", "So viel stieg der Puls bei gleicher Leistung von der 1. zur 2. Hälfte (ab Minute 10).", chip("gut · unter 5 %", "ok")),
    ])
    body = f'''
    <div class="kick">Grundlage <span class="badge">Beispieldaten</span></div>
    <h1>Grundlage nach Puls, 60 min</h1>
    <div class="sub">Sonntag, 29. November · Amstel · {f"{r['dist']:,.0f}".replace(",", " ")} m · Ø {r["avg_p"]:.0f} W ({fmt_pace(pace_s(r["avg_p"]))}/500 m) · Puls Ø {r["avg_h"]:.0f}</div>
    <div class="lead">Lockere Grundlage, wie geplant: der Puls blieb bei gleicher Leistung fast flach.
      <span class="small">Leistung je Herzschlag 5 % besser als in deinen letzten ähnlichen Fahrten.</span></div>
    <div class="g3">{tiles}</div>
    {card("Leistung und Puls", f'<div class="keys"><span><i style="background:{C["power"]}"></i>Leistung (W)</span><span><i style="background:{C["hr"]}"></i>Puls (Schläge/min)</span><span>gestrichelt: Mitte des ausgewerteten Teils</span></div>' + base_chart(r, W, 200 if compact else 230, compact),
          "Ausgewertet ab Minute 10, ohne Pausen. Bleibt die rosa Linie flach, während die weisse gleich bleibt, hält deine Grundlage.")}
    <div style="height:12px"></div>
    <div class="g2e">
      {card("Intensität nach Puls", three_bar([94, 6, 0]) , "Die Einheit wird nach Puls gesteuert, deshalb zählt hier der Puls: 94 % der Zeit locker (Zone 1–2). Ziel war locker.", tap=True)}
      {card("Mehr Kennzahlen", row("Schlagzahl und Tempo", f"20/min · {fmt_pace(pace_s(r['avg_p']))}") + row("Gleichmässigkeit", "sehr gleichmässig") + row("Widerstand (Drag-Faktor)", "118", tap=False)
            + '<div class="na">Nicht berechnet: Erholungspuls (keine harte Belastung in dieser Fahrt).</div>', None)}
    </div>
    <div class="safety">ⓘ {SAFETY_SHORT} Puls-Werte brauchen einen Brustgurt; mit pulssenkenden Medikamenten (z. B. Betablocker) die Puls-Kennzahlen ausschalten. <span style="color:{C["link"]}">Mehr dazu</span></div>
    '''
    return body


def screen_intervals(compact):
    W = 340 if compact else 520
    rows = "".join(f'<tr><td><span style="color:{C["ok"]}">●</span> {i + 1}</td><td>{w}</td><td>{s}</td><td>{r}</td><td>{h}</td></tr>' for i, (w, s, r, h) in enumerate(INTERVALS))
    table = f'''<table class="iv"><tr><th>#</th><th>Watt</th><th>/500 m</th><th>Schlag&shy;zahl</th><th>Puls max</th></tr>{rows}</table>'''
    tiles = "".join([
        tile("Belastungspunkte", "71", "", "Intervalle bei 120 % deiner Schwelle, dazu Ein- und Ausrudern.", chip("hart", "info")),
        tile("Leistungsabfall", "4,7", "%", "Von 148 W (1.) auf 141 W (4.). Unter 5 % gilt als gut eingeteilt.", chip("gut eingeteilt", "ok")),
        tile("Erholungspuls", "−31", "/min", "Abfall 60 s nach Wiederholung 4 · dein Schnitt −28. Nur mit dir selbst vergleichen.", chip("wie üblich", "info")),
    ])
    body = f'''
    <div class="kick">Intervalle <span class="badge">Beispieldaten</span></div>
    <h1>4 × 4 min</h1>
    <div class="sub">Freitag, 27. November · Themse · Plan: 140–150 W, Schlagzahl 26–28 · Anstrengung 8 von 10</div>
    <div class="lead">Alle vier Wiederholungen im Ziel – und im Schnitt 3 W stärker als letzte Woche.
      <span class="small">Der Puls stieg von Wiederholung zu Wiederholung; das ist bei 4 × 4 normal.</span></div>
    <div class="g3">{tiles}</div>
    <div class="g2e">
      {card("Je Wiederholung", table, "● grün = im Ziel (140–150 W), gelb = knapp daneben.")}
      {card("Dieselbe Einheit, die letzten 3 Male", interval_compare(W, 190), "Schnitt der Wiederholungen in Watt.", tap=True)}
    </div>
    {card("Mehr Kennzahlen", row("Intensität", "locker 61 % · mittel 9 % · hart 30 %") + row("Schlagzahl und Tempo", f"26–27/min · {fmt_pace(pace_s(145))}") + row("Puls bei gleicher Leistung wie letzte Woche", "154 statt 158 – besser"))}
    <div class="safety">ⓘ {SAFETY_SHORT} <span style="color:{C["link"]}">Mehr dazu</span></div>
    '''
    return body


def screen_trend(compact):
    Wl = 340 if compact else 640
    Wr = 340 if compact else 440
    fc, ctl, atl, tsb, ramp = freshness(Wr, 170 if compact else 190, compact)
    random.seed(3)
    eff = [38.5 + 0.18 * i + random.uniform(-0.8, 0.8) for i in range(18)]
    p2k, lo, hi = fmt_time(PRED2K[0]), fmt_time(PRED_LO), fmt_time(PRED_HI)
    state = "müde" if tsb < -10 else ("frisch" if tsb > 10 else "im Training")
    ramp_txt = f"+{ramp}".replace(".", ",") + " pro Woche"
    ramp_note = "ruhiger Aufbau" if ramp <= 3 else "Hinweis: rascher Aufbau – Erholung einplanen"
    body = f'''
    <div class="kick">Verlauf <span class="badge">Beispieldaten</span></div>
    <h1>Deine Entwicklung</h1>
    <div class="seg-c"><span>4 Wochen</span><span class="on">3 Monate</span><span>Jahr</span></div>
    <div class="lead">Du wirst stärker: deine beste Leistung liegt 5–8 % über dem Vorjahr, die Grundlage wird effizienter.
      <span class="small">Prognose 2000 m: {p2k} (Spanne {lo}–{hi}). Für einen Test erst nach 2–3 lockeren Tagen frisch genug.</span></div>
    <div class="g2">
      {card("Leistungskurve", f'<div class="keys"><span><i style="background:{C["power"]}"></i>beste Leistung letzte 3 Monate</span><span><i style="background:{C["text3"]}"></i>Vorjahr</span></div>' + power_curve(Wl, 230 if compact else 250, compact),
            f"Beste Durchschnittsleistung je Dauer aus 41 Fahrten; Werte ab 4 min stammen aus Tests (zuletzt 5000 m am 29.11.). Die Prognose {p2k} liest sich an der Kurve ab; Testtagesform und Modell streuen zusammen etwa ±5 %.", tap=True)}
      {card("Frische", scale(tsb) + f'<div class="big">{state[0].upper() + state[1:]} <span class="m">· Frische {tsb}</span></div>' +
            row("Trainingsstand (6 Wochen)", f"{ctl}", tap=False) + row("Ermüdung (7 Tage)", f"{atl}", tap=False) + row("Anstieg Trainingsstand", f"{ramp_txt} · {ramp_note}", tap=False)
            + row("Nicht gezählt", "2 Einheiten aus Apple Health (Rudern auf dem Wasser)"),
            "Vor einem Test frisch sein: mit 2–3 lockeren Tagen erreichst du am Freitag den grünen Bereich. Vor dem Test fragt die App kurz nach deiner Gesundheit (Infekt, Fieber, Beschwerden).", tap=True)}
    </div>
    <div class="g2e">
      {card("Belastungspunkte je Woche", f'<div class="legend" style="margin-bottom:6px"><span class="lg"><i style="background:{C["easy"]}"></i>locker</span><span class="lg"><i style="background:{C["mid"]}"></i>mittel</span><span class="lg"><i style="background:{C["hard"]}"></i>hart</span></div>' + weekly_points(Wr if compact else 520, 180, compact),
            "Diese Woche 214 Punkte. Nach Zeit warst du 79 % locker und 21 % mittel oder hart.", tap=True)}
      {card("Leistung je Herzschlag in der Grundlage", f'<div class="big">+8 % <span class="m">in 3 Monaten · 44 Joule je Schlag</span></div>' + trend(Wr if compact else 520, 160, eff, 36, 46, C["power"], lambda v: f"{v:.0f} J"),
            "Nur lockere Fahrten ab 20 min mit Brustgurt. Hitze, schlechter Schlaf oder Krankheit drücken den Wert – einzelne Ausreisser nicht überbewerten.", tap=True)}
    </div>
    {card("Im Vergleich", row("2000-m-Prognose altersbereinigt", "68 % der Altersbestleistung") + row("Ausdauer gegenüber Bevölkerung", "mittleres Drittel deiner Altersgruppe") + row("Bestzeiten", "500 m bis 60 min") + row("Puls-Drift lange Fahrten", "zuletzt 3,1 % · sinkt")
          + '<div class="na">Noch unsicher: Trainingsstand – erst 5 von 6 Wochen Daten.</div>',
          "Altersbereinigt nach Fair 2025 (Weltrekorde je Alter). Bevölkerung: grobe Schätzung über die 2000-m-Zeit nach Väisänen 2024, nur mit Geschlecht und Gewicht im Profil – kein Gesundheitstest.")}
    <div class="safety">ⓘ {SAFETY_SHORT} <span style="color:{C["link"]}">Mehr dazu</span></div>
    '''
    return body


def page(body, back, title, compact):
    return f'''<!doctype html><html lang="de"><head><meta charset="utf-8"><style>{css()}</style></head>
<body class="{"compact" if compact else ""}"><div class="nav"><span class="back">‹ {back}</span><span class="title">{title}</span><span class="act">ⓘ</span></div>
<div class="page">{body}</div></body></html>'''


def render(html, png, w, h):
    subprocess.run(["google-chrome", "--headless=new", "--disable-gpu", "--hide-scrollbars", "--no-sandbox",
                    f"--window-size={w},{h}", "--force-device-scale-factor=2", f"--screenshot={png}", f"file://{html}"],
                   check=True, capture_output=True, timeout=120)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    screens = [("a1-grundlage", screen_base, "Zusammenfassung", "Kennzahlen"),
               ("a2-intervalle", screen_intervals, "Zusammenfassung", "Kennzahlen"),
               ("b-verlauf", screen_trend, "Verlauf", "Kennzahlen im Verlauf")]
    for name, fn, back, title in screens:
        for dev, compact, w, h in (("ipad", False, 1194, 1400), ("iphone", True, 393, 2700)):
            hp = OUT / f"{name}-{dev}.html"
            hp.write_text(page(fn(compact), back, title, compact))
            render(hp, OUT / f"{name}-{dev}.png", w, h)
        print("ok", name)


if __name__ == "__main__":
    main()
