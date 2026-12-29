"""Draws the pictures of the README with the sprites of the game.

    python3 tool/readme_images.py      (needs Pillow)
"""
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "docs/img"
WIDTH, HEIGHT, SCALE = 216, 92, 4
TOP = 44  # First row of the landscape that is seen.
FRAMES, FRAME_MS = 16, 130
INK, CREAM = (0x4A, 0x2F, 0x27, 255), (0xFF, 0xF3, 0xD9, 255)

# The garden grows from one scene to the next.
SCENES = [
    ("sunny", "", [("lettuce", 1), ("tomato", 0), ("pumpkin", 1), ("tomato", 1), ("lettuce", 0)]),
    ("rain", "", [("lettuce", 2), ("tomato", 1), ("pumpkin", 2), ("tomato", 2), ("lettuce", 1)]),
    ("sunny", "_night", [("lettuce", 3), ("tomato", 2), ("pumpkin", 2), ("tomato", 3), ("lettuce", 2)]),
    ("snow", "", [("lettuce", 3), ("tomato", 3), ("pumpkin", 3), ("tomato", 3), ("lettuce", 3)]),
]
CLOUDS = {
    "sunny": [(1, 8, 4), (1, 150, 34)],
    "rain": [(0, -8, 0), (0, 40, -6), (0, 92, -4), (0, 140, -7), (0, 180, 2)],
    "snow": [(0, 0, -4), (0, 160, -2), (1, 100, -6)],
}


def sprite(name):
    return Image.open(ROOT / f"assets/sprites/{name}.png").convert("RGBA")


def title(canvas):
    font = ImageFont.truetype(str(ROOT / "assets/fonts/Jersey15-Regular.ttf"), 30)
    draw = ImageDraw.Draw(canvas)
    draw.fontmode = "1"
    text = "Huertiempo"
    x = (WIDTH - round(draw.textlength(text, font=font))) // 2
    for dx in range(-2, 3):
        for dy in range(-2, 4):
            draw.text((x + dx, 9 + dy), text, font=font, fill=INK)
    draw.text((x, 9), text, font=font, fill=CREAM)


def frame(scene, night, plants, step):
    canvas = sprite(f"background_{scene}{night}").crop((0, TOP, WIDTH, TOP + HEIGHT))
    turn = step / FRAMES
    if scene == "sunny":
        canvas.alpha_composite(sprite("moon" if night else "sun"), (174, 4))
    for shape, x, y in CLOUDS[scene]:
        cloud = sprite(f"cloud_{shape}_{scene}{night}")
        layer = Image.new("RGBA", canvas.size)
        layer.paste(cloud, (x + round(3 * math.sin(turn * math.tau)), y))
        canvas.alpha_composite(layer)
    garden = Image.new("RGBA", canvas.size)
    for i, (crop, stage) in enumerate(plants):
        x, y = 50 + i * 25, HEIGHT - 19
        garden.alpha_composite(sprite("soil_wet"), (x, y))
        plant = sprite(f"{crop}_{stage}")
        garden.alpha_composite(plant, (x, y + 14 - plant.height))
    if night:
        alpha = garden.getchannel("A")
        garden = Image.blend(garden, Image.new("RGBA", garden.size, (0x20, 0x2C, 0x5E, 255)), 0.38)
        garden.putalpha(alpha)
    canvas.alpha_composite(garden)
    if scene in ("rain", "snow"):
        particle = sprite("drop" if scene == "rain" else "flake")
        falls = 3 if scene == "rain" else 1
        for i in range(46):
            x = int(i * 0.618034 % 1 * (WIDTH - 4))
            y = int((i / 46 + turn * falls) % 1 * (HEIGHT + 8)) - 8
            layer = Image.new("RGBA", canvas.size)
            layer.paste(particle, (x, y))
            canvas.alpha_composite(layer)
    title(canvas)
    return canvas.convert("RGB").resize((WIDTH * SCALE, HEIGHT * SCALE), Image.NEAREST)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    frames = [frame(*scene, step) for scene in SCENES for step in range(FRAMES)]
    # One palette for all the frames, so that the colours do not flicker.
    sheet = Image.new("RGB", (WIDTH, HEIGHT * len(SCENES)))
    for i in range(len(SCENES)):
        small = frames[i * FRAMES].resize((WIDTH, HEIGHT), Image.NEAREST)
        sheet.paste(small, (0, i * HEIGHT))
    palette = sheet.quantize(255, dither=Image.Dither.NONE)
    frames = [f.quantize(palette=palette, dither=Image.Dither.NONE) for f in frames]
    frames[0].save(OUT / "banner.gif", save_all=True, append_images=frames[1:],
                   duration=FRAME_MS, loop=0, optimize=True)
    icons = ["lettuce_3", "tomato_3", "pumpkin_3",
             "weather_clear", "weather_rain", "thirsty", "sleeping"]
    for name in icons:
        icon = sprite(name)
        icon.resize((icon.width * 6, icon.height * 6), Image.NEAREST).save(OUT / f"{name}.png", optimize=True)


if __name__ == "__main__":
    main()
