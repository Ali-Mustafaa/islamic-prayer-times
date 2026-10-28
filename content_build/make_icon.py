import sys
from PIL import Image, ImageDraw, ImageFilter, ImageChops
out = sys.argv[1]
N = 4096  # draw big, downsample for smooth edges

def bezier(p0, p1, p2, p3=None, steps=60):
    pts = []
    for i in range(steps + 1):
        t = i / steps
        if p3 is None:
            x = (1-t)**2*p0[0] + 2*(1-t)*t*p1[0] + t*t*p2[0]
            y = (1-t)**2*p0[1] + 2*(1-t)*t*p1[1] + t*t*p2[1]
        else:
            x = (1-t)**3*p0[0] + 3*(1-t)**2*t*p1[0] + 3*(1-t)*t*t*p2[0] + t**3*p3[0]
            y = (1-t)**3*p0[1] + 3*(1-t)**2*t*p1[1] + 3*(1-t)*t*t*p2[1] + t**3*p3[1]
        pts.append((x, y))
    return pts

def mosque(size, scale=1.0):
    """White mosque + crescent mask, centred, occupying `scale` of the canvas."""
    m = Image.new('L', (size, size), 0)
    d = ImageDraw.Draw(m)
    s = size * scale
    ox = (size - s) / 2; oy = (size - s) / 2
    X = lambda v: ox + v * s
    Y = lambda v: oy + v * s
    base = 0.86
    # platform
    d.rectangle([X(0.10), Y(base - 0.07), X(0.90), Y(base)], fill=255)
    # main dome
    cx, r, wall = 0.5, 0.21, 0.17
    top = base - wall
    d.rectangle([X(cx - r), Y(top), X(cx + r), Y(base)], fill=255)
    pts = bezier((cx - r, top), (cx - r, top - r * 1.3), (cx - r * 0.1, top - r * 1.25), (cx, top - r * 1.75))
    pts += bezier((cx, top - r * 1.75), (cx + r * 0.1, top - r * 1.25), (cx + r, top - r * 1.3), (cx + r, top))
    d.polygon([(X(a), Y(b)) for a, b in pts], fill=255)
    # finial
    d.rectangle([X(cx - 0.006), Y(top - r * 1.75 - 0.05), X(cx + 0.006), Y(top - r * 1.7)], fill=255)
    d.ellipse([X(cx - 0.016), Y(top - r * 1.75 - 0.075), X(cx + 0.016), Y(top - r * 1.75 - 0.043)], fill=255)
    # minarets
    for mx in (0.17, 0.83):
        w, h = 0.065, 0.50
        t = base - h
        d.rectangle([X(mx - w/2), Y(t), X(mx + w/2), Y(base)], fill=255)
        d.rectangle([X(mx - w*0.85), Y(t + h*0.22), X(mx + w*0.85), Y(t + h*0.22 + w*0.4)], fill=255)
        cap = bezier((mx - w/2, t), (mx - w/2, t - w*1.2), (mx, t - w*2.3)) + bezier((mx, t - w*2.3), (mx + w/2, t - w*1.2), (mx + w/2, t))
        d.polygon([(X(a), Y(b)) for a, b in cap], fill=255)
    # door: cut an arch out of the dome wall
    door = Image.new('L', (size, size), 0)
    dd = ImageDraw.Draw(door)
    dw = 0.05
    dd.rectangle([X(cx - dw), Y(base - 0.10), X(cx + dw), Y(base)], fill=255)
    dd.ellipse([X(cx - dw), Y(base - 0.10 - dw), X(cx + dw), Y(base - 0.10 + dw)], fill=255)
    m = ImageChops.subtract(m, door)
    # crescent, top right
    c = Image.new('L', (size, size), 0)
    cd = ImageDraw.Draw(c)
    ccx, ccy, cr = 0.65, 0.13, 0.075
    cd.ellipse([X(ccx - cr), Y(ccy - cr), X(ccx + cr), Y(ccy + cr)], fill=255)
    cd.ellipse([X(ccx - cr + 0.04), Y(ccy - cr - 0.02), X(ccx + cr + 0.025), Y(ccy + cr - 0.035)], fill=0)
    return ImageChops.lighter(m, c)

def background(size):
    img = Image.new('RGB', (size, size))
    top, mid, bot = (0xB0, 0x37, 0x9F), (0x7A, 0x1C, 0x77), (0x3F, 0x0C, 0x40)
    px = img.load()
    g = Image.linear_gradient('L').resize((size, size))  # vertical 0..255
    # diagonal-ish: blend vertical with horizontal
    gh = g.rotate(90)
    diag = ImageChops.add(g.point(lambda v: v * 0.7), gh.point(lambda v: v * 0.3))
    a = Image.new('RGB', (size, size), top); b = Image.new('RGB', (size, size), mid); c = Image.new('RGB', (size, size), bot)
    first = Image.composite(b, a, diag.point(lambda v: min(255, v * 2)))
    img = Image.composite(c, first, diag.point(lambda v: max(0, v * 2 - 255)))
    # soft pink glow, upper left
    glow = Image.new('L', (size, size), 0)
    ImageDraw.Draw(glow).ellipse([-size*0.25, -size*0.25, size*0.6, size*0.6], fill=150)
    glow = glow.filter(ImageFilter.GaussianBlur(size * 0.12))
    img = Image.composite(Image.new('RGB', (size, size), (0xE8, 0x6A, 0xB0)), img, glow)
    return img

def glass_mosque(size, scale):
    """Mosque as frosted white glass: solid white body, faint shadow beneath."""
    m = mosque(size, scale)
    layer = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    shadow = m.filter(ImageFilter.GaussianBlur(size * 0.015)).point(lambda v: v * 0.35)
    sh = Image.new('RGBA', (size, size), (40, 0, 40, 0)); sh.putalpha(shadow)
    sh = ImageChops.offset(sh, 0, int(size * 0.012))
    layer = Image.alpha_composite(layer, sh)
    white = Image.new('RGBA', (size, size), (255, 255, 255, 0)); white.putalpha(m.point(lambda v: v * 0.96))
    return Image.alpha_composite(layer, white)

# 1. legacy/full icon: background + mosque, rounded by the launcher
bg = background(N).convert('RGBA')
full = Image.alpha_composite(bg, glass_mosque(N, 0.70))
full.resize((1024, 1024), Image.LANCZOS).convert('RGB').save(f'{out}/icon.png')
# 2. adaptive foreground: mosque inside the 66% safe zone, transparent
glass_mosque(N, 0.56).resize((1024, 1024), Image.LANCZOS).save(f'{out}/icon_fg.png')
# 3. adaptive background
background(N).resize((1024, 1024), Image.LANCZOS).save(f'{out}/icon_bg.png')
print('done')
