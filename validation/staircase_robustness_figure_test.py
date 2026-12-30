"""Coordinate checks for validation/staircase_robustness_figure.py.

The trajectory panel must use one 1-based trial mapping for both the plotted
points and the x-axis tick labels. These tests parse generated SVG coordinates
rather than recomputing the mapping independently.
"""
import pathlib
import subprocess
import sys
import tempfile
import unittest
import xml.etree.ElementTree as ET

ROOT = pathlib.Path(__file__).resolve().parent.parent
SCRIPT = ROOT / 'validation' / 'staircase_robustness_figure.py'
COMMITTED = ROOT / 'docs' / 'images' / 'staircase-robustness.svg'
NS = {'svg': 'http://www.w3.org/2000/svg'}
TICK_Y = '368.0'
CONFIGS = [
    ('lab-short-linear', '#0072b2', 12),
    ('lab-short-geometric', '#d55e00', 12),
    ('research-linear-30', '#009e73', 30),
    ('research-linear-60', '#cc79a7', 60),
]


def synthetic_output():
    lines = []
    for config, _, trials in CONFIGS:
        lines.append(
            'ensemble curve=baseline config={} seeds=200 target=0.3891 '
            'estimated=158 estimated_rate=0.79 no_valid_responses=0 '
            'not_stopped=0 insufficient_reversals=42 bound_dominated=0 '
            'unrepresentable_threshold=0 mean_threshold=0.38 bias=-0.01 '
            'variance=0.004 rmse=0.066 mean_log10_sd=0.12 '
            'mean_valid_trials=9.7 mean_reversals=1.8 bound_hit_rate=0.001 '
            'reversal_stops=158 valid_limit_stops=42'.format(config)
        )
    for config, _, trials in CONFIGS:
        for trial in range(1, trials + 1):
            lines.append(
                'trajectory curve=baseline config={} trial={} n=200 '
                'mean_level=0.4 mean_abs_log10_error=0.1'.format(
                    config, trial
                )
            )
    return '\n'.join(lines) + '\n'


def parse_panel_b(svg_text):
    root = ET.fromstring(svg_text)
    polylines = {}
    for element in root.findall('.//svg:polyline', NS):
        points = [
            tuple(float(part) for part in point.split(','))
            for point in element.attrib['points'].split()
        ]
        polylines[element.attrib['stroke']] = points
    ticks = {}
    for element in root.findall('.//svg:text', NS):
        value = (element.text or '').strip()
        if (
            element.attrib.get('y') == TICK_Y
            and element.attrib.get('font-size') == '10'
            and element.attrib.get('text-anchor') == 'middle'
            and value.isdigit()
        ):
            ticks[int(value)] = float(element.attrib['x'])
    return polylines, ticks


class StaircaseRobustnessFigureTest(unittest.TestCase):
    def assert_aligned(self, svg_text):
        polylines, ticks = parse_panel_b(svg_text)
        self.assertEqual(
            sorted(ticks),
            [1, 10, 20, 30, 40, 50, 60],
        )
        self.assertEqual(ticks[1], 560.0)
        self.assertEqual(ticks[60], 940.0)
        self.assertEqual(
            {stroke: len(points) for stroke, points in polylines.items()},
            {color: trials for _, color, trials in CONFIGS},
        )
        for points in polylines.values():
            self.assertAlmostEqual(points[0][0], ticks[1], places=1)
            self.assertAlmostEqual(points[9][0], ticks[10], places=1)
        sixty = polylines['#cc79a7']
        for trial in (1, 10, 60):
            self.assertAlmostEqual(
                sixty[trial - 1][0], ticks[trial], places=1
            )
        self.assertAlmostEqual(sixty[10][0] - ticks[10], 380.0 / 59.0, delta=0.11)
        self.assertGreater(sixty[10][0], sixty[9][0] + 1.0)

    def test_generated_svg_uses_one_based_mapping_for_ticks_and_points(self):
        with tempfile.TemporaryDirectory() as directory:
            source = pathlib.Path(directory) / 'input.txt'
            output = pathlib.Path(directory) / 'figure.svg'
            source.write_text(synthetic_output(), encoding='utf-8')
            completed = subprocess.run(
                [sys.executable, str(SCRIPT), str(source), str(output)],
                check=True,
                capture_output=True,
            )
            self.assertFalse(completed.stdout)
            raw = output.read_bytes()
            stdout = subprocess.run(
                [sys.executable, str(SCRIPT), str(source)],
                check=True,
                capture_output=True,
            ).stdout
        self.assertNotIn(b'\r', raw)
        self.assertEqual(raw, stdout)
        self.assert_aligned(raw.decode('utf-8'))

    def test_committed_svg_keeps_ticks_and_points_aligned(self):
        raw = COMMITTED.read_bytes()
        self.assertNotIn(b'\r', raw)
        self.assert_aligned(raw.decode('utf-8'))


if __name__ == '__main__':
    unittest.main()
