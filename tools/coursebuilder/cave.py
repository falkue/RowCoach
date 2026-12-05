"""Höhlenstrecken (fiktiv): unterirdischer Fluss durch eine ausgeleuchtete Tropfsteinhöhle.

Falk 03.12.2026: „eher eine fiktive Landschaft … die Höhle ist ausgeleuchtet und man sieht, wo man langfährt“.
Kein Höhenmodell und kein Luftbild: Die ganze Szene entsteht aus der Gebietsdatei (areas/<id>.json, "cave").

Aufbau
  Mittellinie   Kurs aus langsam überlagerten Bögen (Radius ≥ ~100 m), Länge one_way_m; die Höhle reicht
                "back_m" hinter den Start (dort der Ausgang ins Tageslicht) und "end_m" hinter die Wende (Wasserfall).
  Querschnitt   je 2 m ein Ring: Superellipse mit halber Breite W, Höhe H über dem Wasser, Tiefe 4 m; Bänke
                (Ufersims auf bank_h) ausserhalb der Fahrrinne Wc. Die Felsoberfläche ist mit 3D-Rauschen verformt
                (Amplitude je Zone), Werte zwischen den Zonen weich überblendet.
  Licht         eingerechnet (unbeleuchtetes Material in der App, course.json "setting": "cave"): Strahler an den
                Wänden knapp über dem Wasser, nach oben gerichtet, Farbe je Zone; dazu schwaches Umgebungslicht,
                Glühwürmchen an der Decke der Seehalle, Tageslicht am Ausgang. Kein Schattenwurf (Höhle ist von
                innen fast überall konvex), Feinrelief über die Normalen der Texturauflösung.
  Tropfsteine   Kegel an Decke (Stalaktiten), auf den Bänken (Stalagmiten) und Säulen in den Hallen, ein Atlas.
  Wasser        Lichtflecken der Strahler als zweite Wasserfarbe (water_tint, wie Amazonas): Farbe und Deckkraft.
  Vorschau      Vorschaubilder, Minimap und Übersicht werden hier mit gerendert (pyrender, unbeleuchtet).

Aufruf: .venv/bin/python cave.py areas/<id>.json [--preview-only]
Ergebnis: ../../courses/<id>/ (scene-standard.usdz, course.json, water_tint*, minimap.jpg, overview.jpg,
          preview-standard-<n>.jpg); danach install_courses.py bzw. publish_catalog.py wie bei allen Strecken.
"""
import json
import math
import os
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[1]
COURSES = REPO / "courses"

RING_DS = 2.0        # m zwischen den Ringen – je Stufe aus QUALITY
VERT_DS = 1.3        # m zwischen den Punkten eines Rings (höchstens) – je Stufe aus QUALITY
TEXEL = 0.18         # m je Texel der Felstextur – je Stufe aus QUALITY
TEX_MAX = 2048       # grösste Texturkante
QUALITY = {
    # Stufe: (Texel m, Punktabstand im Ring m, grösste Texturkante, Ringabstand m) – standard A12X, hoch M-Chips
    "standard": (0.18, 1.6, 2048, 2.5),
    "hoch": (0.10, 1.0, 4096, 1.6),
}
CHUNK_RINGS = 20     # Ringe je Mesh/Textur (40 m)
DEPTH = 4.0          # m Wassertiefe unter der Fahrrinne


# ----------------------------------------------------------------------------------------------------------------
# Rauschen

def _hash3(ix, iy, iz, seed):
    h = (ix * 73856093) ^ (iy * 19349663) ^ (iz * 83492791) ^ (seed * 2654435761)
    h = (h ^ (h >> 13)) * 1274126177
    h = h ^ (h >> 16)
    return (h & 0xFFFFFF).astype(np.float64) / float(0xFFFFFF) * 2.0 - 1.0


def vnoise3(p, seed=0):
    """Wertrauschen −1…1 an den Punkten p (…, 3)."""
    i = np.floor(p).astype(np.int64)
    f = p - i
    u = f * f * (3 - 2 * f)
    out = 0.0
    for dx in (0, 1):
        wx = u[..., 0] if dx else 1 - u[..., 0]
        for dy in (0, 1):
            wy = u[..., 1] if dy else 1 - u[..., 1]
            for dz in (0, 1):
                wz = u[..., 2] if dz else 1 - u[..., 2]
                out = out + wx * wy * wz * _hash3(i[..., 0] + dx, i[..., 1] + dy, i[..., 2] + dz, seed)
    return out


def fbm(p, octaves, seed=0, lac=2.03, gain=0.5):
    total, amp, norm = 0.0, 1.0, 0.0
    q = p
    for o in range(octaves):
        total = total + amp * vnoise3(q, seed + 17 * o)
        norm += amp
        amp *= gain
        q = q * lac
    return total / norm


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# ----------------------------------------------------------------------------------------------------------------
# Zonen und Mittellinie

class Cave:
    def __init__(self, cfg):
        self.cfg = cfg
        self.L = float(cfg["one_way_m"])
        # Rundkurs (Falk 03.12.2026: geschlossene Höhle mit nur einem Eingang → im Kreis rudern)
        self.loop = bool(cfg.get("path", {}).get("loop", False))
        self.back = 0.0 if self.loop else float(cfg.get("back_m", 80))
        self.end = 0.0 if self.loop else float(cfg.get("end_m", 70))
        self.zones = cfg["zones"]
        self.blend = float(cfg.get("blend_m", 60))
        self.offset = float(cfg.get("axis_offset_m", 5.0))   # Höhlenachse links der Hinfahrt (Rückfahrt liegt links)
        self.seed = int(cfg.get("seed", 3))
        self.exposure = float(cfg.get("exposure", 1.0))
        w = cfg.get("water", {})
        # Klares Wasser (Falk 03.12.2026): Grund sichtbar – Sand, Steine, versunkene Tropfsteine; Farbe nimmt mit der
        # Tiefe ab (Absorption je Meter, rot zuerst), Lichtnetz (Kaustik) auf dem Grund. clarity 0 = trüb wie bisher.
        self.clarity = float(w.get("clarity", 0.0))
        self.depth = float(w.get("depth_m", DEPTH))
        self.absorb = np.array(w.get("absorb", [0.16, 0.055, 0.04]))
        self.inscatter = np.array(w.get("inscatter", [0.004, 0.022, 0.026]))
        self.caustics = float(w.get("caustics", 0.7))
        self._centerline()

    # Werte je Zone, weich überblendet (s = Meter ab Start, negativ hinter dem Start)
    def zone_value(self, s, key, default=0.0):
        s = np.asarray(s, dtype=np.float64)
        if self.loop:
            s = np.mod(s, self.L)
        num = np.zeros_like(s)
        den = np.zeros_like(s)
        for z in self.zones:
            a, b = z["from"], z["to"]
            w = smoothstep(a - self.blend / 2, a + self.blend / 2, s) * (1 - smoothstep(b - self.blend / 2, b + self.blend / 2, s))
            if z is self.zones[0]:
                w = np.where(s < a, 1.0, w)
            if z is self.zones[-1]:
                w = np.where(s > b, 1.0, w)
            num += w * float(z.get(key, default))
            den += w
        return num / np.maximum(den, 1e-6)

    def zone_raw(self, s, key, default=0.0):
        """Wert der Zone, in der s liegt (ohne Überblendung; vor der ersten/nach der letzten Zone deren Wert)."""
        s = np.asarray(s, dtype=np.float64)
        if self.loop:
            s = np.mod(s, self.L)
        out = np.full_like(s, float(self.zones[0].get(key, default)))
        for z in self.zones:
            out = np.where(s >= z["from"], float(z.get(key, default)), out)
        return out

    def is_open(self, s):
        """offene Schlucht unter freiem Himmel (Zone "open": 1) statt Höhle."""
        return self.zone_raw(s, "open", 0.0) > 0.5

    def spans_closed(self):
        """Abschnitte [von, bis] der Hinfahrt (0…L) unter der Erde."""
        s = np.arange(0, self.L + 1e-6, 1.0)
        closed = ~self.is_open(s)
        spans, start = [], None
        for si, c in zip(s, closed):
            if c and start is None:
                start = si
            if not c and start is not None:
                spans.append([float(start), float(si)])
                start = None
        if start is not None:
            spans.append([float(start), float(self.L)])
        return spans

    def _centerline(self):
        c = self.cfg["path"]
        if self.loop:
            # geschlossene Linie: Radius mit Fourier-Wellen, auf die Länge L skaliert
            th = np.linspace(0, 2 * math.pi, 20001)
            r = np.ones_like(th)
            for amp, k, ph in c.get("lobes", [[0.25, 2, 0.4], [0.12, 3, 1.3], [0.05, 5, 0.2]]):
                r += amp * np.cos(k * th + ph)
            x, z = r * np.cos(th), r * np.sin(th)
            seg = np.hypot(np.diff(x), np.diff(z))
            per = seg.sum()
            x, z = x * self.L / per, z * self.L / per
            s = np.concatenate([[0], np.cumsum(seg * self.L / per)])
            tx, tz = np.gradient(x), np.gradient(z)
            if c.get("clockwise", False):
                x, z, tx, tz = x[::-1], z[::-1], -tx[::-1], -tz[::-1]
            x, z = x - x[0], z - z[0]
            self._s, self._x, self._z, self._tx, self._tz = s, x, z, tx, tz
            return
        s0, s1 = -self.back - 20, self.L + self.end + 20
        s = np.arange(s0, s1 + 1e-6, 0.5)
        h = np.full_like(s, math.radians(c.get("heading_deg", 20)))
        for amp, wl, ph in c["waves"]:
            # Kurswinkel = Summe von Sinuswellen (Grad, Wellenlänge m, Phase)
            h += math.radians(amp) * np.sin(2 * math.pi * s / wl + ph)
        # heading 0 = Nord (−z), im Uhrzeigersinn
        tx, tz = np.sin(h), -np.cos(h)
        x = np.cumsum(tx) * 0.5
        z = np.cumsum(tz) * 0.5
        i0 = np.argmin(np.abs(s))
        x -= x[i0]
        z -= z[i0]
        self._s, self._x, self._z, self._tx, self._tz = s, x, z, tx, tz

    def frame(self, s):
        """Punkt der Hinfahrt, Richtung und linke Normale bei s."""
        s = np.asarray(s, dtype=np.float64)
        if self.loop:
            s = np.mod(s, self.L)
        x = np.interp(s, self._s, self._x)
        z = np.interp(s, self._s, self._z)
        tx = np.interp(s, self._s, self._tx)
        tz = np.interp(s, self._s, self._tz)
        n = np.hypot(tx, tz)
        tx, tz = tx / n, tz / n
        nx, nz = tz, -tx        # links der Fahrtrichtung (x Ost, z Süd)
        return x, z, tx, tz, nx, nz

    # Querschnitt: t ∈ [0, 1) läuft unten in der Mitte los, über die rechte Wand, Decke, linke Wand zurück
    def profile(self, s, t):
        """lokale Koordinaten (lx nach links, ly nach oben) vor der Verformung; s, t gleiche Form."""
        W = self.zone_value(s, "w")
        H = self.zone_value(s, "h")
        pt = self.zone_value(s, "p_top", 2.2)
        Wc = self.zone_value(s, "channel", 1e3)
        bank_h = self.zone_value(s, "bank_h", 0.6)
        th = 2 * math.pi * t - math.pi / 2
        c, sn = np.cos(th), np.sin(th)
        pb = 4.0
        p = np.where(sn >= 0, pt, pb)
        fl, fr, fh = self.mod(s)
        lx = -W * np.sign(c) * np.abs(c) ** (2 / p)          # t klein → rechts (−lx), dann Decke, dann links
        lx = lx * np.where(lx > 0, fl, fr)
        D = self.zone_value(s, "depth", self.depth)
        ly = np.where(sn >= 0, H * fh, D) * np.sign(sn) * np.abs(sn) ** (2 / p)
        bank = (np.abs(lx) > Wc) & (ly < bank_h)
        # Ufer: vom Rand der Fahrrinne über 4 m schräg zum Sims hinauf (statt senkrechter Stufe)
        ramp = smoothstep(Wc, Wc + 4.0, np.abs(lx))
        ly = np.where(bank, np.maximum(ly, ly + (bank_h - ly) * ramp), ly)
        # Schlucht (offen): Decke weg, statt dessen Felskante (Plateau) nach aussen; die Wände bleiben senkrecht
        op = self.is_open(s)
        if np.any(op):
            R = self.zone_value(s, "rim", 45.0)
            rise = self.zone_value(s, "rim_rise", 8.0)
            u = np.abs(c) ** (2 / p)                         # 0 Mitte … 1 Wand
            ceil = op & (sn > 0) & (u < 0.93)
            frac = u / 0.93
            side = np.where(c > 0, -1.0, 1.0)              # c > 0 → rechts (−lx)
            Wside = W * np.where(side > 0, fl, fr)
            lx = np.where(ceil, side * (Wside + R * (1 - frac)), lx)
            ly = np.where(ceil, H * fh + rise * np.clip(1 - frac, 0, 1) ** 0.7, ly)
        return lx, ly, W, H, Wc, bank

    def t_even(self, s, n):
        """Parameter t je Abschnitt s für n Punkte in gleichem Abstand entlang des Querschnitts (Bogenlänge)."""
        s = np.asarray(s, dtype=np.float64)
        tt = np.linspace(0, 1, 961)
        S = np.repeat(s[:, None], len(tt), 1)
        lx, ly, *_ = self.profile(S, np.broadcast_to(tt, S.shape))
        seg = np.hypot(np.diff(lx, axis=1), np.diff(ly, axis=1))
        cum = np.concatenate([np.zeros((len(s), 1)), np.cumsum(seg, axis=1)], axis=1)
        cum /= cum[:, -1:]
        u = np.linspace(0, 1, n)
        return np.stack([np.interp(u, cum[i], tt) for i in range(len(s))])

    def mod(self, s):
        """unregelmässige Höhle: linke/rechte Wand und Decke schwanken entlang der Strecke (Faktoren)."""
        s = np.asarray(s, dtype=np.float64)
        if self.loop:
            ang = 2 * math.pi * s / self.L
            rr = self.L * 0.011 / (2 * math.pi)
            q = np.stack([rr * np.cos(ang), rr * np.sin(ang), np.zeros_like(s)], -1)
        else:
            q = np.stack([s * 0.011, np.zeros_like(s), np.zeros_like(s)], -1)
        fl = 1 + 0.17 * fbm(q, 3, self.seed + 31)
        fr = 1 + 0.17 * fbm(q, 3, self.seed + 33)
        fh = 1 + 0.22 * fbm(q * 0.8, 3, self.seed + 35)
        return fl, fr, fh

    def walls(self, s):
        """halbe Breite links/rechts auf Wasserhöhe und Höhe (mit den Schwankungen)."""
        fl, fr, fh = self.mod(s)
        W, H = self.zone_value(s, "w"), self.zone_value(s, "h")
        return W * fl, W * fr, H * fh

    def surface(self, s, t, fine=False):
        """Weltpunkte der Felsoberfläche (…, 3) und Maske Bank."""
        x, z, tx, tz, nx, nz = self.frame(s)
        lx, ly, W, H, Wc, bank = self.profile(s, t)
        cx = x + self.offset * nx
        cz = z + self.offset * nz
        base = np.stack([cx + lx * nx, ly, cz + lx * nz], axis=-1)
        amp = self.zone_value(s, "rough", 1.5)
        # Verformung nach aussen (radial vom Querschnittsmittelpunkt in 30 % der Höhe)
        rx, ry = lx, ly - 0.3 * H
        rn = np.maximum(np.hypot(rx, ry), 1e-6)
        rx, ry = rx / rn, ry / rn
        q = base * np.array([0.045, 0.07, 0.045])            # Gestein: waagrecht gestreckte Formen (Schichten)
        d = fbm(q, 4, self.seed) * amp
        d += fbm(base * 0.016, 2, self.seed + 3) * amp * 1.3            # grosse Buchten und Kuppeln
        d += fbm(base * np.array([0.25, 0.12, 0.25]), 3, self.seed + 5) * amp * 0.35
        if fine:
            d += fbm(base * 1.1, 3, self.seed + 9) * 0.18 + fbm(base * 4.0, 2, self.seed + 13) * 0.05
        near_water = smoothstep(-1.0, 3.0, ly)               # an der Wasserlinie ruhiger, Fahrrinne bleibt frei
        d = d * (0.35 + 0.65 * near_water)
        d = np.where(bank, 0.0, d)
        disp = np.stack([rx * nx * d, ry * d, rx * nz * d], axis=-1)
        pts = base + disp
        # Bänke: nur leicht wellig in der Höhe, zur Fahrrinne hin kleine Stufe
        bump = fbm(base * np.array([0.08, 0.0, 0.08]), 3, self.seed + 21) * 0.35
        if fine:
            bump = bump + fbm(base * 0.9, 2, self.seed + 23) * 0.06
        pts[..., 1] = np.where(bank, pts[..., 1] + bump, pts[..., 1])
        # Grund: wellige Mulden und Rippen, unter der Fahrrinne nie flacher als 1,6 m
        uw = smoothstep(-0.8, -2.2, ly)
        pts[..., 1] = pts[..., 1] + self.floor_dv(base, fine) * uw
        pts[..., 1] = np.where(uw > 0.5, np.minimum(pts[..., 1], -1.6), pts[..., 1])
        return pts, bank, ly

    def floor_dv(self, base, fine=False):
        """Höhenabweichung des Grunds (m) an Weltpunkten (…, 3)."""
        dv = fbm(base * np.array([0.035, 0.0, 0.035]), 3, self.seed + 61) * 1.7
        dv = dv + fbm(base * np.array([0.22, 0.0, 0.22]), 3, self.seed + 63) * 0.35
        if fine:
            dv = dv + fbm(base * np.array([1.4, 0.0, 1.4]), 2, self.seed + 65) * 0.07
        return dv

    def floor_y(self, x, z, s):
        """Höhe des Grunds an einem Punkt (grob, für Steine)."""
        D = float(self.zone_value(s, "depth", self.depth))
        dv = float(self.floor_dv(np.array([x, 0.0, z])))
        return min(-D + dv, -1.6)

    def underwater(self, rgb, P, light=None):
        """Farbe unter Wasser: Absorption auf dem Weg hinab und zurück, etwas Streulicht."""
        if self.clarity <= 0:
            return rgb
        depth = np.clip(-P[..., 1], 0, None)[..., None]
        T = np.exp(-self.absorb * depth * 1.7)
        return rgb * T + self.inscatter * (1 - T)

    def caustic(self, P):
        """Lichtnetz auf dem Grund (0…1), zwei verschobene Schichten."""
        q = P * np.array([0.55, 0.0, 0.55])
        warp = fbm(q * 0.5, 2, 91)[..., None] * np.array([1.0, 0.0, 1.0])
        a = 1 - np.abs(vnoise3(q + warp, 93))
        b = 1 - np.abs(vnoise3(q * 1.37 + 3.1 - warp, 95))
        return np.clip(a ** 7 + b ** 7, 0, 1)


# ----------------------------------------------------------------------------------------------------------------
# Licht

def lamps_for(cave):
    """Strahler an beiden Wänden, abwechselnd, knapp über dem Wasser bzw. auf den Bänken, nach oben gerichtet."""
    rng = np.random.default_rng(cave.seed + 101)
    lamps = []
    s = -cave.back + 12
    side = 1
    while s < cave.L + cave.end - 8:
        if cave.is_open(s):                                  # Schlucht unter freiem Himmel: keine Strahler
            s += 10
            continue
        spacing = float(cave.zone_value(s, "lamp_spacing", 30))
        col = np.array([cave.zone_value(s, k) for k in ("lamp_r", "lamp_g", "lamp_b")])
        power = float(cave.zone_value(s, "lamp_power", 1.0))
        x, z, tx, tz, nx, nz = cave.frame(s)
        lx, ly, W, H, Wc, bank = cave.profile(np.array([s]), np.array([0.75 if side > 0 else 0.25]))
        Wl, Wr, Hm = cave.walls(np.array([s]))
        Wc = float(Wc[0])
        W = float(Wl[0]) if side > 0 else float(Wr[0])
        H = float(Hm[0])
        bank_h = float(cave.zone_value(s, "bank_h", 0.6))
        lat = (Wc + 5.0) if Wc < W - 8 else (W - 2.8)      # auf der Bank nahe der Rinne bzw. vor der Wand
        lat = side * lat
        cx = float(x) + cave.offset * float(nx)
        cz = float(z) + cave.offset * float(nz)
        y = (bank_h + 0.3) if Wc < W - 8 else 0.5
        pos = np.array([cx + lat * float(nx), y, cz + lat * float(nz)])
        # Richtung: nach oben und zur Wand hin
        out = np.array([side * float(nx), 0.0, side * float(nz)])
        aim = np.array([0, 1.0, 0]) * 0.8 + out * 0.6
        aim /= np.linalg.norm(aim)
        jitter = 0.85 + 0.3 * rng.random()
        lamps.append({"pos": pos, "dir": aim, "color": col, "power": power * jitter * (W + H) ** 2 * 0.22,
                      "cone": 0.15, "s": s})
        # zweiter, schwächerer Strahler quer über die Rinne auf die andere Wand (füllt das Gewölbe)
        lamps.append({"pos": pos + np.array([0, 0.2, 0]), "dir": np.array([-out[0] * 0.7, 0.7, -out[2] * 0.7]),
                      "color": col, "power": power * 0.15 * (W + H) ** 2 * 0.22, "cone": -0.2, "s": s, "fill": True})
        side = -side
        s += spacing * (0.8 + 0.4 * rng.random())
    # Unterwasserstrahler (klares Wasser): an der Wand knapp unter der Oberfläche, schräg nach unten auf den Grund
    if cave.clarity > 0:
        uw = cave.cfg.get("water", {})
        sp = float(uw.get("lamp_spacing", 34))
        ucol = np.array(uw.get("lamp_color", [0.55, 0.92, 1.0]))
        upow = float(uw.get("lamp_power", 220))
        s = -cave.back + 20
        side = -1
        while s < cave.L + cave.end - 12:
            if cave.is_open(s):
                s += 10
                continue
            x, z, tx, tz, nx, nz = cave.frame(s)
            Wl, Wr, _ = cave.walls(np.array([s]))
            W = float(Wl[0]) if side > 0 else float(Wr[0])
            Wc = float(cave.zone_value(s, "channel", 1e3))
            lat = side * (min(W, Wc) - 2.6)
            cx = float(x) + cave.offset * float(nx)
            cz = float(z) + cave.offset * float(nz)
            pos = np.array([cx + lat * float(nx), -1.1, cz + lat * float(nz)])
            inward = -np.array([side * float(nx), 0.0, side * float(nz)])
            d = inward * 0.55 + np.array([0, -0.83, 0])
            lamps.append({"pos": pos, "dir": d / np.linalg.norm(d), "color": ucol,
                          "power": upow * (0.85 + 0.3 * rng.random()), "cone": -0.1, "s": s, "underwater": True})
            side = -side
            s += sp * (0.8 + 0.4 * rng.random())
    # Akzente je Zone (z. B. farbige Fluter auf Tropfsteingruppen)
    for z in cave.zones:
        for acc in z.get("accents", []):
            sa = acc["s"]
            x, z_, tx, tz, nx, nz = cave.frame(sa)
            cx = float(x) + cave.offset * float(nx)
            cz = float(z_) + cave.offset * float(nz)
            lat = acc.get("lat", 0.0)
            pos = np.array([cx + lat * float(nx), acc.get("y", 1.0), cz + lat * float(nz)])
            d = np.array(acc.get("dir", [0, 1, 0]), dtype=float)
            d = d / np.linalg.norm(d)
            lamps.append({"pos": pos, "dir": d, "color": np.array(acc["color"], float), "power": acc["power"],
                          "cone": acc.get("cone", -0.3), "s": sa})
    return lamps


def illuminate(P, N, lamps, ambient, wrap=0.0):
    """Licht an Punkten P (…, 3) mit Normalen N: Summe der Strahler, Abfall 1/d², weicher Kegel."""
    shape = P.shape[:-1]
    P2 = P.reshape(-1, 3)
    N2 = N.reshape(-1, 3)
    out = np.tile(np.asarray(ambient, float), (len(P2), 1))
    lo, hi = P2.min(axis=0) - 160, P2.max(axis=0) + 160
    for L in lamps:
        if np.any(L["pos"] < lo) or np.any(L["pos"] > hi):
            continue
        v = L["pos"] - P2
        d2 = np.einsum("ij,ij->i", v, v)
        d = np.sqrt(d2) + 1e-6
        ldir = v / d[:, None]
        ndl = np.einsum("ij,ij->i", N2, ldir)
        ndl = np.clip((ndl + wrap) / (1 + wrap), 0, 1)
        spot = np.clip((np.einsum("ij,j->i", -ldir, L["dir"]) - L["cone"]) / (1 - L["cone"]), 0, 1) ** 1.5
        att = L["power"] / (d2 + 9.0)
        out += (ndl * spot * att)[:, None] * L["color"][None, :]
    return out.reshape(*shape, 3)


def daylight(cave, P, N, S):
    """Tageslicht in offenen Abschnitten (und als Streulicht ein Stück in die Höhle): Sonne mit dem Schatten der
    gegenüberliegenden Felskante (im Querschnitt gerechnet), Himmelslicht nach Öffnung."""
    dl = cave.cfg.get("daylight")
    if not dl:
        return 0.0
    openb = cave.zone_value(S, "open", 0.0)                  # weich: Streulicht hinter dem Portal
    if np.all(openb <= 1e-3):
        return 0.0
    az, el = math.radians(dl.get("sun_az", 235)), math.radians(dl.get("sun_el", 52))
    Ls = np.array([math.sin(az) * math.cos(el), math.sin(el), -math.cos(az) * math.cos(el)])
    sun = np.array(dl.get("sun", [2.2, 2.05, 1.8]))
    sky = np.array(dl.get("sky", [0.30, 0.42, 0.62]))
    x, z, tx, tz, nx, nz = cave.frame(S)
    cx, cz = x + cave.offset * nx, z + cave.offset * nz
    lx = (P[..., 0] - cx) * nx + (P[..., 2] - cz) * nz
    y = P[..., 1]
    H = cave.zone_value(S, "h")
    Wl, Wr, Hm = cave.walls(S)
    sl = Ls[0] * nx + Ls[2] * nz                             # Sonne seitlich (positiv = links)
    sv = Ls[1]
    wall = np.where(sl > 0, Wl, -Wr)
    k = np.where(np.abs(sl) > 1e-3, (wall - lx) / np.where(np.abs(sl) > 1e-3, sl, 1.0), 1e9)
    top = Hm
    shadow = (k > 0) & (y + k * sv < top) & (y < top - 0.5)   # k = Weg entlang der Sonnenrichtung bis zur Kante
    ndl = np.clip(np.einsum("...i,i->...", N, Ls), 0, 1)
    op = cave.is_open(S).astype(float)
    sunlit = ndl * (~shadow) * op
    depth_view = np.clip(0.35 + 0.65 * np.clip(y / np.maximum(H, 1), 0, 1), 0, 1)
    skyv = np.clip(0.45 + 0.55 * N[..., 1], 0, 1) * depth_view * openb
    return sunlit[..., None] * sun + skyv[..., None] * sky


def tonemap(rgb):
    x = 1 - np.exp(-rgb * 1.3)
    x = np.clip(x, 0, 1)
    return np.where(x <= 0.0031308, 12.92 * x, 1.055 * np.power(x, 1 / 2.4) - 0.055)


def rock_albedo(P, ly, bank, cave, s):
    """Kalkstein: Schichten, Sinterfahnen, nasse dunkle Zone an der Wasserlinie, Lampenflora (grün) nahe Strahlern."""
    base = np.array(cave.cfg.get("rock_rgb", [0.62, 0.55, 0.46]))
    warm = np.array([0.70, 0.56, 0.40])
    grey = np.array([0.50, 0.50, 0.49])
    n1 = fbm(P * np.array([0.03, 0.03, 0.03]), 3, 41)
    strata = np.sin(P[..., 1] * 1.9 + fbm(P * 0.05, 3, 43) * 4.0) * 0.5 + 0.5
    streak = fbm(P * np.array([0.5, 0.04, 0.5]), 3, 47)                 # senkrechte Sinterfahnen
    mix = np.clip(0.5 + 0.8 * n1, 0, 1)[..., None]
    col = base * (1 - mix) + (warm * 0.6 + grey * 0.4) * mix
    col = col * (0.86 + 0.14 * strata[..., None]) * (0.9 + 0.25 * np.clip(streak, -1, 1)[..., None])
    wl = 1.2 + 0.9 * fbm(P * np.array([0.12, 0.0, 0.12]), 3, 53)
    wet = 1 - smoothstep(wl - 0.5, wl + 0.5, ly)
    col = col * (1 - 0.3 * wet[..., None])
    if cave.clarity > 0:
        sandy = smoothstep(-1.3, -2.4, ly)
        rip = 0.5 + 0.5 * np.sin((P[..., 0] * 0.8 + P[..., 2] * 0.55) * 2.4 + fbm(P * 0.2, 2, 55) * 3.0)
        sand = np.array([0.82, 0.78, 0.68]) * (0.86 + 0.14 * rip)[..., None] * (0.9 + 0.2 * fbm(P * 0.9, 2, 57))[..., None]
        peb = smoothstep(0.25, 0.45, vnoise3(P * 2.6, 59)) * smoothstep(-0.2, 0.3, fbm(P * 0.12, 2, 58))
        sand = sand * (1 - 0.45 * peb[..., None]) + np.array([0.45, 0.42, 0.38]) * 0.45 * peb[..., None]
        col = col * (1 - sandy[..., None]) + sand * sandy[..., None]
    bank_col = np.array([0.52, 0.47, 0.40]) * (0.85 + 0.3 * fbm(P * 0.6, 2, 51))[..., None]
    col = np.where(bank[..., None], bank_col, col)
    return np.clip(col, 0, 1)


def glowworms(P, ly, H, cave, s):
    """bläulich-grüne Lichtpunkte an der Decke (Zonen mit "glowworms": Dichte)."""
    dens = cave.zone_value(s, "glowworms", 0.0)
    if np.all(dens <= 0):
        return 0.0
    cell = 0.9          # grössere, weichere Punkte: mit 0,5 m wurden sie nah an der Kamera zu Rechtecken
    q = np.floor(P / cell).astype(np.int64)
    rnd = _hash3(q[..., 0], q[..., 1], q[..., 2], 77) * 0.5 + 0.5
    # Punkt in der Zellmitte, weich auslaufend (gegen Streifen bei flachem Blick)
    fr = P / cell - q - 0.5
    soft = np.clip(1 - np.sqrt(np.sum(fr * fr, axis=-1)) / 0.45, 0, 1) ** 1.5
    rnd2 = vnoise3(P * 0.15, 79) * 0.5 + 0.5                       # dichte und lichte Stellen
    top = smoothstep(0.35, 0.75, ly / np.maximum(H, 1))
    p_on = 0.3 * dens * top * (0.3 + 1.4 * rnd2)
    spots = (rnd > 1 - p_on) * soft * (0.55 + 0.45 * rnd2)
    return spots[..., None] * np.array([0.35, 0.95, 1.0]) * 1.6


# ----------------------------------------------------------------------------------------------------------------
# Meshes

def ring_count(cave, s_list):
    """Punkte je Ring für einen Abschnitt: aus dem grössten Umfang."""
    t = np.linspace(0, 1, 400, endpoint=False)
    best = 0
    for s in s_list:
        pts, _, _ = cave.surface(np.full_like(t, s), t)
        per = np.sum(np.linalg.norm(np.diff(np.vstack([pts, pts[:1]]), axis=0), axis=1))
        best = max(best, per)
    return int(math.ceil(best / VERT_DS)), best


def build_tube(cave, out_dir, lamps):
    s_start = -cave.back
    s_end = cave.L + cave.end
    rings = (np.linspace(0, cave.L, int(round(cave.L / RING_DS)) + 1) if cave.loop
             else np.arange(s_start, s_end + 1e-6, RING_DS))
    n_r = len(rings)
    meshes = []
    tex_dir = out_dir
    tex_dir.mkdir(parents=True, exist_ok=True)
    ambient = np.array(cave.cfg.get("ambient", [0.05, 0.045, 0.04]))
    ci = 0
    for a in range(0, n_r - 1, CHUNK_RINGS):
        b = min(a + CHUNK_RINGS + 1, n_r)        # ein Ring Überlappung zum nächsten Abschnitt
        if a > 0:
            a0 = a - 1                            # und einer nach hinten: verdeckt Haarrisse zwischen den Abschnitten
        else:
            a0 = a
        ss = rings[a0:b]
        nv, per = ring_count(cave, ss[:: max(1, len(ss) // 4)])
        nv = max(nv, 48)
        t = np.linspace(0, 1, nv + 1)               # letzte Spalte = erste (Naht mit eigener UV); t hier = Bogenlänge
        S = np.repeat(ss[:, None], len(t), 1)
        T = cave.t_even(ss, len(t))
        pts, bank, ly = cave.surface(S, T)
        # Enden schliessen: am Ausgang (hinten) und am Wasserfall (vorne) läuft der Querschnitt in 12 m zusammen
        # (das Ende vorne bleibt offen genug für den Wasserfall, hinten das Tageslicht-Portal)
        verts = pts.reshape(-1, 3)
        uv = np.stack([np.repeat((ss - ss[0]) / max(ss[-1] - ss[0], 1e-6), len(t)),
                       np.tile(t, len(ss))], axis=-1)
        rows, cols = len(ss), len(t)
        idx = np.arange(rows * cols).reshape(rows, cols)
        q0, q1, q2, q3 = idx[:-1, :-1], idx[1:, :-1], idx[1:, 1:], idx[:-1, 1:]
        opr = cave.is_open(ss)
        cross = (T[:, :-1] < 0.5) & (T[:, 1:] >= 0.5)
        keep = ~((opr[:-1] & opr[1:])[:, None] & (cross[:-1] | cross[1:]))
        keep = keep & (opr[:-1] == opr[1:])[:, None]          # Übergang Schlucht ↔ Höhle: eigene Felswand (portal_faces)
        faces = np.concatenate([np.stack([q0, q1, q2], -1)[keep].reshape(-1, 3),
                                np.stack([q0, q2, q3], -1)[keep].reshape(-1, 3)])
        # Wicklung: Normale muss zur Achse zeigen (wir schauen von innen)
        fn = np.cross(verts[faces[:, 1]] - verts[faces[:, 0]], verts[faces[:, 2]] - verts[faces[:, 0]])
        x, z, tx, tz, nx, nz = cave.frame(ss[len(ss) // 2])
        center = np.array([float(x) + cave.offset * float(nx), 5.0, float(z) + cave.offset * float(nz)])
        fc = verts[faces].mean(axis=1)
        inward = np.einsum("ij,ij->i", fn, center - fc)
        # nur Wände knapp über dem Wasser zählen: In Schluchten zeigen die Plateaus nach oben (von der Achse weg) und
        # waren in der Mehrheit – dann wurde der ganze Abschnitt umgedreht, RealityKit blendete die Wände aus
        # (Simulatortest 05.12.2026: „schwebende Platten, Himmel darunter“)
        wall = (fc[:, 1] > 0.5) & (fc[:, 1] < 8.0)
        if np.mean(inward[wall] > 0 if wall.any() else inward > 0) < 0.5:
            faces = faces[:, [0, 2, 1]]
        # Textur in feiner Auflösung: Licht × Gestein
        tw = int(math.ceil((ss[-1] - ss[0]) / TEXEL)) + 1
        th = min(int(math.ceil(per / TEXEL)), TEX_MAX)
        su = np.linspace(ss[0], ss[-1], tw)
        tv = np.linspace(0, 1, th)
        SU = np.repeat(su[:, None], th, 1)
        TV = cave.t_even(su, th)
        P, bnk, lyy = cave.surface(SU, TV, fine=True)
        du = np.gradient(P, axis=0)
        dv = np.gradient(P, axis=1)
        N = np.cross(du, dv)
        N /= np.maximum(np.linalg.norm(N, axis=-1, keepdims=True), 1e-9)
        # Normale nach innen drehen (wie die Dreiecke)
        Cx = np.interp(SU, cave._s, cave._x)
        Cz = np.interp(SU, cave._s, cave._z)
        to_c = np.stack([Cx - P[..., 0], 5.0 - P[..., 1], Cz - P[..., 2]], -1)
        # ein Vorzeichen für den ganzen Abschnitt (die Parametrisierung ist überall gleich orientiert), bestimmt an den
        # Wänden über dem Wasser; je Punkt gedreht zeigten die Plateaus der Schlucht nach unten (dunkel)
        dots = np.einsum("...i,...i->...", N, to_c)
        wallm = (P[..., 1] > 0.5) & (P[..., 1] < 8.0)
        if np.mean(dots[wallm] < 0 if wallm.any() else dots < 0) > 0.5:
            N = -N
        light = (illuminate(P, N, lamps, ambient) + daylight(cave, P, N, SU)) * cave.exposure
        if cave.clarity > 0:
            uwm = smoothstep(-1.0, -2.0, P[..., 1]) * np.clip(N[..., 1], 0, 1)
            light = light * (1 + cave.caustics * 1.4 * (cave.caustic(P) * uwm)[..., None])
        Hs = cave.zone_value(SU, "h")
        alb = rock_albedo(P, lyy, bnk, cave, SU)
        opn = cave.is_open(SU)
        if np.any(opn):
            # Schlucht: Pflanzen auf Kanten und Simsen, Moos in feuchten Rissen, Dschungel auf dem Plateau
            n1 = fbm(P * 0.09, 3, 101)
            ledge = smoothstep(0.35, 0.7, N[..., 1]) * smoothstep(1.0, 3.0, lyy)
            plateau = smoothstep(Hs - 1.5, Hs + 0.5, lyy) * smoothstep(0.35, 0.65, N[..., 1])   # nur flach
            moss = smoothstep(0.15, 0.45, n1) * smoothstep(0.5, 4.0, lyy) * 0.6
            veg = np.clip(np.maximum.reduce([ledge * smoothstep(-0.2, 0.2, n1 + 0.3), plateau, moss]), 0, 1) * opn
            green = np.array([0.18, 0.32, 0.11]) * (0.75 + 0.5 * vnoise3(P * 0.7, 103) * 0.5 + 0.25)[..., None]
            alb = alb * (1 - veg[..., None]) + green * veg[..., None]
        rgb = cave.underwater(alb * light, P) + glowworms(P, lyy, Hs, cave, SU)
        img = (tonemap(rgb) * 255).astype(np.uint8)
        # Bild: x = t (um den Querschnitt), y = s; USD v = 1 oben → v = t, u = s
        im = Image.fromarray(np.transpose(img, (1, 0, 2))[::-1])     # Zeilen = t (oben t = 1), Spalten = s
        name = f"rock_{ci:03d}"
        im.save(tex_dir / f"{name}.jpg", quality=84)
        meshes.append({"name": name, "verts": verts, "faces": faces, "uv": uv, "tex": f"{name}.jpg"})
        ci += 1
    return meshes + portal_faces(cave, rings, lamps, out_dir, ambient)


def portal_faces(cave, rings, lamps, out_dir, ambient):
    """Felswand am Höhlenmund: Querschnitt der Schlucht (samt Kanten, oben gerade geschlossen) mit dem Querschnitt der
    Höhle als Loch, in der Ebene zwischen dem letzten offenen und dem ersten geschlossenen Ring."""
    import mapbox_earcut as earcut
    meshes = []
    opn = cave.is_open(rings)
    n = 480
    for k in np.nonzero(opn[:-1] != opn[1:])[0]:
        s_open, s_closed = (rings[k], rings[k + 1]) if opn[k] else (rings[k + 1], rings[k])
        t_o = cave.t_even(np.array([s_open]), n)[0][:-1]
        t_c = cave.t_even(np.array([s_closed]), n)[0][:-1]
        Po, _, _ = cave.surface(np.full_like(t_o, s_open), t_o)
        Pc, _, _ = cave.surface(np.full_like(t_c, s_closed), t_c)
        sm = 0.5 * (s_open + s_closed)
        x, z, tx, tz, nx, nz = cave.frame(sm)
        C = np.array([float(x), 0.0, float(z)])
        nvec = np.array([float(nx), 0.0, float(nz)])
        tvec = np.array([float(tx), 0.0, float(tz)])
        def loc(P):
            return np.stack([(P - C) @ nvec, P[:, 1]], -1)
        A, B = loc(Po), loc(Pc)
        # Aussenrand: Rechteck um Schlucht samt Kanten (hinter den Felswänden liegt es im Berg und bleibt unsichtbar);
        # so umschliesst es den Höhlenmund auch dort, wo die Höhle breiter ist als die Schlucht
        x0 = min(A[:, 0].min(), B[:, 0].min() - 4)
        x1 = max(A[:, 0].max(), B[:, 0].max() + 4)
        y0 = min(A[:, 1].min(), B[:, 1].min()) - 1.0
        # oben auf Höhe der Schluchtwand abschliessen, nicht auf der Höhe der ansteigenden Plateaus: sonst ragte ein
        # glatter Block über die Kante in den Himmel (Nachtest 05.12.2026)
        _, _, Hm = cave.walls(np.array([s_open]))
        y1 = max(float(Hm[0]) + 1.5, B[:, 1].max() + 4)
        nb = 24
        top = np.stack([np.linspace(x1, x0, nb), np.full(nb, y1)], -1)
        left = np.stack([np.full(nb, x0), np.linspace(y1, y0, nb)], -1)
        bot = np.stack([np.linspace(x0, x1, nb), np.full(nb, y0)], -1)
        right = np.stack([np.full(nb, x1), np.linspace(y0, y1, nb)], -1)
        Ar = np.vstack([top[:-1], left[:-1], bot[:-1], right[:-1]])
        verts2 = np.vstack([Ar, B])
        idx = np.asarray(earcut.triangulate_float64(verts2, np.array([len(Ar), len(Ar) + len(B)], dtype=np.uint32)))
        if len(idx) == 0:
            continue
        faces = idx.reshape(-1, 3)
        Ar3 = C[None, :] + Ar[:, 0:1] * nvec[None, :]
        Ar3[:, 1] = Ar[:, 1]
        V = np.vstack([Ar3, Pc])
        # sichtbar von der offenen Seite
        to_open = -tvec if s_open < s_closed else tvec
        fn = np.cross(V[faces[:, 1]] - V[faces[:, 0]], V[faces[:, 2]] - V[faces[:, 0]])
        if np.mean(fn @ to_open > 0) < 0.5:
            faces = faces[:, [0, 2, 1]]
        lo, hi = verts2.min(axis=0), verts2.max(axis=0)
        uv = (verts2 - lo) / np.maximum(hi - lo, 1e-6)
        size = 1024
        gu, gv = np.meshgrid(np.linspace(0, 1, size), np.linspace(1, 0, size))
        lat = lo[0] + gu * (hi[0] - lo[0])
        up = lo[1] + gv * (hi[1] - lo[1])
        P = C[None, None, :] + lat[..., None] * nvec[None, None, :]
        P[..., 1] = up
        N = np.tile(to_open, (size, size, 1)) + np.stack([vnoise3(P * 0.3, 111), vnoise3(P * 0.3, 113) * 0.5,
                                                         vnoise3(P * 0.3, 115)], -1) * 0.45
        N /= np.linalg.norm(N, axis=-1, keepdims=True)
        Sg = np.full(P.shape[:-1], float(s_open))
        light = (illuminate(P, N, lamps, ambient) + daylight(cave, P, N, Sg)) * cave.exposure
        alb = rock_albedo(P, up, np.zeros_like(up, bool), cave, Sg)
        moss = smoothstep(0.1, 0.5, fbm(P * 0.08, 3, 117)) * 0.5
        alb = alb * (1 - moss[..., None]) + np.array([0.18, 0.30, 0.11]) * moss[..., None]
        img = tonemap(cave.underwater(alb * light, P))
        name = f"portal_{int(round(sm)):05d}"
        Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8)).save(out_dir / f"{name}.jpg", quality=86)
        meshes.append({"name": name, "verts": V, "faces": faces, "uv": uv, "tex": f"{name}.jpg"})
    return meshes


def end_caps(cave, lamps):
    """Scheiben an beiden Enden: Tageslicht-Portal hinten, Felswand mit Wasserfall vorne."""
    caps = []
    start_kind = "fall" if cave.is_open(-cave.back) else "portal"   # Schlucht beginnt an einem Wasserfall
    for which, s, sign in ((start_kind, -cave.back, -1), ("fall", cave.L + cave.end, 1)):
        t = np.linspace(0, 1, 160, endpoint=False)
        pts, _, _ = cave.surface(np.full_like(t, s), t)
        x, z, tx, tz, nx, nz = cave.frame(s)
        c = pts.mean(axis=0)
        # leicht nach aussen gewölbt (Nische)
        c = c + np.array([float(tx), 0, float(tz)]) * sign * 6.0
        verts = np.vstack([c[None, :], pts])
        faces = np.array([[0, 1 + i, 1 + (i + 1) % len(t)] for i in range(len(t))])
        fn = np.cross(verts[faces[:, 1]] - verts[faces[:, 0]], verts[faces[:, 2]] - verts[faces[:, 0]])
        inward_dir = -np.array([float(tx), 0, float(tz)]) * sign
        if np.mean(fn @ inward_dir > 0) < 0.5:
            faces = faces[:, [0, 2, 1]]
        caps.append({"which": which, "sign": sign, "verts": verts, "faces": faces, "center": c, "s": s,
                     "t": np.array([float(tx), 0, float(tz)]), "n": np.array([float(nx), 0, float(nz)])})
    return caps


def cap_textures(cave, caps, out_dir, lamps):
    """Portal: helles Tageslicht mit grünem Rand (Blätter), Fels darum; Wasserfall: Felswand mit weisser Fahne."""
    meshes = []
    for cap in caps:
        v, c = cap["verts"], cap["center"]
        # planare UV im Querschnitt
        lat = (v - c) @ cap["n"]
        up = v[:, 1]
        u = (lat - lat.min()) / max(np.ptp(lat), 1e-6)
        w = (up - up.min()) / max(np.ptp(up), 1e-6)
        uv = np.stack([u, w], -1)
        size = 1024
        gu, gv = np.meshgrid(np.linspace(0, 1, size), np.linspace(1, 0, size))
        latg = lat.min() + gu * np.ptp(lat)
        upg = up.min() + gv * np.ptp(up)
        P = c[None, None, :] + latg[..., None] * cap["n"][None, None, :]
        P[..., 1] = upg
        if cap["which"] == "portal":
            # Öffnung: Ellipse über dem Wasser, aussen Fels
            cx0 = (lat.max() + lat.min()) / 2
            r = np.hypot((latg - cx0) / (0.38 * np.ptp(lat)), (upg - 0.42 * up.max()) / (0.42 * up.max()))
            r = r + 0.12 * fbm(P * 0.15, 3, 61)
            sky = np.stack([0.80 + 0.2 * gv, 0.90 + 0.1 * gv, 1.0 + 0 * gv], -1) * 1.0
            leaves = np.array([0.20, 0.42, 0.14]) * (0.6 + 0.6 * vnoise3(P * 1.7, 63))[..., None]
            rock = rock_albedo(P, upg, np.zeros_like(upg, bool), cave, cap["s"]) * 0.55
            m_open = smoothstep(1.0, 0.9, r)
            m_leaf = smoothstep(1.12, 0.96, r) * (1 - m_open) * (vnoise3(P * 0.9, 65) > -0.3)
            img = rock * (1 - m_open[..., None]) + sky * m_open[..., None]
            img = img * (1 - m_leaf[..., None]) + leaves * m_leaf[..., None]
            img = np.clip(img, 0, 1) ** (1 / 1.1)
        else:
            N = np.tile(-cap["sign"] * cap["t"], (size, size, 1))
            N = N + np.stack([vnoise3(P * 0.8, 67), vnoise3(P * 0.8, 69), vnoise3(P * 0.8, 71)], -1) * 0.4
            N /= np.linalg.norm(N, axis=-1, keepdims=True)
            Sg = np.full(P.shape[:-1], float(cap["s"]))
            light = (illuminate(P, N, lamps, cave.cfg.get("ambient", [0.05, 0.045, 0.04]))
                     + daylight(cave, P, N, Sg)) * cave.exposure
            alb = rock_albedo(P, upg, np.zeros_like(upg, bool), cave, cap["s"])
            img = tonemap(alb * light)
            # Wasserfall: Band in der Mitte, von oben bis zum Wasser, weisse Fäden
            cx0 = (lat.max() + lat.min()) / 2
            band = smoothstep(9.0, 6.0, np.abs(latg - cx0 + 3 * np.sin(upg * 0.08)))
            band *= smoothstep(up.max() * 0.92, up.max() * 0.7, upg) * (upg > -0.2)
            threads = 0.65 + 0.35 * vnoise3(np.stack([latg * 1.6, upg * 0.06, 0 * upg], -1), 73)
            white = np.array([0.88, 0.94, 1.0]) * threads[..., None]
            img = img * (1 - band[..., None]) + white * band[..., None]
        im = Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8))
        name = f"cap_{cap['which']}_{'start' if cap['sign'] < 0 else 'end'}"
        im.save(out_dir / f"{name}.jpg", quality=86)
        meshes.append({"name": name, "verts": v, "faces": cap["faces"], "uv": uv, "tex": f"{name}.jpg"})
    return meshes


PROFILES = {
    # (Anteil der Länge, Anteil des Radius); "tip": Spitze am Ende
    "tite": ([(0, 1.0), (0.3, 0.62), (0.62, 0.32), (0.88, 0.1)], True),
    "mite": ([(0, 1.0), (0.25, 0.78), (0.55, 0.55), (0.8, 0.4), (0.94, 0.24)], True),
    "crown": ([(0, 0.35), (0.15, 0.85), (0.45, 1.0), (0.75, 0.8), (0.93, 0.4)], True),
    "trunk": ([(0, 1.0), (1.0, 0.7)], False),
    "tower": ([(0, 1.0), (0.2, 0.9), (0.45, 0.78), (0.7, 0.58), (0.86, 0.4), (0.96, 0.18)], True),
    "rock": ([(0, 0.85), (0.25, 1.0), (0.55, 0.92), (0.8, 0.62), (0.95, 0.25)], True),
    "col": ([(0, 1.0), (0.1, 0.78), (0.28, 0.58), (0.5, 0.52), (0.72, 0.6), (0.9, 0.8), (1.0, 1.05)], False),
    # Kristall: sechseckiges Prisma mit Spitze (ohne Wackeln, damit die Flächen glatt bleiben)
    "xtal": ([(0, 0.9), (0.72, 1.0), (0.82, 0.82)], True),
    # Orgelpfeife: schlanke Sinterröhre an der Wand, hängend, unten abgerundet
    "pipe": ([(0, 1.0), (0.5, 0.92), (0.88, 0.8), (0.97, 0.45)], True),
}


def lathe(kind, base, axis, length, radius, sides=8, rng=None):
    """Drehkörper nach PROFILES[kind]; Punkte, Dreiecke, Höhe 0…1 und Winkel 0…1 je Punkt."""
    prof, tip = PROFILES[kind]
    axis = axis / np.linalg.norm(axis)
    a = np.array([1.0, 0, 0]) if abs(axis[0]) < 0.9 else np.array([0, 0, 1.0])
    u = np.cross(axis, a)
    u /= np.linalg.norm(u)
    w = np.cross(axis, u)
    pts, hgt, ang = [], [], []
    for f, rr in prof:
        for k in range(sides):
            phi = 2 * math.pi * k / sides
            wob = 1.0 + (0.25 * (rng.random() - 0.5) if rng is not None else 0)
            pts.append(base + axis * length * f + (u * math.cos(phi) + w * math.sin(phi)) * radius * rr * wob)
            hgt.append(f)
            ang.append(k / sides)
    faces = []
    for r in range(len(prof) - 1):
        for k in range(sides):
            a0, a1 = r * sides + k, r * sides + (k + 1) % sides
            b0, b1 = (r + 1) * sides + k, (r + 1) * sides + (k + 1) % sides
            faces += [[a0, b0, b1], [a0, b1, a1]]
    last = (len(prof) - 1) * sides
    if tip:
        pts.append(base + axis * length)
        hgt.append(1.0)
        ang.append(0.0)
        t_i = len(pts) - 1
        for k in range(sides):
            faces.append([last + k, t_i, last + (k + 1) % sides])
    pts = np.array(pts)
    faces = np.array(faces)
    fc = pts[faces].mean(axis=1)
    fn = np.cross(pts[faces[:, 1]] - pts[faces[:, 0]], pts[faces[:, 2]] - pts[faces[:, 0]])
    axpt = base + np.outer((fc - base) @ axis, axis)
    if np.mean(np.einsum("ij,ij->i", fn, fc - axpt) > 0) < 0.5:
        faces = faces[:, [0, 2, 1]]
    return pts, faces, np.array(hgt), np.array(ang)


def cone(base, axis, length, radius, sides=7, rng=None):
    """Kegel (Spitze bei base + axis·length); liefert Punkte, Dreiecke, Höhe 0…1 je Punkt, Winkel je Punkt."""
    axis = axis / np.linalg.norm(axis)
    a = np.array([1.0, 0, 0]) if abs(axis[0]) < 0.9 else np.array([0, 0, 1.0])
    u = np.cross(axis, a)
    u /= np.linalg.norm(u)
    w = np.cross(axis, u)
    rings = [(0.0, 1.0), (0.45, 0.55), (0.8, 0.22)]
    pts, hgt, ang = [], [], []
    for f, rr in rings:
        for k in range(sides):
            phi = 2 * math.pi * k / sides
            wob = 1.0 + (0.18 * (rng.random() - 0.5) if rng is not None else 0)
            pts.append(base + axis * length * f + (u * math.cos(phi) + w * math.sin(phi)) * radius * rr * wob)
            hgt.append(f)
            ang.append(k / sides)
    pts.append(base + axis * length)
    hgt.append(1.0)
    ang.append(0.0)
    pts.append(base - axis * 0.6)            # Fuss ein Stück in den Fels
    hgt.append(0.0)
    ang.append(0.0)
    tip, foot = len(pts) - 2, len(pts) - 1
    faces = []
    for r in range(len(rings) - 1):
        for k in range(sides):
            a0 = r * sides + k
            a1 = r * sides + (k + 1) % sides
            b0 = (r + 1) * sides + k
            b1 = (r + 1) * sides + (k + 1) % sides
            faces += [[a0, b0, b1], [a0, b1, a1]]
    last = (len(rings) - 1) * sides
    for k in range(sides):
        faces.append([last + k, tip, last + (k + 1) % sides])
        faces.append([foot, k, (k + 1) % sides][::-1])
    pts = np.array(pts)
    faces = np.array(faces)
    # Aussenseite nach aussen
    fc = pts[faces].mean(axis=1)
    fn = np.cross(pts[faces[:, 1]] - pts[faces[:, 0]], pts[faces[:, 2]] - pts[faces[:, 0]])
    axpt = base + np.outer((fc - base) @ axis, axis)
    if np.mean(np.einsum("ij,ij->i", fn, fc - axpt) > 0) < 0.5:
        faces = faces[:, [0, 2, 1]]
    return pts, faces, np.array(hgt), np.array(ang)


def vegetation(cave, s, rng, items):
    """Schlucht: Bäume (Krone auf Stamm) auf den Felskanten und Karsttürme dahinter, je 3-m-Schritt."""
    x, z, tx, tz, nx, nz = cave.frame(s)
    Wl, Wr, Hm = cave.walls(np.array([s]))
    R = float(cave.zone_value(s, "rim", 45.0))
    rise = float(cave.zone_value(s, "rim_rise", 8.0))
    H = float(Hm[0])
    for _ in range(rng.poisson(float(cave.zone_value(s, "trees", 2.0)))):
        side = rng.choice([-1, 1])
        Ws = float(Wl[0]) if side > 0 else float(Wr[0])
        d_out = 1.5 + rng.random() * (R - 3)
        lat = cave.offset + side * (Ws + d_out)
        ss = s + rng.random() * 3
        xx, zz, *_r = cave.frame(ss)
        y = H + rise * (d_out / R) ** 0.7 - 1.2
        base = np.array([float(xx) + lat * float(nx), y, float(zz) + lat * float(nz)])
        h = 6 + rng.random() * 12 * (1.3 if d_out < 6 else 1.0)
        trunk = h * (0.35 + 0.15 * rng.random())
        items.append(("trunk", base, np.array([0, 1.0, 0]), trunk + 0.5, 0.25 + 0.03 * h))
        items.append(("crown", base + np.array([0, trunk, 0]), np.array([0, 1.0, 0]), h - trunk + 1.0,
                      2.0 + 0.28 * h * (0.7 + 0.6 * rng.random())))
    if rng.random() < float(cave.zone_value(s, "towers", 0.05)):
        side = rng.choice([-1, 1])
        Ws = float(Wl[0]) if side > 0 else float(Wr[0])
        lat = cave.offset + side * (Ws + R + 25 + rng.random() * 160)
        base = np.array([float(x) + lat * float(nx), H - 5, float(z) + lat * float(nz)])
        items.append(("tower", base, np.array([0, 1.0, 0]), 45 + rng.random() * 110, 22 + rng.random() * 30))


def speleothems(cave, lamps, out_dir):
    """Stalaktiten, Stalagmiten und Säulen; alle Kegel in einem Mesh mit Atlas (je Kegel eine Kachel 8×16)."""
    rng = np.random.default_rng(cave.seed + 7)
    items = []
    s = -cave.back + 10
    while s < cave.L + cave.end - 10:
        dens = 0.0 if cave.is_open(s) else float(cave.zone_value(s, "stalactites", 0.0))
        if cave.is_open(s):
            vegetation(cave, s, rng, items)
        bank_d = float(cave.zone_value(s, "stalagmites", 0.0))
        cols = float(cave.zone_value(s, "columns", 0.0))
        Wl_, Wr_, H_ = cave.walls(np.array([s]))
        H = float(H_[0])
        W = float(min(Wl_[0], Wr_[0]))
        Wc = float(cave.zone_value(s, "channel", 1e3))
        for _ in range(rng.poisson(dens * 3)):
            t = 0.5 + (rng.random() - 0.5) * 0.42
            p, bank, ly = cave.surface(np.array([s + rng.random() * 3]), np.array([t]))
            p = p[0]
            x, z, tx, tz, nx, nz = cave.frame(s)
            lat = (p[0] - float(x)) * float(nx) + (p[2] - float(z)) * float(nz)
            clear = 7.0 if abs(lat - cave.offset) < 16 else 2.5      # über der Fahrrinne genug Luft
            maxlen = max(0.0, p[1] - clear)
            ln = min(maxlen, rng.choice([1.0, 2.0, 3.5, 6.0], p=[0.45, 0.3, 0.17, 0.08]) * (0.7 + 0.6 * rng.random())
                     * (H / 30) ** 0.5)
            if ln < 0.6:
                continue
            items.append(("tite", p + np.array([0, 0.4, 0]), np.array([0, -1.0, 0]), ln, ln * (0.12 + 0.08 * rng.random())))
        if Wc < W - 4:
            clus = max(0.0, float(vnoise3(np.array([s * 0.025, 1.3, 0.7]), 81))) * 2.6
            for _ in range(rng.poisson(bank_d * 3 * clus)):
                side = rng.choice([-1, 1])
                frac = rng.random()
                lat_rel = Wc + 1.5 + frac * (W - Wc - 4)
                ss = s + rng.random() * 3
                x, z, tx, tz, nx, nz = cave.frame(ss)
                lat = cave.offset + side * lat_rel
                bank_h = float(cave.zone_value(ss, "bank_h", 0.6))
                base = np.array([float(x) + lat * float(nx), bank_h - 0.2, float(z) + lat * float(nz)])
                ln = rng.choice([0.7, 1.6, 3.0, 6.0], p=[0.35, 0.35, 0.2, 0.1]) * (0.7 + 0.6 * rng.random())
                items.append(("mite", base, np.array([0, 1.0, 0]), ln, ln * (0.25 + 0.15 * rng.random()) + 0.35))
            for _ in range(rng.poisson(cols)):
                side = rng.choice([-1, 1])
                ss = s + rng.random() * 3
                x, z, tx, tz, nx, nz = cave.frame(ss)
                lat_rel = Wc + 3 + rng.random() * max(1, (W - Wc) * 0.5)
                lat = cave.offset + side * lat_rel
                bank_h = float(cave.zone_value(ss, "bank_h", 0.6))
                base = np.array([float(x) + lat * float(nx), bank_h - 0.3, float(z) + lat * float(nz)])
                # Höhe bis zur Decke über diesem Punkt (grob)
                t_top = 0.5 - side * 0.12
                ptop, _, _ = cave.surface(np.array([ss]), np.array([t_top]))
                hgt = max(4.0, ptop[0][1] * 0.95)
                r = 1.2 + rng.random() * 1.6
                items.append(("col", base, np.array([0, 1.0, 0]), hgt, r))
        xt = 0.0 if cave.is_open(s) else float(cave.zone_value(s, "crystals", 0.0))
        for _ in range(rng.poisson(xt * 1.2)):
            # Kristallgruppe auf dem Ufer oder an der Wand knapp über dem Wasser
            ss = s + rng.random() * 3
            x, z, tx, tz, nx, nz = cave.frame(ss)
            side = rng.choice([-1, 1])
            if Wc >= W - 4:
                continue                          # nur auf Ufern: an rauen Wänden schwebten sie (Nachtest 05.12.2026)
            if True:
                lat_rel = Wc + 1.0 + rng.random() * (W - Wc - 3.5)
                bank_h = float(cave.zone_value(ss, "bank_h", 0.6))
                c0 = np.array([float(x) + (cave.offset + side * lat_rel) * float(nx), bank_h - 0.15,
                               float(z) + (cave.offset + side * lat_rel) * float(nz)])
                out = np.array([0.0, 1.0, 0.0])
            else:
                t = (0.27 if side < 0 else 0.73) + (rng.random() - 0.5) * 0.06
                pw, _, _ = cave.surface(np.array([ss]), np.array([t]))
                c0 = pw[0]
                inward = np.array([float(x) - c0[0], 0.0, float(z) - c0[2]])
                inward /= max(np.linalg.norm(inward), 1e-6)
                c0 = c0 - inward * 0.5            # Fuss in der Wand verankert (sonst schweben sie vor rauen Wänden)
                out = inward * 0.8 + np.array([0, 0.6, 0])
                if c0[1] < 0.3:
                    continue
            for _ in range(5 + rng.integers(0, 9)):
                d = out + rng.normal(0, 0.45, 3)
                d[1] = abs(d[1]) + 0.25
                d /= np.linalg.norm(d)
                ln = rng.choice([0.5, 1.0, 1.8, 2.8], p=[0.35, 0.35, 0.2, 0.1]) * (0.7 + 0.6 * rng.random())
                b = c0 + rng.normal(0, 0.3, 3) * np.array([1, 0.15, 1]) - d * 0.3
                items.append(("xtal", b, d, ln, ln * (0.12 + 0.06 * rng.random())))
        pp = 0.0 if cave.is_open(s) else float(cave.zone_value(s, "pipes", 0.0))
        if pp > 0:
            for side in (-1, 1):
                # Reihe nebeneinander hängender Röhren an der oberen Wand, unterschiedlich lang
                if rng.random() > pp * 0.9:
                    continue
                for j in range(4 + rng.integers(0, 6)):
                    ss = s + j * 0.55 + rng.random() * 0.2
                    x, z, tx, tz, nx, nz = cave.frame(ss)
                    t = (0.36 if side < 0 else 0.64) + (rng.random() - 0.5) * 0.03
                    pw, _, lyw = cave.surface(np.array([ss]), np.array([t]))
                    top = pw[0]
                    inward = np.array([float(x) - top[0], 0.0, float(z) - top[2]])
                    inward /= max(np.linalg.norm(inward), 1e-6)
                    r = 0.28 + 0.3 * rng.random()
                    top = top + inward * (1.2 + r)
                    ln = min(top[1] - 1.5, (3.0 + 9.0 * rng.random()) * (0.6 + 0.4 * math.sin(j * 1.3 + s) ** 2))
                    if ln < 2.0:
                        continue
                    items.append(("pipe", top + np.array([0, 0.5, 0]), np.array([0, -1.0, 0]), ln + 0.5, r))
        if cave.clarity > 0:
            Wl_, Wr_, _ = cave.walls(np.array([s]))
            Wmin = float(min(Wl_[0], Wr_[0])) - 3.0
            for _ in range(rng.poisson(float(cave.zone_value(s, "floor_rocks", 1.0)) * 3)):
                ss = s + rng.random() * 3
                x, z, tx, tz, nx, nz = cave.frame(ss)
                la = (rng.random() * 2 - 1) * Wmin                    # seitlich zur Höhlenachse
                px = float(x) + (cave.offset + la) * float(nx)
                pz = float(z) + (cave.offset + la) * float(nz)
                fy = cave.floor_y(px, pz, ss)
                r = rng.choice([0.35, 0.7, 1.2, 2.0], p=[0.4, 0.3, 0.2, 0.1]) * (0.7 + 0.6 * rng.random())
                top_max = -1.25 if abs(la) < 9.5 else -0.25         # über der Fahrrinne Platz für Boot und Blätter
                hgt = min(r * (0.7 + 0.5 * rng.random()), top_max - fy + 0.3)
                if hgt < 0.25:
                    continue
                items.append(("rock", np.array([px, fy - 0.3, pz]), np.array([0, 1.0, 0]), hgt + 0.3, r))
            for _ in range(rng.poisson(float(cave.zone_value(s, "sunken", 0.0)) * 3)):
                ss = s + rng.random() * 3
                x, z, tx, tz, nx, nz = cave.frame(ss)
                la = (rng.random() * 2 - 1) * Wmin
                px = float(x) + (cave.offset + la) * float(nx)
                pz = float(z) + (cave.offset + la) * float(nz)
                fy = cave.floor_y(px, pz, ss)
                top_max = -1.3 if abs(la) < 9.5 else -0.4
                ln = min((1.0 + 3.0 * rng.random()), top_max - fy)
                if ln < 0.6:
                    continue
                items.append(("mite", np.array([px, fy - 0.2, pz]), np.array([0, 1.0, 0]), ln + 0.2,
                              ln * (0.25 + 0.12 * rng.random()) + 0.3))
        s += 3.0
    # Lage entlang der Strecke je Objekt (für Tageslicht und Zonen)
    if items:
        B = np.array([it[1] for it in items])
        cs = cave._s[::4]
        cx, cz = cave._x[::4], cave._z[::4]
        item_s = np.empty(len(B))
        for a in range(0, len(B), 512):
            d2 = (B[a:a + 512, 0:1] - cx[None, :]) ** 2 + (B[a:a + 512, 2:3] - cz[None, :]) ** 2
            item_s[a:a + 512] = cs[np.argmin(d2, axis=1)]
    else:
        item_s = np.zeros(0)
    # Mesh + Atlas
    tile_w, tile_h = 8, 16
    per_row = 1024 // tile_w
    n_rows = int(math.ceil(len(items) / per_row))
    atlas_h = max(16, int(2 ** math.ceil(math.log2(max(n_rows * tile_h, 16)))))
    atlas = np.zeros((atlas_h, 1024, 3))
    V, F, UV = [], [], []
    off = 0
    ambient = cave.cfg.get("ambient", [0.05, 0.045, 0.04])
    for i, (kind, base, axis, ln, r) in enumerate(items):
        if kind == "col":
            pts, faces, hgt, ang = lathe("col", base - axis * 0.5, axis, ln + 1.0, r, 10, rng)
        elif kind == "xtal":
            pts, faces, hgt, ang = lathe(kind, base, axis, ln, r, 6, None)
        elif kind == "pipe":
            pts, faces, hgt, ang = lathe(kind, base, axis, ln, r, 9, rng)
        else:
            pts, faces, hgt, ang = lathe(kind, base, axis, ln, r, 12 if kind == "tower" else 7, rng)
        tx0 = (i % per_row) * tile_w
        ty0 = (i // per_row) * tile_h
        u = (tx0 + 0.5 + ang * (tile_w - 1)) / 1024
        v = 1 - (ty0 + 0.5 + hgt * (tile_h - 1)) / atlas_h
        # Licht der Kachel: Punkte am Kegelmantel
        gh, ga = np.meshgrid(np.linspace(0, 1, tile_h), np.linspace(0, 1, tile_w), indexing="ij")
        prof = PROFILES[kind][0]
        Pc = base[None, None, :] + axis[None, None, :] * (gh[..., None] * ln)
        rr = r * np.interp(gh, [f for f, _ in prof] + ([1.0] if PROFILES[kind][1] else []),
                           [q for _, q in prof] + ([0.02] if PROFILES[kind][1] else []))
        a_ = np.array([1.0, 0, 0])
        uu = np.cross(axis, a_) if abs(axis[0]) < 0.9 else np.cross(axis, [0, 0, 1.0])
        uu /= np.linalg.norm(uu)
        ww = np.cross(axis, uu)
        dirs = (np.cos(2 * math.pi * ga)[..., None] * uu + np.sin(2 * math.pi * ga)[..., None] * ww)
        Pc = Pc + dirs * rr[..., None]
        Sc = np.full(Pc.shape[:-1], float(item_s[i]))
        light = (illuminate(Pc, dirs, lamps, ambient, wrap=0.1) + daylight(cave, Pc, dirs, Sc)) * cave.exposure
        tone = {"tite": np.array([0.74, 0.67, 0.56]), "rock": np.array([0.55, 0.52, 0.47]),
                "crown": np.array([0.16, 0.30, 0.10]) * (0.8 + 0.4 * ((i * 7919) % 97) / 97),
                "trunk": np.array([0.30, 0.24, 0.18]),
                "tower": np.array([0.40, 0.44, 0.34]),
                "xtal": np.array([0.86, 0.93, 1.0]),
                "pipe": np.array([0.86, 0.80, 0.68])}.get(kind, np.array([0.66, 0.58, 0.47]))
        if kind == "xtal":
            # Kristall: harte helle Kanten je Fläche, innen leicht leuchtend (Lichtbrechung), Spitze am hellsten
            facet = 0.75 + 0.25 * np.cos(2 * math.pi * ga * 6)
            tone = tone * facet[..., None]
            rgb = tone * light + np.array([0.20, 0.30, 0.42]) * (0.5 + 0.8 * gh)[..., None]
        else:
            tone = tone * (0.85 + 0.15 * np.sin(gh * 12 + i)[..., None])
            if kind == "pipe":
                tone = tone * (0.9 + 0.1 * np.cos(2 * math.pi * ga * 3))[..., None]
            rgb = tone * light
        atlas[ty0:ty0 + tile_h, tx0:tx0 + tile_w] = tonemap(cave.underwater(rgb, Pc))
        V.append(pts)
        F.append(faces + off)
        UV.append(np.stack([u, v], -1))
        off += len(pts)
    meshes = []
    if items:
        Image.fromarray((atlas * 255).astype(np.uint8)).save(out_dir / "speleothems.png")
        meshes.append({"name": "speleothems", "verts": np.vstack(V), "faces": np.vstack(F),
                       "uv": np.vstack(UV), "tex": "speleothems.png"})
    return meshes, items


def lamp_fixtures(lamps, out_dir):
    """kleine leuchtende Kästen an den Strahlern (nur die Hauptstrahler)."""
    V, F, UV = [], [], []
    cols = []
    off = 0
    for L in [L for L in lamps if not L.get("fill") and "accent" not in L]:
        p = L["pos"]
        s = 0.22
        cube = np.array([[x, y, z] for x in (-s, s) for y in (-s * 0.6, s * 0.6) for z in (-s, s)]) + p
        f = np.array([[0, 1, 3], [0, 3, 2], [4, 6, 7], [4, 7, 5], [0, 4, 5], [0, 5, 1],
                      [2, 3, 7], [2, 7, 6], [0, 2, 6], [0, 6, 4], [1, 5, 7], [1, 7, 3]])
        k = len(cols)
        cols.append(L["color"])
        V.append(cube)
        F.append(f + off)
        UV.append(np.tile([[(k % 64 + 0.5) / 64, 1 - (k // 64 + 0.5) / 64]], (8, 1)))
        off += 8
    img = np.ones((64, 64, 3)) * 0.0
    for k, c in enumerate(cols):
        c = np.asarray(c, float)
        img[k // 64, k % 64] = np.clip(0.55 + 0.45 * c / max(c.max(), 1e-6), 0, 1)
    Image.fromarray((img * 255).astype(np.uint8)).resize((256, 256), Image.NEAREST).save(out_dir / "lamps.png")
    return [{"name": "lamps", "verts": np.vstack(V), "faces": np.vstack(F), "uv": np.vstack(UV), "tex": "lamps.png"}]


# ----------------------------------------------------------------------------------------------------------------
# Wasser: Lichtflecken (zweite Wasserfarbe)

def water_tint(cave, lamps, out_dir, bounds, px_m=1.0):
    x0, z0, x1, z1 = bounds
    w = int(math.ceil((x1 - x0) / px_m))
    h = int(math.ceil((z1 - z0) / px_m))
    xs = x0 + (np.arange(w) + 0.5) * px_m
    zs = z0 + (np.arange(h) + 0.5) * px_m
    X, Z = np.meshgrid(xs, zs)
    acc = np.zeros((h, w, 3))
    for L in lamps:
        p = L["pos"]
        if p[0] < x0 - 80 or p[0] > x1 + 80 or p[2] < z0 - 80 or p[2] > z1 + 80:
            continue
        # Spiegelung des angestrahlten Felsens: längliche Lichtbahn quer zur Wand, dazu ein Fleck am Strahler
        d2 = (X - p[0]) ** 2 + (Z - p[2]) ** 2
        acc += (L["power"] * 0.0035 / (d2 + 30.0))[..., None] * L["color"][None, None, :]
    # Wasserfall-Gischt
    foam = np.zeros_like(X)
    ends = [cave.L + cave.end - 6] + ([-cave.back + 6] if cave.is_open(-cave.back) else [])
    for se in ends:
        xf, zf, txf, tzf, nxf, nzf = cave.frame(se)
        cxf = float(xf) + cave.offset * float(nxf)
        czf = float(zf) + cave.offset * float(nzf)
        foam = np.maximum(foam, np.exp(-((X - cxf) ** 2 + (Z - czf) ** 2) / (2 * 9.0 ** 2)))
    foam *= 0.6 + 0.4 * vnoise3(np.stack([X * 0.7, Z * 0.7, 0 * X], -1), 91)
    inten = acc.max(axis=-1)
    color = acc / np.maximum(inten[..., None], 1e-6)
    a = np.clip(1 - np.exp(-inten * 1.2), 0, 0.42 if cave.clarity > 0 else 0.85)   # klares Wasser: Grund bleibt sichtbar
    # leichte Wellen in der Spiegelung
    ripple = 0.75 + 0.25 * vnoise3(np.stack([X * 0.9, Z * 0.25, 0 * X], -1), 93)
    a = a * ripple
    color = np.clip(color * 0.95, 0, 1)
    color = color * (1 - foam[..., None]) + np.array([0.9, 0.95, 1.0]) * foam[..., None]
    a = np.maximum(a, foam * 0.9)
    # Bildzeile 0 = Norden (zmin) – wie amazonas.py (v = 1 oben = zmin)
    Image.fromarray((np.clip(color, 0, 1) * 255).astype(np.uint8)).save(out_dir / "water_tint.jpg", quality=88)
    Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8), mode="L").save(out_dir / "water_tint_alpha.png")


# ----------------------------------------------------------------------------------------------------------------
# USD

def write_usdz(meshes, out_dir, usdz_path):
    from pxr import Gf, Sdf, Usd, UsdGeom, UsdShade, UsdUtils, Vt
    usdc = out_dir / "scene.usdc"
    if usdc.exists():
        usdc.unlink()
    stage = Usd.Stage.CreateNew(str(usdc))
    UsdGeom.SetStageUpAxis(stage, UsdGeom.Tokens.y)
    UsdGeom.SetStageMetersPerUnit(stage, 1.0)
    root = UsdGeom.Xform.Define(stage, "/Scene")
    stage.SetDefaultPrim(root.GetPrim())
    stage.GetRootLayer().customLayerData = {"rowcoach:setting": "cave", "rowcoach:unlit": True}
    UsdGeom.Scope.Define(stage, "/Scene/Materials")
    UsdGeom.Xform.Define(stage, "/Scene/Cave")
    n_tris = 0
    for m in meshes:
        name = m["name"]
        mat = UsdShade.Material.Define(stage, f"/Scene/Materials/{name}")
        sh = UsdShade.Shader.Define(stage, f"/Scene/Materials/{name}/PBR")
        sh.CreateIdAttr("UsdPreviewSurface")
        sh.CreateInput("roughness", Sdf.ValueTypeNames.Float).Set(1.0)
        sh.CreateInput("metallic", Sdf.ValueTypeNames.Float).Set(0.0)
        st = UsdShade.Shader.Define(stage, f"/Scene/Materials/{name}/st")
        st.CreateIdAttr("UsdPrimvarReader_float2")
        st.CreateInput("varname", Sdf.ValueTypeNames.Token).Set("st")
        tx = UsdShade.Shader.Define(stage, f"/Scene/Materials/{name}/tex")
        tx.CreateIdAttr("UsdUVTexture")
        tx.CreateInput("file", Sdf.ValueTypeNames.Asset).Set(m["tex"])
        tx.CreateInput("st", Sdf.ValueTypeNames.Float2).ConnectToSource(st.ConnectableAPI(), "result")
        tx.CreateInput("wrapS", Sdf.ValueTypeNames.Token).Set("clamp")
        tx.CreateInput("wrapT", Sdf.ValueTypeNames.Token).Set("clamp")
        tx.CreateOutput("rgb", Sdf.ValueTypeNames.Float3)
        sh.CreateInput("diffuseColor", Sdf.ValueTypeNames.Color3f).ConnectToSource(tx.ConnectableAPI(), "rgb")
        mat.CreateSurfaceOutput().ConnectToSource(sh.ConnectableAPI(), "surface")
        mesh = UsdGeom.Mesh.Define(stage, f"/Scene/Cave/{name}")
        pts = m["verts"].astype(np.float32)
        faces = m["faces"].astype(np.int32)
        mesh.CreatePointsAttr(Vt.Vec3fArray.FromNumpy(pts))
        mesh.CreateFaceVertexCountsAttr(Vt.IntArray.FromNumpy(np.full(len(faces), 3, np.int32)))
        mesh.CreateFaceVertexIndicesAttr(Vt.IntArray.FromNumpy(faces.ravel()))
        mesh.CreateSubdivisionSchemeAttr("none")
        mesh.CreateDoubleSidedAttr(False)
        pv = UsdGeom.PrimvarsAPI(mesh).CreatePrimvar("st", Sdf.ValueTypeNames.TexCoord2fArray, UsdGeom.Tokens.vertex)
        pv.Set(Vt.Vec2fArray.FromNumpy(m["uv"].astype(np.float32)))
        lo, hi = pts.min(axis=0), pts.max(axis=0)
        mesh.CreateExtentAttr([Gf.Vec3f(*lo.astype(float)), Gf.Vec3f(*hi.astype(float))])
        UsdShade.MaterialBindingAPI.Apply(mesh.GetPrim()).Bind(mat)
        n_tris += len(faces)
    stage.GetRootLayer().Save()
    if usdz_path.exists():
        usdz_path.unlink()
    cwd = os.getcwd()
    os.chdir(out_dir)
    try:
        ok = UsdUtils.CreateNewUsdzPackage(Sdf.AssetPath("scene.usdc"), str(usdz_path))
    finally:
        os.chdir(cwd)
    return ok, n_tris


# ----------------------------------------------------------------------------------------------------------------
# Karten und Vorschau

def map_image(cave, bounds, size_px, path_xz, out, line=True):
    x0, z0, x1, z1 = bounds
    sc = size_px / max(x1 - x0, z1 - z0)
    w, h = int((x1 - x0) * sc), int((z1 - z0) * sc)
    img = Image.new("RGB", (w, h), (34, 30, 27))
    dr = ImageDraw.Draw(img)
    s = np.arange(-cave.back, cave.L + cave.end, 2.0)
    x, z, tx, tz, nx, nz = cave.frame(s)
    W = cave.zone_value(s, "w")
    Wc = np.minimum(cave.zone_value(s, "channel", 1e3), W)
    cx, cz = x + cave.offset * nx, z + cave.offset * nz

    def poly(halfw, fill):
        left = np.stack([cx + halfw * nx, cz + halfw * nz], -1)
        right = np.stack([cx - halfw * nx, cz - halfw * nz], -1)
        ring = np.vstack([left, right[::-1]])
        dr.polygon([((p[0] - x0) * sc, (p[1] - z0) * sc) for p in ring], fill=fill)

    poly(W, (92, 82, 70))
    poly(Wc, (40, 92, 110))
    if line:
        pts = [((p[0] - x0) * sc, (p[1] - z0) * sc) for p in path_xz]
        dr.line(pts, fill=(255, 205, 90), width=max(2, int(size_px / 300)))
    img = img.filter(ImageFilter.SMOOTH)
    img.save(out, quality=88)


def render_previews(meshes, out_dir, cave, n=4, size=(960, 540), name="preview-standard"):
    for k, v in (("EGL_PLATFORM", "surfaceless"), ("PYOPENGL_PLATFORM", "egl"), ("LIBGL_ALWAYS_SOFTWARE", "1"), ("GALLIUM_DRIVER", "llvmpipe"), ("__EGL_VENDOR_LIBRARY_FILENAMES", "/usr/share/glvnd/egl_vendor.d/50_mesa.json"), ("LP_NUM_THREADS", "12")):
        os.environ.setdefault(k, v)
    import pyrender
    import trimesh
    scene = pyrender.Scene(bg_color=[0.52, 0.68, 0.9, 1.0], ambient_light=[1.0, 1.0, 1.0])   # Himmel über der Schlucht
    for m in meshes:
        tex = Image.open(out_dir / m["tex"]).convert("RGB")
        smp = pyrender.Sampler(magFilter=0x2601, minFilter=0x2703)    # GL_LINEAR, GL_LINEAR_MIPMAP_LINEAR
        mat = pyrender.MetallicRoughnessMaterial(baseColorTexture=pyrender.Texture(source=tex, source_channels="RGB", sampler=smp),
                                                  metallicFactor=0.0, roughnessFactor=1.0, doubleSided=False)   # wie RealityKit: Rückseiten unsichtbar
        tm = trimesh.Trimesh(m["verts"], m["faces"], process=False)
        prim = pyrender.Mesh([pyrender.Primitive(positions=m["verts"].astype(np.float32),
                                                 indices=m["faces"].astype(np.uint32),
                                                 texcoord_0=m["uv"].astype(np.float32), material=mat)])
        scene.add(prim)
    # Wasser: dunkle Fläche mit der Lichtflecken-Tönung
    tint = np.asarray(Image.open(out_dir.parent / "water_tint.jpg").convert("RGB"), float) / 255
    alpha = np.asarray(Image.open(out_dir.parent / "water_tint_alpha.png"), float)[..., None] / 255
    base = np.array([0.02, 0.05, 0.06])
    wimg = Image.fromarray(((base * (1 - alpha) + tint * alpha * 0.9) * 255).astype(np.uint8))
    b = cave.tint_bounds
    wv = np.array([[b[0], 0.0, b[1]], [b[0], 0.0, b[3]], [b[2], 0.0, b[3]], [b[2], 0.0, b[1]]], np.float32)
    wuv = np.array([[0, 1], [0, 0], [1, 0], [1, 1]], np.float32)
    wmat = pyrender.MetallicRoughnessMaterial(baseColorTexture=pyrender.Texture(source=wimg, source_channels="RGB"),
                                               metallicFactor=0.0, roughnessFactor=1.0, doubleSided=True,
                                               alphaMode="BLEND" if cave.clarity > 0 else "OPAQUE",
                                               baseColorFactor=[1, 1, 1, 1 - 0.85 * cave.clarity])
    scene.add(pyrender.Mesh([pyrender.Primitive(positions=wv, indices=np.array([0, 1, 2, 0, 2, 3], np.uint32),
                                                texcoord_0=wuv, material=wmat)]))
    cam = pyrender.PerspectiveCamera(yfov=math.radians(48), aspectRatio=size[0] / size[1], znear=0.3, zfar=3000)
    node = scene.add(cam)
    r = pyrender.OffscreenRenderer(*size)
    files = []
    spots = cave.cfg.get("preview_at", [60, 800, 1250, 1600])[:n]
    for k, s in enumerate(spots, 1):
        x, z, tx, tz, nx, nz = cave.frame(s)
        eye = np.array([float(x) - 9 * float(tx), 2.6, float(z) - 9 * float(tz)])
        look = np.array([float(x) + 30 * float(tx), 4.5, float(z) + 30 * float(tz)])
        f = look - eye
        f /= np.linalg.norm(f)
        rgt = np.cross(f, [0, 1, 0])
        rgt /= np.linalg.norm(rgt)
        up = np.cross(rgt, f)
        M = np.eye(4)
        M[:3, 0], M[:3, 1], M[:3, 2], M[:3, 3] = rgt, up, -f, eye
        scene.set_pose(node, M)
        color, _ = r.render(scene, flags=pyrender.RenderFlags.NONE)
        p = out_dir / f"{name}-{k}.jpg"
        Image.fromarray(color).save(p, quality=86)
        files.append(p)
    r.delete()
    return files


# ----------------------------------------------------------------------------------------------------------------

def main(area_file, preview_only=False):
    area = json.loads(Path(area_file).read_text())
    cfg = area["cave"]
    cid = area["id"]
    out = COURSES / cid
    out.mkdir(parents=True, exist_ok=True)
    cave = Cave(cfg)
    lamps = lamps_for(cave)
    print(f"{cid}: {len(lamps)} Strahler", flush=True)

    # Wege und Grenzen
    s_path = np.arange(0, cave.L - 1.0, 2.0) if cave.loop else np.arange(0, cave.L + 1e-6, 2.0)
    x, z, *_ = cave.frame(s_path)
    path_xz = [[round(float(a), 2), round(float(b), 2)] for a, b in zip(x, z)]
    sa = np.arange(-cave.back, cave.L + cave.end, 2.0)
    xa, za, _, _, nxa, nza = cave.frame(sa)
    Wmax = float(np.max(cave.zone_value(sa, "w"))) + 12
    bounds = [float(xa.min()) - Wmax, float(za.min()) - Wmax, float(xa.max()) + Wmax, float(za.max()) + Wmax]
    bounds = [round(v, 1) for v in bounds]
    cave.tint_bounds = bounds

    water_tint(cave, lamps, out, bounds, px_m=float(cfg.get("tint_px_m", 1.0)))
    global TEXEL, VERT_DS, TEX_MAX, RING_DS
    levels = [q for q in QUALITY if q in cfg.get("qualities", list(QUALITY))]
    only = [a.split("=", 1)[1] for a in sys.argv if a.startswith("--quality=")]
    if only:
        levels = [q for q in levels if q in only]           # z. B. --quality=standard für einen schnellen Probelauf
    preview_meshes = None
    for level in levels:
        TEXEL, VERT_DS, TEX_MAX, RING_DS = QUALITY[level]
        work = out / f"scene-{level}"
        work.mkdir(exist_ok=True)
        tube = build_tube(cave, work, lamps)
        caps = [] if cave.loop else cap_textures(cave, end_caps(cave, lamps), work, lamps)
        spel, items = speleothems(cave, lamps, work)
        fixtures = lamp_fixtures(lamps, work)
        meshes = tube + caps + spel + fixtures
        ok, n_tris = write_usdz(meshes, work, out / f"scene-{level}.usdz")
        size = (out / f"scene-{level}.usdz").stat().st_size / 1e6
        print(f"  {level}: {len(tube)} Abschnitte, {len(items)} Tropfsteine/Steine, {n_tris} Dreiecke, "
              f"{size:.1f} MB, ok={ok}", flush=True)
        if level == "standard" or preview_meshes is None:
            preview_meshes, preview_work = meshes, work

    # Karten
    map_image(cave, bounds, 1024, path_xz, out / "minimap.jpg")
    map_image(cave, bounds, 2048, path_xz, out / "overview.jpg", line=False)

    course = {
        "id": cid,
        "title": area["title"],
        "region": area["region"],
        "scene": f"{cid}/scene-{{quality}}.usdz",
        "qualities": levels,
        "bundle_qualities": ["standard"],
        "one_way_m": round(cave.L, 1),
        "total_m": round(2 * cave.L, 1),
        **({"turns": 0, "loop": True, "total_m": round(cave.L, 1)} if cave.loop else
           {"turns": 1, "return_offset_m": float(cfg.get("return_offset_m", 10.0)),
            "turn_radius_m": float(cfg.get("turn_radius_m", 10.0))}),
        "lake_level_m": 0.0,
        "path_xz": path_xz,
        "attribution": area.get("attribution", "Fiktive Höhle, prozedural erzeugt (RowCoach)"),
        "setting": "cave",
        "water_clarity": round(cave.clarity, 2),
        **({"cave_spans": cave.spans_closed()} if any(z.get("open") for z in cave.zones) else {}),
        "water_tint": {"image": f"{cid}/water_tint.jpg", "alpha": f"{cid}/water_tint_alpha.png",
                       "bounds_xz": bounds, "roughness": 0.3, "height_m": 0.05},
        "minimap": {"image": "minimap.jpg", "bounds_xz": bounds},
        "overview": {"image": "overview.jpg", "bounds_xz": bounds},
    }
    for k in ("description", "highlights", "country", "city"):
        if k in area:
            course[k] = area[k]
    cj = out / "course.json"
    if cj.exists():
        old = json.loads(cj.read_text())
        for k in ("traffic",):
            if k in old:
                course[k] = old[k]
    cj.write_text(json.dumps(course, ensure_ascii=False, indent=1))
    files = render_previews(preview_meshes, preview_work, cave)
    for f in files:
        f.rename(out / f.name)
    print(f"  Vorschau: {len(files)} Bilder", flush=True)


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    main(args[0], preview_only="--preview-only" in sys.argv)
