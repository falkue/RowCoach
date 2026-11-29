#!/usr/bin/env python3
"""Mockups „Erweiterte Kennzahlen“ (je Training) und „Kennzahlen im Verlauf“ (Historie) im Look der App.

Erzeugt HTML (responsive: iPad quer / iPhone hoch) und rendert PNGs mit headless Chrome.
Aufruf: python3 design/metriken/build_mockups.py [version]   (Standard v1)
Farben/Schriften: App/RowCoach/Views/Theme.swift, docs/design/APP-LOOK.md. Daten sind synthetisch (Schwelle 121 W,
Puls max 170 / Ruhe 48), passend zu Falks Profil.
"""
import math
import random
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = Path(__file__).resolve().parent
VERSION = sys.argv[1] if len(sys.argv) > 1 else "v1"
FONT_DISPLAY = ROOT / "App/RowCoach/Resources/Fonts/ArchivoExpandedDisplay-Italic.ttf"
FONT_TEXT = Path("/home/falkue/.local/share/fonts/firn/Inter.ttf")

# Theme.swift
C = dict(bg="#080F1A", card="#121A29", raised="#1C2638", stroke="rgba(255,255,255,0.07)", text="#FFFFFF",
         text2="rgba(255,255,255,0.65)", text3="rgba(255,255,255,0.40)", accent="#FFD60A", link="#9AA8FF",
         ok="#4DD973", warn="#FACC40", bad="#F24D4D", z1="#8CA6BF", z2="#4DA6F2", z3="#4DCC73", z4="#FAA633",
         z5="#F24D4D", power="#9AA8FF", hr="#F24D4D")

random.seed(7)


# ---------------------------------------------------------------- Diagramme (SVG)
def path(points):
    return " ".join(("M" if i == 0 else "L") + f"{x:.1f},{y:.1f}" for i, (x, y) in enumerate(points))


def ride_chart(w=760, h=230):
    """Leistung (Kobalt hell) und Puls (rot) über 60 min, zwei Hälften markiert, Pause ausgegraut."""
    pad_l, pad_r, pad_t, pad_b = 44, 44, 14, 26
    iw, ih = w - pad_l - pad_r, h - pad_t - pad_b
    n = 60 * 6
    pw, hr = [], []
    for i in range(n):
        t = i / n
        p = 92 + random.gauss(0, 4) + (8 if 0.48 < t < 0.52 else 0) * 0
        if 0.475 < t < 0.525:   # 3 min Pause
            p = 0
        pw.append(p)
        base = 118 + 18 * (1 - math.exp(-i / 25)) + 6 * t
        hr.append(base + random.gauss(0, 1.2) if p > 0 else max(100, base - 14))

    def sx(i): return pad_l + iw * i / (n - 1)
    def sp(v): return pad_t + ih * (1 - v / 140)
    def sh(v): return pad_t + ih * (1 - (v - 90) / 80)
    # Glätten
    def smooth(a, k=6):
        return [sum(a[max(0, i - k):i + k + 1]) / len(a[max(0, i - k):i + k + 1]) for i in range(len(a))]
    pws, hrs = smooth(pw), smooth(hr)
    pause_x0, pause_x1 = sx(int(0.475 * n)), sx(int(0.525 * n))
    half = sx(n // 2)
    svg = [f'<svg viewBox="0 0 {w} {h}" width="100%" preserveAspectRatio="none">']
    for v in (40, 80, 120):
        y = sp(v)
        svg.append(f'<line x1="{pad_l}" x2="{w - pad_r}" y1="{y}" y2="{y}" stroke="rgba(255,255,255,0.06)"/>')
        svg.append(f'<text x="{pad_l - 8}" y="{y + 4}" fill="{C["power"]}" font-size="11" text-anchor="end">{v}</text>')
    for v in (110, 130, 150):
        svg.append(f'<text x="{w - pad_r + 8}" y="{sh(v) + 4}" fill="{C["hr"]}" font-size="11">{v}</text>')
    svg.append(f'<rect x="{pause_x0}" y="{pad_t}" width="{pause_x1 - pause_x0}" height="{ih}" fill="rgba(255,255,255,0.05)"/>')
    svg.append(f'<text x="{(pause_x0 + pause_x1) / 2}" y="{pad_t + 12}" fill="{C["text3"]}" font-size="10" text-anchor="middle">Pause</text>')
    svg.append(f'<line x1="{half}" x2="{half}" y1="{pad_t}" y2="{pad_t + ih}" stroke="{C["text3"]}" stroke-dasharray="3 4"/>')
    seg1 = [(sx(i), sp(v)) for i, v in enumerate(pws) if i < int(0.47 * n)]
    seg2 = [(sx(i), sp(v)) for i, v in enumerate(pws) if i > int(0.53 * n)]
    for seg in (seg1, seg2):
        svg.append(f'<path d="{path(seg)}" fill="none" stroke="{C["power"]}" stroke-width="2"/>')
    svg.append(f'<path d="{path([(sx(i), sh(v)) for i, v in enumerate(hrs)])}" fill="none" stroke="{C["hr"]}" stroke-width="2"/>')
    for i, m in enumerate((0, 15, 30, 45, 60)):
        x = pad_l + iw * m / 60
        svg.append(f'<text x="{x}" y="{h - 6}" fill="{C["text3"]}" font-size="11" text-anchor="middle">{m} min</text>')
    svg.append(f'<text x="{(pad_l + half) / 2}" y="{pad_t + ih - 8}" fill="{C["text2"]}" font-size="12" text-anchor="middle">1. Hälfte · 0,70 W pro Herzschlag</text>')
    svg.append(f'<text x="{(half + w - pad_r) / 2}" y="{pad_t + ih - 8}" fill="{C["text2"]}" font-size="12" text-anchor="middle">2. Hälfte · 0,67 W pro Herzschlag</text>')
    svg.append("</svg>")
    return "".join(svg)


def zone_bar(shares, colors, labels):
    segs = "".join(f'<div style="flex:{s};background:{c}"></div>' for s, c in zip(shares, colors) if s > 0)
    legend = "".join(f'<span class="lg"><i style="background:{c}"></i>{l} {round(s)} %</span>'
                     for s, c, l in zip(shares, colors, labels) if s >= 1)
    return f'<div class="zbar">{segs}</div><div class="legend">{legend}</div>'


def stroke_chart(w=360, h=150):
    """Meter pro Schlag je Schlagzahl (Balken), heute gegen Schnitt 90 Tage (Strich)."""
    rates = [18, 20, 22, 24]
    today = [10.4, 9.8, 9.1, 8.4]
    avg = [10.1, 9.6, 9.0, 8.5]
    pad_l, pad_b, pad_t = 30, 24, 10
    bw = (w - pad_l - 10) / len(rates)
    s = [f'<svg viewBox="0 0 {w} {h}" width="100%">']
    for i, (r, v, a) in enumerate(zip(rates, today, avg)):
        x = pad_l + i * bw + bw * 0.22
        hh = (h - pad_b - pad_t) * (v - 6) / 6
        y = h - pad_b - hh
        s.append(f'<rect x="{x}" y="{y}" width="{bw * 0.56}" height="{hh}" rx="4" fill="{C["link"]}" opacity="{1 if r in (20, 22) else 0.45}"/>')
        ya = h - pad_b - (h - pad_b - pad_t) * (a - 6) / 6
        s.append(f'<line x1="{x - 4}" x2="{x + bw * 0.56 + 4}" y1="{ya}" y2="{ya}" stroke="{C["text"]}" stroke-width="2"/>')
        s.append(f'<text x="{x + bw * 0.28}" y="{y - 5}" fill="{C["text"]}" font-size="12" text-anchor="middle">{str(v).replace(".", ",")}</text>')
        s.append(f'<text x="{x + bw * 0.28}" y="{h - 6}" fill="{C["text3"]}" font-size="11" text-anchor="middle">{r}/min</text>')
    s.append("</svg>")
    return "".join(s)


def form_chart(w=760, h=220, days=90):
    """Fitness (Langzeit), Ermüdung (7 Tage) als Linien, Form als Fläche um 0."""
    pad_l, pad_r, pad_t, pad_b = 36, 16, 14, 26
    iw, ih = w - pad_l - pad_r, h - pad_t - pad_b
    load = []
    for d in range(days):
        wd = d % 7
        l = [45, 0, 70, 30, 0, 85, 40][wd] * (0.7 + 0.5 * d / days)
        if 56 <= d < 63:
            l *= 0.5
        load.append(l + random.uniform(-8, 8) if l else 0)
    ctl = atl = 30.0
    cs, as_, fs = [], [], []
    for l in load:
        ctl += (l - ctl) / 42
        atl += (l - atl) / 7
        cs.append(ctl); as_.append(atl); fs.append(ctl - atl)
    def sx(i): return pad_l + iw * i / (days - 1)
    def sy(v): return pad_t + ih * (1 - (v + 30) / 100)
    s = [f'<svg viewBox="0 0 {w} {h}" width="100%" preserveAspectRatio="none">']
    for v in (-20, 0, 20, 40, 60):
        s.append(f'<line x1="{pad_l}" x2="{w - pad_r}" y1="{sy(v)}" y2="{sy(v)}" stroke="rgba(255,255,255,{0.18 if v == 0 else 0.06})"/>')
        s.append(f'<text x="{pad_l - 6}" y="{sy(v) + 4}" fill="{C["text3"]}" font-size="11" text-anchor="end">{v}</text>')
    area = [(sx(0), sy(0))] + [(sx(i), sy(f)) for i, f in enumerate(fs)] + [(sx(days - 1), sy(0))]
    s.append(f'<path d="{path(area)} Z" fill="{C["z3"]}" opacity="0.18"/>')
    s.append(f'<path d="{path([(sx(i), sy(v)) for i, v in enumerate(cs)])}" fill="none" stroke="{C["link"]}" stroke-width="2.5"/>')
    s.append(f'<path d="{path([(sx(i), sy(v)) for i, v in enumerate(as_)])}" fill="none" stroke="{C["z4"]}" stroke-width="1.5" opacity="0.9"/>')
    s.append(f'<path d="{path([(sx(i), sy(v)) for i, v in enumerate(fs)])}" fill="none" stroke="{C["z3"]}" stroke-width="2"/>')
    s.append(f'<circle cx="{sx(days - 1)}" cy="{sy(cs[-1])}" r="4" fill="{C["link"]}"/>')
    s.append(f'<circle cx="{sx(days - 1)}" cy="{sy(fs[-1])}" r="4" fill="{C["z3"]}"/>')
    for i, lab in ((0, "Sep"), (30, "Okt"), (61, "Nov"), (days - 1, "heute")):
        s.append(f'<text x="{sx(i)}" y="{h - 6}" fill="{C["text3"]}" font-size="11" text-anchor="{"end" if i == days - 1 else "middle"}">{lab}</text>')
    s.append("</svg>")
    return "".join(s), round(cs[-1]), round(as_[-1]), round(fs[-1])


def trend_points(w=360, h=150, values=None, unit="", good_line=None, color=None, lo=0.6, hi=0.85, fmt="{:.2f}"):
    pad_l, pad_r, pad_t, pad_b = 36, 10, 12, 22
    iw, ih = w - pad_l - pad_r, h - pad_t - pad_b
    n = len(values)
    def sx(i): return pad_l + iw * i / (n - 1)
    def sy(v): return pad_t + ih * (1 - (v - lo) / (hi - lo))
    s = [f'<svg viewBox="0 0 {w} {h}" width="100%">']
    for v in (lo, (lo + hi) / 2, hi):
        s.append(f'<line x1="{pad_l}" x2="{w - pad_r}" y1="{sy(v)}" y2="{sy(v)}" stroke="rgba(255,255,255,0.06)"/>')
        s.append(f'<text x="{pad_l - 6}" y="{sy(v) + 4}" fill="{C["text3"]}" font-size="10" text-anchor="end">{fmt.format(v).replace(".", ",")}</text>')
    if good_line is not None:
        s.append(f'<line x1="{pad_l}" x2="{w - pad_r}" y1="{sy(good_line)}" y2="{sy(good_line)}" stroke="{C["ok"]}" stroke-dasharray="4 4" opacity="0.8"/>')
    # Trendlinie (lineare Regression)
    mx = (n - 1) / 2; my = sum(values) / n
    b = sum((i - mx) * (v - my) for i, v in enumerate(values)) / sum((i - mx) ** 2 for i in range(n))
    a = my - b * mx
    s.append(f'<line x1="{sx(0)}" y1="{sy(a)}" x2="{sx(n - 1)}" y2="{sy(a + b * (n - 1))}" stroke="{color}" stroke-width="2.5" opacity="0.9"/>')
    for i, v in enumerate(values):
        s.append(f'<circle cx="{sx(i)}" cy="{sy(v)}" r="4" fill="{color}" opacity="0.55"/>')
    s.append(f'<text x="{pad_l}" y="{h - 4}" fill="{C["text3"]}" font-size="10">vor 3 Monaten</text>')
    s.append(f'<text x="{w - pad_r}" y="{h - 4}" fill="{C["text3"]}" font-size="10" text-anchor="end">heute</text>')
    s.append("</svg>")
    return "".join(s)


def weekly_load(w=760, h=170):
    weeks = 13
    pad_l, pad_b, pad_t = 30, 24, 10
    bw = (w - pad_l - 10) / weeks
    s = [f'<svg viewBox="0 0 {w} {h}" width="100%" preserveAspectRatio="none">']
    for i in range(weeks):
        mins = [random.uniform(10, 25), random.uniform(60, 110), random.uniform(10, 30), random.uniform(5, 18), random.uniform(0, 6)]
        if i == 8:
            mins = [m * 0.5 for m in mins]
        total = sum(mins)
        y = h - pad_b
        for m, c in zip(mins, (C["z1"], C["z2"], C["z3"], C["z4"], C["z5"])):
            hh = (h - pad_b - pad_t) * m / 190
            y -= hh
            s.append(f'<rect x="{pad_l + i * bw + bw * 0.18}" y="{y}" width="{bw * 0.64}" height="{hh}" fill="{c}"/>')
        if i == weeks - 1:
            s.append(f'<rect x="{pad_l + i * bw + bw * 0.12}" y="{y - 4}" width="{bw * 0.76}" height="{h - pad_b - y + 8}" fill="none" stroke="{C["accent"]}" stroke-width="2" rx="4"/>')
        if i % 2 == 0 or i == weeks - 1:
            s.append(f'<text x="{pad_l + i * bw + bw / 2}" y="{h - 6}" fill="{C["text3"]}" font-size="10" text-anchor="middle">{"diese" if i == weeks - 1 else "KW " + str(36 + i)}</text>')
    s.append("</svg>")
    return "".join(s)


# ---------------------------------------------------------------- Bausteine
def chip(text, kind):
    col = {"ok": C["ok"], "warn": C["warn"], "info": C["link"], "na": C["text3"]}[kind]
    return f'<span class="chip" style="color:{col};border-color:{col}">{text}</span>'


def tile(title, value, unit, note, rating=None):
    return f'''<div class="card tile"><div class="kicker">{title}</div>
      <div class="val">{value}<span class="unit">{unit}</span></div>
      <div class="note">{note}</div>{rating or ""}</div>'''


def card(title, body, info=None, extra_cls=""):
    i = f'<div class="info">{info}</div>' if info else ""
    return f'<div class="card {extra_cls}"><div class="ctitle">{title}</div>{body}{i}</div>'


CSS = f"""
@font-face {{ font-family: Archivo; src: url('file://{FONT_DISPLAY}'); }}
@font-face {{ font-family: InterL; src: url('file://{FONT_TEXT}'); }}
* {{ box-sizing: border-box; margin: 0; padding: 0; }}
body {{ background: {C["bg"]}; color: {C["text"]}; font-family: InterL, -apple-system, sans-serif; }}
.status {{ height: 24px; }}
.nav {{ display:flex; align-items:center; justify-content:space-between; padding: 6px 24px 10px; }}
.nav .back {{ color:{C["link"]}; font-size:17px; }}
.nav .title {{ font-size:17px; font-weight:600; }}
.nav .act {{ color:{C["link"]}; font-size:17px; }}
.page {{ padding: 4px 24px 32px; }}
.kick {{ color:{C["accent"]}; font-weight:700; letter-spacing:2px; font-size:13px; text-transform:uppercase; display:flex; align-items:center; gap:8px; }}
.kick::before {{ content:''; width:18px; height:4px; background:{C["accent"]}; border-radius:2px; transform:skewX(-20deg); }}
h1 {{ font-family: Archivo; font-size: 30px; margin: 6px 0 4px; letter-spacing:-0.2px; }}
.sub {{ color:{C["text2"]}; font-size:15px; margin-bottom: 16px; }}
.grid4 {{ display:grid; grid-template-columns: repeat(4, 1fr); gap: 12px; margin-bottom: 12px; }}
.grid2 {{ display:grid; grid-template-columns: 1.15fr 1fr; gap: 12px; margin-bottom: 12px; }}
.grid3 {{ display:grid; grid-template-columns: repeat(3, 1fr); gap: 12px; margin-bottom: 12px; }}
.card {{ background:{C["card"]}; border:1px solid {C["stroke"]}; border-radius: 18px; padding: 16px 18px; }}
.tile .kicker, .ctitle {{ color:{C["text2"]}; font-size:12px; font-weight:700; letter-spacing:1.4px; text-transform:uppercase; }}
.ctitle {{ margin-bottom: 10px; }}
.val {{ font-size: 40px; font-weight: 700; font-variant-numeric: tabular-nums; margin-top: 6px; letter-spacing:-0.5px; }}
.unit {{ font-size: 15px; color:{C["text2"]}; font-weight:500; margin-left:6px; }}
.note {{ color:{C["text2"]}; font-size:14px; margin: 4px 0 8px; line-height:1.35; }}
.chip {{ display:inline-block; border:1px solid; border-radius: 99px; font-size:12px; font-weight:600; padding: 3px 10px; }}
.info {{ color:{C["text3"]}; font-size:13px; line-height:1.4; margin-top:10px; }}
.zbar {{ display:flex; height: 14px; border-radius: 7px; overflow:hidden; gap:2px; margin: 4px 0 8px; }}
.legend {{ display:flex; flex-wrap:wrap; gap: 6px 12px; font-size:12px; color:{C["text2"]}; }}
.lg i {{ display:inline-block; width:9px; height:9px; border-radius:2px; margin-right:5px; }}
.row {{ display:flex; justify-content:space-between; align-items:baseline; padding: 9px 0; border-bottom:1px solid {C["stroke"]}; font-size:15px; }}
.row:last-child {{ border-bottom: none; }}
.row b {{ font-variant-numeric: tabular-nums; }}
.muted {{ color:{C["text2"]}; }}
.seg {{ display:inline-flex; background:{C["raised"]}; border-radius: 10px; padding: 3px; margin-bottom: 14px; }}
.seg span {{ padding: 6px 16px; font-size:14px; border-radius: 8px; color:{C["text2"]}; }}
.seg span.on {{ background:{C["brand"] if "brand" in C else "#2340FF"}; color:#fff; font-weight:600; }}
.na {{ color:{C["text3"]}; font-size:15px; margin-top: 8px; }}
.keys {{ display:flex; gap:14px; font-size:12px; color:{C["text2"]}; margin-bottom:6px; }}
.keys i {{ display:inline-block; width:14px; height:3px; border-radius:2px; margin-right:6px; vertical-align:middle; }}
.big-state {{ font-size: 22px; font-weight: 700; margin-bottom: 4px; }}
.tabbar {{ position: fixed; bottom: 0; left:0; right:0; height: 64px; background: rgba(8,15,26,0.92); border-top:1px solid {C["stroke"]}; display:flex; justify-content:space-around; align-items:center; color:{C["text3"]}; font-size:11px; }}
.tabbar .on {{ color:{C["link"]}; }}
@media (max-width: 600px) {{
  .grid4 {{ grid-template-columns: 1fr 1fr; }}
  .grid2, .grid3 {{ grid-template-columns: 1fr; }}
  .val {{ font-size: 32px; }}
  h1 {{ font-size: 26px; }}
  .page, .nav {{ padding-left: 16px; padding-right: 16px; }}
}}
"""


def screen_ride():
    zones_hr = zone_bar([6, 81, 13, 0, 0], [C["z1"], C["z2"], C["z3"], C["z4"], C["z5"]], ["Zone 1", "Zone 2", "Zone 3", "Zone 4", "Zone 5"])
    zones_pw = zone_bar([4, 78, 18, 0, 0], [C["z1"], C["z2"], C["z3"], C["z4"], C["z5"]], ["sehr locker", "Grundlage", "zügig", "Schwelle", "darüber"])
    tiles = "".join([
        tile("Belastung", "58", "Punkte", "60 min bei 76 % deiner Schwelle (121 W) · 1 h an der Schwelle = 100", chip("mittel", "info")),
        tile("Effizienz", "0,69", "W pro Herzschlag", "Leistung geteilt durch Puls. Schnitt deiner letzten 6 Grundlagen: 0,66", chip("+4 % besser", "ok")),
        tile("Entkopplung", "3,9", "%", "Puls stieg bei gleicher Leistung in der 2. Hälfte um so viel", chip("gut · unter 5 %", "ok")),
        tile("Meter pro Schlag", "9,8", "m", "bei Schlagzahl 20/min · Schnitt 9,6 m", chip("+0,2 m", "ok")),
    ])
    body = f'''
    <div class="kick">Erweiterte Kennzahlen</div>
    <h1>Grundlage nach Puls, 60 min</h1>
    <div class="sub">Sonntag, 29. November · Amsterdam – Amstel · 11 214 m · Ø 92 W · Ø 134 /min</div>
    <div class="grid4">{tiles}</div>
    {card("Leistung und Puls", f'<div class="keys"><span><i style="background:{C["power"]}"></i>Leistung (W)</span><span><i style="background:{C["hr"]}"></i>Puls (/min)</span></div>' + ride_chart(),
          "Bleibt der Puls bei gleicher Leistung flach, ist deine Grundlage gut. Die gestrichelte Linie teilt die Fahrt in zwei Hälften; Pausen zählen nicht.")}
    <div style="height:12px"></div>
    <div class="grid3">
      {card("Zeit in den Zonen", f'<div class="muted" style="font-size:13px;margin-bottom:2px">Puls</div>{zones_hr}<div class="muted" style="font-size:13px;margin:10px 0 2px">Leistung</div>{zones_pw}', "Ziel war Zone 2: 81 % der Zeit lagst du dort.")}
      {card("Meter pro Schlag", stroke_chart(), "Balken heute, weisse Linie dein Schnitt der letzten 90 Tage. Mehr Meter bei gleicher Schlagzahl heisst: der Schlag wirkt besser.")}
      {card("Gleichmässigkeit", f'''<div class="row"><span>Schwankung der Leistung</span><b>6 %</b></div>
            <div class="row"><span>2. Hälfte gegenüber 1. Hälfte</span><b>1 s/500 m schneller</b></div>
            <div class="row"><span>Erholungspuls (Pause)</span><b>−21 /min in 60 s</b></div>''',
            "Unter 8 % Schwankung ist sehr gleichmässig. Ein Pulsabfall von mehr als 20 /min in der ersten Minute ist ein gutes Zeichen.")}
    </div>
    <div class="card" style="margin-top:0"><div class="ctitle">Nicht berechnet</div>
      <div class="na">Trainingsform über Wochen (zu wenig Fahrten mit Puls: 3 von 6 nötig) · Variabilität des Herzschlags (kein Brustgurt mit Schlag-Abständen)</div></div>
    '''
    return body


def screen_trend():
    fc, ctl, atl, tsb = form_chart()
    eff = [0.60 + 0.0035 * i + random.uniform(-0.02, 0.02) for i in range(22)]
    dec = [8.5 - 0.35 * i + random.uniform(-1.2, 1.2) for i in range(12)]
    mps = [9.2 + 0.03 * i + random.uniform(-0.15, 0.15) for i in range(20)]
    body = f'''
    <div class="kick">Kennzahlen im Verlauf</div>
    <h1>Deine Entwicklung</h1>
    <div class="seg"><span>Woche</span><span>Monat</span><span class="on">3 Monate</span><span>Jahr</span></div>
    <div class="grid2">
      {card("Form", f'<div class="big-state">{"Müde" if tsb < -10 else ("Frisch" if tsb > 10 else "Im Training")} <span class="muted" style="font-size:16px;font-weight:500">· Form {tsb}</span></div><div class="keys"><span><i style="background:{C["link"]}"></i>Fitness {ctl}</span><span><i style="background:{C["z4"]}"></i>Ermüdung {atl}</span><span><i style="background:{C["z3"]}"></i>Form</span></div>' + fc,
            "Fitness ist deine Belastung der letzten 6 Wochen, Ermüdung die der letzten 7 Tage. Form = Fitness minus Ermüdung. Leicht negativ ist normales Training; sehr negativ über Tage heisst: Erholung einplanen.")}
      <div>
        {card("Effizienz in der Grundlage", f'<div class="big-state">+9 % <span class="muted" style="font-size:16px;font-weight:500">in 3 Monaten · jetzt 0,69 W pro Herzschlag</span></div>' + trend_points(values=eff, color=C["link"], lo=0.55, hi=0.75),
              "Nur Fahrten in Zone 2 mit mindestens 20 min am Stück. Steigt die Linie, leistest du bei gleichem Puls mehr.")}
      </div>
    </div>
    <div class="grid3">
      {card("Entkopplung lange Fahrten", f'<div class="big-state">3,9 % <span class="muted" style="font-size:16px;font-weight:500">zuletzt</span></div>' + trend_points(values=dec, color=C["z3"], lo=0, hi=12, good_line=5, fmt="{:.0f}"),
            "Grüne Linie: 5 %. Darunter hält deine Grundlage über die ganze Fahrt.")}
      {card("Meter pro Schlag bei 20–22 /min", f'<div class="big-state">9,8 m <span class="muted" style="font-size:16px;font-weight:500">+0,4 m</span></div>' + trend_points(values=mps, color=C["link"], lo=8.8, hi=10.2, fmt="{:.1f}"),
            "Vergleicht nur Fahrten mit ähnlicher Schlagzahl.")}
      {card("Bestwerte im Zeitraum", f'''<div class="row"><span>Höchste Effizienz</span><b>0,72 W pro Herzschlag · 21.11.</b></div>
            <div class="row"><span>Beste 20 min</span><b>131 W · 29.11.</b></div>
            <div class="row"><span>Längste Fahrt</span><b>90 min · 08.11.</b></div>
            <div class="row"><span>Schwelle</span><b>121 W · seit 29.11.</b></div>''')}
    </div>
    {card("Belastung und Zonen je Woche", f'<div class="legend" style="margin-bottom:8px"><span class="lg"><i style="background:{C["z1"]}"></i>Zone 1</span><span class="lg"><i style="background:{C["z2"]}"></i>Zone 2</span><span class="lg"><i style="background:{C["z3"]}"></i>Zone 3</span><span class="lg"><i style="background:{C["z4"]}"></i>Zone 4</span><span class="lg"><i style="background:{C["z5"]}"></i>Zone 5</span></div>' + weekly_load(),
          "Minuten je Pulszone. Diese Woche: 142 min, davon 79 % locker – passt zu 80/20.")}
    '''
    return body


def page(body, nav_back, nav_title, nav_act=""):
    return f'''<!doctype html><html lang="de"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1"><style>{CSS}</style></head>
<body><div class="status"></div><div class="nav"><span class="back">‹ {nav_back}</span><span class="title">{nav_title}</span><span class="act">{nav_act}</span></div>
<div class="page">{body}</div></body></html>'''


def render(html_path, png_path, w, h):
    subprocess.run(["google-chrome", "--headless=new", "--disable-gpu", "--hide-scrollbars", "--no-sandbox",
                    f"--window-size={w},{h}", "--force-device-scale-factor=2", f"--screenshot={png_path}",
                    f"file://{html_path}"], check=True, capture_output=True, timeout=120)


def main():
    out = OUT / VERSION
    out.mkdir(parents=True, exist_ok=True)
    screens = {
        "a-training": page(screen_ride(), "Zusammenfassung", "Erweiterte Kennzahlen", "ⓘ"),
        "b-verlauf": page(screen_trend(), "Verlauf", "Kennzahlen im Verlauf", "ⓘ"),
    }
    for name, html in screens.items():
        hp = out / f"{name}.html"
        hp.write_text(html)
        render(hp, out / f"{name}-ipad.png", 1194, 1300)
        render(hp, out / f"{name}-iphone.png", 393, 2300)
        print("ok", name)


if __name__ == "__main__":
    main()
