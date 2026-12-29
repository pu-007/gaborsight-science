"""Optional external comparison: SciPy L-BFGS-B on the same Weibull likelihood.

Reads `moon run examples/psychometric` output from stdin (or a file argument),
uses the emitted observation rows and declared guess/lapse rates, and compares
the MoonBit deterministic grid/pattern fit with an independent SciPy
optimizer on the identical log-likelihood objective. Requires scipy.
"""
import math
import sys

from scipy.optimize import minimize


def parse_fit(lines):
    fit = None
    observations = []
    for line in lines:
        if line.startswith('fit '):
            fit = dict(token.split('=', 1) for token in line.split()[1:])
        elif line.startswith('obs ') and not line.startswith('obs level '):
            tokens = line.split()
            if len(tokens) != 5:
                raise SystemExit(f'invalid obs line: {line[:100]}')
            observations.append((float(tokens[1]), tokens[2] == 'true'))
    if fit is None or not observations:
        raise SystemExit('missing fit or observation rows')
    return fit, observations


def log_likelihood(observations, threshold, slope, guess, lapse):
    if threshold <= 0 or slope <= 0:
        return None
    total = 0.0
    for level, correct in observations:
        p = guess + (1.0 - guess - lapse) * (
            1.0 - math.exp(-((level / threshold) ** slope)))
        q = p if correct else 1.0 - p
        safe = min(max(q, 1.0e-15), 1.0 - 1.0e-15)
        total += math.log(safe)
        if not math.isfinite(total):
            return None
    return total


def main():
    if len(sys.argv) > 1:
        with open(sys.argv[1], encoding='utf-8') as handle:
            lines = handle.read().splitlines()
    else:
        lines = sys.stdin.read().splitlines()
    fit, observations = parse_fit(lines)
    guess = float(fit['guess_rate'])
    lapse = float(fit['lapse_rate'])
    observed_threshold = float(fit['threshold'])
    observed_slope = float(fit['slope'])
    observed_ll = float(fit['log_likelihood'])

    def objective(x):
        value = log_likelihood(
            observations, 10 ** x[0], 10 ** x[1], guess, lapse)
        return 1.0e300 if value is None else -value

    result = minimize(
        objective, [math.log10(0.5), math.log10(2.0)],
        method='L-BFGS-B',
        bounds=[(math.log10(0.1), math.log10(1.0)),
                (math.log10(0.5), math.log10(4.0))],
        options={'ftol': 1e-14, 'gtol': 1e-10})
    if not result.success:
        raise SystemExit(f'SciPy optimizer did not converge: {result.message}')
    threshold = 10 ** result.x[0]
    slope = 10 ** result.x[1]
    log_likelihood_value = -result.fun
    delta_threshold = threshold - observed_threshold
    delta_slope = slope - observed_slope
    delta_ll = log_likelihood_value - observed_ll
    if abs(delta_ll) > 1.0e-9 or abs(delta_threshold) > 1.0e-5 or abs(
            delta_slope) > 1.0e-4:
        raise SystemExit(
            'SciPy baseline differs beyond tolerance: '
            f'threshold {delta_threshold!r}, slope {delta_slope!r}, '
            f'log_likelihood {delta_ll!r}')
    print(
        f'SciPy L-BFGS-B baseline: threshold={threshold:.15f} '
        f'slope={slope:.15f} log_likelihood={log_likelihood_value:.15f}; '
        f'MoonBit threshold={observed_threshold:.15f} '
        f'slope={observed_slope:.15f} log_likelihood={observed_ll:.15f}; '
        f'delta threshold={delta_threshold:.3g} slope={delta_slope:.3g} '
        f'log_likelihood={delta_ll:.3g}; observations={len(observations)}')
    if abs(delta_ll) > 1.0e-9:
        raise SystemExit('log-likelihood mismatch')


if __name__ == '__main__':
    sys.exit(main())
