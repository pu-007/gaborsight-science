#!/usr/bin/env python3
"""Generate deterministic vector SVG figures for GaborSight Science docs.

Uses only the Python standard library. Every figure uses an Okabe-Ito
colorblind-safe palette paired with distinct line styles, markers, and
explicit units/coordinates so differences never rely on color alone.
"""

from __future__ import annotations

import argparse
from pathlib import Path
from xml.sax.saxutils import escape

FONT_FAMILY = "DejaVu Sans, Liberation Sans, Arial, Helvetica, sans-serif"
MONO_FAMILY = "DejaVu Sans Mono, Liberation Mono, monospace"

# Okabe-Ito colorblind-safe palette
INK = "#111827"
MUTED = "#4B5563"
GRID = "#E5E7EB"
BG = "#FFFFFF"
PANEL = "#F8FAFC"
BLUE = "#0072B2"
ORANGE = "#D55E00"
TEAL = "#009E73"
YELLOW = "#E69F00"
SKY = "#56B4E9"


def srgb_encode(linear: float) -> float:
    if linear <= 0.0031308:
        return 12.92 * linear
    return 1.055 * (linear ** (1.0 / 2.4)) - 0.055


def svg_header(width: int, height: int, title: str, desc: str) -> str:
    return f'''<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {width} {height}" width="{width}" height="{height}" role="img" aria-labelledby="title desc">
  <title id="title">{escape(title)}</title>
  <desc id="desc">{escape(desc)}</desc>
  <defs>
    <style>
      text {{ font-family: {FONT_FAMILY}; fill: {INK}; }}
      .title {{ font-size: 18px; font-weight: 700; }}
      .subtitle {{ font-size: 12px; fill: {MUTED}; }}
      .sec {{ font-size: 13.5px; font-weight: 700; }}
      .lbl {{ font-size: 11.5px; }}
      .small {{ font-size: 10.5px; fill: {MUTED}; }}
      .mono {{ font-family: {MONO_FAMILY}; font-size: 11px; }}
      .tick {{ font-size: 10.5px; fill: {MUTED}; }}
    </style>
    <marker id="arrow-ink" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse">
      <path d="M 0 1.5 L 8.5 5 L 0 8.5 z" fill="{INK}"/>
    </marker>
    <marker id="arrow-blue" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse">
      <path d="M 0 1.5 L 8.5 5 L 0 8.5 z" fill="{BLUE}"/>
    </marker>
    <marker id="arrow-orange" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse">
      <path d="M 0 1.5 L 8.5 5 L 0 8.5 z" fill="{ORANGE}"/>
    </marker>
    <marker id="arrow-teal" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse">
      <path d="M 0 1.5 L 8.5 5 L 0 8.5 z" fill="{TEAL}"/>
    </marker>
    <pattern id="hatch-orange" width="6" height="6" patternUnits="userSpaceOnUse" patternTransform="rotate(45)">
      <line x1="0" y1="0" x2="0" y2="6" stroke="{ORANGE}" stroke-width="1.5" opacity="0.45"/>
    </pattern>
    <pattern id="hatch-blue" width="6" height="6" patternUnits="userSpaceOnUse" patternTransform="rotate(-45)">
      <line x1="0" y1="0" x2="0" y2="6" stroke="{BLUE}" stroke-width="1.5" opacity="0.35"/>
    </pattern>
  </defs>
  <rect x="0" y="0" width="{width}" height="{height}" fill="{BG}"/>
'''


def make_screen_geometry() -> str:
    w, h = 960, 440
    parts = [
        svg_header(
            w,
            h,
            "Screen Scale and Visual Angle Geometry",
            "Top-down schematic comparing centered visual angle 2 atan(P/(2S)) and off-axis position atan(x/S) on a flat square-pixel screen with viewing distance D, ID-1 card calibration M=85.60 mm to N buffer pixels, and CSS-to-buffer pixel scaling.",
        ),
        '<text x="28" y="34" class="title">Screen Scale &amp; Visual Angle Geometry (Flat Screen, Head-On Center)</text>',
        '<text x="28" y="54" class="subtitle">Compare centered full width P vs. off-axis coordinate x; convert CSS px to drawing-buffer px once before calling geometry::Display</text>',
        # Left panel: Top-down viewing geometry
        f'<rect x="24" y="72" width="540" height="324" rx="8" fill="{PANEL}" stroke="{GRID}"/>',
        '<text x="42" y="96" class="sec">A. Viewing Geometry (Top-Down View)</text>',
        # Screen line at x=470, y=118..366
        f'<line x1="470" y1="118" x2="470" y2="366" stroke="{INK}" stroke-width="3.5"/>',
        '<text x="480" y="132" class="lbl" font-weight="700">Flat Screen</text>',
        '<text x="480" y="148" class="small">Buffer px</text>',
        # Center axis y=242
        f'<line x1="84" y1="242" x2="470" y2="242" stroke="{MUTED}" stroke-width="1.2" stroke-dasharray="5,4"/>',
        # Eye at (96, 242)
        f'<circle cx="96" cy="242" r="10" fill="{BG}" stroke="{INK}" stroke-width="2"/>',
        f'<circle cx="101" cy="242" r="3.5" fill="{INK}"/>',
        '<text x="66" y="270" class="lbl" font-weight="700">Eye</text>',
        '<text x="50" y="286" class="small">Centered</text>',
        # Distance D dimension arrow
        f'<line x1="96" y1="346" x2="468" y2="346" stroke="{INK}" stroke-width="1.5" marker-start="url(#arrow-ink)" marker-end="url(#arrow-ink)"/>',
        f'<rect x="210" y="334" width="148" height="22" fill="{PANEL}"/>',
        '<text x="284" y="350" text-anchor="middle" class="lbl" font-weight="700">Viewing distance D (mm)</text>',
        # Centered stimulus P spanning y=194..290 (symmetric around 242)
        f'<rect x="464" y="194" width="12" height="96" fill="url(#hatch-blue)" stroke="{BLUE}" stroke-width="2"/>',
        f'<line x1="96" y1="242" x2="464" y2="194" stroke="{BLUE}" stroke-width="1.8"/>',
        f'<line x1="96" y1="242" x2="464" y2="290" stroke="{BLUE}" stroke-width="1.8"/>',
        f'<path d="M 192 229.5 A 96 96 0 0 1 192 254.5" fill="none" stroke="{BLUE}" stroke-width="2"/>',
        f'<text x="280" y="260" class="lbl" fill="{BLUE}" font-weight="700">&#945; = 2 atan(P / (2S))</text>',
        f'<text x="484" y="246" class="lbl" fill="{BLUE}" font-weight="700">P (px)</text>',
        '<text x="484" y="262" class="small">Full width</text>',
        # Off-axis point x at y=144
        f'<circle cx="470" cy="144" r="5" fill="{ORANGE}"/>',
        f'<line x1="96" y1="242" x2="465" y2="145" stroke="{ORANGE}" stroke-width="1.8" stroke-dasharray="7,4"/>',
        f'<path d="M 250 202 A 160 160 0 0 1 256 242" fill="none" stroke="{ORANGE}" stroke-width="2" stroke-dasharray="5,3"/>',
        f'<text x="313" y="128" class="lbl" fill="{ORANGE}" font-weight="700">&#952;(x) = atan(x / S)</text>',
        f'<line x1="452" y1="144" x2="452" y2="242" stroke="{ORANGE}" stroke-width="1.5" marker-start="url(#arrow-orange)" marker-end="url(#arrow-orange)"/>',
        f'<text x="444" y="174" text-anchor="end" class="lbl" fill="{ORANGE}" font-weight="700">+x (px)</text>',
        # Origin marker
        f'<circle cx="470" cy="242" r="4" fill="{INK}"/>',
        '<text x="442" y="256" text-anchor="end" class="small">x = 0</text>',
        # Scale box inside panel A
        f'<rect x="42" y="108" width="265" height="64" rx="6" fill="{BG}" stroke="{GRID}"/>',
        '<text x="54" y="128" class="mono">density &#961; = N / M   (px/mm)</text>',
        '<text x="54" y="146" class="mono">scale   S = &#961; &#215; D  (px)</text>',
        '<text x="54" y="164" class="small">856 px / 85.60 mm × 500 mm = 5000 px</text>',
        # Right panel: Calibration & CSS vs Buffer px + Local Nyquist
        f'<rect x="582" y="72" width="354" height="324" rx="8" fill="{PANEL}" stroke="{GRID}"/>',
        '<text x="600" y="96" class="sec">B. Units, Calibration &amp; Sampling Limit</text>',
        # Step 1 box
        f'<rect x="600" y="110" width="318" height="78" rx="6" fill="{BG}" stroke="{BLUE}" stroke-width="1.4"/>',
        f'<text x="612" y="130" class="lbl" font-weight="700" fill="{BLUE}">1. Reference Object &#8594; Buffer Pixels (Once)</text>',
        '<text x="612" y="148" class="small">ID-1 card width M = 85.60 mm aligned to 428 CSS px</text>',
        '<text x="612" y="164" class="mono">N = 428 &#215; (3840 / 1920) = 856 buffer px</text>',
        '<text x="612" y="180" class="small">Do not multiply by devicePixelRatio a second time.</text>',
        # Step 2 box
        f'<rect x="600" y="200" width="318" height="84" rx="6" fill="{BG}" stroke="{ORANGE}" stroke-width="1.4"/>',
        f'<text x="612" y="220" class="lbl" font-weight="700" fill="{ORANGE}">2. Non-Constant Pixels/Degree Off-Axis</text>',
        '<text x="612" y="238" class="mono">L(x) = (&#960;/180) &#183; S &#183; (1 + (x/S)&#178;)  px/deg</text>',
        '<text x="612" y="256" class="small">Minimum density in [a, b] occurs nearest x = 0.</text>',
        '<text x="612" y="272" class="small">Off-axis separation = |θ(b) − θ(a)|.</text>',
        # Step 3 box
        f'<rect x="600" y="296" width="318" height="86" rx="6" fill="{BG}" stroke="{TEAL}" stroke-width="1.4"/>',
        f'<text x="612" y="316" class="lbl" font-weight="700" fill="{TEAL}">3. Axial Nyquist Check (Display::check_sampling)</text>',
        '<text x="612" y="334" class="mono">nyquist_cpd = L_min / 2   (strict: f &lt; T)</text>',
        '<text x="612" y="352" class="small">f &#8805; T raises Undersampled(pixels_per_cycle).</text>',
        '<text x="612" y="368" class="small">45 cpd at x = 0 / 1500 px → 1.939 / 2.114 px/cycle</text>',
        # Footer
        '<text x="28" y="420" class="small">Synthetic schematic · Rebuild: python3 validation/figures.py · Verified API: geometry::Display (docs/geometry.md, examples/geometry/main.mbt)</text>',
        "</svg>\n",
    ]
    return "\n".join(parts)


def make_srgb_quantization() -> str:
    w, h = 960, 460
    # Plot area: x=86..506 (width 420), y=104..364 (height 260)
    px0, py0, pw, ph = 86, 104, 420, 260

    def sx(lin: float) -> float:
        return px0 + lin * pw

    def sy(code: float) -> float:
        return py0 + ph - (code / 255.0) * ph

    # Build polyline for sRGB encoded 255*s(L)
    srgb_pts = []
    for i in range(201):
        lin = i / 200.0
        code = 255.0 * srgb_encode(lin)
        srgb_pts.append(f"{sx(lin):.1f},{sy(code):.1f}")
    srgb_polyline = " ".join(srgb_pts)

    # Key points
    p_bg_lin = (sx(0.5), sy(128.0))
    p_bg_srgb = (sx(0.5), sy(188.0))
    p_ctr_srgb = (sx(0.7), sy(218.0))

    # Bayer 4x4 matrix
    bayer = [
        [0, 8, 2, 10],
        [12, 4, 14, 6],
        [3, 11, 1, 9],
        [15, 7, 13, 5],
    ]

    parts = [
        svg_header(
            w,
            h,
            "Linear Light vs sRGB Encoding and 8-bit Quantization",
            "Comparison of direct linear scaling round(255L) versus single-pass sRGB encoding followed by 8-bit quantization, highlighting background L=0.5 (128 linear vs 188 sRGB) and center Gabor peak L=0.7 (218 sRGB), alongside the 4x4 Bayer ordered dithering rank table.",
        ),
        '<text x="28" y="34" class="title">Linear Light vs. sRGB Encoding &amp; 8-Bit Grayscale Quantization</text>',
        '<text x="28" y="54" class="subtitle">Compare direct linear scaling round(255&#183;L) (inspection diagrams) against sRGB-encoded gray8 output (photometry + quantization)</text>',
        # Left panel
        f'<rect x="24" y="70" width="520" height="346" rx="8" fill="{PANEL}" stroke="{GRID}"/>',
        '<text x="42" y="92" class="sec">A. Transfer Curve: Linear Light L &#8594; 8-Bit Code (0–255)</text>',
        f'<rect x="{px0}" y="{py0}" width="{pw}" height="{ph}" fill="{BG}" stroke="{MUTED}" stroke-width="1"/>',
    ]

    # Grid lines and ticks
    for v in [0.0, 0.2, 0.5, 0.7, 1.0]:
        gx = sx(v)
        parts.append(f'<line x1="{gx:.1f}" y1="{py0}" x2="{gx:.1f}" y2="{py0+ph}" stroke="{GRID}" stroke-width="1"/>')
        parts.append(f'<text x="{gx:.1f}" y="{py0+ph+16}" text-anchor="middle" class="tick">{v:g}</text>')
    for c in [0, 64, 128, 188, 218, 255]:
        gy = sy(c)
        parts.append(f'<line x1="{px0}" y1="{gy:.1f}" x2="{px0+pw}" y2="{gy:.1f}" stroke="{GRID}" stroke-width="1"/>')
        parts.append(f'<text x="{px0-8}" y="{gy+4:.1f}" text-anchor="end" class="tick">{c}</text>')

    # Axis labels
    parts.extend([
        f'<text x="{px0+pw/2:.1f}" y="{py0+ph+36}" text-anchor="middle" class="lbl" font-weight="700">Relative Linear Light L (0.0 to 1.0)</text>',
        f'<text x="42" y="{py0+ph/2:.1f}" text-anchor="middle" class="lbl" font-weight="700" transform="rotate(-90 42 {py0+ph/2:.1f})">8-Bit Code Value (0 to 255)</text>',
        # Linear dashed line
        f'<line x1="{sx(0):.1f}" y1="{sy(0):.1f}" x2="{sx(1):.1f}" y2="{sy(255):.1f}" stroke="{ORANGE}" stroke-width="2.2" stroke-dasharray="7,5"/>',
        # sRGB solid curve
        f'<polyline points="{srgb_polyline}" fill="none" stroke="{BLUE}" stroke-width="2.6"/>',
        # Vertical comparison arrow at L=0.5
        f'<line x1="{p_bg_lin[0]:.1f}" y1="{p_bg_lin[1]-6:.1f}" x2="{p_bg_srgb[0]:.1f}" y2="{p_bg_srgb[1]+6:.1f}" stroke="{INK}" stroke-width="1.4" marker-start="url(#arrow-ink)" marker-end="url(#arrow-ink)"/>',
        f'<text x="{p_bg_lin[0]-66:.1f}" y="{(p_bg_lin[1]+p_bg_srgb[1])/2+11:.1f}" class="small" font-weight="700">+60 codes</text>',
        # Marker: L=0.5 linear (square, orange)
        f'<rect x="{p_bg_lin[0]-5:.1f}" y="{p_bg_lin[1]-5:.1f}" width="10" height="10" fill="{ORANGE}" stroke="{BG}" stroke-width="1.5"/>',
        f'<text x="{p_bg_lin[0]+10:.1f}" y="{p_bg_lin[1]+16:.1f}" class="mono" fill="{ORANGE}">L=0.5 &#8594; 128 (linear)</text>',
        # Marker: L=0.5 sRGB (circle, blue)
        f'<circle cx="{p_bg_srgb[0]:.1f}" cy="{p_bg_srgb[1]:.1f}" r="5.5" fill="{BLUE}" stroke="{BG}" stroke-width="1.5"/>',
        f'<text x="{p_bg_srgb[0]-10:.1f}" y="{p_bg_srgb[1]-10:.1f}" text-anchor="end" class="mono" fill="{BLUE}">L=0.5 &#8594; 188 (sRGB)</text>',
        # Marker: L=0.7 sRGB (diamond, teal)
        f'<polygon points="{p_ctr_srgb[0]:.1f},{p_ctr_srgb[1]-7:.1f} {p_ctr_srgb[0]+7:.1f},{p_ctr_srgb[1]:.1f} {p_ctr_srgb[0]:.1f},{p_ctr_srgb[1]+7:.1f} {p_ctr_srgb[0]-7:.1f},{p_ctr_srgb[1]:.1f}" fill="{TEAL}" stroke="{BG}" stroke-width="1.5"/>',
        f'<text x="{p_ctr_srgb[0]-10:.1f}" y="{p_ctr_srgb[1]-12:.1f}" text-anchor="end" class="mono" fill="{TEAL}">center L=0.7 &#8594; 218</text>',
        # Legend below both curves
        '<g transform="translate(160 184)">',
        f'<rect x="98" y="114" width="232" height="50" rx="5" fill="{BG}" stroke="{GRID}"/>',
        f'<line x1="108" y1="130" x2="134" y2="130" stroke="{BLUE}" stroke-width="2.6"/>',
        '<text x="142" y="134" class="small">sRGB encode &#8594; gray8 (frame output)</text>',
        f'<line x1="108" y1="150" x2="134" y2="150" stroke="{ORANGE}" stroke-width="2.2" stroke-dasharray="7,5"/>',
        '<text x="142" y="154" class="small">Direct round(255&#183;L) (linear diagram)</text>',
        '</g>',
        # Right panel: Bayer 4x4 & Pipeline
        f'<rect x="562" y="70" width="374" height="346" rx="8" fill="{PANEL}" stroke="{GRID}"/>',
        '<text x="580" y="92" class="sec">B. Quantization Modes &amp; 4&#215;4 Bayer Ranks</text>',
        f'<rect x="580" y="106" width="338" height="76" rx="6" fill="{BG}" stroke="{BLUE}" stroke-width="1.3"/>',
        f'<text x="592" y="126" class="lbl" font-weight="700" fill="{BLUE}">Nearest (threshold = 1/2)</text>',
        '<text x="592" y="144" class="small">Rounds 255&#183;s to nearest integer; half-step rounds up.</text>',
        '<text x="592" y="160" class="mono">L=0.5 &#8594; s&#8776;0.735357 &#8594; 255s&#8776;187.516 &#8594; 188</text>',
        '<text x="592" y="174" class="small">Point error bound: &#8804; 1/2 code level.</text>',
        f'<rect x="580" y="194" width="338" height="208" rx="6" fill="{BG}" stroke="{TEAL}" stroke-width="1.3"/>',
        f'<text x="592" y="214" class="lbl" font-weight="700" fill="{TEAL}">Bayer4(x, y) (threshold = (2r + 1) / 32)</text>',
        '<text x="592" y="232" class="small">Anchored to full-buffer top-left (0, 0). x right, y down.</text>',
        '<text x="592" y="248" class="small">L=0.5 (255s&#8776;187.516) alternates 188 (r&#8804;7) and 187 (r&#8805;8).</text>',
    ])

    # Draw 4x4 Bayer table at x=614, y=262, cell 44x28
    tx0, ty0, cw, ch = 616, 274, 72, 27
    parts.append(f'<text x="{tx0-6}" y="{ty0-8}" text-anchor="end" class="small">y / x</text>')
    for col in range(4):
        parts.append(f'<text x="{tx0+col*cw+cw/2:.1f}" y="{ty0-8}" text-anchor="middle" class="small">{col}</text>')
    for row in range(4):
        parts.append(f'<text x="{tx0-10}" y="{ty0+row*ch+18:.1f}" text-anchor="end" class="small">{row}</text>')
        for col in range(4):
            r = bayer[row][col]
            is_hi = r <= 7  # For L=0.5 (frac=0.5160), r<=7 gives 188, r>=8 gives 187
            fill = "#E0F2FE" if is_hi else "#FEF3C7"
            stroke = BLUE if is_hi else YELLOW
            code = 188 if is_hi else 187
            cx = tx0 + col * cw
            cy = ty0 + row * ch
            parts.append(f'<rect x="{cx}" y="{cy}" width="{cw}" height="{ch}" fill="{fill}" stroke="{stroke}" stroke-width="1"/>')
            parts.append(f'<text x="{cx+cw/2:.1f}" y="{cy+17:.1f}" text-anchor="middle" class="mono">r={r} ({code})</text>')

    parts.extend([
        '<text x="592" y="394" class="small">Point error &#8804; 31/32 level; full 4&#215;4 uniform tile mean error &#8804; 1/32 level.</text>',
        '<text x="28" y="440" class="small">Exact W3C sRGB formula · Rebuild: python3 validation/figures.py · Verified: photometry/README.mbt.md &amp; quantization/README.mbt.md</text>',
        "</svg>\n",
    ])
    return "\n".join(parts)


def make_two_interval_timeline() -> str:
    w, h = 960, 390
    parts = [
        svg_header(
            w,
            h,
            "Two-Interval Forced-Choice (2IFC) Trial Timeline",
            "Planned protocol schematic separating three timing layers: planned schedule (fixation, interval 1, ISI, interval 2, response), software frame callbacks with dropped-frame audit, and unverified physical light emission offset by display latency.",
        ),
        '<text x="28" y="34" class="title">Two-Interval Forced-Choice (2IFC) Timeline — Planned Protocol Schematic</text>',
        '<text x="28" y="54" class="subtitle">Distinguish planned schedule, software frame callbacks (rAF), and physical light emission (unverified without photodiode)</text>',
        f'<rect x="24" y="70" width="912" height="274" rx="8" fill="{PANEL}" stroke="{GRID}"/>',
        # Layer labels on left
        f'<text x="40" y="122" class="sec" fill="{BLUE}">1. Planned Schedule</text>',
        '<text x="40" y="138" class="small">Example, not to scale</text>',
        f'<text x="40" y="204" class="sec" fill="{TEAL}">2. Software Callbacks</text>',
        '<text x="40" y="220" class="small">Monotonic clock / rAF</text>',
        f'<text x="40" y="286" class="sec" fill="{ORANGE}">3. Physical Emission</text>',
        '<text x="40" y="302" class="small">Photodiode required</text>',
        # Horizontal baselines
        f'<line x1="210" y1="125" x2="910" y2="125" stroke="{GRID}" stroke-width="1.5"/>',
        f'<line x1="210" y1="208" x2="910" y2="208" stroke="{GRID}" stroke-width="1.5"/>',
        f'<line x1="210" y1="290" x2="910" y2="290" stroke="{GRID}" stroke-width="1.5"/>',
        # Layer 1 blocks
        f'<rect x="218" y="100" width="108" height="48" rx="5" fill="{BG}" stroke="{MUTED}" stroke-width="1.5"/>',
        '<text x="272" y="121" text-anchor="middle" class="lbl" font-weight="700">Fixation</text>',
        '<text x="272" y="137" text-anchor="middle" class="small">Background L0</text>',
        f'<rect x="334" y="100" width="136" height="48" rx="5" fill="#E0F2FE" stroke="{BLUE}" stroke-width="2"/>',
        f'<text x="402" y="121" text-anchor="middle" class="lbl" font-weight="700" fill="{BLUE}">Interval 1 (Target)</text>',
        '<text x="402" y="137" text-anchor="middle" class="small">Gabor</text>',
        f'<rect x="478" y="100" width="96" height="48" rx="5" fill="{BG}" stroke="{MUTED}" stroke-width="1.5"/>',
        '<text x="526" y="121" text-anchor="middle" class="lbl" font-weight="700">ISI</text>',
        '<text x="526" y="137" text-anchor="middle" class="small">Blank gap</text>',
        f'<rect x="582" y="100" width="136" height="48" rx="5" fill="{BG}" stroke="{BLUE}" stroke-width="1.8" stroke-dasharray="5,3"/>',
        '<text x="650" y="121" text-anchor="middle" class="lbl" font-weight="700">Interval 2 (Blank)</text>',
        '<text x="650" y="137" text-anchor="middle" class="small">Background</text>',
        f'<rect x="726" y="100" width="176" height="48" rx="5" fill="#ECFDF5" stroke="{TEAL}" stroke-width="1.8"/>',
        f'<text x="814" y="121" text-anchor="middle" class="lbl" font-weight="700" fill="{TEAL}">Response Window</text>',
        '<text x="814" y="137" text-anchor="middle" class="small">RT origin declared upfront</text>',
        # Layer 2 software frame ticks
    ]
    for x in range(224, 900, 26):
        is_drop = (x == 640)
        if is_drop:
            parts.append(f'<line x1="{x}" y1="188" x2="{x}" y2="226" stroke="{ORANGE}" stroke-width="2" stroke-dasharray="3,3"/>')
            parts.append(f'<text x="{x}" y="182" text-anchor="middle" class="small" fill="{ORANGE}" font-weight="700">drop audit</text>')
        else:
            parts.append(f'<line x1="{x}" y1="196" x2="{x}" y2="220" stroke="{TEAL}" stroke-width="2"/>')
    parts.extend([
        f'<circle cx="338" cy="208" r="4.5" fill="{TEAL}"/>',
        f'<text x="338" y="236" text-anchor="middle" class="small" fill="{TEAL}">t_cb1</text>',
        f'<circle cx="586" cy="208" r="4.5" fill="{TEAL}"/>',
        f'<text x="586" y="236" text-anchor="middle" class="small" fill="{TEAL}">t_cb2 (RT=0)</text>',
        f'<circle cx="806" cy="208" r="5" fill="{INK}"/>',
        '<text x="806" y="236" text-anchor="middle" class="small" font-weight="700">key press (RT)</text>',
        # Layer 3 physical light emission (shifted right by latency delta)
        f'<rect x="358" y="270" width="136" height="38" rx="4" fill="url(#hatch-orange)" stroke="{ORANGE}" stroke-width="1.8"/>',
        f'<text x="426" y="293" text-anchor="middle" class="small" fill="{ORANGE}" font-weight="700">Onset 1 unknown</text>',
        f'<rect x="606" y="270" width="136" height="38" rx="4" fill="none" stroke="{ORANGE}" stroke-width="1.6" stroke-dasharray="5,3"/>',
        f'<text x="674" y="293" text-anchor="middle" class="small" fill="{ORANGE}">Onset 2 unknown</text>',
        # Latency bracket between t_cb1 (338) and optical onset (358)
        f'<line x1="338" y1="256" x2="358" y2="256" stroke="{ORANGE}" stroke-width="1.5"/>',
        f'<line x1="338" y1="250" x2="338" y2="262" stroke="{ORANGE}" stroke-width="1.5"/>',
        f'<line x1="358" y1="250" x2="358" y2="262" stroke="{ORANGE}" stroke-width="1.5"/>',
        f'<text x="370" y="260" class="small" fill="{ORANGE}">&#916;t display latency (not measured by software)</text>',
        # Time arrow
        f'<line x1="218" y1="328" x2="835" y2="328" stroke="{INK}" stroke-width="1.5" marker-end="url(#arrow-ink)"/>',
        '<text x="845" y="332" class="lbl" font-weight="700">Time (ms)</text>',
        '<text x="28" y="368" class="small">Planned protocol schematic (docs/design.md) · Rebuild: python3 validation/figures.py · Software callbacks are never treated as optical onset.</text>',
        "</svg>\n",
    ])
    return "\n".join(parts)


def make_staircase_trajectory() -> str:
    w, h = 960, 440
    # Synthetic illustrative 3-down/1-up trajectory showing Streak::respond and
    # the Session/estimate audit fields with explicit stop and failure reasons.
    # Trials 1..15: (trial, intensity, correct, streak_after, step, is_reversal)
    # Using discrete log-like steps for illustration; intensity in nominal contrast C.
    steps = [
        (1, 0.40, True, "One", "Hold", False),
        (2, 0.40, True, "Two", "Hold", False),
        (3, 0.40, True, "Zero", "Decrease", False),
        (4, 0.30, True, "One", "Hold", False),
        (5, 0.30, True, "Two", "Hold", False),
        (6, 0.30, True, "Zero", "Decrease", False),
        (7, 0.22, False, "Zero", "Increase", True),   # Reversal 1 (down -> up)
        (8, 0.30, True, "One", "Hold", False),
        (9, 0.30, True, "Two", "Hold", False),
        (10, 0.30, True, "Zero", "Decrease", True),   # Reversal 2 (up -> down)
        (11, 0.22, False, "Zero", "Increase", True),  # Reversal 3 (down -> up)
        (12, 0.30, True, "One", "Hold", False),
        (13, 0.30, True, "Two", "Hold", False),
        (14, 0.30, True, "Zero", "Decrease", True),   # Reversal 4 (up -> down)
        (15, 0.22, True, "One", "Hold", False),
    ]
    px0, py0, pw, ph = 84, 108, 520, 236

    def sx(trial: int) -> float:
        return px0 + (trial - 1) * (pw / 14.0)

    def sy(val: float) -> float:
        # y range 0.15..0.45
        return py0 + ph - ((val - 0.15) / 0.30) * ph

    poly = " ".join(f"{sx(t):.1f},{sy(v):.1f}" for t, v, *_ in steps)

    parts = [
        svg_header(
            w,
            h,
            "3-Down/1-Up Staircase Trajectory and Threshold Reporting Contract",
            "Synthetic 3-down/1-up staircase trajectory illustrating implemented Streak::respond transitions (Hold, Decrease after 3 consecutive hits, Increase on miss) and Session/estimate audit fields (valid and reversal counts, boundary hits, explicit stop reasons).",
        ),
        '<text x="28" y="34" class="title">3-Down/1-Up Staircase Trajectory &amp; Threshold Reporting</text>',
        '<text x="28" y="54" class="subtitle">Implemented rule: staircase::Streak::respond (6 consecutive hits &#8594; 2 Decreases) · Session/estimate: explicit stop and failure reasons</text>',
        # Left plot panel
        f'<rect x="24" y="70" width="606" height="324" rx="8" fill="{PANEL}" stroke="{GRID}"/>',
        '<text x="42" y="94" class="sec">A. Synthetic 15-Trial Trace (Contrast C vs. Valid Trial Index)</text>',
        f'<rect x="{px0}" y="{py0}" width="{pw}" height="{ph}" fill="{BG}" stroke="{MUTED}" stroke-width="1"/>',
    ]

    # Grid
    for v in [0.15, 0.22, 0.30, 0.40, 0.45]:
        gy = sy(v)
        parts.append(f'<line x1="{px0}" y1="{gy:.1f}" x2="{px0+pw}" y2="{gy:.1f}" stroke="{GRID}" stroke-width="1"/>')
        parts.append(f'<text x="{px0-8}" y="{gy+4:.1f}" text-anchor="end" class="tick">{v:.2f}</text>')
    for t in [1, 3, 6, 7, 10, 11, 14, 15]:
        gx = sx(t)
        parts.append(f'<line x1="{gx:.1f}" y1="{py0}" x2="{gx:.1f}" y2="{py0+ph}" stroke="{GRID}" stroke-width="1"/>')
        parts.append(f'<text x="{gx:.1f}" y="{py0+ph+16}" text-anchor="middle" class="tick">{t}</text>')

    parts.extend([
        f'<text x="{px0+pw/2:.1f}" y="{py0+ph+36}" text-anchor="middle" class="lbl" font-weight="700">Valid Trial Number (invalid trials do not advance staircase)</text>',
        f'<text x="42" y="{py0+ph/2:.1f}" text-anchor="middle" class="lbl" font-weight="700" transform="rotate(-90 42 {py0+ph/2:.1f})">Nominal Contrast C</text>',
        # Trace line
        f'<polyline points="{poly}" fill="none" stroke="{INK}" stroke-width="2"/>',
    ])

    # Markers: Hit = filled blue circle, Miss = orange hollow square + X, Reversal = teal outer ring
    for t, v, ok, streak, step, rev in steps:
        cx, cy = sx(t), sy(v)
        if rev:
            parts.append(f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="10" fill="none" stroke="{TEAL}" stroke-width="1.8" stroke-dasharray="3,2"/>')
        if ok:
            parts.append(f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="5" fill="{BLUE}" stroke="{BG}" stroke-width="1.2"/>')
        else:
            parts.append(f'<rect x="{cx-5:.1f}" y="{cy-5:.1f}" width="10" height="10" fill="{BG}" stroke="{ORANGE}" stroke-width="2"/>')
            parts.append(f'<line x1="{cx-3.5:.1f}" y1="{cy-3.5:.1f}" x2="{cx+3.5:.1f}" y2="{cy+3.5:.1f}" stroke="{ORANGE}" stroke-width="1.6"/>')
            parts.append(f'<line x1="{cx-3.5:.1f}" y1="{cy+3.5:.1f}" x2="{cx+3.5:.1f}" y2="{cy-3.5:.1f}" stroke="{ORANGE}" stroke-width="1.6"/>')

    # Legend in plot
    parts.extend([
        f'<rect x="350" y="116" width="246" height="52" rx="5" fill="{BG}" stroke="{GRID}"/>',
        f'<circle cx="366" cy="132" r="4.5" fill="{BLUE}"/>',
        '<text x="378" y="136" class="small">Hit (3 hits &#8594; Decrease)</text>',
        f'<rect x="498" y="127" width="9" height="9" fill="{BG}" stroke="{ORANGE}" stroke-width="1.8"/>',
        '<text x="514" y="136" class="small">Miss (Increase)</text>',
        f'<circle cx="366" cy="154" r="7" fill="none" stroke="{TEAL}" stroke-width="1.6" stroke-dasharray="3,2"/>',
        '<text x="378" y="158" class="small">Reversal (actual direction change)</text>',
        # Right summary panel
        f'<rect x="644" y="70" width="292" height="324" rx="8" fill="{PANEL}" stroke="{GRID}"/>',
        '<text x="660" y="94" class="sec">B. Session Audit &amp; Failure Reasons</text>',
        f'<rect x="660" y="108" width="260" height="118" rx="6" fill="{BG}" stroke="{BLUE}" stroke-width="1.3"/>',
        f'<text x="672" y="128" class="lbl" font-weight="700" fill="{BLUE}">Implemented (staircase package)</text>',
        '<text x="672" y="146" class="mono">Streak: Zero | One | Two</text>',
        '<text x="672" y="164" class="mono">Step:   Hold | Increase | Decrease</text>',
        '<text x="672" y="182" class="small">Ideal equal-step target ≈ 79.37%</text>',
        '<text x="672" y="198" class="small">See response_post &amp; six_hits</text>',
        '<text x="672" y="214" class="small">(Z3 4.15.4, 2/2 valid goals, docs/proof.md)</text>',
        f'<rect x="660" y="238" width="260" height="142" rx="6" fill="{BG}" stroke="{ORANGE}" stroke-width="1.3"/>',
        f'<text x="672" y="258" class="lbl" font-weight="700" fill="{ORANGE}">Threshold Report (Session::estimate)</text>',
        '<text x="672" y="276" class="small">&#8226; Valid trials: 15 (invalid count separate)</text>',
        '<text x="672" y="294" class="small">Stop at 6 reversals or 40 valid trials</text>',
        '<text x="672" y="312" class="small">4 reversals so far (7, 10, 11, 14)</text>',
        '<text x="672" y="330" class="lbl" font-weight="700">Not stopped in schematic</text>',
        '<text x="672" y="348" class="mono">Session::estimate() -&gt; NotStopped</text>',
        '<text x="672" y="366" class="mono">No numeric threshold shown.</text>',
        '<text x="28" y="420" class="small">Synthetic schematic · Rebuild: python3 validation/figures.py · See staircase/rule.mbt, session.mbt, estimate.mbt, and docs/methods.md</text>',
        "</svg>\n",
    ])
    return "\n".join(parts)


def make_flanker_spacing() -> str:
    w, h = 960, 420
    # Left panel: Compare 3 lambda (0.5 deg) vs 3 sigma (2.1 deg) at f=6 cpd, sigma=0.7 deg
    # Scale: 0 to 2.5 deg mapped to x=70..520 (180 px per deg)
    x0 = 90.0
    scale = 180.0

    def dx(deg: float) -> float:
        return x0 + deg * scale

    parts = [
        svg_header(
            w,
            h,
            "Flanker Spacing Units (Wavelengths vs Sigmas) and Tumbling E 5x5 Mask",
            "Side-by-side angular scale comparing 3 wavelengths (0.5 deg) versus 3 Gaussian standard deviations (2.1 deg) at f=6 cpd and sigma=0.7 deg, paired with the 5x5 Tumbling E 1/5-stroke reference mask (Right opening, 17 of 25 cells foreground).",
        ),
        '<text x="28" y="34" class="title">Flanker Spacing Units (&#955; vs. &#963;) &amp; Tumbling E 5&#215;5 Reference Mask</text>',
        '<text x="28" y="54" class="subtitle">Compare Spacing::Wavelengths(3) = 0.5&#176; vs. Spacing::Sigmas(3) = 2.1&#176; at f = 6 cpd, &#963; = 0.7&#176; · Right: 1/5-stroke E mask</text>',
        # Left panel: Spacing comparison
        f'<rect x="24" y="70" width="560" height="306" rx="8" fill="{PANEL}" stroke="{GRID}"/>',
        '<text x="42" y="94" class="sec">A. Center-to-Center Flanker Spacing (f = 6 cpd, &#963; = 0.7&#176;)</text>',
        # Axis at y=318
        f'<line x1="{dx(0):.1f}" y1="318" x2="{dx(2.4):.1f}" y2="318" stroke="{INK}" stroke-width="1.5"/>',
    ]
    for deg in [0.0, 0.5, 1.0, 1.5, 2.1]:
        gx = dx(deg)
        parts.append(f'<line x1="{gx:.1f}" y1="114" x2="{gx:.1f}" y2="322" stroke="{GRID}" stroke-width="1"/>')
        parts.append(f'<text x="{gx:.1f}" y="338" text-anchor="middle" class="tick">{deg:g}&#176;</text>')

    parts.extend([
        f'<text x="{dx(1.2):.1f}" y="358" text-anchor="middle" class="lbl" font-weight="700">Angular Separation from Target Center (degrees)</text>',
        # Row 1: 3 wavelengths = 0.5 deg (y=162)
        f'<text x="42" y="132" class="lbl" font-weight="700" fill="{BLUE}">Wavelengths(3) = 3 / 6 cpd = 0.5&#176;</text>',
        f'<circle cx="{dx(0):.1f}" cy="166" r="20" fill="url(#hatch-blue)" stroke="{BLUE}" stroke-width="2"/>',
        f'<text x="{dx(0):.1f}" y="170" text-anchor="middle" class="small" font-weight="700">T</text>',
        f'<circle cx="{dx(0.5):.1f}" cy="166" r="20" fill="#E0F2FE" stroke="{BLUE}" stroke-width="2"/>',
        f'<text x="{dx(0.5):.1f}" y="170" text-anchor="middle" class="small" font-weight="700">F</text>',
        f'<line x1="{dx(0):.1f}" y1="196" x2="{dx(0.5):.1f}" y2="196" stroke="{BLUE}" stroke-width="1.8" marker-start="url(#arrow-blue)" marker-end="url(#arrow-blue)"/>',
        f'<text x="{dx(0.25):.1f}" y="212" text-anchor="middle" class="mono" fill="{BLUE}">0.5&#176; (3&#955;)</text>',
        # Row 2: 3 sigmas = 2.1 deg (y=266)
        f'<text x="42" y="238" class="lbl" font-weight="700" fill="{ORANGE}">Sigmas(3) = 3 &#215; 0.7&#176; = 2.1&#176; (4.2&#215; as far)</text>',
        f'<circle cx="{dx(0):.1f}" cy="270" r="20" fill="url(#hatch-orange)" stroke="{ORANGE}" stroke-width="2"/>',
        f'<text x="{dx(0):.1f}" y="274" text-anchor="middle" class="small" font-weight="700">T</text>',
        f'<circle cx="{dx(2.1):.1f}" cy="270" r="20" fill="#FFEDD5" stroke="{ORANGE}" stroke-width="2" stroke-dasharray="5,3"/>',
        f'<text x="{dx(2.1):.1f}" y="274" text-anchor="middle" class="small" font-weight="700">F</text>',
        f'<line x1="{dx(0):.1f}" y1="300" x2="{dx(2.1):.1f}" y2="300" stroke="{ORANGE}" stroke-width="1.8" marker-start="url(#arrow-orange)" marker-end="url(#arrow-orange)"/>',
        f'<text x="{dx(1.05):.1f}" y="294" text-anchor="middle" class="mono" fill="{ORANGE}">2.1&#176; (3&#963;)</text>',
        # Right panel: Tumbling E 5x5 mask
        f'<rect x="602" y="70" width="334" height="306" rx="8" fill="{PANEL}" stroke="{GRID}"/>',
        '<text x="620" y="94" class="sec">B. Tumbling E 5&#215;5 (Right)</text>',
        '<text x="620" y="112" class="small">17/25 foreground cells · row/col from top-left</text>',
    ])

    # 5x5 grid at x=664, y=138, cell=34
    gx0, gy0, cell = 664, 138, 34
    grid_right = [
        "11111",
        "10000",
        "11111",
        "10000",
        "11111",
    ]
    for col in range(5):
        parts.append(f'<text x="{gx0+col*cell+cell/2:.1f}" y="{gy0-8}" text-anchor="middle" class="small">c={col}</text>')
    for row in range(5):
        parts.append(f'<text x="{gx0-10}" y="{gy0+row*cell+21:.1f}" text-anchor="end" class="small">r={row}</text>')
        for col in range(5):
            fg = grid_right[row][col] == "1"
            fill = INK if fg else BG
            stroke = MUTED
            cx = gx0 + col * cell
            cy = gy0 + row * cell
            parts.append(f'<rect x="{cx}" y="{cy}" width="{cell}" height="{cell}" fill="{fill}" stroke="{stroke}" stroke-width="1"/>')
            # Highlight (1,0)=true and (1,4)=false
            if (row, col) == (1, 0):
                parts.append(f'<rect x="{cx+2}" y="{cy+2}" width="{cell-4}" height="{cell-4}" fill="none" stroke="{SKY}" stroke-width="2.2"/>')
            elif (row, col) == (1, 4):
                parts.append(f'<rect x="{cx+2}" y="{cy+2}" width="{cell-4}" height="{cell-4}" fill="none" stroke="{ORANGE}" stroke-width="2.2"/>')

    # Arrows showing the two open gaps to the right
    for row in [1, 3]:
        cy = gy0 + row * cell + cell / 2
        parts.append(f'<line x1="{gx0+5*cell+6}" y1="{cy:.1f}" x2="{gx0+5*cell+34}" y2="{cy:.1f}" stroke="{TEAL}" stroke-width="2" marker-end="url(#arrow-teal)"/>')
    parts.extend([
        f'<text x="{gx0+5*cell+40}" y="{gy0+2.5*cell+4:.1f}" class="small" fill="{TEAL}" font-weight="700">2 gaps</text>',
        f'<text x="620" y="330" class="mono" fill="{BLUE}">(r=1, c=0) &#8594; true (stem)</text>',
        f'<text x="620" y="348" class="mono" fill="{ORANGE}">(r=1, c=4) &#8594; false (gap)</text>',
        '<text x="620" y="366" class="small">Multi-item crowding array: planned (docs/design.md)</text>',
        '<text x="28" y="400" class="small">Exact spacing &amp; mask definitions · Rebuild: python3 validation/figures.py · Verified: spacing.mbt &amp; tumbling_e/mask.mbt</text>',
        "</svg>\n",
    ])
    return "\n".join(parts)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--out",
        type=Path,
        default=Path("docs/images"),
        help="Output directory for generated SVG figures (default: docs/images)",
    )
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)

    figures = {
        "screen-geometry.svg": make_screen_geometry(),
        "srgb-quantization.svg": make_srgb_quantization(),
        "two-interval-timeline.svg": make_two_interval_timeline(),
        "staircase-trajectory.svg": make_staircase_trajectory(),
        "flanker-spacing.svg": make_flanker_spacing(),
    }
    for name, content in figures.items():
        path = args.out / name
        path.write_text(content, encoding="utf-8")
        print(f"Wrote {path} ({len(content.encode('utf-8'))} bytes)")


if __name__ == "__main__":
    main()
