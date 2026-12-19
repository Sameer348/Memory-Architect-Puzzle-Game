"""Resizes store/icon_1024.png (rendered by tool/render_icon.dart) into every
iOS and Android launcher icon. Run from the project root: python3 tool/make_icons.py"""
import json
import os

from PIL import Image, ImageDraw

src = Image.open("store/icon_1024.png").convert("RGB")

# iOS: every image listed in the asset catalogue, no alpha.
ios = "ios/Runner/Assets.xcassets/AppIcon.appiconset"
for img in json.load(open(f"{ios}/Contents.json"))["images"]:
    pts = float(img["size"].split("x")[0])
    px = round(pts * int(img["scale"][0]))
    src.resize((px, px), Image.LANCZOS).save(f"{ios}/{img['filename']}")

# Android legacy launcher icons, rounded square like most launchers.
for folder, px in {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}.items():
    big = src.resize((px * 4, px * 4), Image.LANCZOS).convert("RGBA")
    mask = Image.new("L", big.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, big.width - 1, big.height - 1], big.width // 5, fill=255)
    big.putalpha(mask)
    big.resize((px, px), Image.LANCZOS).save(f"android/app/src/main/res/mipmap-{folder}/ic_launcher.png")

os.makedirs("store/ios", exist_ok=True)
os.makedirs("store/android", exist_ok=True)
src.save("store/ios/app_store_icon_1024.png")
src.resize((512, 512), Image.LANCZOS).save("store/android/icon_512.png")
print("icons written")
