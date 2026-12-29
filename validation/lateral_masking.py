"""Quantify overlap and carrier phase in the Lab 6 cpd three-Gabor protocols.

No threshold is simulated here. The table separates physical stimulus facts
(where supports overlap and what the nominal linear-light sum is at the target
centre) from a psychophysical claim, which would require an observer study.
"""
import math

FREQUENCY_CPD = 6.0
SIGMA_DEG = 0.2
SUPPORT_RADIUS_DEG = 0.75
CENTER_CONTRAST = 0.4
FLANK_CONTRAST = 0.2
DISTANCE_MULTIPLIERS = [2.0 + 0.5 * index for index in range(13)]
SPACING_SIGMA_MULTIPLIER = 3.0


def phase_cosine(separation_wavelengths):
    # For a 0 degree carrier and phase, a flanker at +/-d contributes
    # cos(2*pi*f*d) = cos(2*pi*(d/lambda)) at the target centre.
    return math.cos(2.0 * math.pi * separation_wavelengths)


def envelope(distance_deg):
    return math.exp(-0.5 * (distance_deg / SIGMA_DEG) ** 2)


rows = []
for multiplier in DISTANCE_MULTIPLIERS:
    distance_deg = multiplier / FREQUENCY_CPD
    cosine = phase_cosine(multiplier)
    tail_each = FLANK_CONTRAST * envelope(distance_deg)
    flanker_sum = 2.0 * tail_each * cosine
    overlap = max(0.0, 2.0 * SUPPORT_RADIUS_DEG - distance_deg)
    rows.append({
        'lambda': multiplier,
        'distance_deg': distance_deg,
        'phase_cos': cosine,
        'envelope_at_center': envelope(distance_deg),
        'flanker_sum_at_center': flanker_sum,
        'target_present_center': CENTER_CONTRAST + flanker_sum,
        'support_overlap_deg': overlap,
        'overlap_fraction_of_support_diameter': overlap / (
            2.0 * SUPPORT_RADIUS_DEG),
    })

print('f = 6 cpd, sigma = 0.2 deg, support radius = 0.75 deg, '
      'flank contrast = 0.2, nominal target contrast = 0.4')
print('lambda  d_deg   cos_phase  env@0    flank@0   target@0  '
      'support_overlap_deg')
for row in rows:
    print(
        f"{row['lambda']:4.1f}  {row['distance_deg']:7.4f}  "
        f"{row['phase_cos']:9.3f}  {row['envelope_at_center']:8.5f}  "
        f"{row['flanker_sum_at_center']:8.5f}  "
        f"{row['target_present_center']:8.5f}  "
        f"{row['support_overlap_deg']:8.4f}"
    )

sigma_distance = SPACING_SIGMA_MULTIPLIER * SIGMA_DEG
sigma_lambda = sigma_distance * FREQUENCY_CPD
print()
print(f'fixed 3-sigma spacing: {sigma_distance:.3f} deg = '
      f'{sigma_lambda:.2f} lambda; '
      f'phase cosine at target centre = '
      f'{phase_cosine(sigma_lambda):.3f}; '
      f'flanker sum at target centre = '
      f'{2.0 * FLANK_CONTRAST * envelope(sigma_distance) * phase_cosine(sigma_lambda):.5f}')
print(f'support radius in lambda = {SUPPORT_RADIUS_DEG * FREQUENCY_CPD:.2f}; '
      f'non-zero support overlap for d < '
      f'{2.0 * SUPPORT_RADIUS_DEG * FREQUENCY_CPD:.2f} lambda')
print(f'envelope at support edge = '
      f'{envelope(SUPPORT_RADIUS_DEG):.6f}')
