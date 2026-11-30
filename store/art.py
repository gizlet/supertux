"""Compose listing art from the official release's images."""

import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageOps

game, output = (Path(value) for value in sys.argv[1:])
images = game / "images"
mark = Image.open(images / "engine/icons/supertux-256x256.png").convert("RGBA")
mark = mark.crop(mark.getbbox())

icon = Image.new("RGB", (512, 512), "#35366F")
draw = ImageDraw.Draw(icon)
draw.ellipse((-70, 72, 582, 724), fill="#665EAD")
draw.ellipse((42, 44, 470, 472), fill="#9A90D5")
mascot = ImageOps.contain(mark, (385, 385), Image.Resampling.LANCZOS)
icon.paste(mascot, ((512 - mascot.width) // 2, (512 - mascot.height) // 2), mascot)
icon.save(output / "icon.png")

mountains = Image.open(images / "background/antarctic/ice_mountains.png").convert("RGB")
cover = ImageOps.fit(mountains, (1920, 1080), Image.Resampling.LANCZOS)
cover = Image.blend(cover, Image.new("RGB", cover.size, "#202154"), 0.24)
logo = Image.open(images / "engine/menu/logo.png").convert("RGBA")
logo = ImageOps.contain(logo.crop(logo.getbbox()), (1600, 520), Image.Resampling.LANCZOS)
cover.paste(logo, ((1920 - logo.width) // 2, 95), logo)
mascot = ImageOps.contain(mark, (420, 395), Image.Resampling.LANCZOS)
cover.paste(mascot, ((1920 - mascot.width) // 2, 620), mascot)
cover.save(output / "cover.png")
