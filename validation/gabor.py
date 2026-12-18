"""Check MoonBit linear samples from stdin. Optionally write synthetic images."""

import argparse
import cmath
import json
import math
from pathlib import Path
import sys

N = 129
STEP = 1 / 64
LIMIT = 1e-13
# Field order is part of the example's format. Angles are in degrees.
FIELDS = {
    "x": (0, 0, 0.4),
    "y": (90, 0, 0.4),
    "oblique": (30, 60, 0.4),
    "flat": (30, 60, 0),
}


def reference(name, x, y):
    # Closed forms for exp(-iθ) and exp(iφ), independent of degree reduction.
    theta, phase, contrast = FIELDS[name]
    root = math.sqrt(3) / 2
    rotation = {0: 1, 90: -1j, 30: complex(root, -0.5)}[theta]
    offset = {0: 1, 60: complex(0.5, root)}[phase]
    z = complex(x, y) * rotation
    # With σu=1/2 and σv=1/4 the quadratic coefficients are -2 and -8.
    exponent = complex(-2 * z.real**2 - 8 * z.imag**2, 4 * math.pi * z.real)
    return 0.5 + 0.5 * contrast * (offset * cmath.exp(exponent)).real


def check(text):
    lines = iter(text.splitlines())
    if next(lines, None) != "field x_deg y_deg linear":
        sys.exit("missing or invalid header")
    fields = {}
    for name in FIELDS:
        values = []
        for row in range(N):
            y = (N // 2 - row) * STEP
            for col in range(N):
                x = (col - N // 2) * STEP
                at = f"{name} x={x} y={y}"
                line = next(lines, "").split()
                if len(line) != 4 or line[0] != name:
                    sys.exit(f"{at}: missing or malformed sample")
                try:
                    xx, yy, actual = map(float, line[1:])
                except ValueError:
                    sys.exit(f"{at}: invalid number")
                if (xx, yy) != (x, y) or not (0 <= actual <= 1):
                    sys.exit(f"{at}: unexpected position or light {line}")
                target = reference(name, x, y)
                error = abs(actual - target)
                limit = 0 if name == "flat" else LIMIT
                if not math.isfinite(error) or error > limit:
                    sys.exit(f"{at}: {actual} expected {target}, abs error {error} > {limit}")
                values.append((error, x, y, actual, target))
        worst = max(values, key=lambda v: v[0])
        print(f"{name} n={len(values)} max_abs={worst[0]:.8g} x={worst[1]} "
              f"y={worst[2]} actual={worst[3]} reference={worst[4]}")
        fields[name] = values
    if next(lines, None) is not None:
        sys.exit("extra sample")
    return fields


def save(directory, fields, source):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    import numpy as np
    from PIL import Image, __version__ as pillow

    directory.mkdir()
    (directory / "samples.txt").write_text(source, encoding="ascii")
    metadata = dict(size=N, step_deg=STEP, center_row_col=[64, 64],
                    axes="right +x, up +y", frequency_cpd=2, sigma_u_deg=0.5,
                    sigma_v_deg=0.25, background_linear=0.5,
                    columns=["direction_deg", "phase_deg", "contrast"], fields=FIELDS,
                    python=sys.version, numpy=np.__version__, pillow=pillow,
                    matplotlib=matplotlib.__version__, absolute_tolerance=LIMIT,
                    flat_tolerance=0)
    (directory / "parameters.json").write_text(json.dumps(metadata, indent=2) + "\n")
    edge = N * STEP / 2
    extent = (-edge, edge, -edge, edge)
    freq = np.fft.fftshift(np.fft.fftfreq(N, STEP))
    df = 1 / (N * STEP)
    fe = freq[-1] + df / 2
    fig, axes = plt.subplots(3, 4, figsize=(15, 10), layout="constrained")
    for index, (name, values) in enumerate(fields.items()):
        error, x, y, light, target = np.array(values).T.reshape(5, N, N)
        # Raw linear grayscale for inspection only, no display transfer function.
        Image.fromarray(np.rint(light * 255).astype("uint8")).save(directory / f"{name}.png")
        # Flip rows before FFT so positive vertical frequencies point up.
        spectrum = abs(np.fft.fftshift(np.fft.fft2(light[::-1] - 0.5))) / N**2
        np.savez(directory / f"{name}.npz", x_deg=x, y_deg=y, linear=light,
                 reference=target, abs_error=error, frequency_cpd=freq, magnitude=spectrum)
        if name == "flat":
            continue
        image, section, fft, diff = axes[index]
        image.imshow(light, origin="upper", cmap="gray", vmin=0, vmax=1,
                     extent=extent, interpolation="nearest")
        image.set(title=f"{name}  |  linear [0, 1]", xlabel="x (deg)", ylabel="y (deg)")
        center = N // 2
        section.plot(x[center], light[center], label="along x")
        section.plot(y[:, center], light[:, center], "--", label="along y")
        section.set(title="Central profiles", xlabel="offset (deg)", ylabel="linear", ylim=(0.28, 0.72))
        section.legend(fontsize=8)
        fft.imshow(spectrum, origin="lower", extent=(-fe, fe, -fe, fe), cmap="inferno",
                   interpolation="nearest", vmin=0)
        fft.set(title="|FFT(L − 0.5)| / N²", xlim=(-5, 5), ylim=(-5, 5),
                xlabel="fx (cpd)", ylabel="fy (cpd)")
        scale = diff.imshow(error * 1e16, origin="upper", extent=extent, cmap="magma", vmin=0,
                            vmax=max(1, np.ceil(error.max() * 1e16)), interpolation="nearest")
        diff.set(title="Absolute error × 10¹⁶", xlabel="x (deg)", ylabel="y (deg)")
        fig.colorbar(scale, ax=diff, shrink=0.75)
    fig.savefig(directory / "diagnostics.png", dpi=110)
    plt.close(fig)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--images", type=Path, help="new directory for raw data and diagnostics")
    args = parser.parse_args()
    text = sys.stdin.read()
    checked = check(text)
    if args.images:
        save(args.images, checked, text)
