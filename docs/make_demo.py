# Builds docs/demo.gif, docs/hero.png and docs/card-*.png from the retina
# window captures (screencapture -o -l <window id> docs/shot-<name>.png).
from PIL import Image, ImageDraw, ImageFilter
import os
os.chdir(os.path.dirname(os.path.abspath(__file__)))

def backdrop(cw, ch):
    bg = Image.new("RGB", (cw, ch)); d = ImageDraw.Draw(bg)
    for y in range(ch):
        t = y / ch
        d.line([(0, y), (cw, y)], fill=(int(46 - 30*t), int(32 - 20*t), int(86 - 58*t)))
    glow = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse([cw*0.16, ch*0.07, cw*0.84, ch*0.87], fill=(242, 140, 64, 70))
    return Image.alpha_composite(bg.convert("RGBA"), glow.filter(ImageFilter.GaussianBlur(cw//8)))

def frame(name, k):
    """k = 1 for the GIF (1x), 2 for retina stills."""
    cw, ch = 760*k, 600*k
    shot = Image.open(f"shot-{name}.png").convert("RGBA")
    if k == 1:
        shot = shot.resize((shot.width//2, shot.height//2), Image.LANCZOS)
    w, h = shot.size
    x, y = (cw - w)//2, (ch - h)//2
    sh = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle([x, y + 14*k, x + w, y + h + 14*k], 18*k, fill=(0, 0, 0, 150))
    out = Image.alpha_composite(backdrop(cw, ch), sh.filter(ImageFilter.GaussianBlur(22*k)))
    out.alpha_composite(shot, (x, y))
    return out.convert("RGB")

names = ("main", "slide", "tips", "about")
frame("main", 2).save("hero.png")
for n in names[1:]:
    frame(n, 2).save(f"card-{n}.png")

main, slide, tips, about = (frame(n, 1) for n in names)
seq = [(main, 1800), (slide, 2800), (main, 1000), (tips, 2600), (about, 2200)]
frames, durs = [], []
for i, (img, hold) in enumerate(seq):
    frames.append(img); durs.append(hold)
    nxt = seq[(i + 1) % len(seq)][0]
    for s in range(1, 7):  # crossfade
        frames.append(Image.blend(img, nxt, s/7)); durs.append(45)
pal = [f.quantize(colors=200, method=Image.Quantize.MEDIANCUT) for f in frames]
pal[0].save("demo.gif", save_all=True, append_images=pal[1:], duration=durs, loop=0, optimize=True)
print("frames", len(frames), "gif", os.path.getsize("demo.gif")//1024, "KB")
