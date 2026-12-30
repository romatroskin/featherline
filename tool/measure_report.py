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


def side(name):
    startups = [json.load(open(p)) for p in sorted(glob.glob(os.path.join(out, f'{name}-startup-*.json')))]
    frames = json.loads(read(f'{name}-frames.json', '{}')).get('journey', {})
    apk = read(f'{name}-apk-bytes.txt')
    ios = read(f'{name}-ios-kb.txt')

    def median(key):
        values = [s[key] for s in startups if key in s]
        return round(statistics.median(values) / 1000, 1) if values else None

    return {
        'apk_bytes': int(apk) if apk else None,
        'ios_app_kb': int(ios) if ios else None,
        'startup_runs': len(startups),
        'first_frame_ms': median('timeToFirstFrameMicros'),
        'first_frame_rasterized_ms': median('timeToFirstFrameRasterizedMicros'),
        'framework_init_ms': median('timeToFrameworkInitMicros'),
        'first_frame_ms_each': [round(s['timeToFirstFrameMicros'] / 1000, 1) for s in startups if 'timeToFirstFrameMicros' in s],
        'frames': {
            'count': frames.get('frame_count'),
            'build_average_ms': frames.get('average_frame_build_time_millis'),
            'build_90th_ms': frames.get('90th_percentile_frame_build_time_millis'),
            'build_99th_ms': frames.get('99th_percentile_frame_build_time_millis'),
            'build_worst_ms': frames.get('worst_frame_build_time_millis'),
            'build_missed': frames.get('missed_frame_build_budget_count'),
            'raster_average_ms': frames.get('average_frame_rasterizer_time_millis'),
            'raster_90th_ms': frames.get('90th_percentile_frame_rasterizer_time_millis'),
            'raster_99th_ms': frames.get('99th_percentile_frame_rasterizer_time_millis'),
            'raster_worst_ms': frames.get('worst_frame_rasterizer_time_millis'),
            'raster_missed': frames.get('missed_frame_rasterizer_budget_count'),
        },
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
rows = [
    ('App size, Android arm64 release APK', show(mb(a['apk_bytes']), ' MB'), show(mb(b['apk_bytes']), ' MB')),
    ('App size, iOS Runner.app, unsigned', show(a['ios_app_kb'] and round(a['ios_app_kb'] / 1024, 2), ' MB'), show(b['ios_app_kb'] and round(b['ios_app_kb'] / 1024, 2), ' MB')),
    (f"Start to first frame, median of {a['startup_runs']}", show(a['first_frame_ms'], ' ms'), show(b['first_frame_ms'], ' ms')),
    ('Start to first frame drawn', show(a['first_frame_rasterized_ms'], ' ms'), show(b['first_frame_rasterized_ms'], ' ms')),
    ('Frames in the journey', show(a['frames']['count']), show(b['frames']['count'])),
    ('Build a frame, average', show(a['frames']['build_average_ms'], ' ms'), show(b['frames']['build_average_ms'], ' ms')),
    ('Build a frame, 90th in a hundred', show(a['frames']['build_90th_ms'], ' ms'), show(b['frames']['build_90th_ms'], ' ms')),
    ('Build a frame, 99th in a hundred', show(a['frames']['build_99th_ms'], ' ms'), show(b['frames']['build_99th_ms'], ' ms')),
    ('Build a frame, worst', show(a['frames']['build_worst_ms'], ' ms'), show(b['frames']['build_worst_ms'], ' ms')),
    ('Frames built too late', show(a['frames']['build_missed']), show(b['frames']['build_missed'])),
    ('Draw a frame, average', show(a['frames']['raster_average_ms'], ' ms'), show(b['frames']['raster_average_ms'], ' ms')),
    ('Draw a frame, 99th in a hundred', show(a['frames']['raster_99th_ms'], ' ms'), show(b['frames']['raster_99th_ms'], ' ms')),
    ('Frames drawn too late', show(a['frames']['raster_missed']), show(b['frames']['raster_missed'])),
]
device_line = f"{report['device']['name'] or device_id}" + (' (an emulator)' if report['device']['emulator'] else '')
print(f"Flutter {report['flutter']}, on {device_line}\n")
print('| | Featherline | Usual stack |')
print('|---|---|---|')
for name, ours, theirs in rows:
    print(f'| {name} | {ours} | {theirs} |')
print(f"\nEvery number: {os.path.relpath(os.path.join(out, 'report.json'), root)}")
