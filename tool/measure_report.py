#!/usr/bin/env python3
"""Puts together what tool/measure.sh wrote in build/measure: one JSON file
with every number, and a table to read."""
import glob
import json
import os
import statistics
import sys

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
out = os.path.join(root, 'build', 'measure')
if not os.path.isdir(out):
    sys.exit('Nothing measured yet: run tool/measure.sh <device id> first.')


def read(name, default=None):
    path = os.path.join(out, name)
    if not os.path.exists(path):
        return default
    with open(path) as file:
        return file.read().strip()


def middle(values, digits=1):
    values = [v for v in values if v is not None]
    return round(statistics.median(values), digits) if values else None


def quartiles(values):
    """The middle half of the values: a quarter are below the first number
    and a quarter above the second."""
    if len(values) < 4:
        return None
    q = statistics.quantiles(values, n=4, method='inclusive')
    return [round(q[0], 1), round(q[2], 1)]


def journey(path):
    whole = json.load(open(path))
    frames = whole.get('journey', {})
    steps = whole.get('steps', {})
    memory = whole.get('memory', {})

    def megabytes(key):
        return round(memory[key] / 1024 / 1024, 1) if key in memory else None

    build = [t / 1000 for t in frames.get('frame_build_times', [])]
    draw = [t / 1000 for t in frames.get('frame_rasterizer_times', [])]
    return {
        'count': frames.get('frame_count'),
        'build_average_ms': frames.get('average_frame_build_time_millis'),
        'build_90th_ms': frames.get('90th_percentile_frame_build_time_millis'),
        'build_99th_ms': frames.get('99th_percentile_frame_build_time_millis'),
        'build_worst_ms': frames.get('worst_frame_build_time_millis'),
        'build_total_ms': round(sum(build), 1) if build else None,
        'build_missed': frames.get('missed_frame_build_budget_count'),
        # A frame has 16.7 ms at 60 a second and 8.3 ms at 120.
        'build_over_8ms': sum(t > 8.333 for t in build) if build else None,
        'raster_average_ms': frames.get('average_frame_rasterizer_time_millis'),
        'raster_90th_ms': frames.get('90th_percentile_frame_rasterizer_time_millis'),
        'raster_99th_ms': frames.get('99th_percentile_frame_rasterizer_time_millis'),
        'raster_worst_ms': frames.get('worst_frame_rasterizer_time_millis'),
        'raster_missed': frames.get('missed_frame_rasterizer_budget_count'),
        'raster_over_8ms': sum(t > 8.333 for t in draw) if draw else None,
        # What the system counts against the app, in MB: before the journey
        # (signed in, the list up), after it, and the most it ever was.
        'memory_before_mb': megabytes('before_journey_bytes'),
        'memory_after_mb': megabytes('after_journey_bytes'),
        'memory_most_mb': megabytes('most_bytes'),
        # Which kind of step the frames belonged to, and each slow frame.
        'kinds': steps.get('kinds', {}),
        'slow': steps.get('slow', []),
    }


def numbered(pattern):
    """The files of a pattern, in the order of the round in their name."""
    paths = glob.glob(os.path.join(out, pattern))
    return sorted(paths, key=lambda p: int(os.path.splitext(p)[0].rsplit('-', 1)[1]))


def side(name):
    startups = [json.load(open(p)) for p in numbered(f'{name}-startup-*.json')]
    journeys = [journey(p) for p in numbered(f'{name}-frames-*.json')]
    apk = read(f'{name}-apk-bytes.txt')
    ios = read(f'{name}-ios-kb.txt')

    def each(key):
        return [round(s[key] / 1000, 1) for s in startups if key in s]

    first = each('timeToFirstFrameMicros')
    # What every run has, in the middle run's terms; the worst is the worst
    # of any run, and the counts are added up.
    frames = {key: middle([j[key] for j in journeys], 3) for key in (journeys[0] if journeys else {}) if key not in ('kinds', 'slow')}
    for key in ('build_worst_ms', 'raster_worst_ms'):
        if journeys:
            frames[key] = max(j[key] for j in journeys)
    for key in ('build_missed', 'raster_missed', 'build_over_8ms', 'raster_over_8ms', 'count'):
        if journeys:
            frames[key] = sum(j[key] or 0 for j in journeys)
    return {
        'apk_bytes': int(apk) if apk else None,
        'ios_app_kb': int(ios) if ios else None,
        'startup_runs': len(startups),
        'first_frame_ms': middle(first),
        'first_frame_ms_middle_half': quartiles(first),
        'first_frame_ms_fastest': min(first) if first else None,
        'first_frame_ms_slowest': max(first) if first else None,
        'first_frame_rasterized_ms': middle(each('timeToFirstFrameRasterizedMicros')),
        'framework_init_ms': middle(each('timeToFrameworkInitMicros')),
        'after_framework_init_ms': middle(each('timeAfterFrameworkInitMicros')),
        'first_frame_ms_each': first,
        'journey_runs': len(journeys),
        'frames': frames,
        'frames_each': journeys,
    }


flutter = json.loads(read('flutter.json', '{}'))
device_id = read('device.txt', '')
device = next((d for d in json.loads(read('devices.json', '[]') or '[]') if d.get('id') == device_id), {})
report = {
    'flutter': flutter.get('frameworkVersion'),
    'dart': flutter.get('dartSdkVersion'),
    'device': {'id': device_id, 'name': device.get('name'), 'platform': device.get('targetPlatform'), 'emulator': device.get('emulator')},
    'featherline': side('featherline'),
    'classic': side('classic'),
}
with open(os.path.join(out, 'report.json'), 'w') as file:
    json.dump(report, file, indent=2)


def show(value, unit=''):
    return '—' if value is None else f'{value}{unit}'


def mb(value):
    return None if value is None else round(value / 1024 / 1024, 2)


a, b = report['featherline'], report['classic']


def pair(name, key, unit=''):
    return (name, show(a[key], unit), show(b[key], unit))


def frames(name, key, unit=''):
    return (name, show(a['frames'].get(key), unit), show(b['frames'].get(key), unit))


def span(values):
    return None if not values else f'{values[0]} to {values[1]}'


rows = [
    ('App size, Android arm64 release APK', show(mb(a['apk_bytes']), ' MB'), show(mb(b['apk_bytes']), ' MB')),
    ('App size, iOS Runner.app, unsigned', show(a['ios_app_kb'] and round(a['ios_app_kb'] / 1024, 2), ' MB'), show(b['ios_app_kb'] and round(b['ios_app_kb'] / 1024, 2), ' MB')),
    pair(f"Start to first frame, median of {a['startup_runs']}", 'first_frame_ms', ' ms'),
    ('   the middle half of the runs', show(span(a['first_frame_ms_middle_half']), ' ms'), show(span(b['first_frame_ms_middle_half']), ' ms')),
    ('   fastest to slowest', f"{show(a['first_frame_ms_fastest'])} to {show(a['first_frame_ms_slowest'], ' ms')}", f"{show(b['first_frame_ms_fastest'])} to {show(b['first_frame_ms_slowest'], ' ms')}"),
    pair('   of which before the app\'s own code runs', 'framework_init_ms', ' ms'),
    pair('   of which the app\'s own code to first frame', 'after_framework_init_ms', ' ms'),
    pair('Start to first frame drawn', 'first_frame_rasterized_ms', ' ms'),
    (f"Journey runs", show(a['journey_runs']), show(b['journey_runs'])),
    frames('Frames, all runs', 'count'),
    frames('Build a frame, average', 'build_average_ms', ' ms'),
    frames('Build a frame, 90th in a hundred', 'build_90th_ms', ' ms'),
    frames('Build a frame, 99th in a hundred', 'build_99th_ms', ' ms'),
    frames('Build a frame, worst of any run', 'build_worst_ms', ' ms'),
    frames('Building, a whole journey', 'build_total_ms', ' ms'),
    frames('Frames built too late for 60 a second, all runs', 'build_missed'),
    frames('Frames built too late for 120 a second, all runs', 'build_over_8ms'),
    frames('Draw a frame, average', 'raster_average_ms', ' ms'),
    frames('Draw a frame, 99th in a hundred', 'raster_99th_ms', ' ms'),
    frames('Draw a frame, worst of any run', 'raster_worst_ms', ' ms'),
    frames('Frames drawn too late for 60 a second, all runs', 'raster_missed'),
    frames('Memory with the list up, before the journey', 'memory_before_mb', ' MB'),
    frames('Memory after the journey', 'memory_after_mb', ' MB'),
    frames('Memory, the most it was', 'memory_most_mb', ' MB'),
]
device_line = f"{report['device']['name'] or device_id}" + (' (an emulator)' if report['device']['emulator'] else '')
print(f"Flutter {report['flutter']}, on {device_line}\n")
print('| | Featherline | Usual stack |')
print('|---|---|---|')
for name, ours, theirs in rows:
    print(f'| {name} | {ours} | {theirs} |')

def kinds(report_side):
    total = {}
    for run in report_side['frames_each']:
        for kind, numbers in run['kinds'].items():
            mine = total.setdefault(kind, {'frames': 0, 'build_total_ms': 0, 'build_worst_ms': 0, 'build_over_8ms': 0, 'draw_over_8ms': 0})
            for key, value in numbers.items():
                mine[key] = max(mine[key], value) if key == 'build_worst_ms' else mine[key] + value
    return total


ours, theirs = kinds(a), kinds(b)
if ours or theirs:
    print('\nWhere the frames were, all runs: frames / building in all / frames too slow for 120 a second (to build + to draw)\n')
    print('| Step | Featherline | Usual stack |')
    print('|---|---|---|')

    def cell(numbers):
        if not numbers:
            return '—'
        return f"{numbers['frames']} / {round(numbers['build_total_ms'])} ms / {numbers['build_over_8ms']} + {numbers['draw_over_8ms']}"

    for kind in ('before', 'down', 'up', 'open', 'back'):
        if kind in ours or kind in theirs:
            print(f'| {kind} | {cell(ours.get(kind))} | {cell(theirs.get(kind))} |')
    for name, report_side in (('Featherline', a), ('Usual stack', b)):
        slow = [(n + 1, f) for n, run in enumerate(report_side['frames_each']) for f in run['slow']]
        if slow:
            print(f'\n{name}: every frame over 8.3 ms (run, step, ms into the step, building, drawing)')
            for run, frame in slow:
                print(f"  run {run}  {frame['step']:<8} +{frame['after_ms']:>5} ms   build {frame['build_ms']:.1f}   draw {frame['draw_ms']:.1f}")

print(f"\nEvery number: {os.path.relpath(os.path.join(out, 'report.json'), root)}")
