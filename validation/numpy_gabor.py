"""Independent NumPy analytic reference for GaborSight Science frames.

This module implements the documented stimulus model from the equations,
not by calling Science code:

* Flat display scale S = (reference_px / reference_mm) * distance_mm in buffer
  pixels; angular coordinates are atan(offset/S) in degrees with +x right and
  +y up, and pixel centers are at (column + 0.5, row + 0.5).
* A single Gabor is sampled at pixel centres inside its pixel-aligned window;
  outside the window the background linear light is returned unchanged.
* Direction rotates (x, y) to (u, v) with u along the carrier direction;
  the carrier is cos(2*pi*frequency_cpd*u + radians(phase_deg)); the envelope
  is exp(-0.5*((u/sigma_u_deg)**2 + (v/sigma_v_deg)**2)); linear light is
  background*(1 + contrast*envelope*cos(...)).
* Multiple placed targets sum contrast*carrier terms in the same placement
  order for pixels covered by their windows (clipped to the output window).
* Linear light is encoded with the piecewise sRGB transfer, then quantized
  with Nearest (round half up) or 4x4 Bayer thresholds (rank + 0.5) / 16
  using absolute canvas pixel coordinates.

The implementation is vectorized float64 NumPy. It is a formula-level and
NumPy-array-level comparison, not a PsychoPy or Psychtoolbox software-level
comparison; those packages are not used here.
"""
from __future__ import annotations

import math
import struct
from pathlib import Path

import numpy as np

MAGIC = b'GSREF001'
REFERENCE_HEADER_BYTES = 24
BAYER = np.array(
    [
        [0, 8, 2, 10],
        [12, 4, 14, 6],
        [3, 11, 1, 9],
        [15, 7, 13, 5],
    ],
    dtype=np.int64,
)
TOLERANCE = 1e-12


def display_scale(reference_mm: float, reference_px: float, distance_mm: float) -> float:
    density = reference_px / reference_mm
    return density * distance_mm


def position_deg(offset_px, scale: float):
    """Signed angle in degrees, array or scalar, matching geometry::Display."""
    offset = np.asarray(offset_px, dtype=np.float64)
    ratio = np.abs(offset) / scale
    with np.errstate(divide='ignore', invalid='ignore'):
        small = np.arctan(ratio) * (180.0 / math.pi)
        large = 90.0 - np.arctan(1.0 / ratio) * (180.0 / math.pi)
    angle = np.where(ratio <= 1.0, small, large)
    result = np.where(offset < 0, -angle, angle)
    return float(result) if result.ndim == 0 else result


def offset_px(position_deg_value: float, scale: float) -> float:
    if position_deg_value == 0:
        return 0.0
    degrees = abs(position_deg_value)
    # All synthetic placement angles are well below 45 degrees.
    radians = degrees * (math.pi / 180.0)
    offset = scale * math.tan(radians)
    return -offset if position_deg_value < 0 else offset


def window_center(
    canvas_width: int,
    canvas_height: int,
    window: dict,
) -> tuple[float, float]:
    half_width = canvas_width / 2.0
    half_height = canvas_height / 2.0
    left = window['left_px'] - half_width
    top = half_height - window['top_px']
    center_x = left + window['width_px'] / 2.0
    center_y = top - window['height_px'] / 2.0
    return center_x, center_y


def pixel_axes(
    canvas_width: int,
    canvas_height: int,
    left_px: int,
    top_px: int,
    width_px: int,
    height_px: int,
) -> tuple[np.ndarray, np.ndarray]:
    columns = np.arange(left_px, left_px + width_px, dtype=np.float64)
    rows = np.arange(top_px, top_px + height_px, dtype=np.float64)
    x_px = columns + 0.5 - canvas_width / 2.0
    y_px = canvas_height / 2.0 - (rows + 0.5)
    return x_px, y_px


def carrier_wave(
    x_deg: np.ndarray,
    y_deg: np.ndarray,
    center_x_deg: float,
    center_y_deg: float,
    target: dict,
) -> np.ndarray:
    x = x_deg - center_x_deg
    y = y_deg - center_y_deg
    theta = math.radians(target['direction_deg'])
    cos_t = math.cos(theta)
    sin_t = math.sin(theta)
    u = x * cos_t + y * sin_t
    v = y * cos_t - x * sin_t
    sigma_u = target['sigma_u_deg']
    sigma_v = target['sigma_v_deg']
    radius_squared = (u / sigma_u) ** 2 + (v / sigma_v) ** 2
    envelope = np.exp(-0.5 * radius_squared)
    phase = 2.0 * math.pi * target['frequency_cpd'] * u + math.radians(
        target['phase_deg']
    )
    return envelope * np.cos(phase)


def target_window_wave(
    scale: float,
    canvas_width: int,
    canvas_height: int,
    window: dict,
    center_x_px: float,
    center_y_px: float,
    target: dict,
    left_px: int,
    top_px: int,
    width_px: int,
    height_px: int,
) -> np.ndarray:
    x_px, y_px = pixel_axes(
        canvas_width, canvas_height, left_px, top_px, width_px, height_px
    )
    center_x_deg = position_deg(center_x_px, scale)
    center_y_deg = position_deg(center_y_px, scale)
    x_deg = position_deg(x_px, scale) - center_x_deg
    y_deg = position_deg(y_px, scale) - center_y_deg
    return carrier_wave(
        x_deg[None, :], y_deg[:, None], 0.0, 0.0, target
    )


def render_linear(
    scale: float,
    canvas_width: int,
    canvas_height: int,
    output: dict,
    target: dict | None,
    layout_targets: list[dict] | None,
    background: float,
    local: bool,
) -> np.ndarray:
    """Return linear light for the full canvas or one local output window."""
    if target is not None:
        if local:
            out_w = output['width_px']
            out_h = output['height_px']
            left, top = output['left_px'], output['top_px']
            center_x, center_y = window_center(
                canvas_width, canvas_height, output
            )
        else:
            out_w, out_h = canvas_width, canvas_height
            left, top = 0, 0
            center_x, center_y = window_center(
                canvas_width, canvas_height, output
            )
        linear = np.full((out_h, out_w), background, dtype=np.float64)
        window = output
        if not local:
            region_left = window['left_px']
            region_top = window['top_px']
            region_w = window['width_px']
            region_h = window['height_px']
        else:
            region_left, region_top = left, top
            region_w, region_h = out_w, out_h
        wave = target_window_wave(
            scale,
            canvas_width,
            canvas_height,
            window,
            center_x,
            center_y,
            target,
            region_left,
            region_top,
            region_w,
            region_h,
        )
        contrast = target['contrast']
        light = background * (1.0 + contrast * wave)
        if local:
            return light
        linear[
            region_top : region_top + region_h,
            region_left : region_left + region_w,
        ] = light
        return linear

    if layout_targets is None:
        raise ValueError('render_linear needs a target or layout_targets')
    if local:
        out_left = output['left_px']
        out_top = output['top_px']
        out_w = output['width_px']
        out_h = output['height_px']
    else:
        out_left, out_top = 0, 0
        out_w, out_h = canvas_width, canvas_height
    sum_terms = np.zeros((out_h, out_w), dtype=np.float64)
    for placement in layout_targets:
        target_i = placement['target']
        if target_i['contrast'] == 0:
            continue
        window = placement['window']
        target_left = max(out_left, window['left_px'])
        target_top = max(out_top, window['top_px'])
        target_right = min(
            out_left + out_w, window['left_px'] + window['width_px']
        )
        target_bottom = min(
            out_top + out_h, window['top_px'] + window['height_px']
        )
        if target_left >= target_right or target_top >= target_bottom:
            continue
        width = target_right - target_left
        height = target_bottom - target_top
        center_x = offset_px(placement['x_deg'], scale)
        center_y = offset_px(placement['y_deg'], scale)
        wave = target_window_wave(
            scale,
            canvas_width,
            canvas_height,
            window,
            center_x,
            center_y,
            target_i,
            target_left,
            target_top,
            width,
            height,
        )
        out_x0 = target_left - out_left
        out_y0 = target_top - out_top
        sum_terms[
            out_y0 : out_y0 + height, out_x0 : out_x0 + width
        ] += target_i['contrast'] * wave
    return background * (1.0 + sum_terms)


def encode_srgb(linear: np.ndarray) -> np.ndarray:
    value = np.asarray(linear, dtype=np.float64)
    low = 12.92 * value
    high = 1.055 * np.power(value, 1.0 / 2.4) - 0.055
    encoded = np.where(value <= 0.0031308, low, high)
    return np.where(value == 1.0, 1.0, encoded)


def quantize(
    srgb: np.ndarray,
    left_px: int,
    top_px: int,
    mode: str,
) -> tuple[np.ndarray, float]:
    """Return (gray8 bytes, minimum distance to a quantization boundary)."""
    height, width = srgb.shape
    rows = np.arange(top_px, top_px + height, dtype=np.int64)[:, None]
    cols = np.arange(left_px, left_px + width, dtype=np.int64)[None, :]
    if mode == 'nearest':
        threshold = np.full((height, width), 0.5, dtype=np.float64)
    elif mode == 'bayer4':
        rank = BAYER[rows % 4, cols % 4]
        threshold = (rank.astype(np.float64) + 0.5) / 16.0
    else:
        raise ValueError(f'unknown quantization mode {mode!r}')
    scaled = 255.0 * srgb + 1.0 - threshold
    floors = np.floor(scaled)
    # Distance to the nearest integer boundary (0 if exactly on a boundary).
    fractional = scaled - floors
    margin = float(min(
        np.min(fractional) if fractional.size else 1.0,
        np.min(1.0 - fractional) if fractional.size else 1.0,
    ))
    gray8 = np.clip(floors, 0.0, 255.0).astype(np.uint8)
    return gray8, margin


def build_reference_arrays(
    case: dict,
    reference_mm: float = 85.6,
    reference_px: float = 802.0,
    distance_mm: float = 500.0,
    background: float = 0.5,
) -> dict:
    scale = display_scale(reference_mm, reference_px, distance_mm)
    kind = case['kind']
    canvas_width = case['canvas_width']
    canvas_height = case['canvas_height']
    mode = case['mode']
    if kind == 'local':
        output = case['window']
        linear = render_linear(
            scale,
            canvas_width,
            canvas_height,
            output,
            case['target'],
            None,
            background,
            True,
        )
        srgb = encode_srgb(linear)
        if case.get('bayer_reset_negative_control'):
            gray8, margin = quantize(srgb, 0, 0, mode)
        else:
            gray8, margin = quantize(
                srgb, output['left_px'], output['top_px'], mode
            )
        return {
            'linear': linear,
            'srgb': srgb,
            'gray8': gray8,
            'width': output['width_px'],
            'height': output['height_px'],
            'left_px': output['left_px'],
            'top_px': output['top_px'],
            'min_quantizer_boundary_distance': margin,
        }
    if kind == 'full':
        output = case['window']
        linear = render_linear(
            scale,
            canvas_width,
            canvas_height,
            output,
            case['target'],
            None,
            background,
            False,
        )
    elif kind in ('full_local', 'layout_full_local'):
        if kind == 'full_local':
            output = case['window']
            linear = render_linear(
                scale,
                canvas_width,
                canvas_height,
                output,
                case['target'],
                None,
                background,
                False,
            )
        else:
            linear = render_linear(
                scale,
                canvas_width,
                canvas_height,
                case['output'],
                None,
                case['targets'],
                background,
                False,
            )
    else:
        raise ValueError(f'unknown case kind {kind!r}')
    srgb = encode_srgb(linear)
    gray8, margin = quantize(srgb, 0, 0, mode)
    if case.get('bayer_reset_negative_control'):
        # Deliberate wrong phase control: quantize with local window indices.
        # For a local-window reference array (512x512) this resets the phase
        # to (row, column) instead of the absolute canvas coordinates.
        gray8, margin = quantize(srgb, 0, 0, mode)
    return {
        'linear': linear,
        'srgb': srgb,
        'gray8': gray8,
        'width': canvas_width,
        'height': canvas_height,
        'left_px': 0,
        'top_px': 0,
        'min_quantizer_boundary_distance': margin,
    }


def write_reference_file(path: Path, arrays: dict) -> None:
    width = int(arrays['width'])
    height = int(arrays['height'])
    linear = np.ascontiguousarray(arrays['linear'], dtype='<f8')
    srgb = np.ascontiguousarray(arrays['srgb'], dtype='<f8')
    gray8 = np.ascontiguousarray(arrays['gray8'], dtype=np.uint8)
    count = width * height
    if linear.size != count or srgb.size != count or gray8.size != count:
        raise ValueError('reference arrays do not match header dimensions')
    header = MAGIC + struct.pack('<4i', width, height, 0, 0)
    with open(path, 'wb') as handle:
        handle.write(header)
        handle.write(linear.tobytes(order='C'))
        handle.write(srgb.tobytes(order='C'))
        handle.write(gray8.tobytes(order='C'))
