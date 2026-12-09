#!/usr/bin/env python3
"""
Build all visual assets (PTIT logo, 6 paired Flutter screenshots, 11 academic diagrams)
and assets/manifest.json for the LingoRoad Graduation Thesis (Group D29 - PTIT).

True 1:1 A4 Print Edition:
- Every academic diagram uses exact A4 printable width = 6.2 inches (15.75 cm) at 300 DPI (~1860 px),
  so embedding at 15.6 cm in Word renders at ~100% scale (zero downscaling).
- Strict minimum font size >= 10.0 pt enforced both in source literals and on every rendered
  Matplotlib Text artist.
- Crisp light-pastel headers with dark high-contrast academic ink (100% legible in both color
  and B&W laser print).
"""

from __future__ import annotations

import ast
import io
import json
import re
import zipfile
from pathlib import Path

import matplotlib
matplotlib.use("Agg")

import matplotlib.font_manager as fm
import matplotlib.patches as mpatches
from matplotlib.patches import Circle, Ellipse, FancyArrowPatch, FancyBboxPatch, Polygon
import matplotlib.pyplot as plt
import matplotlib.text as mtext
import numpy as np
from PIL import Image, ImageDraw

# ---------------------------------------------------------------------------
# Paths
# ---------------------------------------------------------------------------
REPO_ROOT = Path(r"c:/Users/hunga/OneDrive/Desktop/repo/LingoRoad")
DOCS_THESIS_DIR = REPO_ROOT / "docs" / "thesis"
ASSETS_DIR = DOCS_THESIS_DIR / "assets"
SCHEMA_PRISMA = REPO_ROOT / "apps" / "backend" / "prisma" / "schema.prisma"
REPORT2_DOCX = Path(r"C:/Users/hunga/Downloads/LingoRoad-Bao-cao-tien-do-dot-2.docx")

# ---------------------------------------------------------------------------
# Typography & Bright Academic Print Palette (Laser B&W + Color Safe)
# ---------------------------------------------------------------------------
FONT_DIR = Path(r"C:/Windows/Fonts")
for fname in ("times.ttf", "timesbd.ttf", "timesi.ttf", "timesbi.ttf"):
    fpath = FONT_DIR / fname
    if fpath.exists():
        fm.fontManager.addfont(str(fpath))

MIN_FONTSIZE_PT = 10.0
PRINT_WIDTH_IN = 6.2
PAD_INCHES = 0.06

plt.rcParams.update({
    "font.family": "serif",
    "font.serif": ["Times New Roman", "DejaVu Serif"],
    "font.size": 10.5,
    "axes.titlesize": 11.5,
    "axes.labelsize": 11.0,
    "xtick.labelsize": 10.5,
    "ytick.labelsize": 10.5,
    "legend.fontsize": 10.5,
    "mathtext.fontset": "stix",
    "axes.unicode_minus": False,
    "figure.facecolor": "#FFFFFF",
    "axes.facecolor": "#FFFFFF",
    "savefig.facecolor": "#FFFFFF",
    "savefig.dpi": 300,
})

# Each theme entry: (border_and_title_hex, pastel_header_hex, body_bg_hex)
PALETTE = {
    "ink": "#111827",
    "sub": "#1F2937",
    "muted": "#374151",
    "line": "#1E293B",
    "grid": "#CBD5E1",
    "navy": ("#1B365D", "#E8EEF5", "#FFFFFF"),
    "steel": ("#1E4E79", "#E9F2FA", "#FFFFFF"),
    "teal": ("#0F5C5E", "#E6F4F1", "#FFFFFF"),
    "crimson": ("#7A1C37", "#FCEEF2", "#FFFFFF"),
    "amber": ("#854D0E", "#FEF5E7", "#FFFFFF"),
    "purple": ("#43356E", "#F3EFFB", "#FFFFFF"),
    "green": ("#165B38", "#E8F6EE", "#FFFFFF"),
    "slate": ("#334155", "#EEF2F6", "#FFFFFF"),
}


# ---------------------------------------------------------------------------
# Automated Verification Guards (Font Size >= 10.0 pt + Box Overflow Check)
# ---------------------------------------------------------------------------
def verify_source_fontsizes():
    """Verify via AST that no fontsize-related argument/default in this file is < 10.0."""
    src = Path(__file__).read_text(encoding="utf-8")
    tree = ast.parse(src, filename=str(__file__))
    size_keys = {"fontsize", "title_size", "body_size", "sub_size", "labelsize"}

    def _num_val(node: ast.AST) -> float | None:
        if isinstance(node, ast.Constant) and isinstance(node.value, (int, float)):
            return float(node.value)
        if isinstance(node, ast.UnaryOp) and isinstance(node.op, ast.USub):
            inner = _num_val(node.operand)
            return -inner if inner is not None else None
        return None

    for node in ast.walk(tree):
        if isinstance(node, ast.keyword) and node.arg in size_keys:
            val = _num_val(node.value)
            if val is not None and val < MIN_FONTSIZE_PT:
                raise AssertionError(
                    f"Forbidden {node.arg}={val} (< {MIN_FONTSIZE_PT} pt) at line {node.lineno}"
                )
        elif isinstance(node, ast.FunctionDef):
            args = node.args.args
            defaults = node.args.defaults
            offset = len(args) - len(defaults)
            for arg, dflt in zip(args[offset:], defaults):
                if arg.arg in size_keys:
                    val = _num_val(dflt)
                    if val is not None and val < MIN_FONTSIZE_PT:
                        raise AssertionError(
                            f"Forbidden default {arg.arg}={val} (< {MIN_FONTSIZE_PT} pt) at line {node.lineno}"
                        )


def new_diagram_canvas(height_in: float):
    """Create a 1:1 physical-inch canvas (1 unit = 1 inch on A4 paper)."""
    fig = plt.figure(figsize=(PRINT_WIDTH_IN, height_in), dpi=300)
    inner_w = PRINT_WIDTH_IN - 2 * PAD_INCHES
    inner_h = height_in - 2 * PAD_INCHES
    ax = fig.add_axes([
        PAD_INCHES / PRINT_WIDTH_IN,
        PAD_INCHES / height_in,
        inner_w / PRINT_WIDTH_IN,
        inner_h / height_in,
    ])
    ax.set_xlim(PAD_INCHES, PRINT_WIDTH_IN - PAD_INCHES)
    ax.set_ylim(PAD_INCHES, height_in - PAD_INCHES)
    ax.axis("off")
    anchor = mpatches.Rectangle(
        (PAD_INCHES, PAD_INCHES),
        inner_w,
        inner_h,
        facecolor="none",
        edgecolor="none",
        linewidth=0.0,
        zorder=0,
    )
    ax.add_patch(anchor)
    fig._box_checks = []
    return fig, ax


# ---------------------------------------------------------------------------
# Crisp Print Drawing Helpers
# ---------------------------------------------------------------------------
def draw_box(
    ax,
    x: float,
    y: float,
    w: float,
    h: float,
    title: str = "",
    body: str = "",
    color: str = "navy",
    title_size: float = 11.2,
    body_size: float = 10.5,
    lw: float = 1.4,
    rounding: float = 0.07,
    header_h: float | None = None,
    dashed: bool = False,
    align: str = "center",
    body_fill: str | None = None,
    pad_x: float = 0.12,
    linespacing: float = 1.26,
    zorder: int = 3,
):
    assert title_size >= MIN_FONTSIZE_PT and body_size >= MIN_FONTSIZE_PT
    edge, hdr_fill, default_body_fill = PALETTE[color]
    fill = body_fill if body_fill is not None else default_body_fill
    ls = "--" if dashed else "-"

    box = FancyBboxPatch(
        (x, y),
        w,
        h,
        boxstyle=f"round,pad=0.0,rounding_size={rounding}",
        facecolor=fill,
        edgecolor=edge,
        linewidth=lw,
        linestyle=ls,
        zorder=zorder,
    )
    ax.add_patch(box)

    fig = ax.figure
    checks = getattr(fig, "_box_checks", None)

    if header_h is not None and title:
        # Pastel header strip clipped cleanly inside the rounded outer box
        hdr = mpatches.Rectangle(
            (x, y + h - header_h),
            w,
            header_h,
            facecolor=hdr_fill,
            edgecolor="none",
            zorder=zorder + 1,
        )
        hdr.set_clip_path(box)
        ax.add_patch(hdr)

        # Crisp thin divider line between pastel header and white body
        ax.plot(
            [x + 0.01, x + w - 0.01],
            [y + h - header_h, y + h - header_h],
            color=edge,
            linewidth=0.95,
            zorder=zorder + 2,
        )

        # Re-stroke outer border cleanly on top of clipped header
        border = FancyBboxPatch(
            (x, y),
            w,
            h,
            boxstyle=f"round,pad=0.0,rounding_size={rounding}",
            facecolor="none",
            edgecolor=edge,
            linewidth=lw,
            linestyle=ls,
            zorder=zorder + 2,
        )
        ax.add_patch(border)

        t_obj = ax.text(
            x + w / 2,
            y + h - header_h / 2,
            title,
            ha="center",
            va="center",
            fontsize=title_size,
            fontweight="bold",
            color=edge,
            zorder=zorder + 3,
        )
        if checks is not None:
            checks.append((ax, (x, y + h - header_h, w, header_h), t_obj, title))

        if body:
            tx = x + w / 2 if align == "center" else x + pad_x
            b_obj = ax.text(
                tx,
                y + (h - header_h) / 2,
                body,
                ha=align,
                va="center",
                fontsize=body_size,
                color=PALETTE["ink"],
                linespacing=linespacing,
                zorder=zorder + 3,
            )
            if checks is not None:
                checks.append((ax, (x, y, w, h - header_h), b_obj, body))
    else:
        if title and body:
            t_obj = ax.text(
                x + w / 2,
                y + h * 0.68,
                title,
                ha="center",
                va="center",
                fontsize=title_size,
                fontweight="bold",
                color=edge,
                zorder=zorder + 2,
            )
            tx = x + w / 2 if align == "center" else x + pad_x
            b_obj = ax.text(
                tx,
                y + h * 0.31,
                body,
                ha=align,
                va="center",
                fontsize=body_size,
                color=PALETTE["ink"],
                linespacing=linespacing,
                zorder=zorder + 2,
            )
            if checks is not None:
                checks.append((ax, (x, y, w, h), t_obj, title))
                checks.append((ax, (x, y, w, h), b_obj, body))
        elif title:
            t_obj = ax.text(
                x + w / 2,
                y + h / 2,
                title,
                ha="center",
                va="center",
                fontsize=title_size,
                fontweight="bold",
                color=edge,
                linespacing=1.22,
                zorder=zorder + 2,
            )
            if checks is not None:
                checks.append((ax, (x, y, w, h), t_obj, title))
        elif body:
            tx = x + w / 2 if align == "center" else x + pad_x
            b_obj = ax.text(
                tx,
                y + h / 2,
                body,
                ha=align,
                va="center",
                fontsize=body_size,
                color=PALETTE["ink"],
                linespacing=linespacing,
                zorder=zorder + 2,
            )
            if checks is not None:
                checks.append((ax, (x, y, w, h), b_obj, body))


def draw_state_pill(
    ax,
    x: float,
    y: float,
    w: float,
    h: float,
    text: str,
    color: str = "navy",
    fontsize: float = 11.0,
    lw: float = 1.4,
    zorder: int = 4,
):
    assert fontsize >= MIN_FONTSIZE_PT
    edge, hdr_fill, _ = PALETTE[color]
    box = FancyBboxPatch(
        (x, y),
        w,
        h,
        boxstyle=f"round,pad=0.0,rounding_size={min(h * 0.45, 0.20)}",
        facecolor=hdr_fill,
        edgecolor=edge,
        linewidth=lw,
        zorder=zorder,
    )
    ax.add_patch(box)
    t_obj = ax.text(
        x + w / 2,
        y + h / 2,
        text,
        ha="center",
        va="center",
        fontsize=fontsize,
        fontweight="bold",
        color=edge,
        zorder=zorder + 1,
    )
    checks = getattr(ax.figure, "_box_checks", None)
    if checks is not None:
        checks.append((ax, (x, y, w, h), t_obj, text))


def draw_diamond(
    ax,
    cx: float,
    cy: float,
    w: float,
    h: float,
    title: str,
    sub: str = "",
    color: str = "amber",
    title_size: float = 11.0,
    sub_size: float = 10.0,
    lw: float = 1.4,
    zorder: int = 4,
):
    assert title_size >= MIN_FONTSIZE_PT and sub_size >= MIN_FONTSIZE_PT
    edge, hdr_fill, _ = PALETTE[color]
    pts = [
        (cx, cy + h / 2),
        (cx + w / 2, cy),
        (cx, cy - h / 2),
        (cx - w / 2, cy),
    ]
    poly = Polygon(pts, closed=True, facecolor=hdr_fill, edgecolor=edge, linewidth=lw, zorder=zorder)
    ax.add_patch(poly)
    if sub:
        ax.text(
            cx,
            cy + h * 0.11,
            title,
            ha="center",
            va="center",
            fontsize=title_size,
            fontweight="bold",
            color=edge,
            zorder=zorder + 1,
        )
        ax.text(
            cx,
            cy - h * 0.13,
            sub,
            ha="center",
            va="center",
            fontsize=sub_size,
            color=PALETTE["ink"],
            zorder=zorder + 1,
        )
    else:
        ax.text(
            cx,
            cy,
            title,
            ha="center",
            va="center",
            fontsize=title_size,
            fontweight="bold",
            color=edge,
            linespacing=1.2,
            zorder=zorder + 1,
        )


def draw_arrow(
    ax,
    start: tuple[float, float],
    end: tuple[float, float],
    color: str = "#1E293B",
    lw: float = 1.4,
    rad: float = 0.0,
    style: str = "-|>",
    ls: str = "-",
    mutation_scale: float = 14.0,
    zorder: int = 5,
):
    arr = FancyArrowPatch(
        start,
        end,
        connectionstyle=f"arc3,rad={rad}",
        arrowstyle=style,
        color=color,
        linewidth=lw,
        linestyle=ls,
        mutation_scale=mutation_scale,
        shrinkA=0,
        shrinkB=0,
        zorder=zorder,
    )
    ax.add_patch(arr)


def draw_polyline_arrow(
    ax,
    points: list[tuple[float, float]],
    color: str = "#1E293B",
    lw: float = 1.4,
    ls: str = "-",
    style: str = "-|>",
    mutation_scale: float = 14.0,
    zorder: int = 5,
):
    assert len(points) >= 2
    if len(points) > 2:
        xs = [p[0] for p in points[:-1]]
        ys = [p[1] for p in points[:-1]]
        ax.plot(xs, ys, color=color, linewidth=lw, linestyle=ls, solid_capstyle="round", zorder=zorder)
    draw_arrow(
        ax,
        points[-2],
        points[-1],
        color=color,
        lw=lw,
        ls=ls,
        style=style,
        mutation_scale=mutation_scale,
        zorder=zorder,
    )


def draw_tag(
    ax,
    x: float,
    y: float,
    text: str,
    fontsize: float = 10.2,
    color: str = "#111827",
    bg: str = "#FFFFFF",
    border: str = "none",
    bold: bool = False,
    ha: str = "center",
    va: str = "center",
    pad: float = 0.16,
    zorder: int = 6,
):
    assert fontsize >= MIN_FONTSIZE_PT
    ax.text(
        x,
        y,
        text,
        ha=ha,
        va=va,
        fontsize=fontsize,
        fontweight="bold" if bold else "normal",
        color=color,
        linespacing=1.18,
        bbox=dict(boxstyle=f"round,pad={pad}", facecolor=bg, edgecolor=border, linewidth=0.8),
        zorder=zorder,
    )


def save_fig(fig, path: Path):
    """Verify every Text artist >= 10.0 pt and zero box overflows, then save at 300 DPI."""
    fig.canvas.draw()
    renderer = fig.canvas.get_renderer()

    # 1. Verify EVERY Text artist on the figure has fontsize >= 10.0 pt
    for txt in fig.findobj(mtext.Text):
        fsize = float(txt.get_fontsize())
        if fsize < MIN_FONTSIZE_PT:
            raise AssertionError(
                f"{path.name}: Text {txt.get_text()!r} has fontsize={fsize} (< {MIN_FONTSIZE_PT} pt)"
            )

    # 2. Verify every text inside draw_box / draw_state_pill stays strictly inside its box bounds
    for ax, (bx, by, bw, bh), txt_obj, label in getattr(fig, "_box_checks", []):
        p0 = ax.transData.transform((bx, by))
        p1 = ax.transData.transform((bx + bw, by + bh))
        tb = txt_obj.get_window_extent(renderer=renderer)
        tol_px = 3.0  # require at least 3 px clearance inside box edges
        if (
            tb.x0 < p0[0] + tol_px
            or tb.x1 > p1[0] - tol_px
            or tb.y0 < p0[1] + tol_px
            or tb.y1 > p1[1] - tol_px
        ):
            raise AssertionError(
                f"{path.name}: Text overflow/touch in box for {label!r}: "
                f"text_px=({tb.x0:.1f},{tb.y0:.1f},{tb.x1:.1f},{tb.y1:.1f}) vs "
                f"box_px=({p0[0]:.1f},{p0[1]:.1f},{p1[0]:.1f},{p1[1]:.1f})"
            )

    fig.savefig(
        str(path),
        dpi=300,
        facecolor="#FFFFFF",
        edgecolor="none",
        bbox_inches="tight",
        pad_inches=PAD_INCHES,
    )
    plt.close(fig)

    with Image.open(path) as im:
        rgb = im.convert("RGB")
        w_px, _ = rgb.size
        if not (1780 <= w_px <= 1885):
            raise AssertionError(
                f"{path.name}: Expected ~1860 px width (6.2 in @ 300 DPI), got {w_px} px"
            )
        rgb.save(path, format="PNG", dpi=(300, 300), optimize=True)


# ---------------------------------------------------------------------------
# 1. Preserve PTIT Logo & 6 Paired Flutter Screenshots (or extract if missing)
# ---------------------------------------------------------------------------
SCREEN_PAIRS = [
    ("screen_4_5_home_progress.png", "word/media/image9.png", "word/media/image10.png"),
    ("screen_4_6_learn_reading.png", "word/media/image11.png", "word/media/image12.png"),
    ("screen_4_7_listening.png", "word/media/image13.png", "word/media/image14.png"),
    ("screen_4_8_voice_writing.png", "word/media/image15.png", "word/media/image16.png"),
    ("screen_4_9_vocabulary.png", "word/media/image17.png", "word/media/image18.png"),
    ("screen_4_10_placement_adaptive.png", "word/media/image19.png", "word/media/image20.png"),
]


def _rounded_frame(im: Image.Image, target_w: int, target_h: int, radius: int, border_px: int, border_hex: str) -> Image.Image:
    im_rgb = im.convert("RGB")
    if im_rgb.size != (target_w, target_h):
        im_rgb = im_rgb.resize((target_w, target_h), Image.Resampling.LANCZOS)

    scale = 2
    ow, oh = (target_w + 2 * border_px) * scale, (target_h + 2 * border_px) * scale
    r_out = (radius + border_px) * scale
    r_in = radius * scale

    outer_mask = Image.new("L", (ow, oh), 0)
    ImageDraw.Draw(outer_mask).rounded_rectangle([0, 0, ow - 1, oh - 1], radius=r_out, fill=255)
    outer_mask = outer_mask.resize((target_w + 2 * border_px, target_h + 2 * border_px), Image.Resampling.LANCZOS)

    inner_mask = Image.new("L", (target_w * scale, target_h * scale), 0)
    ImageDraw.Draw(inner_mask).rounded_rectangle([0, 0, target_w * scale - 1, target_h * scale - 1], radius=r_in, fill=255)
    inner_mask = inner_mask.resize((target_w, target_h), Image.Resampling.LANCZOS)

    card = Image.new("RGB", (target_w + 2 * border_px, target_h + 2 * border_px), "#FFFFFF")
    border_layer = Image.new("RGB", card.size, border_hex)
    card.paste(border_layer, (0, 0), outer_mask)
    card.paste(im_rgb, (border_px, border_px), inner_mask)
    return card


def ensure_logo_and_screens():
    preserved = ["ptit_logo.png"] + [name for name, _, _ in SCREEN_PAIRS]
    if all((ASSETS_DIR / fname).exists() for fname in preserved):
        return

    if not REPORT2_DOCX.exists():
        raise FileNotFoundError(f"Missing Report 2 DOCX: {REPORT2_DOCX}")

    with zipfile.ZipFile(REPORT2_DOCX) as z:
        logo_bytes = z.read("word/media/image1.png")
        with Image.open(io.BytesIO(logo_bytes)) as logo_im:
            logo_rgba = logo_im.convert("RGBA")
            bbox = logo_rgba.getbbox()
            if bbox:
                logo_rgba = logo_rgba.crop(bbox)
            pad = 16
            canvas = Image.new("RGBA", (logo_rgba.width + 2 * pad, logo_rgba.height + 2 * pad), (255, 255, 255, 0))
            canvas.paste(logo_rgba, (pad, pad), logo_rgba)
            canvas.save(ASSETS_DIR / "ptit_logo.png", format="PNG", dpi=(300, 300), optimize=True)

        target_w, target_h = 944, 2046
        radius, border_px, border_hex = 34, 4, "#D0D7DE"
        pad_x, pad_y, gap = 64, 52, 112

        for out_name, left_member, right_member in SCREEN_PAIRS:
            with Image.open(io.BytesIO(z.read(left_member))) as im_l, Image.open(io.BytesIO(z.read(right_member))) as im_r:
                card_l = _rounded_frame(im_l, target_w, target_h, radius, border_px, border_hex)
                card_r = _rounded_frame(im_r, target_w, target_h, radius, border_px, border_hex)
                cw = pad_x * 2 + card_l.width + gap + card_r.width
                ch = pad_y * 2 + card_l.height
                merged = Image.new("RGB", (cw, ch), "#FFFFFF")
                merged.paste(card_l, (pad_x, pad_y))
                merged.paste(card_r, (pad_x + card_l.width + gap, pad_y))
                merged.save(ASSETS_DIR / out_name, format="PNG", dpi=(300, 300), optimize=True)


# ---------------------------------------------------------------------------
# 2. Fig 2.1 — IRT 3PL ICC & Fisher Information (Stacked 2x1, 6.2 x 6.6 in)
# ---------------------------------------------------------------------------
def build_fig_2_1_irt_3pl():
    height_in = 6.6
    fig = plt.figure(figsize=(PRINT_WIDTH_IN, height_in), dpi=300)
    fig._box_checks = []

    ax1 = fig.add_axes([0.130, 0.565, 0.848, 0.370])
    ax2 = fig.add_axes([0.130, 0.085, 0.848, 0.370])

    theta = np.linspace(-4.0, 4.0, 800)
    a = 1.0
    c = 0.25

    def prob_3pl(th, b):
        return c + (1.0 - c) / (1.0 + np.exp(-a * (th - b)))

    def fisher_info(th, b):
        p = prob_3pl(th, b)
        q = 1.0 - p
        return (a ** 2) * (((p - c) ** 2) / ((1.0 - c) ** 2)) * (q / p)

    curves = [
        (-1.0, r"Dễ ($b = -1$)", PALETTE["navy"][0], "-", 2.2),
        (0.0, r"Trung bình ($b = 0$)", PALETTE["teal"][0], "--", 2.2),
        (1.0, r"Khó ($b = +1$)", PALETTE["crimson"][0], "-.", 2.2),
    ]

    # ---- Subplot (a): Item Characteristic Curve P_i(theta) ----
    for b, label, col, ls, lw in curves:
        p = prob_3pl(theta, b)
        ax1.plot(theta, p, label=label, color=col, linestyle=ls, linewidth=lw)
        ax1.scatter([b], [0.625], color=col, s=36, zorder=5, edgecolor="#FFFFFF", linewidth=0.8)

    ax1.axhline(c, color="#475569", linestyle=":", linewidth=1.35)
    ax1.annotate(
        r"Mức sàn đoán đúng $c = 0{,}25$",
        xy=(1.85, 0.25),
        xytext=(1.85, 0.095),
        ha="center",
        va="center",
        fontsize=10.0,
        color=PALETTE["sub"],
        bbox=dict(boxstyle="round,pad=0.20", facecolor="#FFFFFF", edgecolor="#CBD5E1", linewidth=0.8),
        arrowprops=dict(arrowstyle="-|>", color="#475569", lw=1.2),
    )

    ax1.axhline(0.625, color="#94A3B8", linestyle=":", linewidth=1.05, xmin=0.0, xmax=0.50)
    ax1.axvline(0.0, color="#94A3B8", linestyle=":", linewidth=1.05, ymin=0.0, ymax=0.625 / 1.06)
    ax1.annotate(
        r"Tại $\theta = b = 0$: $P(0) = 0{,}625$",
        xy=(0.0, 0.625),
        xytext=(1.05, 0.41),
        fontsize=10.0,
        color=PALETTE["ink"],
        bbox=dict(boxstyle="round,pad=0.24", facecolor="#FFFFFF", edgecolor=PALETTE["teal"][0], linewidth=0.9),
        arrowprops=dict(arrowstyle="-|>", color=PALETTE["teal"][0], lw=1.25, connectionstyle="arc3,rad=-0.16"),
    )

    ax1.set_title(
        r"(a) Đường cong đặc trưng câu hỏi $P_i(\theta)$",
        fontsize=11.5,
        fontweight="bold",
        color=PALETTE["navy"][0],
        pad=9,
    )
    ax1.set_xlabel(r"Năng lực tiềm ẩn $\theta$", fontsize=11.0, color=PALETTE["ink"], labelpad=4)
    ax1.set_ylabel(r"Xác suất đúng $P_i(\theta)$", fontsize=11.0, color=PALETTE["ink"], labelpad=6)
    ax1.set_xlim(-4.0, 4.0)
    ax1.set_ylim(0.0, 1.06)
    ax1.set_yticks([0.0, 0.25, 0.50, 0.625, 0.75, 1.00])
    ax1.set_yticklabels(["0,00", "0,25", "0,50", "0,625", "0,75", "1,00"], fontsize=10.5)
    ax1.tick_params(axis="x", labelsize=10.5)
    ax1.grid(True, linestyle="--", linewidth=0.65, color="#CBD5E1", alpha=0.85)
    ax1.spines["top"].set_visible(False)
    ax1.spines["right"].set_visible(False)
    ax1.spines["left"].set_linewidth(1.1)
    ax1.spines["bottom"].set_linewidth(1.1)
    ax1.legend(
        loc="upper left",
        fontsize=10.5,
        frameon=True,
        facecolor="#FFFFFF",
        edgecolor="#94A3B8",
        framealpha=0.98,
        handlelength=2.3,
    )

    # ---- Subplot (b): Fisher Information I_i(theta) ----
    for b, label, col, ls, lw in curves:
        info = fisher_info(theta, b)
        ax2.plot(theta, info, label=label, color=col, linestyle=ls, linewidth=lw)
        idx_max = int(np.argmax(info))
        ax2.scatter([theta[idx_max]], [info[idx_max]], color=col, s=36, zorder=5, edgecolor="#FFFFFF", linewidth=0.8)

    info_b0 = fisher_info(theta, 0.0)
    idx0 = int(np.argmax(info_b0))
    th_peak, info_peak = float(theta[idx0]), float(info_b0[idx0])
    th_str = f"{th_peak:+.2f}".replace(".", ",")
    info_str = f"{info_peak:.3f}".replace(".", ",")

    ax2.axvline(th_peak, color=PALETTE["teal"][0], linestyle=":", linewidth=1.1, ymin=0.0, ymax=info_peak / 0.245)
    ax2.annotate(
        f"Đỉnh thông tin ($b = 0$):\n$\\theta^* \\approx {th_str},\\ I_{{\\max}} \\approx {info_str}$",
        xy=(th_peak, info_peak),
        xytext=(-3.82, 0.188),
        fontsize=10.0,
        color=PALETTE["ink"],
        bbox=dict(boxstyle="round,pad=0.24", facecolor="#FFFFFF", edgecolor=PALETTE["teal"][0], linewidth=0.9),
        arrowprops=dict(arrowstyle="-|>", color=PALETTE["teal"][0], lw=1.25, connectionstyle="arc3,rad=-0.12"),
    )

    ax2.set_title(
        r"(b) Hàm thông tin Fisher $I_i(\theta)$",
        fontsize=11.5,
        fontweight="bold",
        color=PALETTE["navy"][0],
        pad=9,
    )
    ax2.set_xlabel(r"Năng lực tiềm ẩn $\theta$", fontsize=11.0, color=PALETTE["ink"], labelpad=4)
    ax2.set_ylabel(r"Thông tin Fisher $I_i(\theta)$", fontsize=11.0, color=PALETTE["ink"], labelpad=6)
    ax2.set_xlim(-4.0, 4.0)
    ax2.set_ylim(0.0, 0.245)
    ax2.set_yticks([0.00, 0.05, 0.10, 0.15, 0.20])
    ax2.set_yticklabels(["0,00", "0,05", "0,10", "0,15", "0,20"], fontsize=10.5)
    ax2.tick_params(axis="x", labelsize=10.5)
    ax2.grid(True, linestyle="--", linewidth=0.65, color="#CBD5E1", alpha=0.85)
    ax2.spines["top"].set_visible(False)
    ax2.spines["right"].set_visible(False)
    ax2.spines["left"].set_linewidth(1.1)
    ax2.spines["bottom"].set_linewidth(1.1)
    ax2.legend(
        loc="upper right",
        fontsize=10.2,
        frameon=True,
        facecolor="#FFFFFF",
        edgecolor="#94A3B8",
        framealpha=0.98,
        handlelength=2.1,
    )

    save_fig(fig, ASSETS_DIR / "fig_2_1_irt_3pl.png")


# ---------------------------------------------------------------------------
# 3. Fig 2.2 — CAT Adaptive Loop (Vertical Top-Down Flowchart, 6.2 x 6.2 in)
# ---------------------------------------------------------------------------
def build_fig_2_2_cat_loop():
    fig, ax = new_diagram_canvas(6.2)

    cx = 2.64
    bw = 4.68
    bx = cx - bw / 2  # 0.30 .. 4.98
    bh = 0.72
    hdr = 0.31

    steps = [
        (
            5.36,
            "1. Khởi tạo phiên kiểm tra",
            r"Thiết lập tiên nghiệm $\hat{\theta}_0$, nạp ngân hàng câu hỏi hợp lệ",
            "navy",
        ),
        (
            4.38,
            "2. Chọn câu hỏi tối ưu thông tin Fisher",
            r"Chọn $i^* = \arg\max\, I_i(\hat{\theta}_t)$ trên tập câu chưa làm",
            "teal",
        ),
        (
            3.40,
            "3. Trình bày câu hỏi & Thu nhận đáp án",
            r"Ẩn đáp án gốc, ghi nhận kết quả đúng/sai $r_t$",
            "steel",
        ),
        (
            2.42,
            "4. Cập nhật ước lượng hậu nghiệm EAP",
            r"Tính $\hat{\theta}_t$ và sai số chuẩn $SE$ trên lưới 161 điểm",
            "purple",
        ),
    ]

    for sy, stitle, sbody, scol in steps:
        draw_box(
            ax,
            bx,
            sy,
            bw,
            bh,
            title=stitle,
            body=sbody,
            color=scol,
            title_size=11.4,
            body_size=10.5,
            header_h=hdr,
        )

    # Vertical arrows 1 -> 2 -> 3 -> 4
    draw_arrow(ax, (cx, 5.36), (cx, 5.10), color=PALETTE["navy"][0])
    draw_arrow(ax, (cx, 4.38), (cx, 4.12), color=PALETTE["teal"][0])
    draw_arrow(ax, (cx, 3.40), (cx, 3.14), color=PALETTE["steel"][0])

    # Arrow 4 -> Decision Diamond
    draw_arrow(ax, (cx, 2.42), (cx, 2.18), color=PALETTE["purple"][0])

    # Stopping condition diamond
    d_cy = 1.64
    d_w, d_h = 3.92, 1.08
    draw_diamond(
        ax,
        cx,
        d_cy,
        d_w,
        d_h,
        title="Đạt điều kiện dừng?",
        sub="Đủ số câu quy định / đạt ngưỡng SE",
        color="amber",
        title_size=11.0,
        sub_size=10.0,
    )

    # Right loop-back ("Chưa đạt" -> Step 2 body center y=4.58)
    loop_x = 5.58
    draw_polyline_arrow(
        ax,
        [(cx + d_w / 2, d_cy), (loop_x, d_cy), (loop_x, 4.58), (bx + bw, 4.58)],
        color=PALETTE["amber"][0],
    )
    draw_tag(
        ax,
        loop_x,
        3.22,
        "Chưa đạt",
        fontsize=10.2,
        color=PALETTE["amber"][0],
        bg="#FEF5E7",
        border=PALETTE["amber"][0],
        bold=True,
    )

    # Down arrow ("Đạt" -> Step 5)
    draw_arrow(ax, (cx, d_cy - d_h / 2), (cx, 0.84), color=PALETTE["green"][0])
    draw_tag(
        ax,
        cx + 0.42,
        0.97,
        "Đạt",
        fontsize=10.2,
        color=PALETTE["green"][0],
        bg="#E8F6EE",
        border=PALETTE["green"][0],
        bold=True,
    )

    # Step 5: Final Output Box
    draw_box(
        ax,
        bx,
        0.10,
        bw,
        0.74,
        title="5. Xuất kết quả CEFR & Khởi tạo lộ trình học",
        body="Phục vụ Placement đầu vào & Chặng MCQ Level-Up",
        color="green",
        title_size=11.2,
        body_size=10.5,
        header_h=0.32,
    )

    save_fig(fig, ASSETS_DIR / "fig_2_2_cat_loop.png")


# ---------------------------------------------------------------------------
# 4. Fig 2.3 — Conditional DKTLstm Architecture (4-Tier Vertical, 6.2 x 6.2 in)
# ---------------------------------------------------------------------------
def build_fig_2_3_dkt_lstm():
    fig, ax = new_diagram_canvas(6.2)

    # Tier 1: Two horizontal input boxes (y = 5.36 .. 6.08)
    t1_y, t1_h = 5.36, 0.72
    draw_box(
        ax,
        0.24,
        t1_y,
        2.74,
        t1_h,
        title=r"Câu hỏi trước $q_{t-1}$",
        body=r"Mã câu hỏi (đệm $0$ tại $t=1$)",
        color="navy",
        title_size=11.2,
        body_size=10.5,
        header_h=0.31,
    )
    draw_box(
        ax,
        3.22,
        t1_y,
        2.74,
        t1_h,
        title=r"Phản hồi trước $r_{t-1}$",
        body=r"Giá trị $\{0,\ 1,\ \mathrm{START}=2\}$",
        color="amber",
        title_size=11.2,
        body_size=10.5,
        header_h=0.31,
    )

    # Tier 2: Two horizontal embedding boxes (y = 4.34 .. 5.06)
    t2_y, t2_h = 4.34, 0.72
    draw_box(
        ax,
        0.24,
        t2_y,
        2.74,
        t2_h,
        title=r"Nhúng câu hỏi $E_q$",
        body="Không gian 128 chiều",
        color="navy",
        title_size=11.2,
        body_size=10.5,
        header_h=0.31,
    )
    draw_box(
        ax,
        3.22,
        t2_y,
        2.74,
        t2_h,
        title=r"Nhúng phản hồi $E_r$",
        body="Không gian 128 chiều",
        color="amber",
        title_size=11.2,
        body_size=10.5,
        header_h=0.31,
    )

    draw_arrow(ax, (1.61, t1_y), (1.61, t2_y + t2_h), color=PALETTE["navy"][0])
    draw_arrow(ax, (4.59, t1_y), (4.59, t2_y + t2_h), color=PALETTE["amber"][0])

    # Element-wise sum (+) creating x_t = E_q + E_r
    sum_cx, sum_cy, sum_r = 1.90, 3.94, 0.17
    circ = Circle(
        (sum_cx, sum_cy),
        sum_r,
        facecolor="#E8EEF5",
        edgecolor=PALETTE["navy"][0],
        linewidth=1.4,
        zorder=4,
    )
    ax.add_patch(circ)
    ax.text(
        sum_cx,
        sum_cy,
        "+",
        ha="center",
        va="center",
        fontsize=14.0,
        fontweight="bold",
        color=PALETTE["navy"][0],
        zorder=5,
    )
    draw_tag(
        ax,
        1.10,
        sum_cy,
        r"$x_t = E_q + E_r$",
        fontsize=10.2,
        color=PALETTE["navy"][0],
        bg="#FFFFFF",
    )

    # Wires into (+) and down into LSTM
    draw_arrow(ax, (sum_cx, t2_y), (sum_cx, sum_cy + sum_r), color=PALETTE["navy"][0])
    draw_polyline_arrow(
        ax,
        [(4.20, t2_y), (4.20, sum_cy), (sum_cx + sum_r, sum_cy)],
        color=PALETTE["amber"][0],
    )

    # Tier 3: Left LSTM block + Right Target Embedding E_q(q_t) (y = 2.60 .. 3.38)
    t3_y, t3_h = 2.60, 0.78
    draw_box(
        ax,
        0.64,
        t3_y,
        2.36,
        t3_h,
        title="Khối tuần tự LSTM",
        body=r"Trạng thái ẩn $h_t \in \mathbb{R}^{128}$",
        color="teal",
        title_size=11.0,
        body_size=10.5,
        header_h=0.32,
    )
    draw_arrow(ax, (sum_cx, sum_cy - sum_r), (sum_cx, t3_y + t3_h), color=PALETTE["teal"][0])

    # Recurrent self-loop h_{t-1} on left of LSTM
    draw_polyline_arrow(
        ax,
        [(0.64, 3.16), (0.22, 3.16), (0.22, 2.78), (0.64, 2.78)],
        color=PALETTE["teal"][0],
    )
    draw_tag(
        ax,
        0.36,
        3.40,
        r"$h_{t-1}$",
        fontsize=10.2,
        color=PALETTE["teal"][0],
        bg="#FFFFFF",
    )

    draw_box(
        ax,
        3.16,
        t3_y,
        2.82,
        t3_h,
        title=r"Nhúng câu hỏi mục tiêu $E_q(q_t)$",
        body=r"Câu hỏi cần dự đoán $q_t$",
        color="crimson",
        title_size=10.8,
        body_size=10.5,
        header_h=0.32,
    )

    # Dashed weight-sharing arrow from E_q to E_q(q_t) with crisp white jump over E_r wire
    ax.plot(
        [2.66, 2.66],
        [t2_y, sum_cy + 0.06],
        color=PALETTE["crimson"][0],
        linewidth=1.4,
        linestyle="--",
        zorder=4,
    )
    draw_polyline_arrow(
        ax,
        [(2.66, sum_cy - 0.06), (2.66, 3.62), (4.64, 3.62), (4.64, t3_y + t3_h)],
        color=PALETTE["crimson"][0],
        ls="--",
    )
    draw_tag(
        ax,
        3.65,
        3.62,
        "Chia sẻ trọng số",
        fontsize=10.0,
        color=PALETTE["crimson"][0],
        bg="#FFFFFF",
        border="#CBD5E1",
        pad=0.12,
    )

    # Tier 4: Three vertical stages (Concat -> MLP & Sigmoid -> Output p_t)
    t4_x, t4_w = 0.64, 5.34
    mid_x = t4_x + t4_w / 2

    # 4a. Concat
    c_y, c_h = 1.74, 0.58
    draw_box(
        ax,
        t4_x,
        c_y,
        t4_w,
        c_h,
        title=r"Ghép nối $[h_t\ ;\ E_q(q_t)]$ (256 chiều)",
        body="",
        color="purple",
        title_size=11.2,
        body_fill="#F3EFFB",
    )
    draw_arrow(ax, (1.90, t3_y), (1.90, c_y + c_h), color=PALETTE["teal"][0])
    draw_arrow(ax, (4.64, t3_y), (4.64, c_y + c_h), color=PALETTE["crimson"][0])

    # 4b. MLP & Sigmoid
    m_y, m_h = 0.92, 0.58
    draw_arrow(ax, (mid_x, c_y), (mid_x, m_y + m_h), color=PALETTE["purple"][0])
    draw_box(
        ax,
        t4_x,
        m_y,
        t4_w,
        m_h,
        title="Mạng MLP (256 → 128 → 1) & Sigmoid",
        body="",
        color="steel",
        title_size=11.2,
        body_fill="#E9F2FA",
    )

    # 4c. Final Output Probability
    o_y, o_h = 0.10, 0.58
    draw_arrow(ax, (mid_x, m_y), (mid_x, o_y + o_h), color=PALETTE["steel"][0])
    draw_box(
        ax,
        t4_x,
        o_y,
        t4_w,
        o_h,
        title=r"Xác suất dự đoán trả lời đúng $p_t \in (0, 1)$",
        body="",
        color="green",
        title_size=11.4,
        body_fill="#E8F6EE",
    )

    save_fig(fig, ASSETS_DIR / "fig_2_3_dkt_lstm.png")


# ---------------------------------------------------------------------------
# 5. Fig 4.1 — System Architecture (3 Clean Horizontal Tiers, 6.2 x 7.0 in)
# ---------------------------------------------------------------------------
def build_fig_4_1_system_architecture():
    fig, ax = new_diagram_canvas(7.0)

    fx, fw = 0.12, 5.96

    # ---- TIER 1: Presentation & Client Tier (y = 5.20 .. 6.88) ----
    draw_box(
        ax,
        fx,
        5.20,
        fw,
        1.68,
        title="Tầng Giao diện & Trình diễn",
        body="",
        color="navy",
        title_size=11.6,
        header_h=0.36,
        body_fill="#FAFBFD",
        zorder=1,
    )

    c_y, c_h = 5.34, 1.04
    clients = [
        (0.24, 1.82, "Ứng dụng Flutter", "5 tab, WebRTC,\ntừ điển SQLite", "navy"),
        (2.19, 1.82, "Web Landing", "Mô phỏng CAT\n& lịch ôn FSRS", "steel"),
        (4.14, 1.82, "Web Admin CMS", "Quản trị nội dung\n& Learner 360", "purple"),
    ]
    for cx, cw, ct, cb, cc in clients:
        draw_box(
            ax,
            cx,
            c_y,
            cw,
            c_h,
            title=ct,
            body=cb,
            color=cc,
            title_size=11.0,
            body_size=10.5,
            header_h=0.34,
            zorder=3,
        )

    # Arrows Tier 1 <-> Tier 2 (y = 4.58 .. 5.20) — 3 crisp solid bidirectional arrows
    draw_arrow(ax, (1.15, 5.20), (1.15, 4.58), color=PALETTE["navy"][0], style="<|-|>", mutation_scale=12)
    draw_arrow(ax, (3.10, 5.20), (3.10, 4.58), color=PALETTE["steel"][0], style="<|-|>", mutation_scale=12)
    draw_arrow(ax, (5.05, 5.20), (5.05, 4.58), color=PALETTE["purple"][0], style="<|-|>", mutation_scale=12)
    draw_tag(
        ax,
        3.10,
        4.89,
        "HTTPS REST / JWT / WebSocket",
        fontsize=10.0,
        color=PALETTE["navy"][0],
        bg="#FFFFFF",
        border="#94A3B8",
        bold=True,
        pad=0.10,
    )

    # ---- TIER 2: Business Orchestration & ML Service (y = 2.34 .. 4.58) ----
    draw_box(
        ax,
        fx,
        2.34,
        fw,
        2.24,
        title="Tầng Điều phối Nghiệp vụ & Dịch vụ Học máy",
        body="",
        color="teal",
        title_size=11.6,
        header_h=0.36,
        body_fill="#FAFDFC",
        zorder=1,
    )

    # Left: NestJS Backend API (16 modules)
    draw_box(
        ax,
        0.24,
        2.48,
        2.74,
        1.60,
        title="NestJS Backend API (16 mô-đun)",
        body=(
            "• Xác thực & Bảo mật\n"
            "• Đánh giá CAT & Level-Up\n"
            "• Giáo trình DAG & adaptive-v3\n"
            "• Từ vựng, Nói, Viết & Gia sư AI"
        ),
        color="navy",
        title_size=10.8,
        body_size=10.3,
        header_h=0.34,
        align="left",
        pad_x=0.11,
        linespacing=1.24,
        zorder=3,
    )

    # Right: FastAPI ML Service
    draw_box(
        ax,
        3.64,
        2.48,
        2.32,
        1.60,
        title="FastAPI ML Service",
        body=(
            "• CAT 3PL / EAP\n"
            "• Dự báo KT Shadow\n"
            "• Chấm Viết CEFR & Gia sư\n"
            "• Azure Speech & TTS"
        ),
        color="teal",
        title_size=11.0,
        body_size=10.3,
        header_h=0.34,
        align="left",
        pad_x=0.11,
        linespacing=1.24,
        zorder=3,
    )

    # Internal HTTP bidirectional arrow between NestJS & FastAPI ML
    draw_arrow(ax, (2.98, 3.10), (3.64, 3.10), color=PALETTE["teal"][0], style="<|-|>", mutation_scale=12)
    draw_tag(
        ax,
        3.31,
        3.50,
        "HTTP\nnội bộ",
        fontsize=10.0,
        color=PALETTE["teal"][0],
        bg="#FFFFFF",
        bold=True,
        pad=0.10,
    )

    # Arrows Tier 2 <-> Tier 3 (y = 1.72 .. 2.34) — labels placed cleanly beside shafts!
    draw_arrow(ax, (0.98, 2.34), (0.98, 1.72), color=PALETTE["crimson"][0], style="<|-|>", mutation_scale=12)
    draw_tag(
        ax,
        1.96,
        2.03,
        "Prisma ORM (ACID)",
        fontsize=10.0,
        color=PALETTE["crimson"][0],
        bg="#FFFFFF",
        border="#CBD5E1",
        pad=0.12,
    )

    draw_arrow(ax, (5.22, 2.34), (5.22, 1.72), color=PALETTE["amber"][0], style="<|-|>", mutation_scale=12)
    draw_tag(
        ax,
        4.10,
        2.03,
        "HTTPS / SDK / WebRTC",
        fontsize=10.0,
        color=PALETTE["amber"][0],
        bg="#FFFFFF",
        border="#CBD5E1",
        pad=0.12,
    )

    # ---- TIER 3: Data Persistence & Cloud Services (y = 0.12 .. 1.72) ----
    draw_box(
        ax,
        fx,
        0.12,
        fw,
        1.60,
        title="Tầng Lưu trữ Dữ liệu & Đám mây",
        body="",
        color="crimson",
        title_size=11.6,
        header_h=0.36,
        body_fill="#FDFAFB",
        zorder=1,
    )

    draw_box(
        ax,
        0.24,
        0.26,
        2.78,
        0.96,
        title="PostgreSQL 16 (Prisma ORM)",
        body="35 thực thể, khóa lạc quan,\nhợp khoảng thời gian tstzrange",
        color="crimson",
        title_size=11.0,
        body_size=10.5,
        header_h=0.33,
        zorder=3,
    )

    draw_box(
        ax,
        3.18,
        0.26,
        2.78,
        0.96,
        title="Dịch vụ Đám mây & AI",
        body="Firebase Auth • Azure Voice Live\nAzure Blob • Gemini / OpenAI",
        color="amber",
        title_size=11.0,
        body_size=10.5,
        header_h=0.33,
        zorder=3,
    )

    save_fig(fig, ASSETS_DIR / "fig_4_1_system_architecture.png")


# ---------------------------------------------------------------------------
# 6. Fig 4.2 — 6 Prisma Domains (Top User Hub + 2x3 Grid, 6.2 x 7.6 in)
# ---------------------------------------------------------------------------
def build_fig_4_2_prisma_domains():
    schema_text = SCHEMA_PRISMA.read_text(encoding="utf-8")
    actual_models = set(re.findall(r"^model\s+(\w+)\s*\{", schema_text, re.M))
    assert len(actual_models) >= 35, f"Expected >= 35 Prisma models, found {len(actual_models)}"

    central = "User"
    domains = [
        (
            "Miền 1: Định danh & Quản trị (4)",
            "navy",
            ["UserProfile", "RefreshSession", "UserNotification", "AuditLog"],
        ),
        (
            "Miền 2: Đánh giá CAT & CEFR (6)",
            "crimson",
            [
                "PlacementSession",
                "AssessmentItemGroup",
                "AssessmentItem",
                "AssessmentResponse",
                "LevelUpSession",
                "LevelUpStage",
            ],
        ),
        (
            "Miền 3: Giáo trình & Ngữ pháp (4)",
            "teal",
            ["LearningUnit", "LearningLesson", "GrammarTopic", "GrammarPrerequisite"],
        ),
        (
            "Miền 4: Tiến trình & Thời gian (8)",
            "steel",
            [
                "LearningAttempt",
                "LearningAttemptAnswer",
                "LearningDayPlan",
                "LearningSkillLevel",
                "LearningSkillLevelEvent",
                "LearningAnswerExposure",
                "LearningActivitySession",
                "LearningActivitySegment",
            ],
        ),
        (
            "Miền 5: Từ vựng & Chủ đề chuẩn (7)",
            "purple",
            [
                "VocabularyDeck",
                "VocabularyWord",
                "VocabularyReviewAttempt",
                "VocabularyReviewItem",
                "VocabularyCommandReceipt",
                "CuratedTopic",
                "CuratedTopicWord",
            ],
        ),
        (
            "Miền 6: Luyện Nói & Hội thoại (5)",
            "amber",
            [
                "SpeakingPrompt",
                "SpeakingSubmission",
                "SpeakingGameProgress",
                "VoiceConversation",
                "VoiceConversationTurn",
            ],
        ),
    ]

    listed_models = {central}
    for _, _, mlist in domains:
        listed_models.update(mlist)
    assert len(listed_models) == 35 and listed_models.issubset(actual_models), (
        f"Missing core thesis Prisma models! Missing={listed_models - actual_models}"
    )

    fig, ax = new_diagram_canvas(7.6)

    # Top Central Hub: User
    draw_box(
        ax,
        0.12,
        6.68,
        5.96,
        0.80,
        title="Thực thể trung tâm: User (Khóa chính UUID)",
        body="Tổng cộng 35 thực thể PostgreSQL 16 (1 thực thể gốc + 34 thực thể thuộc 6 miền)",
        color="crimson",
        title_size=11.6,
        body_size=10.5,
        header_h=0.35,
        lw=1.5,
    )

    # 2 columns x 3 rows layout with generous 0.52 in center spine channel at x = 3.10
    col_left_x, col_right_x = 0.12, 3.36
    col_w = 2.72
    spine_x = 3.10

    row_specs = [
        (4.68, 1.66, 0, 1),  # Row 1: Domain 1 (4) | Domain 2 (6)
        (2.34, 2.12, 2, 3),  # Row 2: Domain 3 (4) | Domain 4 (8)
        (0.12, 2.00, 4, 5),  # Row 3: Domain 5 (7) | Domain 6 (5)
    ]

    # Central vertical trunk from User hub down to Row 3 midpoint
    bottom_branch_y = row_specs[2][0] + row_specs[2][1] / 2
    ax.plot(
        [spine_x, spine_x],
        [6.68, bottom_branch_y],
        color=PALETTE["crimson"][0],
        linewidth=1.5,
        zorder=2,
    )
    draw_tag(
        ax,
        spine_x,
        6.50,
        "Liên kết khóa ngoại 1:1 / 1:N",
        fontsize=10.0,
        color=PALETTE["crimson"][0],
        bg="#FFFFFF",
        border="#CBD5E1",
        bold=True,
    )

    for ry, rh, idx_l, idx_r in row_specs:
        mid_y = ry + rh / 2

        # Left domain box
        tl, cl, ml = domains[idx_l]
        draw_box(
            ax,
            col_left_x,
            ry,
            col_w,
            rh,
            title=tl,
            body="\n".join(f"• {m}" for m in ml),
            color=cl,
            title_size=10.8,
            body_size=10.5,
            header_h=0.34,
            align="left",
            pad_x=0.12,
            linespacing=1.22,
        )
        draw_arrow(
            ax,
            (spine_x, mid_y),
            (col_left_x + col_w, mid_y),
            color=PALETTE[cl][0],
            ls="--" if idx_l == 2 else "-",
        )

        # Right domain box
        tr, cr, mr = domains[idx_r]
        draw_box(
            ax,
            col_right_x,
            ry,
            col_w,
            rh,
            title=tr,
            body="\n".join(f"• {m}" for m in mr),
            color=cr,
            title_size=10.8,
            body_size=10.5,
            header_h=0.34,
            align="left",
            pad_x=0.12,
            linespacing=1.22,
        )
        draw_arrow(ax, (spine_x, mid_y), (col_right_x, mid_y), color=PALETTE[cr][0])

    save_fig(fig, ASSETS_DIR / "fig_4_2_prisma_domains.png")


# ---------------------------------------------------------------------------
# 6b. Fig 4.2b — Core Entity-Relationship Diagram (ERD) (6.2 x 8.02 in)
# ---------------------------------------------------------------------------
def draw_erd_table(
    ax,
    x: float,
    y: float,
    w: float,
    h: float,
    table_name: str,
    rows: list[tuple[str, str]],
    color: str = "navy",
    title_size: float = 10.6,
    body_size: float = 10.0,
    header_h: float = 0.22,
    key_col_w: float = 0.50,
    lw: float = 1.4,
    rounding: float = 0.055,
    zorder: int = 3,
) -> list[float]:
    """Draw a crisp database ERD entity table with pastel header, key badge column, and typed fields."""
    assert title_size >= MIN_FONTSIZE_PT and body_size >= MIN_FONTSIZE_PT
    edge, hdr_fill, _ = PALETTE[color]
    body_h = h - header_h
    weights = [2.0 if "\n" in fspec else 1.0 for _, fspec in rows]
    total_units = sum(weights)
    unit_h = body_h / total_units

    box = FancyBboxPatch(
        (x, y),
        w,
        h,
        boxstyle=f"round,pad=0.0,rounding_size={rounding}",
        facecolor="#FFFFFF",
        edgecolor=edge,
        linewidth=lw,
        zorder=zorder,
    )
    ax.add_patch(box)

    # Subtle key-badge column tint clipped to rounded outer box
    key_bg = mpatches.Rectangle(
        (x, y),
        key_col_w,
        body_h,
        facecolor="#F8FAFC",
        edgecolor="none",
        zorder=zorder + 1,
    )
    key_bg.set_clip_path(box)
    ax.add_patch(key_bg)

    # Pastel header strip clipped cleanly inside outer box
    hdr = mpatches.Rectangle(
        (x, y + body_h),
        w,
        header_h,
        facecolor=hdr_fill,
        edgecolor="none",
        zorder=zorder + 1,
    )
    hdr.set_clip_path(box)
    ax.add_patch(hdr)

    # Divider lines: header separator, vertical key separator, and row separators
    ax.plot(
        [x + 0.01, x + w - 0.01],
        [y + body_h, y + body_h],
        color=edge,
        linewidth=0.95,
        zorder=zorder + 2,
    )
    ax.plot(
        [x + key_col_w, x + key_col_w],
        [y + 0.01, y + body_h],
        color="#CBD5E1",
        linewidth=0.80,
        zorder=zorder + 2,
    )

    cell_bounds: list[tuple[float, float]] = []
    cur_top = y + body_h
    for r_idx, wt in enumerate(weights):
        ch = wt * unit_h
        cur_bot = cur_top - ch
        cell_bounds.append((cur_bot, ch))
        if r_idx < len(weights) - 1:
            is_pk_sep = r_idx == 0
            ax.plot(
                [x + 0.01, x + w - 0.01],
                [cur_bot, cur_bot],
                color="#CBD5E1" if is_pk_sep else "#E2E8F0",
                linewidth=0.80 if is_pk_sep else 0.60,
                zorder=zorder + 2,
            )
        cur_top = cur_bot

    # Re-stroke outer border cleanly on top
    border = FancyBboxPatch(
        (x, y),
        w,
        h,
        boxstyle=f"round,pad=0.0,rounding_size={rounding}",
        facecolor="none",
        edgecolor=edge,
        linewidth=lw,
        zorder=zorder + 3,
    )
    ax.add_patch(border)

    checks = getattr(ax.figure, "_box_checks", None)
    t_obj = ax.text(
        x + w / 2,
        y + body_h + header_h / 2,
        table_name,
        ha="center",
        va="center",
        fontsize=title_size,
        fontweight="bold",
        color=edge,
        zorder=zorder + 4,
    )
    if checks is not None:
        checks.append((ax, (x, y + body_h, w, header_h), t_obj, table_name))

    key_colors = {
        "PK": PALETTE["crimson"][0],
        "FK,UK": PALETTE["navy"][0],
        "FK": PALETTE["teal"][0],
        "UK": PALETTE["purple"][0],
    }

    row_ys: list[float] = []
    for (kbadge, fspec), (c_bot, c_h) in zip(rows, cell_bounds):
        ry = c_bot + c_h / 2
        row_ys.append(ry)
        if kbadge:
            k_obj = ax.text(
                x + key_col_w / 2,
                ry,
                kbadge,
                ha="center",
                va="center",
                fontsize=body_size,
                fontweight="bold",
                color=key_colors.get(kbadge, PALETTE["navy"][0]),
                zorder=zorder + 4,
            )
            if checks is not None:
                checks.append((ax, (x, c_bot, key_col_w, c_h), k_obj, f"{table_name}:{kbadge}"))

        f_obj = ax.text(
            x + key_col_w + 0.052,
            ry,
            fspec,
            ha="left",
            va="center",
            fontsize=body_size,
            fontweight="bold" if kbadge == "PK" else "normal",
            color=PALETTE["ink"],
            linespacing=1.10,
            zorder=zorder + 4,
        )
        if checks is not None:
            checks.append((ax, (x + key_col_w, c_bot, w - key_col_w, c_h), f_obj, f"{table_name}:{fspec}"))

    return row_ys


def _erd_one_h(ax, x_edge: float, y: float, dir_x: float, color: str, label_dy: float = 0.052):
    """Draw horizontal mandatory-one ('||') Crow's Foot bars and 10pt '1' label at x_edge."""
    for dx in (0.044, 0.080):
        bx = x_edge + dir_x * dx
        ax.plot([bx, bx], [y - 0.046, y + 0.046], color=color, linewidth=1.35, zorder=5)
    ax.text(
        x_edge + dir_x * 0.165,
        y + label_dy,
        "1",
        ha="center",
        va="bottom" if label_dy >= 0 else "top",
        fontsize=10.0,
        fontweight="bold",
        color=color,
        zorder=6,
    )


def _erd_opt_one_h(ax, x_edge: float, y: float, dir_x: float, color: str, label_dy: float = 0.054):
    """Draw horizontal optional-one ('o|', 0..1) Crow's Foot symbol and 10pt '0..1' label at x_edge."""
    bx = x_edge + dir_x * 0.046
    ax.plot([bx, bx], [y - 0.046, y + 0.046], color=color, linewidth=1.35, zorder=5)
    cx_o = x_edge + dir_x * 0.108
    ax.add_patch(
        Circle((cx_o, y), 0.030, facecolor="#FFFFFF", edgecolor=color, linewidth=1.30, zorder=5)
    )
    ax.text(
        x_edge + dir_x * 0.195,
        y + label_dy,
        "0..1",
        ha="center",
        va="bottom" if label_dy >= 0 else "top",
        fontsize=10.0,
        fontweight="bold",
        color=color,
        zorder=6,
    )


def _erd_many_h(ax, x_edge: float, y: float, dir_x: float, color: str, label_dy: float = 0.054):
    """Draw horizontal optional-many ('o<', 0..N) Crow's Foot symbol and 10pt '0..N' label at x_edge."""
    fx = x_edge + dir_x * 0.090
    ax.plot([fx, x_edge], [y, y - 0.050], color=color, linewidth=1.28, zorder=5)
    ax.plot([fx, x_edge], [y, y + 0.050], color=color, linewidth=1.28, zorder=5)
    cx_o = x_edge + dir_x * 0.128
    ax.add_patch(
        Circle((cx_o, y), 0.028, facecolor="#FFFFFF", edgecolor=color, linewidth=1.25, zorder=5)
    )
    ax.text(
        x_edge + dir_x * 0.192,
        y + label_dy,
        "0..N",
        ha="center",
        va="bottom" if label_dy >= 0 else "top",
        fontsize=10.0,
        fontweight="bold",
        color=color,
        zorder=6,
    )


def _erd_rel_v(
    ax,
    cx: float,
    y_upper_bot: float,
    y_lower_top: float,
    one_at_top: bool,
    color: str,
    fk_hint: str = "",
):
    """Draw vertical 1:0..N ('||' to 'o<') Crow's Foot relationship cleanly between two stacked tables."""
    ax.plot([cx, cx], [y_lower_top, y_upper_bot], color=color, linewidth=1.35, zorder=4)
    if one_at_top:
        for dy in (0.030, 0.056):
            by = y_upper_bot - dy
            ax.plot([cx - 0.046, cx + 0.046], [by, by], color=color, linewidth=1.35, zorder=5)
        fy = y_lower_top + 0.068
        ax.plot([cx, cx - 0.050], [fy, y_lower_top], color=color, linewidth=1.28, zorder=5)
        ax.plot([cx, cx + 0.050], [fy, y_lower_top], color=color, linewidth=1.28, zorder=5)
        ax.add_patch(
            Circle((cx, y_lower_top + 0.098), 0.025, facecolor="#FFFFFF", edgecolor=color, linewidth=1.25, zorder=5)
        )
        ax.text(
            cx - 0.086,
            y_upper_bot - 0.058,
            "1",
            ha="right",
            va="center",
            fontsize=10.0,
            fontweight="bold",
            color=color,
            zorder=6,
        )
        ax.text(
            cx + 0.080,
            y_lower_top + 0.068,
            "0..N",
            ha="left",
            va="center",
            fontsize=10.0,
            fontweight="bold",
            color=color,
            zorder=6,
        )
    else:
        for dy in (0.030, 0.056):
            by = y_lower_top + dy
            ax.plot([cx - 0.046, cx + 0.046], [by, by], color=color, linewidth=1.35, zorder=5)
        fy = y_upper_bot - 0.068
        ax.plot([cx, cx - 0.050], [fy, y_upper_bot], color=color, linewidth=1.28, zorder=5)
        ax.plot([cx, cx + 0.050], [fy, y_upper_bot], color=color, linewidth=1.28, zorder=5)
        ax.add_patch(
            Circle((cx, y_upper_bot - 0.098), 0.025, facecolor="#FFFFFF", edgecolor=color, linewidth=1.25, zorder=5)
        )
        ax.text(
            cx - 0.086,
            y_lower_top + 0.058,
            "1",
            ha="right",
            va="center",
            fontsize=10.0,
            fontweight="bold",
            color=color,
            zorder=6,
        )
        ax.text(
            cx + 0.080,
            y_upper_bot - 0.068,
            "0..N",
            ha="left",
            va="center",
            fontsize=10.0,
            fontweight="bold",
            color=color,
            zorder=6,
        )

    if fk_hint:
        ax.text(
            cx + 0.44,
            (y_upper_bot + y_lower_top) / 2,
            fk_hint,
            ha="left",
            va="center",
            fontsize=10.0,
            color=PALETTE["sub"],
            zorder=6,
        )


def build_fig_4_2b_core_erd():
    schema_text = SCHEMA_PRISMA.read_text(encoding="utf-8")
    mapped_tables = set(re.findall(r'@@map\("([^"]+)"\)', schema_text))
    core_tables = {
        "users",
        "user_profiles",
        "placement_sessions",
        "assessment_responses",
        "assessment_items",
        "level_up_sessions",
        "level_up_stages",
        "learning_lessons",
        "learning_attempts",
        "speaking_submissions",
        "vocabulary_command_receipts",
        "vocabulary_words",
    }
    assert core_tables.issubset(mapped_tables), (
        f"Missing mapped tables in schema.prisma: {core_tables - mapped_tables}"
    )

    fig, ax = new_diagram_canvas(8.08)

    lx0, rx0 = 0.08, 3.44
    bw = 2.68
    lx1 = lx0 + bw  # 2.76
    rx1 = rx0 + bw  # 6.12
    lcx = lx0 + bw / 2  # 1.42
    rcx = rx0 + bw / 2  # 4.78
    spine_x = 3.10

    hdr_h = 0.220
    unit_h = 0.151
    kw = 0.54

    def tbl_h(n_units: float) -> float:
        return hdr_h + n_units * unit_h

    # Exact row heights matching attribute unit counts (zero mixed-type rows)
    h_u = tbl_h(5)     # users (5)
    h_up = tbl_h(5)    # user_profiles (5)

    h_ps = tbl_h(7)    # placement_sessions (7)
    h_ar = tbl_h(5)    # assessment_responses (5)
    h_ai = tbl_h(5)    # assessment_items (5)
    h_lus = tbl_h(6)   # level_up_sessions (6)
    h_lust = tbl_h(7)  # level_up_stages (7)

    h_ll = tbl_h(6)    # learning_lessons (6)
    h_la = tbl_h(6)    # learning_attempts (6)
    h_ss = tbl_h(6)    # speaking_submissions (6)
    h_vcr = tbl_h(6)   # vocabulary_command_receipts (5 fields, hash spans 2 units = 6)
    h_vw = tbl_h(5)    # vocabulary_words (5)

    # Left column vertical coordinates (bottom -> top)
    y_bot = 0.365
    gap_v_rel = 0.240
    gap_v_sep = 0.098

    y6_l = y_bot
    y5_l = y6_l + h_lust + gap_v_rel
    y4_l = y5_l + h_lus + gap_v_sep
    y3_l = y4_l + h_ai + gap_v_rel
    y2_l = y3_l + h_ar + gap_v_rel
    top_r2 = y2_l + h_ps  # aligned top of Row 2 across both columns

    # Right column vertical coordinates (aligned at top of Row 2 and bottom of Row 6)
    y2_r = top_r2 - h_ll
    y3_r = y2_r - gap_v_rel - h_la
    rem_span_r = (y3_r - y_bot) - (h_ss + h_vcr + h_vw)
    gap_r_sep = rem_span_r / 3.0
    y4_r = y3_r - gap_r_sep - h_ss
    y5_r = y4_r - gap_r_sep - h_vcr
    y6_r = y_bot

    # Row 1 (users & user_profiles) above Row 2 with spine banner channel
    gap_r1_r2 = 0.265
    y1 = top_r2 + gap_r1_r2

    # ---- Row 1: Root Identity (users 1 : 0..1 user_profiles) ----
    u_ys = draw_erd_table(
        ax,
        lx0,
        y1,
        bw,
        h_u,
        "users",
        [
            ("PK", "id : UUID"),
            ("UK", "email : VARCHAR(255)"),
            ("", "role : UserRole"),
            ("", "status : UserStatus"),
            ("", "token_version : INT"),
        ],
        color="crimson",
        header_h=hdr_h,
        key_col_w=kw,
        lw=1.6,
    )
    up_ys = draw_erd_table(
        ax,
        rx0,
        y1,
        bw,
        h_up,
        "user_profiles",
        [
            ("PK", "id : UUID"),
            ("FK,UK", "user_id : UUID"),
            ("", "target_cefr : CefrLevel"),
            ("", "current_cefr : CefrLevel?"),
            ("", "daily_goal_minutes : INT"),
        ],
        color="navy",
        header_h=hdr_h,
        key_col_w=kw,
    )

    # ---- Left Column Rows 2..6: CAT Placement & 4-Skill Level-Up ----
    ps_ys = draw_erd_table(
        ax,
        lx0,
        y2_l,
        bw,
        h_ps,
        "placement_sessions",
        [
            ("PK", "id : UUID"),
            ("FK", "user_id : UUID"),
            ("FK", "current_item_id : UUID?"),
            ("", "status : SessionStatus"),
            ("", "total_items : INT (=10)"),
            ("", "version : INT"),
            ("", "estimated_cefr : CefrLevel?"),
        ],
        color="crimson",
        header_h=hdr_h,
        key_col_w=kw,
    )
    ar_ys = draw_erd_table(
        ax,
        lx0,
        y3_l,
        bw,
        h_ar,
        "assessment_responses",
        [
            ("PK", "id : UUID"),
            ("FK", "session_id : UUID"),
            ("FK", "item_id : UUID"),
            ("UK", "(session_id, item_id)"),
            ("", "is_correct : BOOLEAN"),
        ],
        color="crimson",
        header_h=hdr_h,
        key_col_w=kw,
    )
    ai_ys = draw_erd_table(
        ax,
        lx0,
        y4_l,
        bw,
        h_ai,
        "assessment_items",
        [
            ("PK", "id : UUID"),
            ("", "skill_code : VARCHAR(100)"),
            ("", "cefr_level : CefrLevel"),
            ("", "type : ItemType"),
            ("", "irt_a, irt_b, irt_c : FLOAT"),
        ],
        color="crimson",
        header_h=hdr_h,
        key_col_w=kw,
    )
    lus_ys = draw_erd_table(
        ax,
        lx0,
        y5_l,
        bw,
        h_lus,
        "level_up_sessions",
        [
            ("PK", "id : UUID"),
            ("FK", "user_id : UUID"),
            ("UK", "active_user_id : UUID?"),
            ("", "from_cefr, to_cefr : CefrLevel"),
            ("", "status : LevelUpSessionStatus"),
            ("", "overall_score : FLOAT?"),
        ],
        color="crimson",
        header_h=hdr_h,
        key_col_w=kw,
    )
    lust_ys = draw_erd_table(
        ax,
        lx0,
        y6_l,
        bw,
        h_lust,
        "level_up_stages",
        [
            ("PK", "id : UUID"),
            ("FK", "session_id : UUID"),
            ("UK", "(session_id, skill)"),
            ("", "skill : AssessmentSkill"),
            ("", "status : LevelUpStageStatus"),
            ("", "score : FLOAT?"),
            ("", "passed : BOOLEAN?"),
        ],
        color="crimson",
        header_h=hdr_h,
        key_col_w=kw,
    )

    # ---- Right Column Rows 2..6: Curriculum, Attempts, Speaking & Vocabulary ----
    ll_ys = draw_erd_table(
        ax,
        rx0,
        y2_r,
        bw,
        h_ll,
        "learning_lessons",
        [
            ("PK", "id : UUID"),
            ("UK", "code : VARCHAR(100)"),
            ("FK", "unit_id : UUID?"),
            ("", "kind : LearningKind"),
            ("", "content : JSONB"),
            ("", "content_version : INT"),
        ],
        color="teal",
        header_h=hdr_h,
        key_col_w=kw,
    )
    la_ys = draw_erd_table(
        ax,
        rx0,
        y3_r,
        bw,
        h_la,
        "learning_attempts",
        [
            ("PK", "id : UUID"),
            ("FK", "user_id : UUID"),
            ("FK", "lesson_id : UUID"),
            ("", "status : LearningAttemptStatus"),
            ("", "version : INT"),
            ("", "lesson_snapshot : JSONB"),
        ],
        color="steel",
        header_h=hdr_h,
        key_col_w=kw,
    )
    ss_ys = draw_erd_table(
        ax,
        rx0,
        y4_r,
        bw,
        h_ss,
        "speaking_submissions",
        [
            ("PK", "id : UUID"),
            ("FK", "user_id : UUID"),
            ("FK", "prompt_id : UUID"),
            ("UK", "(user_id, client_request_id)"),
            ("", "status : SpeakingStatus"),
            ("", "result : JSONB?"),
        ],
        color="amber",
        header_h=hdr_h,
        key_col_w=kw,
    )
    vcr_ys = draw_erd_table(
        ax,
        rx0,
        y5_r,
        bw,
        h_vcr,
        "vocabulary_command_receipts",
        [
            ("PK", "id : UUID"),
            ("FK", "user_id : UUID"),
            ("UK", "(user_id, command_id)"),
            ("", "canonical_payload_hash :\n  VARCHAR(64)"),
            ("", "result : JSONB"),
        ],
        color="purple",
        header_h=hdr_h,
        key_col_w=kw,
    )
    vw_ys = draw_erd_table(
        ax,
        rx0,
        y6_r,
        bw,
        h_vw,
        "vocabulary_words",
        [
            ("PK", "id : UUID"),
            ("FK", "deck_id : UUID"),
            ("", "english : VARCHAR(100)"),
            ("", "learning_state : VARCHAR(20)"),
            ("", "version, content_version : INT"),
        ],
        color="purple",
        header_h=hdr_h,
        key_col_w=kw,
    )

    # =========================================================================
    # Orthogonal Zero-Crossing ERD Relationships
    # =========================================================================
    trunk_col = PALETTE["crimson"][0]
    lowest_direct_fk_y = min(lus_ys[1], vcr_ys[1])

    # 1. Central PK spine from users.id (row 0) down to lowest direct user_id FK (solid) and Row 6 (dashed via decks)
    ax.plot([lx1, spine_x], [u_ys[0], u_ys[0]], color=trunk_col, linewidth=1.45, zorder=4)
    _erd_one_h(ax, lx1, u_ys[0], +1.0, trunk_col, label_dy=0.052)

    ax.plot([spine_x, spine_x], [lowest_direct_fk_y, u_ys[0]], color=trunk_col, linewidth=1.45, zorder=3)
    ax.plot(
        [spine_x, spine_x],
        [vw_ys[1], lowest_direct_fk_y],
        color=PALETTE["purple"][0],
        linewidth=1.35,
        linestyle="--",
        zorder=3,
    )

    # Spine label cleanly centered in the Row 1..2 gap
    draw_tag(
        ax,
        spine_x,
        top_r2 + gap_r1_r2 / 2,
        "Trục khóa ngoại FK user_id → users.id",
        fontsize=10.0,
        color=trunk_col,
        bg="#FFFFFF",
        border="#CBD5E1",
        bold=True,
        pad=0.09,
    )

    # 2. Horizontal branches off the central spine (exact alignment to each FK row)
    # 2a. user_profiles (1 : 0..1 — optional UserProfile? in schema.prisma)
    ax.plot([spine_x, rx0], [up_ys[1], up_ys[1]], color=PALETTE["navy"][0], linewidth=1.35, zorder=4)
    _erd_opt_one_h(ax, rx0, up_ys[1], -1.0, PALETTE["navy"][0], label_dy=0.054)
    ax.add_patch(Circle((spine_x, up_ys[1]), 0.026, facecolor=trunk_col, edgecolor="none", zorder=5))

    # 2b. placement_sessions (1 : 0..N)
    ax.plot([spine_x, lx1], [ps_ys[1], ps_ys[1]], color=trunk_col, linewidth=1.35, zorder=4)
    _erd_many_h(ax, lx1, ps_ys[1], +1.0, trunk_col, label_dy=0.054)
    ax.add_patch(Circle((spine_x, ps_ys[1]), 0.026, facecolor=trunk_col, edgecolor="none", zorder=5))

    # 2c. learning_attempts (1 : 0..N)
    ax.plot([spine_x, rx0], [la_ys[1], la_ys[1]], color=PALETTE["steel"][0], linewidth=1.35, zorder=4)
    _erd_many_h(ax, rx0, la_ys[1], -1.0, PALETTE["steel"][0], label_dy=0.054)
    ax.add_patch(Circle((spine_x, la_ys[1]), 0.026, facecolor=trunk_col, edgecolor="none", zorder=5))

    # 2d. speaking_submissions (1 : 0..N)
    ax.plot([spine_x, rx0], [ss_ys[1], ss_ys[1]], color=PALETTE["amber"][0], linewidth=1.35, zorder=4)
    _erd_many_h(ax, rx0, ss_ys[1], -1.0, PALETTE["amber"][0], label_dy=0.054)
    ax.add_patch(Circle((spine_x, ss_ys[1]), 0.026, facecolor=trunk_col, edgecolor="none", zorder=5))

    # 2e. level_up_sessions (1 : 0..N) & vocabulary_command_receipts (1 : 0..N)
    ax.plot([spine_x, lx1], [lus_ys[1], lus_ys[1]], color=trunk_col, linewidth=1.35, zorder=4)
    _erd_many_h(ax, lx1, lus_ys[1], +1.0, trunk_col, label_dy=0.054)
    ax.add_patch(Circle((spine_x, lus_ys[1]), 0.026, facecolor=trunk_col, edgecolor="none", zorder=5))

    ax.plot([spine_x, rx0], [vcr_ys[1], vcr_ys[1]], color=PALETTE["purple"][0], linewidth=1.35, zorder=4)
    _erd_many_h(ax, rx0, vcr_ys[1], -1.0, PALETTE["purple"][0], label_dy=0.054)
    ax.add_patch(Circle((spine_x, vcr_ys[1]), 0.026, facecolor=trunk_col, edgecolor="none", zorder=5))

    # 2f. vocabulary_words (indirect 1 : 0..N via vocabulary_decks)
    ax.plot([spine_x, rx0], [vw_ys[1], vw_ys[1]], color=PALETTE["purple"][0], linewidth=1.35, linestyle="--", zorder=4)
    _erd_many_h(ax, rx0, vw_ys[1], -1.0, PALETTE["purple"][0], label_dy=0.054)

    # 3. Intra-domain vertical 1 : 0..N relationships (zero crossings)
    _erd_rel_v(ax, lcx, y2_l, y3_l + h_ar, one_at_top=True, color=trunk_col, fk_hint="FK session_id")
    _erd_rel_v(ax, lcx, y3_l, y4_l + h_ai, one_at_top=False, color=trunk_col, fk_hint="FK item_id")
    _erd_rel_v(ax, lcx, y5_l, y6_l + h_lust, one_at_top=True, color=trunk_col, fk_hint="FK session_id")
    _erd_rel_v(ax, rcx, y2_r, y3_r + h_la, one_at_top=True, color=PALETTE["teal"][0], fk_hint="FK lesson_id")

    # 4. Crisp Legend Bar at Bottom
    draw_box(
        ax,
        lx0,
        0.08,
        rx1 - lx0,
        0.23,
        title="",
        body="PK: Khóa chính • FK: Khóa ngoại • UK: Duy nhất • 1, 0..1, 0..N: Bản số • Nét đứt: Qua vocabulary_decks",
        color="slate",
        body_size=10.0,
        lw=1.1,
        rounding=0.05,
        body_fill="#F8FAFC",
    )

    save_fig(fig, ASSETS_DIR / "fig_4_2b_core_erd.png")


# ---------------------------------------------------------------------------
# 7. Fig 4.3 — Session & Async AI State Machines (3 Stacked Frames, 6.2 x 7.2 in)
# ---------------------------------------------------------------------------
def build_fig_4_3_session_state_machines():
    fig, ax = new_diagram_canvas(7.2)

    fx, fw = 0.12, 5.96

    # =========================================================
    # (a) Placement CAT Session (y = 5.14 .. 7.08)
    # =========================================================
    draw_box(
        ax,
        fx,
        5.14,
        fw,
        1.94,
        title="(a) Phiên kiểm tra đầu vào Placement CAT",
        body="",
        color="navy",
        title_size=11.4,
        header_h=0.35,
        body_fill="#FAFBFD",
        zorder=1,
    )

    ax.add_patch(Circle((0.46, 5.72), 0.10, facecolor=PALETTE["ink"], edgecolor=PALETTE["ink"], zorder=4))
    draw_arrow(ax, (0.56, 5.72), (0.94, 5.72), color=PALETTE["ink"])
    draw_state_pill(ax, 0.94, 5.46, 1.88, 0.52, "IN_PROGRESS", color="navy", fontsize=11.0)

    # Self-loop "Nộp câu + EAP"
    draw_polyline_arrow(
        ax,
        [(1.50, 5.98), (1.50, 6.26), (2.26, 6.26), (2.26, 5.98)],
        color=PALETTE["navy"][0],
    )
    draw_tag(ax, 1.88, 6.47, "Nộp câu + EAP", fontsize=10.0, color=PALETTE["navy"][0], bg="#FAFBFD", bold=True)

    draw_state_pill(ax, 4.24, 6.02, 1.66, 0.50, "COMPLETED", color="green", fontsize=11.0)
    draw_state_pill(ax, 4.24, 5.28, 1.66, 0.50, "ABANDONED", color="slate", fontsize=11.0)

    draw_polyline_arrow(
        ax,
        [(2.82, 5.84), (3.12, 6.27), (4.24, 6.27)],
        color=PALETTE["green"][0],
    )
    draw_tag(ax, 3.60, 6.46, "Đủ 10 câu", fontsize=10.0, color=PALETTE["green"][0], bg="#FAFBFD", bold=True)

    draw_polyline_arrow(
        ax,
        [(2.82, 5.58), (3.12, 5.53), (4.24, 5.53)],
        color=PALETTE["slate"][0],
    )
    draw_tag(ax, 3.60, 5.33, "Hủy phiên", fontsize=10.0, color=PALETTE["slate"][0], bg="#FAFBFD")

    # =========================================================
    # (b) CEFR 4-Skill Level-Up Session (y = 2.60 .. 4.94)
    # =========================================================
    draw_box(
        ax,
        fx,
        2.60,
        fw,
        2.34,
        title="(b) Phiên thăng hạng CEFR 4 kỹ năng (LevelUpSession)",
        body="",
        color="crimson",
        title_size=11.4,
        header_h=0.35,
        body_fill="#FDFAFB",
        zorder=1,
    )

    ax.add_patch(Circle((0.42, 4.02), 0.10, facecolor=PALETTE["ink"], edgecolor=PALETTE["ink"], zorder=4))
    draw_arrow(ax, (0.52, 4.02), (0.82, 4.02), color=PALETTE["ink"])

    draw_state_pill(ax, 0.82, 3.76, 1.82, 0.52, "IN_PROGRESS", color="steel", fontsize=11.0)
    draw_state_pill(ax, 3.92, 3.76, 1.98, 0.52, "AWAITING_RETRY", color="amber", fontsize=11.0)

    # Bidirectional retry loop
    draw_arrow(ax, (2.64, 4.12), (3.92, 4.12), color=PALETTE["amber"][0])
    draw_tag(ax, 3.28, 4.34, "Chưa đạt", fontsize=10.0, color=PALETTE["amber"][0], bg="#FDFAFB", bold=True)

    draw_arrow(ax, (3.92, 3.88), (2.64, 3.88), color=PALETTE["steel"][0])
    draw_tag(ax, 3.28, 3.65, "Thi lại chặng", fontsize=10.0, color=PALETTE["steel"][0], bg="#FDFAFB", bold=True)

    # Terminal row: PASSED / FAILED / EXPIRED
    draw_state_pill(ax, 0.36, 2.74, 1.56, 0.50, "PASSED", color="green", fontsize=11.0)
    draw_state_pill(ax, 2.24, 2.74, 1.56, 0.50, "FAILED", color="crimson", fontsize=11.0)
    draw_state_pill(ax, 4.16, 2.74, 1.66, 0.50, "EXPIRED", color="slate", fontsize=11.0)

    draw_arrow(ax, (1.28, 3.76), (1.28, 3.24), color=PALETTE["green"][0])
    draw_tag(ax, 0.72, 3.50, "Đạt chuẩn", fontsize=10.0, color=PALETTE["green"][0], bg="#FDFAFB", bold=True)

    draw_arrow(ax, (2.46, 3.76), (2.46, 3.24), color=PALETTE["crimson"][0])
    draw_tag(ax, 1.94, 3.50, "Hết lượt", fontsize=10.0, color=PALETTE["crimson"][0], bg="#FDFAFB")

    draw_arrow(ax, (4.16, 3.76), (3.58, 3.24), color=PALETTE["crimson"][0], ls="--")

    draw_arrow(ax, (5.00, 3.76), (5.00, 3.24), color=PALETTE["slate"][0])
    draw_tag(ax, 5.52, 3.50, "Quá hạn", fontsize=10.0, color=PALETTE["slate"][0], bg="#FDFAFB")

    # =========================================================
    # (c) Async AI Grading Lifecycle (y = 0.12 .. 2.40)
    # =========================================================
    draw_box(
        ax,
        fx,
        0.12,
        fw,
        2.28,
        title="(c) Tác vụ chấm AI bất đồng bộ (Speaking & VoiceLive)",
        body="",
        color="teal",
        title_size=11.4,
        header_h=0.35,
        body_fill="#FAFDFC",
        zorder=1,
    )

    ax.add_patch(Circle((0.38, 1.32), 0.10, facecolor=PALETTE["ink"], edgecolor=PALETTE["ink"], zorder=4))
    draw_arrow(ax, (0.48, 1.32), (0.72, 1.32), color=PALETTE["ink"])

    draw_state_pill(ax, 0.72, 1.06, 1.42, 0.52, "CREATED", color="navy", fontsize=11.0)
    draw_arrow(ax, (2.14, 1.32), (2.46, 1.32), color=PALETTE["teal"][0])
    draw_state_pill(ax, 2.46, 1.06, 1.64, 0.52, "PROCESSING", color="teal", fontsize=11.0)

    draw_state_pill(ax, 4.44, 1.58, 1.48, 0.40, "SUCCEEDED", color="green", fontsize=11.0)
    draw_state_pill(ax, 4.44, 1.10, 1.48, 0.40, "FAILED", color="crimson", fontsize=11.0)
    draw_state_pill(ax, 4.44, 0.62, 1.48, 0.40, "UNKNOWN", color="amber", fontsize=11.0)

    draw_polyline_arrow(ax, [(4.10, 1.46), (4.24, 1.78), (4.44, 1.78)], color=PALETTE["green"][0])
    draw_arrow(ax, (4.10, 1.30), (4.44, 1.30), color=PALETTE["crimson"][0])
    draw_polyline_arrow(ax, [(4.10, 1.16), (4.24, 0.82), (4.44, 0.82)], color=PALETTE["amber"][0])

    # Clean dashed retry arrow at bottom directly labeled "Thử lại an toàn"
    draw_polyline_arrow(
        ax,
        [(5.18, 0.62), (5.18, 0.34), (3.28, 0.34), (3.28, 1.06)],
        color=PALETTE["purple"][0],
        ls="--",
    )
    ax.plot(
        [5.92, 6.00, 6.00, 5.18],
        [1.24, 1.24, 0.34, 0.34],
        color=PALETTE["purple"][0],
        linewidth=1.3,
        linestyle="--",
        zorder=4,
    )
    draw_tag(
        ax,
        4.23,
        0.34,
        "Thử lại an toàn",
        fontsize=10.0,
        color=PALETTE["purple"][0],
        bg="#F3EFFB",
        border=PALETTE["purple"][0],
        bold=True,
        pad=0.10,
    )

    save_fig(fig, ASSETS_DIR / "fig_4_3_session_state_machines.png")


# ---------------------------------------------------------------------------
# 8. Fig 4.4 — Sequence Diagram: Optimistic Lock & tstzrange (6.2 x 6.8 in)
# ---------------------------------------------------------------------------
def build_fig_4_4_optimistic_lock_sequence():
    fig, ax = new_diagram_canvas(6.8)

    # 3 Lifelines spaced across 6.2 in (2.12 in span per column)
    lx = [0.98, 3.10, 5.22]
    participants = [
        ("Ứng dụng Flutter", "navy"),
        ("NestJS API", "teal"),
        ("PostgreSQL 16", "crimson"),
    ]

    top_y, top_h = 6.24, 0.46
    for x, (ptitle, pcol) in zip(lx, participants):
        draw_box(
            ax,
            x - 0.84,
            top_y,
            1.68,
            top_h,
            title=ptitle,
            color=pcol,
            title_size=11.0,
            body_fill=PALETTE[pcol][1],
            zorder=4,
        )
        ax.plot([x, x], [0.14, top_y], color="#64748B", linestyle="--", linewidth=1.15, zorder=1)

    mid01 = (lx[0] + lx[1]) / 2  # 2.04
    mid12 = (lx[1] + lx[2]) / 2  # 4.16

    # =========================================================
    # Pha 1 Frame (y = 2.18 .. 6.10)
    # =========================================================
    draw_box(
        ax,
        0.12,
        2.18,
        5.96,
        3.92,
        title="Pha 1: Khóa lạc quan (expectedVersion) & Biên nhận bất biến (commandId)",
        body="",
        color="navy",
        title_size=10.5,
        header_h=0.34,
        body_fill="#FAFBFD",
        zorder=0,
    )

    # Activation bars Pha 1
    ax.add_patch(
        mpatches.Rectangle(
            (lx[1] - 0.06, 2.30), 0.12, 3.16, facecolor="#E6F4F1", edgecolor=PALETTE["teal"][0], lw=1.0, zorder=2
        )
    )
    ax.add_patch(
        mpatches.Rectangle(
            (lx[2] - 0.06, 2.48), 0.12, 2.60, facecolor="#FCEEF2", edgecolor=PALETTE["crimson"][0], lw=1.0, zorder=2
        )
    )

    # 1. Send write command
    y1 = 5.30
    draw_arrow(ax, (lx[0], y1), (lx[1] - 0.06, y1), color=PALETTE["navy"][0])
    draw_tag(
        ax,
        mid01,
        y1 + 0.22,
        "1. Gửi yêu cầu ghi\n(commandId, expectedVersion)",
        fontsize=10.0,
        color=PALETTE["ink"],
        bg="#FAFBFD",
        pad=0.10,
    )

    # 2. Lock version & lookup receipt
    y2 = 4.92
    draw_arrow(ax, (lx[1] + 0.06, y2), (lx[2] - 0.06, y2), color=PALETTE["crimson"][0])
    draw_tag(
        ax,
        mid12,
        y2 + 0.22,
        "2. Khóa phiên bản & tra cứu\nbiên nhận commandId",
        fontsize=10.0,
        color=PALETTE["crimson"][0],
        bg="#FAFBFD",
        pad=0.10,
    )

    # ALT frame (y = 2.26 .. 4.78)
    alt_x, alt_y, alt_w, alt_h = 0.22, 2.26, 5.76, 2.52
    alt_box = FancyBboxPatch(
        (alt_x, alt_y),
        alt_w,
        alt_h,
        boxstyle="round,pad=0.0,rounding_size=0.06",
        facecolor="#FFFFFF",
        edgecolor="#475569",
        linewidth=1.2,
        zorder=1,
    )
    ax.add_patch(alt_box)

    # Branch 1: Valid duplicate commandId
    draw_tag(
        ax,
        0.32,
        4.60,
        "alt  [Trùng commandId hợp lệ]",
        fontsize=10.0,
        color=PALETTE["green"][0],
        bg="#E8F6EE",
        border=PALETTE["green"][0],
        bold=True,
        ha="left",
        pad=0.12,
    )
    yb1 = 4.08
    draw_arrow(ax, (lx[1] - 0.06, yb1), (lx[0], yb1), color=PALETTE["green"][0], ls="--")
    draw_tag(
        ax,
        mid01,
        yb1 + 0.22,
        "Trả kết quả biên nhận cũ\n(200 OK)",
        fontsize=10.0,
        color=PALETTE["green"][0],
        bg="#FFFFFF",
        pad=0.08,
    )

    # Divider 1
    ax.plot([alt_x, alt_x + alt_w], [3.96, 3.96], color="#94A3B8", linestyle="--", linewidth=1.0, zorder=2)

    # Branch 2: Version mismatch / payload conflict
    draw_tag(
        ax,
        0.32,
        3.80,
        "[Sai phiên bản / lệch dữ liệu]",
        fontsize=10.0,
        color=PALETTE["crimson"][0],
        bg="#FCEEF2",
        border=PALETTE["crimson"][0],
        bold=True,
        ha="left",
        pad=0.12,
    )
    yb2 = 3.26
    draw_arrow(ax, (lx[1] - 0.06, yb2), (lx[0], yb2), color=PALETTE["crimson"][0], ls="--")
    draw_tag(
        ax,
        mid01,
        yb2 + 0.22,
        "Hủy giao dịch, báo xung đột\n(409 Conflict)",
        fontsize=10.0,
        color=PALETTE["crimson"][0],
        bg="#FFFFFF",
        pad=0.08,
    )

    # Divider 2
    ax.plot([alt_x, alt_x + alt_w], [3.14, 3.14], color="#94A3B8", linestyle="--", linewidth=1.0, zorder=2)

    # Branch 3: Valid new command
    draw_tag(
        ax,
        0.32,
        2.98,
        "[Yêu cầu mới hợp lệ]",
        fontsize=10.0,
        color=PALETTE["navy"][0],
        bg="#E8EEF5",
        border=PALETTE["navy"][0],
        bold=True,
        ha="left",
        pad=0.12,
    )
    yb3_db = 2.62
    draw_arrow(ax, (lx[1] + 0.06, yb3_db), (lx[2] - 0.06, yb3_db), color=PALETTE["navy"][0])
    draw_tag(
        ax,
        mid12,
        yb3_db + 0.22,
        "Cập nhật dữ liệu, tăng version\n& lưu biên nhận",
        fontsize=10.0,
        color=PALETTE["navy"][0],
        bg="#FFFFFF",
        pad=0.08,
    )

    yb3_ok = 2.38
    draw_arrow(ax, (lx[1] - 0.06, yb3_ok), (lx[0], yb3_ok), color=PALETTE["navy"][0], ls="--")
    draw_tag(
        ax,
        mid01,
        yb3_ok + 0.16,
        "Trả kết quả mới (200 OK)",
        fontsize=10.0,
        color=PALETTE["navy"][0],
        bg="#FFFFFF",
        pad=0.08,
    )

    # =========================================================
    # Pha 2 Frame (y = 0.12 .. 2.04)
    # =========================================================
    draw_box(
        ax,
        0.12,
        0.12,
        5.96,
        1.92,
        title="Pha 2: Đo thời gian học đơn điệu & Hợp khoảng tstzrange",
        body="",
        color="purple",
        title_size=10.8,
        header_h=0.34,
        body_fill="#FCFAFF",
        zorder=0,
    )

    ax.add_patch(
        mpatches.Rectangle(
            (lx[1] - 0.06, 0.22), 0.12, 1.32, facecolor="#E6F4F1", edgecolor=PALETTE["teal"][0], lw=1.0, zorder=2
        )
    )
    ax.add_patch(
        mpatches.Rectangle(
            (lx[2] - 0.06, 0.42), 0.12, 0.78, facecolor="#FCEEF2", edgecolor=PALETTE["crimson"][0], lw=1.0, zorder=2
        )
    )

    # 3. Send monotonic segment
    y3 = 1.22
    draw_arrow(ax, (lx[0], y3), (lx[1] - 0.06, y3), color=PALETTE["purple"][0])
    draw_tag(
        ax,
        mid01,
        y3 + 0.23,
        "3. Gửi đoạn hoạt động (seq,\nstartOffsetMs, endOffsetMs)",
        fontsize=10.0,
        color=PALETTE["purple"][0],
        bg="#FCFAFF",
        pad=0.08,
    )

    # 4. Store & merge tstzrange
    y4 = 0.98
    draw_arrow(ax, (lx[1] + 0.06, y4), (lx[2] - 0.06, y4), color=PALETTE["crimson"][0])
    draw_tag(
        ax,
        mid12,
        y4 + 0.23,
        "4. Lưu đoạn & hợp khoảng\nkhông trùng (tstzrange)",
        fontsize=10.0,
        color=PALETTE["crimson"][0],
        bg="#FCFAFF",
        pad=0.08,
    )

    # DB return + 5. Return total active study time
    y4_ret = 0.48
    draw_arrow(ax, (lx[2] - 0.06, y4_ret), (lx[1] + 0.06, y4_ret), color=PALETTE["green"][0], ls="--")
    draw_tag(
        ax,
        mid12,
        y4_ret + 0.17,
        "Tổng giây thực học hợp lệ",
        fontsize=10.0,
        color=PALETTE["green"][0],
        bg="#FCFAFF",
        pad=0.08,
    )

    y5 = 0.28
    draw_arrow(ax, (lx[1] - 0.06, y5), (lx[0], y5), color=PALETTE["green"][0], ls="--")
    draw_tag(
        ax,
        mid01,
        y5 + 0.23,
        "5. Trả tổng thời gian thực học\ntrong ngày",
        fontsize=10.0,
        color=PALETTE["green"][0],
        bg="#FCFAFF",
        pad=0.08,
    )

    save_fig(fig, ASSETS_DIR / "fig_4_4_optimistic_lock_sequence.png")


# ---------------------------------------------------------------------------
# UML Helpers (Stick-Figure Actor, Use Case Ellipse, Activity Nodes)
# ---------------------------------------------------------------------------
def draw_stick_actor(
    ax,
    cx: float,
    cy: float,
    label: str = "",
    color: str = "navy",
    scale: float = 1.0,
    fontsize: float = 10.2,
    lw: float = 1.55,
    zorder: int = 4,
):
    assert fontsize >= MIN_FONTSIZE_PT
    edge, hdr_fill, _ = PALETTE[color]
    r = 0.085 * scale
    head_y = cy + 0.21 * scale
    neck_y = head_y - r
    arm_y = neck_y - 0.065 * scale
    hip_y = neck_y - 0.215 * scale
    foot_y = hip_y - 0.195 * scale
    arm_half = 0.145 * scale
    leg_half = 0.12 * scale

    ax.add_patch(Circle((cx, head_y), r, facecolor=hdr_fill, edgecolor=edge, linewidth=lw, zorder=zorder + 1))
    ax.plot([cx, cx], [hip_y, neck_y], color=edge, linewidth=lw, solid_capstyle="round", zorder=zorder)
    ax.plot(
        [cx - arm_half, cx + arm_half],
        [arm_y, arm_y],
        color=edge,
        linewidth=lw,
        solid_capstyle="round",
        zorder=zorder,
    )
    ax.plot(
        [cx - leg_half, cx, cx + leg_half],
        [foot_y, hip_y, foot_y],
        color=edge,
        linewidth=lw,
        solid_capstyle="round",
        solid_joinstyle="round",
        zorder=zorder,
    )

    if label:
        ax.text(
            cx,
            foot_y - 0.055 * scale,
            label,
            ha="center",
            va="top",
            fontsize=fontsize,
            fontweight="bold",
            color=edge,
            linespacing=1.12,
            zorder=zorder + 1,
        )


def draw_usecase_ellipse(
    ax,
    cx: float,
    cy: float,
    w: float,
    h: float,
    text: str,
    color: str = "navy",
    fontsize: float = 10.0,
    lw: float = 1.35,
    zorder: int = 4,
):
    assert fontsize >= MIN_FONTSIZE_PT
    edge, hdr_fill, _ = PALETTE[color]
    ell = Ellipse(
        (cx, cy),
        width=w,
        height=h,
        facecolor=hdr_fill,
        edgecolor=edge,
        linewidth=lw,
        zorder=zorder,
    )
    ax.add_patch(ell)
    t_obj = ax.text(
        cx,
        cy,
        text,
        ha="center",
        va="center",
        fontsize=fontsize,
        color=PALETTE["ink"],
        linespacing=1.16,
        zorder=zorder + 1,
    )
    checks = getattr(ax.figure, "_box_checks", None)
    if checks is not None:
        # Inscribed safe rectangle inside ellipse to guarantee zero curve overlap
        safe_w = w * 0.84
        safe_h = h * 0.72
        checks.append((ax, (cx - safe_w / 2, cy - safe_h / 2, safe_w, safe_h), t_obj, text))


def draw_activity_start(ax, cx: float, cy: float, r: float = 0.095, zorder: int = 5):
    ax.add_patch(Circle((cx, cy), r, facecolor=PALETTE["ink"], edgecolor=PALETTE["ink"], linewidth=1.2, zorder=zorder))


def draw_activity_end(ax, cx: float, cy: float, r_out: float = 0.125, r_in: float = 0.075, zorder: int = 5):
    ax.add_patch(Circle((cx, cy), r_out, facecolor="#FFFFFF", edgecolor=PALETTE["ink"], linewidth=1.5, zorder=zorder))
    ax.add_patch(Circle((cx, cy), r_in, facecolor=PALETTE["ink"], edgecolor=PALETTE["ink"], linewidth=0.8, zorder=zorder + 1))


def draw_activity_action(
    ax,
    x: float,
    y: float,
    w: float,
    h: float,
    text: str,
    color: str = "navy",
    fontsize: float = 10.1,
    lw: float = 1.35,
    bold: bool = False,
    zorder: int = 4,
):
    assert fontsize >= MIN_FONTSIZE_PT
    edge, hdr_fill, _ = PALETTE[color]
    box = FancyBboxPatch(
        (x, y),
        w,
        h,
        boxstyle=f"round,pad=0.0,rounding_size={min(h * 0.36, 0.16)}",
        facecolor=hdr_fill,
        edgecolor=edge,
        linewidth=lw,
        zorder=zorder,
    )
    ax.add_patch(box)
    t_obj = ax.text(
        x + w / 2,
        y + h / 2,
        text,
        ha="center",
        va="center",
        fontsize=fontsize,
        fontweight="bold" if bold else "normal",
        color=edge if bold else PALETTE["ink"],
        linespacing=1.18,
        zorder=zorder + 1,
    )
    checks = getattr(ax.figure, "_box_checks", None)
    if checks is not None:
        checks.append((ax, (x, y, w, h), t_obj, text))


# ---------------------------------------------------------------------------
# 9. Fig 3.1 — UML Use Case Overview Diagram (6.2 x 7.1 in)
# ---------------------------------------------------------------------------
def build_fig_3_1_usecase_overview():
    fig, ax = new_diagram_canvas(7.1)

    # Outer System Boundary ("Hệ thống LingoRoad")
    sys_x, sys_y, sys_w, sys_h = 1.08, 0.50, 3.94, 6.48
    draw_box(
        ax,
        sys_x,
        sys_y,
        sys_w,
        sys_h,
        title="Hệ thống LingoRoad",
        body="",
        color="navy",
        title_size=11.4,
        header_h=0.38,
        body_fill="#FAFBFD",
        lw=1.55,
        rounding=0.08,
        zorder=1,
    )

    # 8 Use Case Ellipses in 2 spacious columns (5 in Col 1, 3 AI-backed in Col 2)
    ew, eh = 1.72, 0.66
    rx, ry = ew / 2, eh / 2
    x_c1 = 2.08  # 1.22 .. 2.94
    x_c2 = 4.04  # 3.18 .. 4.90

    ucs = {
        8: (x_c1, 6.12, "Quản trị học liệu\nCMS & Kiểm toán", "amber"),
        1: (x_c1, 5.06, "Đăng ký /\nĐăng nhập", "navy"),
        3: (x_c1, 3.74, "Học giáo trình &\nKế hoạch ngày", "steel"),
        4: (x_c1, 2.34, "Ôn từ vựng &\nTra từ ngoại tuyến", "steel"),
        7: (x_c1, 1.00, "Trải nghiệm mẫu\n& Mô phỏng Web", "slate"),
        2: (x_c2, 4.42, "Khảo thí đầu vào\nCAT (10 câu)", "teal"),
        6: (x_c2, 3.04, "Thi thăng bậc\nCEFR (4 kỹ năng)", "teal"),
        5: (x_c2, 1.66, "Luyện Nói, Hội\nthoại AI & Viết", "teal"),
    }

    for _, (ux, uy, utxt, ucol) in ucs.items():
        draw_usecase_ellipse(ax, ux, uy, ew, eh, utxt, color=ucol, fontsize=10.0)

    def _ell_pt(uc_id: int, deg: float) -> tuple[float, float]:
        ux, uy, _, _ = ucs[uc_id]
        rad = np.deg2rad(deg)
        return (ux + rx * np.cos(rad), uy + ry * np.sin(rad))

    # Left Actors (3 crisp UML stick-figures)
    ax_left = 0.50
    draw_stick_actor(ax, ax_left, 5.64, "Quản trị\nviên", color="amber", scale=0.95, fontsize=10.1)
    draw_stick_actor(ax, ax_left, 3.12, "Học viên", color="navy", scale=0.98, fontsize=10.2)
    draw_stick_actor(ax, ax_left, 1.08, "Khách\nxem thử", color="slate", scale=0.95, fontsize=10.1)

    # Right Secondary Actor (External AI & Cloud Services — UML «hệ thống» actor box)
    ai_x, ai_y, ai_w, ai_h = 5.16, 2.52, 0.94, 1.04
    draw_box(
        ax,
        ai_x,
        ai_y,
        ai_w,
        ai_h,
        title="«hệ thống»",
        body="Dịch vụ AI\n& Đám mây",
        color="teal",
        title_size=10.0,
        body_size=10.0,
        header_h=0.31,
        body_fill="#F4FBF9",
        lw=1.45,
        rounding=0.06,
        linespacing=1.18,
        zorder=4,
    )

    # ---- Actor Association Lines (zero crossings, zero ellipse overlaps) ----
    def _assoc(pts: list[tuple[float, float]], color: str = "#334155", lw: float = 1.25):
        xs = [p[0] for p in pts]
        ys = [p[1] for p in pts]
        ax.plot(xs, ys, color=color, linewidth=lw, solid_capstyle="round", solid_joinstyle="round", zorder=2)

    # 1. Quản trị viên -> (8) and (1)
    _assoc([(0.70, 5.66), _ell_pt(8, 180)], color=PALETTE["amber"][0])
    _assoc([(0.70, 5.54), _ell_pt(1, 165)], color=PALETTE["amber"][0])

    # 2. Học viên -> (1)..(6) routed cleanly through wide inter-row corridors
    c_hv = PALETTE["navy"][0]
    _assoc([(0.68, 3.28), _ell_pt(1, 188)], color=c_hv)                              # -> (1)
    _assoc([(0.72, 3.21), (1.22, 4.42), _ell_pt(2, 180)], color=c_hv)                # -> (2) via Corridor A
    _assoc([(0.74, 3.13), _ell_pt(3, 182)], color=c_hv)                              # -> (3)
    _assoc([(0.74, 3.04), _ell_pt(6, 180)], color=c_hv)                              # -> (6) via Corridor B
    _assoc([(0.74, 2.98), _ell_pt(4, 178)], color=c_hv)                              # -> (4)
    _assoc([(0.76, 2.94), (1.22, 1.66), _ell_pt(5, 180)], color=c_hv)                # -> (5) via Corridor C

    # 3. Khách xem thử -> (7)
    _assoc([(0.70, 1.00), _ell_pt(7, 180)], color=PALETTE["slate"][0])

    # 4. Dịch vụ AI & Đám mây -> (2), (6), (5)
    c_ai = PALETTE["teal"][0]
    _assoc([(ai_x, 3.22), _ell_pt(2, 0)], color=c_ai)
    _assoc([(ai_x, 3.04), _ell_pt(6, 0)], color=c_ai)
    _assoc([(ai_x, 2.86), _ell_pt(5, 0)], color=c_ai)

    # ---- UML Stereotype Relationships (2 clean, orthogonal L-shaped arrows) ----
    # (2) Khảo thí đầu vào CAT --«include»--> (1) Đăng ký / Đăng nhập
    inc_pts = [_ell_pt(2, 90), (x_c2, 5.06), _ell_pt(1, 0)]
    draw_polyline_arrow(
        ax,
        inc_pts,
        color=PALETTE["crimson"][0],
        lw=1.30,
        ls="--",
        style="->",
        mutation_scale=15.0,
        zorder=5,
    )
    draw_tag(
        ax,
        3.60,
        5.26,
        "«include»",
        fontsize=10.0,
        color=PALETTE["crimson"][0],
        bg="#FAFBFD",
        bold=False,
        pad=0.06,
        zorder=6,
    )

    # (6) Thi thăng bậc CEFR --«extend»--> (3) Học giáo trình & Kế hoạch ngày
    ext_pts = [_ell_pt(6, 90), (x_c2, 3.74), _ell_pt(3, 0)]
    draw_polyline_arrow(
        ax,
        ext_pts,
        color=PALETTE["purple"][0],
        lw=1.30,
        ls="--",
        style="->",
        mutation_scale=15.0,
        zorder=5,
    )
    draw_tag(
        ax,
        3.60,
        3.92,
        "«extend»",
        fontsize=10.0,
        color=PALETTE["purple"][0],
        bg="#FAFBFD",
        bold=False,
        pad=0.06,
        zorder=6,
    )

    # Crisp Legend Bar at bottom (outside system boundary, UML compliant)
    draw_box(
        ax,
        0.12,
        0.10,
        5.96,
        0.28,
        title="",
        body="Nét liền: Liên kết tác nhân – ca sử dụng  •  Nét đứt «include» / «extend»: Quan hệ bao hàm / mở rộng",
        color="slate",
        body_size=10.0,
        lw=1.05,
        rounding=0.05,
        body_fill="#F8FAFC",
        zorder=2,
    )

    save_fig(fig, ASSETS_DIR / "fig_3_1_usecase_overview.png")


# ---------------------------------------------------------------------------
# 10. Fig 3.2 — UML Activity Diagrams for Core Adaptive & AI Flows (6.2 x 7.8 in)
# ---------------------------------------------------------------------------
def build_fig_3_2_activity_core_flows():
    fig, ax = new_diagram_canvas(7.8)

    fx, fw = 0.12, 5.96

    # =========================================================
    # (a) Luồng Kiểm tra đầu vào thích ứng (Placement CAT) (y = 4.14 .. 7.68)
    # =========================================================
    draw_box(
        ax,
        fx,
        4.14,
        fw,
        3.54,
        title="(a) Luồng Kiểm tra đầu vào thích ứng (Placement CAT)",
        body="",
        color="navy",
        title_size=11.2,
        header_h=0.35,
        body_fill="#FAFBFD",
        lw=1.45,
        zorder=1,
    )

    # Row 1 (y_c = 6.84): Start -> Mở phiên -> Hiển thị câu hỏi -> Nộp đáp án & EAP
    y_a1 = 6.84
    ah = 0.56
    draw_activity_start(ax, 0.36, y_a1, r=0.095)
    draw_arrow(ax, (0.455, y_a1), (0.62, y_a1), color=PALETTE["ink"])

    draw_activity_action(ax, 0.62, y_a1 - ah / 2, 1.50, ah, "Mở phiên Placement\n(10 câu)", color="navy", fontsize=10.0)
    draw_arrow(ax, (2.12, y_a1), (2.30, y_a1), color=PALETTE["navy"][0])

    draw_activity_action(ax, 2.30, y_a1 - ah / 2, 1.50, ah, "Hiển thị câu hỏi\nẩn đáp án", color="steel", fontsize=10.0)
    draw_arrow(ax, (3.80, y_a1), (4.02, y_a1), color=PALETTE["steel"][0])

    draw_activity_action(ax, 4.02, y_a1 - ah / 2, 1.88, ah, "Nộp đáp án &\ncập nhật EAP", color="teal", fontsize=10.0)

    # Row 2 (y_c = 5.66): Decision Diamond "Đủ 10 câu?" & Loop-back "Chọn câu tối ưu Fisher"
    d_cx, d_cy, d_w, d_h = 4.96, 5.66, 1.60, 0.82
    draw_arrow(ax, (d_cx, y_a1 - ah / 2), (d_cx, d_cy + d_h / 2), color=PALETTE["teal"][0])

    draw_diamond(
        ax,
        d_cx,
        d_cy,
        d_w,
        d_h,
        title="Đủ 10 câu?",
        color="amber",
        title_size=10.2,
    )

    # Branch [Chưa] -> Chọn câu tối ưu Fisher -> loop UP to Hiển thị câu hỏi ẩn đáp án
    fish_x, fish_w = 2.02, 1.54
    draw_activity_action(
        ax,
        fish_x,
        d_cy - ah / 2,
        fish_w,
        ah,
        "Chọn câu tối ưu\nFisher",
        color="purple",
        fontsize=10.0,
    )
    draw_arrow(ax, (d_cx - d_w / 2, d_cy), (fish_x + fish_w, d_cy), color=PALETTE["amber"][0])
    draw_tag(
        ax,
        3.86,
        d_cy + 0.21,
        "[Chưa]",
        fontsize=10.0,
        color=PALETTE["amber"][0],
        bg="#FAFBFD",
        bold=True,
        pad=0.06,
    )

    # Vertical arrow UP from Chọn câu tối ưu Fisher to Hiển thị câu hỏi ẩn đáp án
    loop_up_x = 2.92  # centered cleanly between [2.02..3.56] and [2.30..3.80]
    draw_arrow(ax, (loop_up_x, d_cy + ah / 2), (loop_up_x, y_a1 - ah / 2), color=PALETTE["purple"][0])

    # Row 3 (y_c = 4.60): Branch [Đủ] -> Xuất bậc CEFR sơ bộ & tạo kế hoạch ngày -> Final Node
    y_a3 = 4.60
    act4_x, act4_w, act4_h = 0.84, 3.36, 0.54
    draw_activity_action(
        ax,
        act4_x,
        y_a3 - act4_h / 2,
        act4_w,
        act4_h,
        "Xuất bậc CEFR sơ bộ & tạo kế hoạch ngày",
        color="green",
        fontsize=10.1,
        bold=True,
    )
    draw_polyline_arrow(
        ax,
        [(d_cx, d_cy - d_h / 2), (d_cx, y_a3), (act4_x + act4_w, y_a3)],
        color=PALETTE["green"][0],
    )
    draw_tag(
        ax,
        5.32,
        4.94,
        "[Đủ]",
        fontsize=10.0,
        color=PALETTE["green"][0],
        bg="#FAFBFD",
        bold=True,
        pad=0.06,
    )

    draw_activity_end(ax, 0.36, y_a3)
    draw_arrow(ax, (act4_x, y_a3), (0.485, y_a3), color=PALETTE["green"][0])

    # =========================================================
    # (b) Luồng Nộp bài Nói/Viết và Chấm AI bất đồng bộ (y = 0.12 .. 3.94)
    # =========================================================
    draw_box(
        ax,
        fx,
        0.12,
        fw,
        3.82,
        title="(b) Luồng Nộp bài Nói/Viết và Chấm AI bất đồng bộ",
        body="",
        color="teal",
        title_size=11.2,
        header_h=0.35,
        body_fill="#FAFDFC",
        lw=1.45,
        zorder=1,
    )

    # Row 1 (y_c = 3.12): Start -> Thu âm / Gửi bài viết -> Tiền kiểm & lưu -> Gọi chấm AI
    y_b1 = 3.12
    draw_activity_start(ax, 0.36, y_b1, r=0.095)
    draw_arrow(ax, (0.455, y_b1), (0.60, y_b1), color=PALETTE["ink"])

    draw_activity_action(ax, 0.60, y_b1 - ah / 2, 1.32, ah, "Thu âm /\nGửi bài viết", color="navy", fontsize=10.0)
    draw_arrow(ax, (1.92, y_b1), (2.10, y_b1), color=PALETTE["navy"][0])

    draw_activity_action(
        ax,
        2.10,
        y_b1 - ah / 2,
        1.74,
        ah,
        "Tiền kiểm định dạng\n& lưu bản nộp",
        color="steel",
        fontsize=10.0,
    )
    draw_arrow(ax, (3.84, y_b1), (4.02, y_b1), color=PALETTE["steel"][0])

    draw_activity_action(
        ax,
        4.02,
        y_b1 - ah / 2,
        1.90,
        ah,
        "Gọi dịch vụ chấm AI\nbất đồng bộ",
        color="teal",
        fontsize=10.0,
    )

    # Row 2 (y_c = 2.02): Centered Decision Diamond "AI phản hồi hợp lệ?"
    db_cx, db_cy, db_w, db_h = 3.10, 2.02, 1.88, 0.80
    draw_polyline_arrow(
        ax,
        [(4.97, y_b1 - ah / 2), (4.97, 2.62), (db_cx, 2.62), (db_cx, db_cy + db_h / 2)],
        color=PALETTE["teal"][0],
    )
    draw_diamond(
        ax,
        db_cx,
        db_cy,
        db_w,
        db_h,
        title="AI phản hồi\nhợp lệ?",
        color="amber",
        title_size=10.1,
    )

    # Row 3 (y_c = 1.04): Left [Hợp lệ] & Right [Quá hạn / Lỗi]
    y_b3 = 1.04
    bl_x, bl_w = 0.34, 2.28
    br_x, br_w = 3.44, 2.50
    bl_cx = bl_x + bl_w / 2  # 1.48
    br_cx = br_x + br_w / 2  # 4.69

    draw_activity_action(
        ax,
        bl_x,
        y_b3 - ah / 2,
        bl_w,
        ah,
        "Lưu điểm &\nphản hồi chi tiết",
        color="green",
        fontsize=10.0,
        bold=True,
    )
    draw_activity_action(
        ax,
        br_x,
        y_b3 - ah / 2,
        br_w,
        ah,
        "Chuyển trạng thái UNKNOWN\n& cho chấm bù",
        color="amber",
        fontsize=10.0,
        bold=True,
    )

    draw_polyline_arrow(
        ax,
        [(db_cx - db_w / 2, db_cy), (bl_cx, db_cy), (bl_cx, y_b3 + ah / 2)],
        color=PALETTE["green"][0],
    )
    draw_tag(
        ax,
        1.48,
        2.22,
        "[Hợp lệ]",
        fontsize=10.0,
        color=PALETTE["green"][0],
        bg="#FAFDFC",
        bold=True,
        pad=0.06,
    )

    draw_polyline_arrow(
        ax,
        [(db_cx + db_w / 2, db_cy), (br_cx, db_cy), (br_cx, y_b3 + ah / 2)],
        color=PALETTE["amber"][0],
    )
    draw_tag(
        ax,
        4.69,
        2.22,
        "[Quá hạn / Lỗi]",
        fontsize=10.0,
        color=PALETTE["amber"][0],
        bg="#FAFDFC",
        bold=True,
        pad=0.06,
    )

    # Bottom Final Bullseye Node (y_c = 0.40) with clean convergence from both branches
    y_bf = 0.40
    draw_activity_end(ax, db_cx, y_bf)
    draw_polyline_arrow(
        ax,
        [(bl_cx, y_b3 - ah / 2), (bl_cx, y_bf), (db_cx - 0.125, y_bf)],
        color=PALETTE["green"][0],
    )
    draw_polyline_arrow(
        ax,
        [(br_cx, y_b3 - ah / 2), (br_cx, y_bf), (db_cx + 0.125, y_bf)],
        color=PALETTE["amber"][0],
    )

    save_fig(fig, ASSETS_DIR / "fig_3_2_activity_core_flows.png")


# ---------------------------------------------------------------------------
# 11. Fig 4.4b — Sequence Diagram: Placement CAT Adaptive Assessment (6.2 x 7.9 in)
# ---------------------------------------------------------------------------
def build_fig_4_4b_cat_sequence():
    fig, ax = new_diagram_canvas(7.9)

    # 5 Lifelines spaced cleanly across 6.2 in
    lx = [0.48, 1.54, 2.86, 4.24, 5.54]
    bar_w = 0.11
    half_b = bar_w / 2

    # Header top: Stick-figure for Học viên + 4 crisp participant boxes
    draw_stick_actor(ax, lx[0], 7.42, "Học viên", color="navy", scale=0.72, fontsize=10.0, lw=1.45)

    top_y, top_h = 7.06, 0.58
    box_specs = [
        (lx[1], 1.06, "Ứng dụng\nFlutter", "navy"),
        (lx[2], 1.06, "Máy chủ\nNestJS", "teal"),
        (lx[3], 1.14, "Dịch vụ ML\nFastAPI", "purple"),
        (lx[4], 1.10, "PostgreSQL\n16", "crimson"),
    ]
    for bx_c, bw, btitle, bcol in box_specs:
        draw_box(
            ax,
            bx_c - bw / 2,
            top_y,
            bw,
            top_h,
            title=btitle,
            color=bcol,
            title_size=10.1,
            body_fill=PALETTE[bcol][1],
            lw=1.35,
            rounding=0.06,
            zorder=4,
        )

    # Vertical dashed lifelines
    ax.plot([lx[0], lx[0]], [0.14, 6.94], color="#64748B", linestyle="--", linewidth=1.1, zorder=1)
    for x in lx[1:]:
        ax.plot([x, x], [0.14, top_y], color="#64748B", linestyle="--", linewidth=1.1, zorder=1)

    def _act_bar(x_center: float, y_bot: float, y_top: float, color: str):
        edge, fill, _ = PALETTE[color]
        ax.add_patch(
            mpatches.Rectangle(
                (x_center - half_b, y_bot),
                bar_w,
                y_top - y_bot,
                facecolor=fill,
                edgecolor=edge,
                linewidth=1.0,
                zorder=2,
            )
        )

    # =========================================================
    # Phase 1: Session Initialization (Steps 1..3, y = 5.56 .. 6.92)
    # =========================================================
    _act_bar(lx[1], 5.98, 6.56, "navy")
    _act_bar(lx[2], 5.56, 6.14, "teal")
    _act_bar(lx[4], 5.56, 5.76, "crimson")

    # 1. Học viên -> Flutter
    y1 = 6.46
    draw_arrow(ax, (lx[0], y1), (lx[1] - half_b, y1), color=PALETTE["navy"][0])
    draw_tag(
        ax,
        0.51,
        y1 + 0.25,
        "1. Bắt đầu phiên\nPlacement",
        fontsize=10.0,
        color=PALETTE["ink"],
        bg="#FFFFFF",
        ha="left",
        pad=0.05,
    )

    # 2. Flutter -> NestJS
    y2 = 6.06
    draw_arrow(ax, (lx[1] + half_b, y2), (lx[2] - half_b, y2), color=PALETTE["navy"][0])
    draw_tag(
        ax,
        (lx[1] + lx[2]) / 2,
        y2 + 0.24,
        "2. Yêu cầu khởi tạo\nphiên",
        fontsize=10.0,
        color=PALETTE["navy"][0],
        bg="#FFFFFF",
        pad=0.06,
    )

    # 3. NestJS -> PostgreSQL 16
    y3 = 5.66
    draw_arrow(ax, (lx[2] + half_b, y3), (lx[4] - half_b, y3), color=PALETTE["crimson"][0])
    draw_tag(
        ax,
        (lx[2] + lx[4]) / 2,
        y3 + 0.16,
        "3. Tạo phiên & khóa trạng thái",
        fontsize=10.0,
        color=PALETTE["crimson"][0],
        bg="#FFFFFF",
        pad=0.06,
    )

    # =========================================================
    # Combined Fragment LOOP (y = 1.24 .. 5.42)
    # =========================================================
    loop_x, loop_y, loop_w, loop_h = 0.14, 1.24, 5.92, 4.18
    ax.add_patch(
        FancyBboxPatch(
            (loop_x, loop_y),
            loop_w,
            loop_h,
            boxstyle="round,pad=0.0,rounding_size=0.06",
            facecolor="#FAFBFD",
            edgecolor=PALETTE["navy"][0],
            linewidth=1.35,
            zorder=0,
        )
    )
    draw_tag(
        ax,
        0.24,
        5.23,
        "loop  [Lặp cho đến khi đủ 10 câu (5 Đọc + 5 Nghe)]",
        fontsize=10.0,
        color=PALETTE["navy"][0],
        bg="#E8EEF5",
        border=PALETTE["navy"][0],
        bold=True,
        ha="left",
        pad=0.11,
        zorder=5,
    )

    # Activation bars inside LOOP
    _act_bar(lx[1], 4.46, 4.70, "navy")
    _act_bar(lx[2], 1.44, 4.64, "teal")
    _act_bar(lx[3], 3.44, 3.84, "purple")
    _act_bar(lx[4], 1.88, 2.08, "crimson")
    _act_bar(lx[1], 1.34, 1.56, "navy")

    # 4. Học viên -> Flutter -> NestJS
    y4a, y4b = 4.66, 4.54
    draw_arrow(ax, (lx[0], y4a), (lx[1] - half_b, y4a), color=PALETTE["navy"][0])
    draw_arrow(ax, (lx[1] + half_b, y4b), (lx[2] - half_b, y4b), color=PALETTE["navy"][0])
    draw_tag(
        ax,
        (lx[0] + lx[2]) / 2,
        4.90,
        "4. Gửi đáp án câu hiện tại",
        fontsize=10.0,
        color=PALETTE["ink"],
        bg="#FAFBFD",
        pad=0.06,
    )

    # Nested Combined Fragment ALT (y = 2.34 .. 4.42)
    alt_x, alt_y, alt_w, alt_h = 2.34, 2.34, 3.60, 2.08
    ax.add_patch(
        FancyBboxPatch(
            (alt_x, alt_y),
            alt_w,
            alt_h,
            boxstyle="round,pad=0.0,rounding_size=0.05",
            facecolor="#FFFFFF",
            edgecolor="#475569",
            linewidth=1.15,
            zorder=1,
        )
    )

    # Branch 5a: ML responds <= 3s
    draw_tag(
        ax,
        2.44,
        4.24,
        "alt  [ML phản hồi ≤ 3 giây]",
        fontsize=10.0,
        color=PALETTE["teal"][0],
        bg="#E6F4F1",
        border=PALETTE["teal"][0],
        bold=True,
        ha="left",
        pad=0.10,
        zorder=5,
    )

    y5a_req = 3.76
    draw_arrow(ax, (lx[2] + half_b, y5a_req), (lx[3] - half_b, y5a_req), color=PALETTE["purple"][0])
    draw_tag(
        ax,
        2.98,
        3.95,
        "5a. Cập nhật EAP & chọn câu Fisher",
        fontsize=10.0,
        color=PALETTE["purple"][0],
        bg="#FFFFFF",
        ha="left",
        pad=0.05,
    )

    y5a_res = 3.48
    draw_arrow(ax, (lx[3] - half_b, y5a_res), (lx[2] + half_b, y5a_res), color=PALETTE["purple"][0], ls="--")
    draw_tag(
        ax,
        (lx[2] + lx[3]) / 2,
        3.62,
        r"$\theta_{\mathrm{EAP}}$, mã câu mới",
        fontsize=10.0,
        color=PALETTE["purple"][0],
        bg="#FFFFFF",
        pad=0.04,
    )

    # ALT divider
    ax.plot([alt_x, alt_x + alt_w], [3.34, 3.34], color="#94A3B8", linestyle="--", linewidth=1.0, zorder=2)

    # Branch 5b: Timeout / Network failure -> in-process fallback self-arrow on NestJS
    draw_tag(
        ax,
        2.44,
        3.16,
        "[Quá hạn / Lỗi mạng]",
        fontsize=10.0,
        color=PALETTE["amber"][0],
        bg="#FEF5E7",
        border=PALETTE["amber"][0],
        bold=True,
        ha="left",
        pad=0.10,
        zorder=5,
    )

    draw_polyline_arrow(
        ax,
        [(lx[2] + half_b, 2.92), (lx[2] + 0.44, 2.92), (lx[2] + 0.44, 2.52), (lx[2] + half_b, 2.52)],
        color=PALETTE["amber"][0],
    )
    draw_tag(
        ax,
        lx[2] + 0.52,
        2.72,
        "5b. Tính dự phòng nội tiến trình\n(lưới 161 điểm)",
        fontsize=10.0,
        color=PALETTE["amber"][0],
        bg="#FFFFFF",
        ha="left",
        pad=0.05,
    )

    # 6. NestJS -> PostgreSQL 16
    y6 = 1.98
    draw_arrow(ax, (lx[2] + half_b, y6), (lx[4] - half_b, y6), color=PALETTE["crimson"][0])
    draw_tag(
        ax,
        (lx[2] + lx[4]) / 2,
        y6 + 0.16,
        "6. Lưu phản hồi & tăng version",
        fontsize=10.0,
        color=PALETTE["crimson"][0],
        bg="#FAFBFD",
        pad=0.06,
    )

    # 7. NestJS -> Flutter -> Học viên
    y7a, y7b = 1.52, 1.40
    draw_arrow(ax, (lx[2] - half_b, y7a), (lx[1] + half_b, y7a), color=PALETTE["navy"][0], ls="--")
    draw_arrow(ax, (lx[1] - half_b, y7b), (lx[0], y7b), color=PALETTE["navy"][0], ls="--")
    draw_tag(
        ax,
        (lx[0] + lx[2]) / 2,
        1.75,
        "7. Trả câu kế tiếp (đã ẩn đáp án)",
        fontsize=10.0,
        color=PALETTE["navy"][0],
        bg="#FAFBFD",
        pad=0.05,
    )

    # =========================================================
    # Phase 3: Completion & Preliminary CEFR Output (Step 8, y = 0.24 .. 1.14)
    # =========================================================
    _act_bar(lx[2], 0.54, 0.80, "teal")
    _act_bar(lx[1], 0.44, 0.68, "navy")

    y8a, y8b = 0.64, 0.52
    draw_arrow(ax, (lx[2] - half_b, y8a), (lx[1] + half_b, y8a), color=PALETTE["green"][0], ls="--")
    draw_arrow(ax, (lx[1] - half_b, y8b), (lx[0], y8b), color=PALETTE["green"][0], ls="--")
    draw_tag(
        ax,
        (lx[0] + lx[2]) / 2,
        0.96,
        "8. Hoàn tất phiên & xuất\nkết quả CEFR sơ bộ",
        fontsize=10.0,
        color=PALETTE["green"][0],
        bg="#FFFFFF",
        bold=True,
        pad=0.05,
    )

    save_fig(fig, ASSETS_DIR / "fig_4_4b_cat_sequence.png")


# ---------------------------------------------------------------------------
# 12. Write manifest.json
# ---------------------------------------------------------------------------
EXPECTED_FILES = [
    "ptit_logo.png",
    "screen_4_5_home_progress.png",
    "screen_4_6_learn_reading.png",
    "screen_4_7_listening.png",
    "screen_4_8_voice_writing.png",
    "screen_4_9_vocabulary.png",
    "screen_4_10_placement_adaptive.png",
    "fig_2_1_irt_3pl.png",
    "fig_2_2_cat_loop.png",
    "fig_2_3_dkt_lstm.png",
    "fig_3_1_usecase_overview.png",
    "fig_3_2_activity_core_flows.png",
    "fig_4_1_system_architecture.png",
    "fig_4_2_prisma_domains.png",
    "fig_4_2b_core_erd.png",
    "fig_4_3_session_state_machines.png",
    "fig_4_4_optimistic_lock_sequence.png",
    "fig_4_4b_cat_sequence.png",
]


def write_manifest():
    assets = {}
    for fname in EXPECTED_FILES:
        fpath = ASSETS_DIR / fname
        if not fpath.exists():
            raise FileNotFoundError(f"Missing expected asset: {fpath}")
        with Image.open(fpath) as im:
            w, h = im.size
        assets[fname] = {
            "path": f"docs/thesis/assets/{fname}",
            "widthPx": int(w),
            "heightPx": int(h),
            "aspectRatio": round(w / h, 6),
        }

    manifest_path = ASSETS_DIR / "manifest.json"
    manifest_path.write_text(
        json.dumps({"assets": assets}, indent=2, ensure_ascii=False) + "\n",
        encoding="utf-8",
    )
    return assets


def main():
    verify_source_fontsizes()
    ASSETS_DIR.mkdir(parents=True, exist_ok=True)
    ensure_logo_and_screens()
    build_fig_2_1_irt_3pl()
    build_fig_2_2_cat_loop()
    build_fig_2_3_dkt_lstm()
    build_fig_3_1_usecase_overview()
    build_fig_3_2_activity_core_flows()
    build_fig_4_1_system_architecture()
    build_fig_4_2_prisma_domains()
    build_fig_4_2b_core_erd()
    build_fig_4_3_session_state_machines()
    build_fig_4_4_optimistic_lock_sequence()
    build_fig_4_4b_cat_sequence()
    assets = write_manifest()
    print(f"Generated {len(assets)} PNG assets + manifest.json (1:1 A4 Print Edition, min fontsize >= {MIN_FONTSIZE_PT}pt):")
    for name, meta in assets.items():
        print(f"  {name:38s} {meta['widthPx']:4d}x{meta['heightPx']:4d} (ar={meta['aspectRatio']:.4f})")


if __name__ == "__main__":
    main()
