"""Export the offline preview and review images. Requires Pillow; no game files are modified."""

import argparse
import base64
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
SPEAR = ROOT / "Game/assets/images/characters/chen/spear"
BACK = ("ground", "trail", "wind", "spine-new", "crown-new")
FRONT = ("flakes", "lance", "embers")
STAGES = ("凝芒", "聚气", "龙形初现", "龙首显形", "龙势展开", "蓄势爆发", "命中爆发", "余芒消散")
EVENT_TIME = .61
DURATION = .8
IMPACT_DURATION = .19


def texture_path(name):
    return SPEAR / ("lunge.png" if name == "hero" else f"ice-dragon/{name}.png")


def load_frames(name):
    with Image.open(texture_path(name)) as source:
        atlas = source.convert("RGBA")
    w, h = atlas.width // 4, atlas.height // 2
    expected = (512, 384) if name == "hero" else (320, 280) if name == "impact-hit" else (960, 384)
    if (w, h) != expected:
        raise ValueError(f"{name}: expected {expected}px cels, found {(w, h)}")
    return [
        atlas.crop((i % 4 * w, i // 4 * h, (i % 4 + 1) * w, (i // 4 + 1) * h))
        for i in range(8)
    ]


def lunge_step(time):
    phase = time / DURATION
    drive = min(1, max(0, (phase - .10) / .28)) * min(1, max(0, (.66 - phase) / .20))
    return (200 + 700 * drive) * drive * (.70 / DURATION)


def trail_motion(time):
    value = 0
    step = time / 160
    for i in range(160):
        speed = lunge_step((i + .5) * step)
        value += (min(1, speed / 720) - value) * min(1, 22 * step)
    return value


def travel(time):
    """Integrate the project's normal lunge drive for this illustrative flat stage."""
    steps = 160
    return sum(lunge_step((step + .5) * time / steps) for step in range(steps)) * time / steps


def picture(textures, stage: Image.Image, time, hit):
    image = stage.copy()
    cel = min(7, int(time / DURATION * 8))
    cam = travel(time) * .9
    x = 405 + travel(time) * 1.55 - cam
    y = 382

    phase = time / DURATION
    progress = min(1, max(0, (phase * 8 - cel) / .48))
    blend = progress * progress * (3 - 2 * progress)
    fade = min(1, max(0, (1 - phase) / .07))
    motion = trail_motion(time)

    def stamp(key, frame, left, top, opacity=1, width_scale=1):
        tile = textures[key][frame]
        if width_scale != 1:
            tile = tile.resize((round(tile.width * width_scale), tile.height), Image.Resampling.BILINEAR)
        if opacity < 1:
            tile = tile.copy()
            tile.putalpha(tile.getchannel("A").point(lambda value: round(value * opacity)))
        image.alpha_composite(tile, (round(left), round(top)))

    def effect(key):
        stretch = .83 + .24 * motion if key == "trail" else 1
        alpha = fade * (.70 + .30 * motion if key == "trail" else 1)
        left, top = x - 400 * stretch, y - 352
        if key != "lance" and cel > 0 and blend < 1:
            stamp(key, cel - 1, left, top, alpha * (1 - blend), stretch)
            alpha *= blend
        stamp(key, cel, left, top, alpha, stretch)

    ImageDraw.Draw(image).ellipse((x - 66, y - 3, x + 66, y + 7), fill="#152231")
    for key in BACK:
        effect(key)
    stamp("hero", cel, x - 256, y - 376)
    for key in FRONT:
        effect(key)
    age = time - EVENT_TIME
    if hit and 0 <= age < IMPACT_DURATION:
        contact_x = 405 + travel(EVENT_TIME) * 1.55 + 205 - cam
        stamp("impact-hit", int(age / IMPACT_DURATION * 8), contact_x - 179, y - 104 - 157)
    return image.convert("RGB").crop((35, 18, 1235, 438))


def font(size):
    for name in ("C:/Windows/Fonts/msyh.ttc", "/System/Library/Fonts/PingFang.ttc", "NotoSansCJK-Regular.ttc"):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            pass
    return ImageFont.load_default()


def export(output):
    output.mkdir(exist_ok=True, parents=True)
    visible = ("hero", *BACK, *FRONT, "impact-hit")
    textures = {key: load_frames(key) for key in visible}
    textures["impact-hit"] = [tile.resize((358, 314), Image.Resampling.LANCZOS) for tile in textures["impact-hit"]]
    payload = {
        name: "data:image/png;base64," + base64.b64encode(texture_path(name).read_bytes()).decode("ascii")
        for name in (*visible, "flakes-low", "flakes-high")
    }
    html = (Path(__file__).parent / "spear-dragon-preview.html").read_text("utf-8")
    tag = 'id="assets">{}</script>'
    assert html.count(tag) == 1
    html = html.replace(tag, 'id="assets">' + json.dumps(payload) + "</script>")
    (output / "特效预览.html").write_text(html, "utf-8")

    stage = Image.new("RGBA", (1280, 490))
    brush = ImageDraw.Draw(stage)
    for y in range(stage.height):
        t = y / stage.height
        brush.line((0, y, stage.width, y), fill=(round(14 + t * 15), round(23 + t * 25), round(35 + t * 28)))
    brush.line((0, 382, 1280, 382), fill="#37485b")
    # The pose stays on its original cel. Sampling continuously also shows world movement and all impact cels.
    hits = []
    both = []
    labels = font(15)
    for i in range(40):
        t = (i + .5) / 40 * DURATION
        h = picture(textures, stage, t, True).resize((900, 315), Image.Resampling.LANCZOS)
        m = picture(textures, stage, t, False).resize((900, 315), Image.Resampling.LANCZOS)
        hits.append(h)
        pair = Image.new("RGB", (900, 630))
        pair.paste(h)
        pair.paste(m, (0, 315))
        pen = ImageDraw.Draw(pair)
        pen.text((12, 8), "命中", font=labels, fill="#d2eeff")
        pen.text((12, 323), "挥空", font=labels, fill="#d2eeff")
        both.append(pair)
    for seq, name in [(hits, "完整慢放.gif"), (both, "命中与挥空.gif")]:
        seq[0].save(output / name, save_all=True, append_images=seq[1:], loop=0,
                    duration=[60] * (len(seq) - 1) + [300], disposal=2)

    sheet = Image.new("RGB", (1640, 354), "#172536")
    grid = ImageDraw.Draw(sheet)
    title_font = font(18)
    for i, name in enumerate(STAGES):
        x, y = i % 4 * 410, i // 4 * 177
        frame = picture(textures, stage, (i + .5) / 8 * DURATION, True)
        sheet.paste(frame.resize((410, 143), Image.Resampling.LANCZOS), (x, y))
        grid.text((x + 12, y + 146), f"{i + 1:02}   {name}", font=title_font, fill="#d8f2ff")
    sheet.save(output / "八阶段.png")
    print(f"Exported eight stages and hit/miss previews to {output}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="Destination for standalone HTML, GIF and PNG")
    export(parser.parse_args().output.resolve())
