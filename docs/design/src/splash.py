"""스플래시 로티를 만든다: python3 docs/design/src/splash.py"""

import json
import pathlib

FPS, END, SIZE = 60, 54, 200
BLUE, SKY, PALE = "#2B63F0", "#5C93FF", "#9CC0FF"
GRAY, YELLOW, INK, NAVY = "#7A808A", "#FFC107", "#151618", "#1B3FA8"


def at(x, y):
    return [round((x - 172) * 0.36 + 100, 2), round((y - 140) * 0.36 + 102, 2)]


def color(value):
    return [round(int(value[i : i + 2], 16) / 255, 4) for i in (1, 3, 5)] + [1]


def still(value):
    return {"a": 0, "k": value}


def moving(*frames):
    """(장면, 값)을 부드럽게 멈추는 곡선으로 잇는다."""
    keys = []
    for frame, value in frames:
        value = value if isinstance(value, list) else [value]
        n = len(value)
        ease = {"i": {"x": [0.3] * n, "y": [1] * n}, "o": {"x": [0.3] * n, "y": [0] * n}}
        keys.append({"t": frame, "s": value, **ease})
    return {"a": 1, "k": keys}


def path(points, closed=False):
    """점은 (x, y) 또는 (x, y, 들어오는 손잡이, 나가는 손잡이). 손잡이는 좌표다."""
    v, i, o = [], [], []
    for x, y, *handles in points:
        spot = at(x, y)
        enter, leave = handles or (None, None)
        v.append(spot)
        for handle, out in ((enter, i), (leave, o)):
            to = at(*handle) if handle else spot
            out.append([round(to[0] - spot[0], 2), round(to[1] - spot[1], 2)])
    return {"ty": "sh", "ks": still({"v": v, "i": i, "o": o, "c": closed})}


def oval(x, y, r, center=None):
    return {"ty": "el", "p": still(center or at(x, y)), "s": still([r * 0.72] * 2)}


def fill(value):
    return {"ty": "fl", "c": still(color(value)), "o": still(100), "r": 1}


def line(value, width):
    return {"ty": "st", "c": still(color(value)), "o": still(100),
            "w": still(width), "lc": 2, "lj": 2}


def layer(name, *shapes, **changes):
    transform = {"o": still(100), "r": still(0), "p": still([0, 0, 0]),
                 "a": still([0, 0, 0]), "s": still([100, 100, 100]), **changes}
    move = {"ty": "tr", "p": still([0, 0]), "a": still([0, 0]),
            "s": still([100, 100]), "r": still(0), "o": still(100)}
    groups = [{"ty": "gr", "it": [*shape, move]} for shape in shapes]
    return {"ty": 4, "nm": name, "ip": 0, "op": END, "st": 0, "sr": 1, "bm": 0,
            "ks": transform, "shapes": groups}


def wheel(name, x):
    spokes = [path([(x - 46 * c, 184 - 46 * s), (x + 46 * c, 184 + 46 * s)])
              for c, s in ((1, 0), (0.5, 0.866), (-0.5, 0.866))]
    center = [*at(x, 184), 0]
    return layer(name, (oval(x, 184, 9), fill(PALE)), (*spokes, line(PALE, 1.4)),
                 (oval(x, 184, 54), line(BLUE, 4.6)),
                 p=still(center), a=still(center), r=moving((0, 0), (42, 540)))


def corner(name, x, y):
    dx, dy = (1 if x < 100 else -1), (1 if y < 100 else -1)
    k = 5.5
    bend = {"ty": "sh", "ks": still({
        "v": [[x, y + 26 * dy], [x, y + 10 * dy], [x + 10 * dx, y], [x + 26 * dx, y]],
        "i": [[0, 0], [0, 0], [-k * dx, 0], [0, 0]],
        "o": [[0, 0], [0, -k * dy], [0, 0], [0, 0]], "c": False})}
    draw = {"ty": "tm", "s": moving((16, 50), (38, 0)), "e": moving((16, 50), (38, 100)),
            "o": still(0), "m": 1}
    return layer(name, (bend, draw, line(GRAY, 4)), o=moving((15, 0), (18, 100)))


def wind(name, y, start, length):
    streak = {"ty": "sh", "ks": still({"v": [[30, y], [30 + length, y]],
              "i": [[0, 0]] * 2, "o": [[0, 0]] * 2, "c": False})}
    return layer(name, (streak, line(PALE, 3)), p=moving((start, [16, 0, 0]), (start + 20, [-14, 0, 0])),
                 o=moving((start, 0), (start + 6, 100), (start + 20, 0)))


check = {"ty": "sh", "ks": still({"v": [[-7, 0.5], [-2, 5.5], [7.5, -5.5]],
         "i": [[0, 0]] * 3, "o": [[0, 0]] * 3, "c": False})}

LAYERS = [
    layer("check", (check, line(INK, 4)), (oval(0, 0, 38, [0, 0]), fill(YELLOW)),
          p=still([170, 42, 0]), s=moving((36, [0, 0, 100]), (46, [114, 114, 100]), (54, [100, 100, 100]))),
    corner("top-left", 22, 34), corner("top-right", 178, 34),
    corner("bottom-left", 22, 166), corner("bottom-right", 178, 166),
    layer("body",
          (path([(192, 139), (183, 152), (192, 152), (188, 164), (201, 148), (192, 148), (197, 139)], True), fill(YELLOW)),
          (path([(170, 172), (210, 128)]), line(NAVY, 8.6)),
          (path([(146, 192), (160, 216), (176, 216)]), line(GRAY, 2.8)),
          (oval(146, 192, 15), fill(GRAY)),
          (path([(90, 66), (128, 66)]), line(GRAY, 6.4)),
          (path([(170, 46), (184, 46)]), line(GRAY, 4.8)),
          (path([(228, 60, None, (222, 44)), (190, 46, (206, 40), None)]), line(SKY, 3.6)),
          (path([(228, 60), (268, 184)]), line(SKY, 4.6)),
          (path([(146, 192, None, (176, 188)), (234, 88, (206, 158), None)]), line(SKY, 7.4)),
          (path([(118, 96), (110, 68)]), line(SKY, 3.6)),
          (path([(76, 184), (146, 192), (118, 96)]), line(BLUE, 4)),
          (path([(76, 184), (124, 118)]), line(BLUE, 3.4))),
    wheel("front wheel", 268), wheel("rear wheel", 76),
    wind("wind 1", 84, 2, 22), wind("wind 2", 104, 6, 14), wind("wind 3", 124, 0, 18),
]

if __name__ == "__main__":
    root = pathlib.Path(__file__).resolve().parents[3]
    made = {"v": "5.7.0", "fr": FPS, "ip": 0, "op": END, "w": SIZE, "h": SIZE,
            "nm": "splash", "ddd": 0, "assets": [],
            "layers": [{"ind": n, **one} for n, one in enumerate(LAYERS, 1)]}
    (root / "assets/app/motion/splash.json").write_text(
        json.dumps(made, separators=(",", ":")) + "\n")
