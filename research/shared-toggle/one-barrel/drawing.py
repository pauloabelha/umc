"""Vector drawing primitives for Two Meetings. All coordinates run down the page."""

from math import atan2, cos, sin
from os import environ
from pathlib import Path

from reportlab.lib.colors import Color, HexColor
from reportlab.lib.utils import simpleSplit
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.pdfgen import canvas

ROOT = Path(__file__).resolve().parent
FONT = Path(environ.get("UMC_FONTS", "/usr/share/fonts/truetype/artifacts"))
for face, file in {
    "Roman": "Lora_400Regular",
    "Italic": "Lora_400Regular_Italic",
    "Title": "Lora_700Bold",
    "Sans": "Lato_400Regular",
    "Bold": "Lato_700Bold",
    "Mono": "DMMono_400Regular",
    "Symbols": "DejaVuSans",
}.items():
    path = next(FONT.rglob(file + ".ttf"), None)
    if path is None and face == "Symbols":
        path = Path("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf")
    pdfmetrics.registerFont(TTFont(face, str(path)))

W, H = 552, 755
L, R, M = 46, 506, 276
ink, teal, red, gray, pale, sand, rule, paper, white = map(
    HexColor,
    ("#102B3E", "#006C66", "#B33C19", "#455C69", "#EFF4F4", "#FAEFD7", "#BCCDD0", "#FEFDF9", "#FFFFFF"),
)
navy, aqua, flame, butter = map(HexColor, ("#0C293B", "#65DEBC", "#FF9165", "#F3C66B"))
base = "https://github.com/pauloabelha/umc/blob/main/research/shared-toggle/"
pdf = canvas.Canvas(str(ROOT / "Two-Meetings.pdf"), pagesize=(W, H), invariant=True)
pdf.setTitle("Two Meetings | One-inlet levers and universal marble computation")
pdf.setAuthor("Universal Marble Computer project")
pdf.setSubject("A conditional construction for VTech Marble Rush, verified in Lean 4")
pdf.setCreator("UMC · Two Meetings, second edition")
pages = []
links = []


def width(t, f, s):
    return pdfmetrics.stringWidth(t, f, s)


def text(x, y, t, f="Sans", s=10.5, c=ink, align="left", link=None):
    face = pdfmetrics.getFont(f).face
    missing = [c for c in t if ord(c) not in face.charToGlyph]
    if missing:
        raise ValueError((len(pages), f, t, missing))
    w = width(t, f, s)
    start = x - {"left": 0, "center": w / 2, "right": w}[align]
    if start < 0 or start + w > W:
        raise ValueError(("outside page", t, start, w))
    pdf.setFillColor(c)
    pdf.setFont(f, s)
    pdf.drawString(start, H - y, t)
    if link:
        bounds = (start - 2, H - y - s * 0.26, start + w + 2, H - y + s * 0.85)
        if link.startswith("#"):
            pdf.linkRect("", link[1:], bounds, relative=0, thickness=0)
        else:
            url = link if link.startswith("https:") else base + link
            pdf.linkURL(url, bounds, relative=0, thickness=0)
        links.append(link)
    return start + w


def center(x, y, t, f="Bold", s=10, c=ink, **kw):
    return text(x, y, t, f, s, c, "center", **kw)


def right(x, y, t, f="Sans", s=10, c=ink, **kw):
    return text(x, y, t, f, s, c, "right", **kw)


def para(y, t, x=L, w=R - L, f="Roman", s=11.15, lead=16.3, c=ink, limit=None):
    lines = simpleSplit(t, f, s, w)
    for line in lines:
        text(x, y, line, f, s, c)
        y += lead
    if limit and y - lead > limit:
        raise ValueError((len(pages), t[:35], "end", round(y - lead, 1), "limit", limit))
    return y


def cap(y, t, **kw):
    return para(y, t, f="Sans", s=10, lead=13.4, c=gray, **kw)


def title(y, t, x=L):
    text(x, y, t, "Title", 14.2, ink)


def tag(x, y, t, c=teal):
    text(x, y, t, "Mono", 9.1, c)


def box(x, y, w, h, c=pale, r=0, stroke=None, th=0.7):
    pdf.setFillColor(c)
    pdf.setLineWidth(th)
    if stroke:
        pdf.setStrokeColor(stroke)
    pdf.roundRect(x, H - y - h, w, h, r, stroke=int(bool(stroke)), fill=1)


def dot(x, y, r, c, edge=None, th=1):
    pdf.setFillColor(c)
    pdf.setLineWidth(th)
    if edge:
        pdf.setStrokeColor(edge)
    pdf.circle(x, H - y, r, stroke=int(bool(edge)), fill=1)


def shape(points, fill=None, stroke=ink, th=1, dash=(), close=False):
    path = pdf.beginPath()
    path.moveTo(points[0][0], H - points[0][1])
    for p in points[1:]:
        if len(p) == 2:
            path.lineTo(p[0], H - p[1])
        else:
            a, b, u, v, x, y = p
            path.curveTo(a, H - b, u, H - v, x, H - y)
    if close:
        path.close()
    pdf.setLineWidth(th)
    pdf.setDash(dash)
    if stroke:
        pdf.setStrokeColor(stroke)
    if fill:
        pdf.setFillColor(fill)
    pdf.drawPath(path, stroke=int(bool(stroke)), fill=int(bool(fill)))
    pdf.setDash()


def line(x, y, u, v, c=rule, th=0.8, dash=()):
    shape([(x, y), (u, v)], stroke=c, th=th, dash=dash)


def arrow(*points, c=ink, th=1.6, head=5.2, dash=()):
    shape(points, stroke=c, th=th, dash=dash)
    x, y = points[-1][-2:]
    u, v = points[-1][2:4] if len(points[-1]) == 6 else points[-2][-2:]
    a = atan2(v - y, u - x)
    b = [(x + head * cos(a + i * 0.48), y + head * sin(a + i * 0.48)) for i in (1, -1)]
    shape([(x, y), *b], fill=c, stroke=c, th=th * 0.7, close=True)


def blend(a, b, t):
    return Color(
        a.red * (1 - t) + b.red * t, a.green * (1 - t) + b.green * t, a.blue * (1 - t) + b.blue * t
    )


def marble(x, y, r, who="c"):
    """Orange control with an equatorial stripe, plain green helper."""
    base, light = (red, flame) if who == "c" else (teal, aqua)
    dot(x, y, r, blend(base, navy, 0.26))
    for i in range(19):
        f = i / 19
        dot(
            x - r * 0.19 * f,
            y - r * (0.04 + 0.27 * f),
            r * (0.935 - 0.84 * f),
            blend(base, light, f**0.68),
        )
    if who == "c" and r >= 4:
        shape(
            [
                (x - r * 0.85, y + r * 0.21),
                (x - r * 0.4, y + r * 0.44, x + r * 0.43, y + 0.48 * r, x + 0.86 * r, y - r * 0.05),
            ],
            stroke=HexColor("#FFE4BD"),
            th=r * 0.126,
        )
    dot(x - r * 0.32, y - r * 0.41, r * 0.167, white)
    if r >= 11:
        dot(x - r * 0.08, y - r * 0.54, r * 0.06, white)


def token(x, y, t, c=navy, r=10, face="Bold"):
    dot(x, y, r, c)
    center(x, y + r * 0.33, t, face, min(10, r), white)


def diamond(x, y, t, c=navy, size=13):
    shape(
        [(x - size, y), (x, y - size), (x + size, y), (x, y + size)],
        fill=white,
        stroke=c,
        th=1.55,
        close=True,
    )
    center(x, y + 3.2, t, "Bold", 9, c)


def rocker(x, y, scale=1, side=0):
    """A pivot and a sloping bar. side specifies the LOW, last-used side."""
    sign = 1 if side == 0 else -1
    a = scale
    shape([(x - 6 * a, y + 9 * a), (x, y), (x + 6 * a, y + 9 * a)], fill=navy, stroke=None, close=True)
    line(x - 16 * a, y + 5 * a * sign, x + 16 * a, y - 5 * a * sign, navy, 6 * a)
    line(x - 16 * a, y + 5 * a * sign - 1.4 * a, x + 16 * a, y - 5 * a * sign - 1.4 * a, teal, 4.6 * a)
    line(x, y, x - 3.5 * a * sign, y - 11 * a, teal, 4.2 * a)
    dot(x, y, 3.4 * a, navy)
    dot(x, y, 1.35 * a, butter)


def cup(x, y, z=1, inside="B", c=ink):
    shape(
        [
            (x - 16 * z, y - 10 * z),
            (x - 11 * z, y + 10 * z),
            (x + 11 * z, y + 10 * z),
            (x + 16 * z, y - 10 * z),
        ],
        fill=sand,
        stroke=c,
        th=1.55 * z,
    )
    line(x - 18 * z, y - 10 * z, x - 14 * z, y - 10 * z, c, 1.5 * z)
    line(x + 14 * z, y - 10 * z, x + 18 * z, y - 10 * z, c, 1.5 * z)
    center(x, y + 4 * z, inside, "Bold", 10.5 * z, c)


def panel(top, bottom, c=pale):
    box(L, top, R - L, bottom - top, c, 4)


def heading(n, section, name, cover=False):
    assert n == len(pages) + 1
    pages.append(name)
    pdf.setLineCap(1)
    pdf.setLineJoin(1)
    pdf.bookmarkPage(str(n))
    pdf.addOutlineEntry(name, str(n))
    box(0, 0, W, H, paper)
    if cover:
        return
    tag(L, 36, "UMC   /   TWO MEETINGS")
    right(R, 36, section.upper(), "Mono", 9, gray)
    line(L, 47, R, 47)
    size = min(25.8, 25.8 * (R - L) / width(name, "Title", 25.8))
    text(L, 87, name, "Title", size)


def footer(source, ref, caption):
    n = len(pages)
    line(L, 698, R, 698)
    tag(L, 719, f"{n:02d}")
    text(L + 30, 719, caption, "Sans", 9.2, gray)
    right(R, 719, ref, "Mono", 8.7, teal, link=source)
    if width(ref, "Mono", 8.7) + width(caption, "Sans", 9.2) > 416:
        raise ValueError(("footer width", ref))
    pdf.showPage()


def lean(module, ref, caption):
    footer("universality/" + module + ".lean", ref, caption)


def table(y, cols, rows, ht=22, sz=10.8):
    for i, row in enumerate(rows):
        if i % 2 == 1:
            box(L, y - ht + 7, R - L, ht, pale)
        for j, (x, field) in enumerate(zip(cols, row)):
            f = "Bold" if i == 0 or j == 0 else "Sans"
            if x + width(field, f, sz) > (cols + [R + 4])[j + 1] - 4:
                raise ValueError(("table width", field))
            text(x, y, field, f, sz, gray if i == 0 else teal if j == 0 else ink)
        if i == 0:
            line(L, y + 6, R, y + 6, ink, 0.8)
        y += ht
    line(L, y - ht + 7, R, y - ht + 7, rule, 0.6)


def save():
    for link in links:
        if link.startswith("#"):
            assert 0 < int(link[1:]) <= len(pages)
        elif not link.startswith("https:"):
            assert (ROOT.parent / link.split("#")[0]).exists(), link
    pdf.save()
