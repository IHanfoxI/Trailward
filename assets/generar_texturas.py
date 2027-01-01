"""Generates the addon's shape and arrow textures. Run from the repository root: python assets/generar_texturas.py"""
import os

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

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


SIZE, SCALE = 128, 6
N = SIZE * SCALE
LIGHT = np.array([-0.45, -0.62, 0.64])
HALF = (LIGHT + [0, 0, 1]) / np.linalg.norm(LIGHT + [0, 0, 1])


def noise(seed, *sigma):
    """Soft noise from -1 to 1; different sigmas for y and x give a grain."""
    field = ndimage.gaussian_filter(np.random.default_rng(seed).normal(size=(N, N)), [s * SCALE for s in sigma])
    return field / np.abs(field).max()


SCRATCHES, GRAIN, STAINS = noise(1, 2.5, 0.15), noise(2, 5, 0.35), noise(3, 3, 3)
PITS = noise(4, 0.45, 0.45)

# Color, shine, sharpness of the shine, mirror strength, surface relief and its pattern.
MATERIALS = {
    "steel": ((0.50, 0.53, 0.57), 0.9, 38, 0.75, 0.25, SCRATCHES),
    "iron": ((0.23, 0.23, 0.25), 0.55, 18, 0.45, 0.9, PITS),
    "silver": ((0.52, 0.54, 0.60), 0.7, 45, 0.8, 0.12, SCRATCHES),
    "gold": ((0.74, 0.50, 0.17), 0.9, 32, 0.7, 0.2, SCRATCHES),
    "bronze": ((0.50, 0.30, 0.14), 0.65, 22, 0.6, 0.5, PITS),
    "wood": ((0.27, 0.16, 0.09), 0.12, 8, 0.0, 1.0, GRAIN),
    "leather": ((0.30, 0.14, 0.08), 0.18, 8, 0.0, 0.7, PITS),
    "bone": ((0.70, 0.62, 0.46), 0.3, 14, 0.0, 0.5, GRAIN),
    "stone": ((0.33, 0.29, 0.25), 0.12, 8, 0.0, 1.3, PITS),
    "enamel": ((0.05, 0.09, 0.16), 0.25, 14, 0.15, 0.06, STAINS),
    "feather": ((0.42, 0.10, 0.07), 0.15, 8, 0.0, 0.9, GRAIN),
}


def bezier(a, b, c):
    return [tuple((1 - t) ** 2 * p + 2 * t * (1 - t) * q + t * t * r for p, q, r in zip(a, b, c))
            for t in np.linspace(0, 1, 40)]


def blade(start, control, end, control2):
    """The outline between two curves that share their ends."""
    return bezier(start, control, end) + bezier(end, control2, start)


def both(points):
    """A shape given for the left side, with its mirror image as one piece."""
    return points + [(-x, y) for x, y in reversed(points)]


def mirrored(points):
    """The same, as two separate pieces."""
    return [points, [(-x, y) for x, y in points]]


def circle(x, y, r):
    return [(x + r * np.cos(a), y + r * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 60, endpoint=False)]


class Arrow:
    """Builds an arrow from lit pieces. Coordinates go from -64 to 64 with the tip at the top."""

    def __init__(self):
        self.color, self.alpha = np.zeros((N, N, 3)), np.zeros((N, N))
        self.light = np.zeros((N, N, 3))
        self.angle, self.size, self.at = 0, 1, (0, 0)

    def place(self, x, y):
        c, s = np.cos(self.angle) * self.size, np.sin(self.angle) * self.size
        return ((x * c - y * s + self.at[0] + 64) * SCALE, (x * s + y * c + self.at[1] + 64) * SCALE)

    def mask(self, shapes):
        image = Image.new("L", (N, N))
        draw = ImageDraw.Draw(image)
        for shape in shapes if isinstance(shapes[0], list) else [shapes]:
            draw.polygon([self.place(x, y) for x, y in shape], fill=255)
        return ndimage.gaussian_filter(np.asarray(image) / 255, 1)

    def over(self, color, alpha):
        alpha = alpha[..., None]
        self.color = self.color * (1 - alpha) + color * alpha
        self.alpha = self.alpha + (1 - self.alpha) * alpha[..., 0]

    def piece(self, shapes, material, bevel=3.0, slope=1.0, tint=None, sunk=False):
        """bevel is the width of the slanted edge; use a large one to get a blade with a central ridge."""
        base, shine, sharp, mirror, relief, pattern = MATERIALS[material]
        base = np.array(tint or base)
        mask = self.mask(shapes)
        depth = ndimage.distance_transform_edt(mask > 0.5) / SCALE
        height = np.minimum(depth, bevel) * slope * (-0.6 if sunk else 1)
        height = ndimage.gaussian_filter(height, 0.28 * SCALE) + pattern * relief * 0.35
        dy, dx = np.gradient(height, 1 / SCALE)
        normal = np.dstack([-dx, -dy, np.ones_like(dx)])
        normal /= np.linalg.norm(normal, axis=2, keepdims=True)

        # A shadow on the pieces below, and a worn dark line where this one starts.
        shadow = ndimage.shift(ndimage.gaussian_filter(mask, 1.5 * SCALE), (1.6 * SCALE, 1.0 * SCALE), order=1)
        self.color *= 1 - 0.6 * (shadow * (1 - mask))[..., None]
        self.light *= 1 - mask[..., None]
        diffuse = np.clip(normal @ LIGHT, 0, 1)
        specular = np.clip(normal @ HALF, 0, 1) ** sharp * shine
        sky = 0.5 - 0.5 * np.tanh(normal[..., 1] * 5 + normal[..., 0] * 2 + 0.6)
        body = base * (0.22 + 0.95 * diffuse)[..., None]
        metal = base * (0.15 + 1.5 * sky)[..., None]
        color = body * (1 - mirror * 0.6) + metal * mirror * 0.6
        color *= (1 + 0.22 * STAINS + 0.12 * pattern)[..., None]
        color *= np.clip(0.45 + depth / 1.3, 0, 1)[..., None]
        self.over(color + specular[..., None] * (0.35 + 0.65 * base / base.max()), mask)
        return self

    def gem(self, shape, color, glow=0.5):
        """A cut stone lit from inside."""
        color = np.array(color)
        mask = self.mask(shape)
        depth = ndimage.distance_transform_edt(mask > 0.5) / SCALE
        top = max(depth.max(), 0.1)
        dy, dx = np.gradient(ndimage.gaussian_filter(np.minimum(depth, top * 0.6), 0.2 * SCALE), 1 / SCALE)
        facing = np.clip(0.55 - 0.45 * dx - 0.6 * dy, 0, 1.4)
        inner = np.clip(depth / top, 0, 1)
        body = color * (0.18 + 0.55 * facing + 0.5 * inner ** 2)[..., None]
        spark = np.clip(-(dx + dy) - 0.75, 0, 1)[..., None] * 0.9
        self.light *= 1 - mask[..., None]
        self.over(np.clip(body + spark, 0, 1.2), mask)
        self.shine(mask, color, glow, 2.2)
        return self

    def rune(self, shapes, color, glow=0.9):
        """An engraved line that gives off light."""
        mask = self.mask(shapes)
        self.over(np.array(color) * 0.5 + 0.5, mask * 0.9)
        self.shine(mask, color, glow, 1.6)
        return self

    def shine(self, mask, color, strength, spread):
        halo = ndimage.gaussian_filter(mask, spread * SCALE)
        self.light += halo[..., None] * np.array(color) * strength

    def save(self, name, folder="Flechas/"):
        halo = np.clip(self.light.max(axis=2) * 0.7, 0, 1) * (1 - self.alpha)
        # A thin soft shadow instead of an outline keeps it readable over the world.
        rim = np.clip(ndimage.gaussian_filter(self.alpha, 1.1 * SCALE) * 1.7, 0, 1) * 0.8 * (1 - self.alpha)
        color = np.clip(self.color + self.light, 0, 1)
        alpha = np.clip(self.alpha + rim + halo * (1 - rim), 0, 1)
        gray = color.mean(axis=2, keepdims=True)
        color = (gray + (color - gray) * 0.8) ** 0.95
        premultiplied = np.dstack([color * alpha[..., None], alpha])
        small = premultiplied.reshape(SIZE, SCALE, SIZE, SCALE, 4).mean(axis=(1, 3))
        small[..., :3] /= np.maximum(small[..., 3:], 1e-4)
        pixels = np.round(np.clip(small, 0, 1) * 255).astype(np.uint8)
        Image.fromarray(pixels, "RGBA").save(OUT + folder + name + ".tga", compression=None)


def draw_classic(a):
    outline = [(0, -60), (-48, 34), (-25, 27), (-13, 44), (0, 28)]
    a.piece(both(outline), "gold", 5, 1.1)
    a.piece(both([(0, -42), (-35, 25), (-21, 19), (-12, 32), (0, 18)]), "bronze", 40, 0.6, tint=(0.36, 0.20, 0.13))
    a.piece(mirrored([(-3, 16), (-12, 31), (-21, 19), (-12, 16)]), "gold", 3)
    a.piece(both([(0, -26), (-13, -2), (0, 20)]), "gold", 2.5)
    a.gem(both([(0, -20), (-9, -2), (0, 14)]), (0.95, 0.22, 0.36), 0.45)


def classic():
    a = Arrow()
    draw_classic(a)
    a.save("Flecha", "")


def logo():
    """The classic arrow over a compass, for the README and CurseForge."""
    def plate(half, r):
        corners = ((half - r, half - r, 0), (r - half, half - r, 1), (r - half, r - half, 2), (half - r, r - half, 3))
        return [(x + r * np.cos(t), y + r * np.sin(t)) for x, y, quarter in corners
                for t in np.linspace(quarter * np.pi / 2, (quarter + 1) * np.pi / 2, 24)]

    def line(x1, y1, x2, y2, w):
        length = np.hypot(x2 - x1, y2 - y1)
        dx, dy = (y1 - y2) / length * w, (x2 - x1) / length * w
        return [(x1 + dx, y1 + dy), (x2 + dx, y2 + dy), (x2 - dx, y2 - dy), (x1 - dx, y1 - dy)]

    a = Arrow()
    a.piece(plate(63.5, 23), "gold", 2.5, 1)
    a.piece(plate(60.5, 20), "enamel", 3, 0.6)
    a.piece(circle(0, 0, 48), "gold", 2.6, 1.1)
    a.piece(circle(0, 0, 43), "enamel", 5, 0.6, tint=(0.025, 0.05, 0.095), sunk=True)
    turns = np.arange(8) * np.pi / 4
    a.piece([line(np.cos(t) * 37, np.sin(t) * 37, np.cos(t) * 41, np.sin(t) * 41, 0.5) for t in turns[1::2]], "bronze", 1)
    a.piece([line(np.cos(t) * 37, np.sin(t) * 37, np.cos(t) * 53, np.sin(t) * 53, 1.7) for t in turns[::2]], "gold", 1.7, 1.2)
    a.shine(a.mask(circle(6, -6, 18)), np.array((0.2, 0.42, 0.8)), 0.42, 11)
    trail = [(-29, 29), (-20, 17.5), (-12, 17.5), (-3, 8)]
    a.piece([line(*p, *q, 2) for p, q in zip(trail, trail[1:])] + [circle(x, y, 2) for x, y in trail], "gold", 2, 1.1)
    a.piece(circle(-29, 29, 5.4), "gold", 2.2)
    a.gem(circle(-29, 29, 3.5), (0.95, 0.22, 0.36), 0.5)
    a.angle, a.size, a.at = np.radians(40), 0.7, (4, -5)
    draw_classic(a)
    color = np.dstack([np.clip(a.color + a.light, 0, 1) ** 0.9, a.alpha])
    image = Image.fromarray(np.round(color * 255).astype(np.uint8), "RGBA")
    image.resize((512, 512), Image.LANCZOS).save("assets/Trailward-logo-dorado.png")


def human():
    a = Arrow()
    a.piece(both([(-4, 14), (-4, 50)]), "leather", 4, 1.1)
    a.piece([both([(-5, y), (-5, y + 3)]) for y in (24, 33, 42)], "gold", 1.5)
    a.piece(both([(0, -60), (-9, -36), (-19, 2), (-15, 20), (0, 16)]), "steel", 40, 0.75)
    a.piece(both([(0, -34), (-3, -24), (-3.5, 12), (0, 14)]), "steel", 2, 0.8, tint=(0.16, 0.27, 0.52), sunk=True)
    a.piece(both([(0, 10), (-14, 12), (-34, 8), (-48, -2), (-45, 14), (-28, 22), (-10, 23), (0, 26)]), "gold", 4, 1)
    a.piece(circle(0, 54, 7), "gold", 5)
    a.piece(circle(0, 17, 9), "gold", 3)
    a.gem(circle(0, 17, 5.5), (0.22, 0.48, 1.0), 0.6)
    a.save("Humano")


def dwarf():
    a = Arrow()
    a.piece(both([(-6, 0), (-6, 58)]), "wood", 6, 0.9)
    a.piece([both([(-7.5, y), (-7.5, y + 6)]) for y in (24, 48)], "bronze", 2)
    a.piece(both([(0, -60), (-26, -30), (-50, -2), (-50, 18), (-34, 22), (-20, 10), (0, 12)]), "steel", 7, 1)
    a.piece(both([(0, -42), (-20, -20), (-38, 2), (-34, 10), (-20, -2), (0, 0)]), "iron", 3, 0.8, sunk=True)
    a.piece(both([(0, -32), (-15, -15), (-12, -9), (0, -19)]), "bronze", 3)
    a.piece(mirrored([(-48, 0), (-39, 0), (-39, 18), (-48, 16)]), "bronze", 2.5)
    a.rune(both([(0, -13), (-3.5, -7), (0, -1)]), (1.0, 0.5, 0.12), 1.0)
    a.save("Enano")


def night_elf():
    a = Arrow()
    a.piece(mirrored(blade((-5, 48), (-62, 30), (-44, -34), (-34, 12))), "silver", 30, 0.8, tint=(0.46, 0.42, 0.66))
    a.piece(mirrored(blade((-3, 58), (-40, 54), (-44, 12), (-24, 38))), "silver", 30, 0.8, tint=(0.35, 0.29, 0.54))
    a.piece(both(bezier((0, -60), (-34, 2), (0, 60))), "silver", 4, 0.9)
    a.piece(both(bezier((0, -46), (-24, 2), (0, 46))), "silver", 40, 0.55, tint=(0.24, 0.16, 0.42))
    moon = [(11 * np.sin(t), 4 - 11 * np.cos(t)) for t in np.linspace(0.5, 2 * np.pi - 0.5, 50)]
    inner = [(3.5 + 8.6 * np.sin(t), 4 - 8.6 * np.cos(t)) for t in np.linspace(2 * np.pi - 0.75, 0.75, 50)]
    a.rune(moon + inner, (0.62, 0.72, 1.0), 0.9)
    a.save("ElfoNoche")


def gnome():
    a = Arrow()
    gear = []
    for tooth in range(12):
        for offset, r in ((-0.19, 25), (-0.12, 32), (0.12, 32), (0.19, 25)):
            turn = np.pi / 6 * tooth + offset
            gear.append((r * np.sin(turn), 22 - r * np.cos(turn)))
    a.piece(gear, "bronze", 2.5, 1.1)
    a.piece(circle(0, 22, 21), "iron", 3, 0.9, sunk=True)
    a.piece([circle(17 * np.sin(t), 22 + 17 * np.cos(t), 2) for t in (-2.0, -1, 0, 1, 2.0)], "gold", 2)
    a.piece(both([(0, -60), (-28, -14), (-11, -17), (-9, 20), (0, 20)]), "gold", 4, 1)
    a.piece(both([(0, -46), (-16, -20), (-6, -22), (-5, 10), (0, 10)]), "steel", 2, 0.8, tint=(0.18, 0.34, 0.38), sunk=True)
    a.rune(both([(0, -36), (-1.8, -30), (-1.8, 6), (0, 6)]), (0.25, 0.9, 1.0), 0.9)
    a.piece(circle(0, 22, 11), "gold", 3)
    a.gem(circle(0, 22, 7), (0.2, 0.85, 1.0), 0.7)
    a.save("Gnomo")


def high_order():
    a = Arrow()
    for end, control, inner, tint in (((-58, -32), (-60, 26), (-38, 10), None), ((-54, -8), (-50, 38), (-32, 24), None),
                                      ((-44, 16), (-36, 48), (-24, 36), (0.74, 0.50, 0.17))):
        a.piece(mirrored(blade((-5, 46), control, end, inner)), "silver", 30, 0.8, tint=tint)
    a.piece(both([(0, -62), (-8, -30), (-15, 8), (0, 60)]), "gold", 4, 1)
    a.piece(both([(0, -48), (-5, -24), (-9, 8), (0, 44)]), "silver", 40, 0.8, tint=(0.36, 0.26, 0.62))
    a.piece(both([(0, -10), (-10, 8), (0, 26)]), "gold", 2.5)
    a.gem(both([(0, -5), (-6.5, 8), (0, 21)]), (0.55, 0.45, 1.0), 0.8)
    a.save("AltaOrden")


def orc():
    a = Arrow()
    a.piece(both([(-5, 0), (-6, 58)]), "wood", 6, 0.9)
    a.piece(mirrored([(-54, 40), (-40, -10), (-28, 4), (-14, -4), (-8, 16), (-24, 18), (-34, 26)]), "iron", 5, 1.1)
    a.piece(both([(0, -62), (-9, -40), (-17, -34), (-18, -14), (-26, -6), (-17, 10), (0, 18)]), "iron", 40, 0.9,
            tint=(0.34, 0.33, 0.34))
    a.piece(both([(0, -30), (-6, -14), (-5, 4), (0, 8)]), "leather", 2, 0.9, tint=(0.46, 0.05, 0.03), sunk=True)
    a.piece([circle(x, y, 2.6) for x, y in ((-30, 12), (30, 12), (-41, 20), (41, 20))], "bronze", 3)
    a.piece([[(-8, y), (8, y - 5), (8, y), (-8, y + 5)] for y in (22, 30, 38)], "leather", 2.5, 1)
    a.piece(mirrored(blade((-5, 20), (-22, 28), (-24, 50), (-12, 34))), "bone", 6, 1)
    a.save("Orco")


def undead():
    a = Arrow()
    a.piece(mirrored(blade((-3, 26), (-46, 18), (-46, 54), (-28, 32))), "iron", 8, 1)
    a.piece(mirrored(blade((-3, 6), (-38, -8), (-44, 26), (-26, 10))), "iron", 8, 1)
    for y, r in ((56, 4.5), (46, 5.5), (36, 6.5), (25, 7.5)):
        a.piece(both([(0, y - 6), (-r, y - 4), (-r * 1.4, y), (-r, y + 3), (0, y + 5)]), "bone", 3, 1.1)
    a.piece(both([(0, -62), (-7, -38), (-15, -24), (-13, -14), (-21, 2), (-10, 10), (0, 22)]), "bone", 40, 0.8)
    a.piece([[(-10, -14), (-5, -10), (-7, -2), (-4, 5), (-8, -2), (-7, -9)], [(8, 3), (5, -4), (7, -20), (3, -6), (5, 6)]],
            "iron", 1, 1, sunk=True)
    a.rune(both([(0, -42), (-2, -20), (-1, -6), (0, 12)]), (0.35, 1.0, 0.25), 1.2)
    a.rune(mirrored([(-2, -18), (-8, -24), (-3, -14)]), (0.35, 1.0, 0.25), 0.8)
    a.save("NoMuerto")


def tauren():
    a = Arrow()
    a.piece(mirrored(blade((-5, 22), (-34, 32), (-27, 62), (-9, 48))), "feather", 30, 0.45)
    a.piece(both(bezier((0, 22), (-15, 42), (0, 63))), "feather", 30, 0.5, tint=(0.68, 0.62, 0.50))
    a.piece(mirrored(blade((-6, 22), (-66, 26), (-50, -32), (-38, 6))), "bone", 12, 1)
    a.piece(both([(-6, 4), (-7, 34), (0, 36)]), "wood", 6, 0.9)
    a.piece(both([(0, -62), (-9, -46), (-13, -30), (-21, -14), (-19, 2), (-10, 14), (0, 16)]), "stone", 40, 0.9)
    a.piece([[(-10, y), (10, y - 4), (10, y), (-10, y + 4)] for y in (14, 20, 26)], "leather", 2.5, 1.1)
    a.piece(both([(0, -8), (-8, 2), (0, 12)]), "silver", 2)
    a.gem(both([(0, -5), (-5.5, 2), (0, 9)]), (0.10, 0.72, 0.68), 0.25)
    a.save("Tauren")


def troll():
    a = Arrow()
    a.piece(mirrored(blade((-5, 44), (-70, 34), (-42, -36), (-40, 14))), "bone", 14, 1)
    a.piece(mirrored([(-43, 8), (-36, 4), (-34, 11), (-40, 15)]), "leather", 2, 1)
    a.piece(both([(-5, 10), (-5, 60)]), "wood", 5, 0.9)
    a.piece(mirrored(blade((-4, 30), (-28, 34), (-24, 62), (-11, 46))), "feather", 30, 0.45, tint=(0.07, 0.25, 0.27))
    a.piece(both([(0, -62), (-8, -40), (-16, -22), (-12, -12), (-19, 2), (-10, 18), (0, 24)]), "stone", 40, 0.9,
            tint=(0.17, 0.27, 0.27))
    a.rune(mirrored([(-1.5, -22), (-8, -12), (-1.5, -2), (-1.5, -6), (-4.5, -12), (-1.5, -18)]), (1.0, 0.5, 0.12), 0.8)
    a.rune(both([(0, 2), (-2, 6), (0, 12)]), (1.0, 0.5, 0.12), 0.8)
    a.piece([[(-9, y), (9, y - 4), (9, y), (-9, y + 4)] for y in (23, 29, 35)], "leather", 2.5, 1.1)
    a.save("Trol")


def windshaper():
    a = Arrow()
    for end, control, inner, tint in (((-54, 2), (-62, 52), (-34, 36), (0.24, 0.46, 0.46)),
                                      ((-44, -22), (-50, 36), (-28, 20), (0.36, 0.62, 0.58)),
                                      ((-28, -38), (-34, 22), (-17, 8), (0.55, 0.76, 0.72))):
        a.piece(mirrored(blade((-3, 56), control, end, inner)), "silver", 30, 0.7, tint=tint)
    a.piece(both(bezier((0, -62), (-26, -6), (0, 52))), "silver", 4, 0.9, tint=(0.42, 0.50, 0.52))
    a.piece(both(bezier((0, -48), (-17, -6), (0, 34))), "silver", 40, 0.7, tint=(0.08, 0.30, 0.36))
    a.rune(both(bezier((0, -38), (-5, -14), (0, 8))), (0.45, 1.0, 0.92), 0.8)
    a.piece(circle(0, 26, 8), "gold", 3)
    a.gem(circle(0, 26, 5), (1.0, 0.66, 0.2), 0.5)
    a.save("Formavientos")


if __name__ == "__main__":
    os.makedirs(OUT + "Flechas", exist_ok=True)
    arcs()
    save("Destello", flare())
    save("Pildora", pill(64, 32))
    save("Circulo", pill(32, 32))
    frames()
    for draw in (classic, human, dwarf, night_elf, gnome, high_order, orc, undead, tauren, troll, windshaper):
        draw()
    logo()
