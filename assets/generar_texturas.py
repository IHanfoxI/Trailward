"""Generates the addon's shape and arrow textures. Run from the repository root: python assets/generar_texturas.py"""
import os

import numpy as np
from PIL import Image

OUT = "MovimientoPorClic/"


def save(name, alpha):
    alpha = np.clip(alpha, 0, 1)
    pixels = np.full(alpha.shape + (4,), 255, np.uint8)
    pixels[..., 3] = np.round(alpha * 255)
    Image.fromarray(pixels, "RGBA").save(OUT + name + ".tga", compression=None)


def arcs():
    """Arc masks, 64x512 texels for 48x240 units. BarrasEnemigas.lua repeats this geometry in ArcX."""
    units_w, units_h, w, h = 48, 240, 64, 512
    x, y = np.meshgrid((np.arange(w) + 0.5) / w * units_w, (np.arange(h) + 0.5) / h * units_h - units_h / 2)
    half, sagitta = 108, 28
    radius = (half * half + sagitta * sagitta) / (2 * sagitta)
    center = 10 + radius
    angle = np.arctan2(y, center - x)
    limit = np.arcsin(half / radius)
    t = np.clip(np.abs(angle) / limit, 0, 1)
    radial = np.abs(np.hypot(x - center, y) - radius)
    past = np.maximum(np.abs(angle) - limit, 0) * radius
    edge = np.minimum(np.minimum(x, units_w - x), units_h / 2 - np.abs(y))
    fade = np.clip(edge / 3, 0, 1)

    def band(thickness, softness):
        return np.hypot(np.maximum(radial - thickness * (1 - t ** 2), 0), past) / softness

    body = np.clip(1 - band(2.9, 1.1), 0, 1)
    core = np.exp(-band(0.5, 1.0) ** 2) * (1 - t ** 6)
    glow = np.exp(-band(1.5, 4.2) ** 1.4) * (1 - 0.6 * t ** 4)
    around = np.hypot(np.maximum(radial - 2.9 * (1 - t ** 2) - 1.3, 0), np.maximum(past - 1.3, 0)) / 1.1
    border = np.clip(1 - around, 0, 1) * (1 - body)
    for name, alpha in (("Arco", body), ("ArcoNucleo", core), ("ArcoBrillo", glow), ("ArcoBorde", border)):
        save(name + "Izquierdo", alpha * fade)
        save(name + "Derecho", (alpha * fade)[:, ::-1])


def flare():
    x, y = np.meshgrid(np.linspace(-1, 1, 64), np.linspace(-1, 1, 64))
    r = np.hypot(x, y)
    rays = np.exp(-np.abs(x) * 22) * (1 - np.abs(y)) ** 2 + np.exp(-np.abs(y) * 22) * (1 - np.abs(x)) ** 2
    return np.clip(np.exp(-(r / 0.16) ** 2) * 1.2 + 0.45 * np.exp(-(r / 0.36) ** 2) + 0.8 * rays, 0, 1) * np.clip((1 - r) * 6, 0, 1)


def pill(w, h):
    x, y = np.meshgrid(np.arange(w) + 0.5, np.arange(h) + 0.5)
    r = h / 2 - 1
    dx = np.maximum(np.abs(x - w / 2) - (w / 2 - 1 - r), 0)
    return r - np.hypot(dx, y - h / 2) + 0.5


def metal(stops, v):
    """Colour at each height v (0 top, 1 bottom) of a vertical metal gradient."""
    at = [stop[0] for stop in stops]
    return np.stack([np.interp(v, at, [stop[1][c] for stop in stops]) for c in range(3)], axis=-1)


BRONZE = ((0, (238, 204, 132)), (0.45, (158, 112, 54)), (1, (84, 54, 24)))
GOLD = ((0, (255, 240, 168)), (0.45, (238, 178, 48)), (1, (140, 84, 12)))
SILVER = ((0, (248, 250, 255)), (0.45, (172, 184, 202)), (1, (82, 92, 112)))
STEEL = ((0, (214, 220, 228)), (0.45, (122, 130, 142)), (1, (58, 64, 74)))


def save_rim(name, distance, width, stops):
    """A bevelled rim, two texels per unit. distance: texels outside the hole, negative inside it."""
    h, w = distance.shape
    v = np.repeat(np.linspace(0, 1, h)[:, None], w, axis=1)
    across = np.clip(distance / width, 0, 1)
    shade = 0.72 + 0.5 * np.exp(-((across - 0.55) / 0.2) ** 2)
    dark = np.clip(np.maximum(1.6 - distance, distance - width + 2.2), 0, 1)[..., None]
    rgb = np.clip(metal(stops, v) * shade[..., None], 0, 255) * (1 - dark) + np.array([14, 9, 6]) * dark
    alpha = np.clip(distance + 0.5, 0, 1) * np.clip(width - distance + 0.5, 0, 1)
    Image.fromarray(np.dstack([rgb, alpha * 255]).round().astype(np.uint8), "RGBA").save(
        OUT + name + ".tga", compression=None)


def frames():
    """Frames of the flat bars. Marcos.lua repeats their padding and slice margins."""
    x, y = np.meshgrid(np.abs(np.arange(64) - 31.5), np.abs(np.arange(64) - 31.5))

    def rounded(padding, radius):
        half = 32 - padding - radius
        dx, dy = x - half, y - half
        return np.hypot(np.maximum(dx, 0), np.maximum(dy, 0)) + np.minimum(np.maximum(dx, dy), 0) - radius

    save_rim("MarcoClasico", rounded(10, 3), 10, BRONZE)
    plain = rounded(5, 7)
    save_rim("MarcoMinimalista", plain, 5, ((0, (52, 52, 58)), (1, (20, 20, 24))))

    # Steel: the ends are points, filled between the tip and the bar.
    tip = (x - 8) * 0.88 + y * 0.47
    body = np.maximum(y - 22, tip - 10)
    rim = np.clip(body, 0, None)
    hole = np.maximum(x - 8, y - 22)
    save_rim("MarcoAcero", np.where(hole <= 0, hole, np.maximum(rim, 0.8)), 10, STEEL)

    save_rim("Medallon", np.maximum(np.hypot(x, y) - 21, 1), 10, BRONZE)
    # Elites have points around the medallion; rares are silver.
    angle = np.arctan2(y, x)
    points = 6.5 * np.clip(1 - np.abs((angle + np.pi / 8) % (np.pi / 4) - np.pi / 8) / 0.2, 0, 1)
    for name, spikes, stops in (("MedallonElite", points, GOLD), ("MedallonRaroElite", points, SILVER),
                                ("MedallonRaro", 0, SILVER)):
        r = np.hypot(x, y)
        save_rim(name, np.maximum(r - 16 - spikes * np.clip((r - 20) / 4, 0, 1), 1), 9, stops)
    v = np.linspace(0, 1, 32)
    gloss = 0.80 + 0.20 * np.exp(-((v - 0.22) / 0.16) ** 2) - 0.14 * np.clip((v - 0.6) / 0.4, 0, 1)
    gray = np.repeat((gloss * 255).round().astype(np.uint8)[:, None], 32, axis=1)
    Image.fromarray(np.dstack([gray] * 3 + [np.full_like(gray, 255)]), "RGBA").save(OUT + "Relleno.tga", compression=None)


def arrows():
    """The painted arrows (made with Higgsfield), kept at 512 px in assets/flechas."""
    for name in os.listdir("assets/flechas"):
        image = Image.open("assets/flechas/" + name).convert("RGBa").resize((128, 128), Image.LANCZOS)
        folder = "" if name == "Flecha.png" else "Flechas/"
        image.convert("RGBA").save(OUT + folder + name[:-4] + ".tga", compression=None)


if __name__ == "__main__":
    os.makedirs(OUT + "Flechas", exist_ok=True)
    arcs()
    save("Destello", flare())
    save("Pildora", pill(64, 32))
    save("Circulo", pill(32, 32))
    frames()
    arrows()
