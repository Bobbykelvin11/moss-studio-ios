"""Draws the Moss Studio app icon (violet/pink gradient + sparkle) -> AppIcon-1024.png."""
import math, os
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "MossStudio", "Assets.xcassets", "AppIcon.appiconset", "AppIcon-1024.png")
S = 2048
top, bot = (120, 52, 230), (24, 10, 60)
grad = Image.linear_gradient("L").resize((S, S))
img = Image.composite(Image.new("RGB", (S, S), bot), Image.new("RGB", (S, S), top), grad).convert("RGBA")
glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
ImageDraw.Draw(glow).ellipse([S * .1, S * .05, S * .95, S * .7], fill=(255, 90, 160, 110))
img = Image.alpha_composite(img, glow.filter(ImageFilter.GaussianBlur(260)))

def star(cx, cy, r, inner, fill):
    pts = []
    for i in range(8):
        a = math.pi / 4 * i - math.pi / 2
        rr = r if i % 2 == 0 else inner
        pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    ImageDraw.Draw(img).polygon(pts, fill=fill)

star(S * .5, S * .5, S * .34, S * .08, (255, 255, 255, 255))
star(S * .73, S * .27, S * .12, S * .03, (255, 190, 225, 255))
star(S * .27, S * .74, S * .09, S * .025, (220, 200, 255, 255))
img = img.convert("RGB").resize((1024, 1024), Image.LANCZOS)
os.makedirs(os.path.dirname(OUT), exist_ok=True)
img.save(OUT, "PNG")
print("wrote", OUT)
