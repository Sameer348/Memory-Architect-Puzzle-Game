"""Builds captioned store screenshots (iPhone, iPad, Android phone, Android
tablet) and the Play feature graphic from the raw captures in store/raw/
(made by: flutter test tool/capture_shots.dart).
Run from the project root:  python3 tool/make_store_art.py
"""
import os

from PIL import Image, ImageDraw, ImageFilter, ImageFont

BOLD = "/System/Library/Fonts/Supplemental/Arial Rounded Bold.ttf"
BLACK = "/System/Library/Fonts/Supplemental/Arial Black.ttf"
NAVY = (36, 40, 92)
INK = (92, 96, 150)

# (raw file, title, subtitle, background top, background bottom) in store order.
SHOTS = [
    ("02_observe", "Observe the scene", "Remember every object & colour", (255, 232, 214), (226, 214, 255)),
    ("04_build", "Rebuild it from memory", "Place, rotate & paint", (214, 240, 255), (232, 220, 255)),
    ("05_result", "Earn three stars", "Compare your build with the original", (255, 240, 200), (255, 214, 214)),
    ("03_room", "Design dream rooms", "Walls, floors & furniture", (255, 220, 214), (214, 244, 232)),
    ("06_worlds", "100 levels, 5 worlds", "Homes, cities, islands & more", (226, 214, 255), (214, 240, 255)),
    ("08_free_build", "Free Build mode", "Create & save your own designs", (214, 244, 232), (255, 240, 200)),
    ("01_home", "Train your memory", "Offline • No ads • No tracking", (255, 232, 214), (232, 220, 255)),
    ("07_levels", "6 ways to play", "Speed, colour, perfect & more", (255, 226, 236), (226, 214, 255)),
]

# name, size, raw set, output dir
TARGETS = [
    ("iphone_6.9", (1320, 2868), "iphone", "store/ios/screenshots/iphone_6.9"),
    ("ipad_13", (2064, 2752), "ipad", "store/ios/screenshots/ipad_13"),
    ("android_phone", (1080, 1920), "android_phone", "store/android/screenshots/phone"),
    ("android_tablet", (1600, 2560), "android_tablet", "store/android/screenshots/tablet_10"),
]


def gradient(size, top, bottom):
    w, h = size
    g = Image.new("RGB", (1, h))
    for y in range(h):
        t = y / max(1, h - 1)
        g.putpixel((0, y), tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)))
    return g.resize(size)


def blob(img, center, radius, color, alpha):
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    cx, cy = center
    ImageDraw.Draw(layer).ellipse([cx - radius, cy - radius, cx + radius, cy + radius], fill=color + (alpha,))
    return Image.alpha_composite(img, layer.filter(ImageFilter.GaussianBlur(radius / 2)))


def fit_font(path, text, max_w, start):
    size = start
    while size > 10 and ImageFont.truetype(path, size).getlength(text) > max_w:
        size -= 2
    return ImageFont.truetype(path, size)


def rounded(img, radius):
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, img.size[0] - 1, img.size[1] - 1], radius, fill=255)
    out = img.convert("RGBA")
    out.putalpha(mask)
    return out


def compose(raw, size, title, subtitle, top_c, bottom_c):
    W, H = size
    bg = gradient(size, top_c, bottom_c).convert("RGBA")
    bg = blob(bg, (int(W * 0.12), int(H * 0.1)), int(W * 0.3), (255, 255, 255), 120)
    bg = blob(bg, (int(W * 0.9), int(H * 0.9)), int(W * 0.35), (255, 255, 255), 90)
    d = ImageDraw.Draw(bg)
    tf = fit_font(BLACK, title, W * 0.88, int(W * 0.08))
    sf = fit_font(BOLD, subtitle, W * 0.85, int(W * 0.045))
    ty = int(H * 0.045)
    d.text(((W - tf.getlength(title)) / 2, ty), title, font=tf, fill=NAVY)
    sy = ty + tf.getbbox(title)[3] + int(H * 0.012)
    d.text(((W - sf.getlength(subtitle)) / 2, sy), subtitle, font=sf, fill=INK)
    top = sy + sf.getbbox(subtitle)[3] + int(H * 0.035)

    avail_h = H - top - int(H * 0.035)
    scale = min(W * 0.86 / raw.width, avail_h / raw.height)
    shot = raw.resize((int(raw.width * scale), int(raw.height * scale)), Image.LANCZOS)
    radius = int(shot.width * 0.06)
    x = (W - shot.width) // 2
    shadow = Image.new("RGBA", size, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle([x, top + W * 0.012, x + shot.width, top + shot.height + W * 0.012], radius, fill=(60, 50, 120, 90))
    bg = Image.alpha_composite(bg, shadow.filter(ImageFilter.GaussianBlur(W * 0.02)))
    bg.alpha_composite(rounded(shot, radius), (x, top))
    ImageDraw.Draw(bg).rounded_rectangle([x, top, x + shot.width - 1, top + shot.height - 1], radius, outline=(255, 255, 255), width=max(3, W // 300))
    return bg.convert("RGB")


def feature_graphic():
    W, H = 1024, 500
    bg = gradient((W, H), (255, 228, 208), (222, 210, 255)).convert("RGBA")
    bg = blob(bg, (240, 250), 250, (255, 255, 255), 140)
    icon = Image.open("store/icon_1024.png").convert("RGBA").resize((340, 340), Image.LANCZOS)
    bg.alpha_composite(rounded(icon, 76), (70, 80))
    d = ImageDraw.Draw(bg)
    d.text((450, 120), "Memory", font=ImageFont.truetype(BLACK, 64), fill=NAVY)
    d.text((450, 192), "Architect", font=ImageFont.truetype(BLACK, 64), fill=NAVY)
    d.text((454, 290), "Build from memories", font=ImageFont.truetype(BOLD, 34), fill=(255, 120, 100))
    pf = ImageFont.truetype(BOLD, 24)
    d.text((454, 350), "100 levels • 6 modes • Offline", font=pf, fill=INK)
    d.text((454, 386), "No ads • No tracking", font=pf, fill=INK)
    out = "store/android/feature_graphic_1024x500.png"
    bg.convert("RGB").save(out)
    print("Feature graphic:", out)


def main():
    for name, size, src, out in TARGETS:
        os.makedirs(out, exist_ok=True)
        for i, (raw_name, title, sub, top_c, bottom_c) in enumerate(SHOTS, 1):
            raw = Image.open(f"store/raw/{src}/{raw_name}.png").convert("RGB")
            img = compose(raw, size, title, sub, top_c, bottom_c)
            assert img.size == size, (name, img.size)
            img.save(f"{out}/{i:02d}.png")
        print(name, size, "->", out)
    feature_graphic()


if __name__ == "__main__":
    main()
