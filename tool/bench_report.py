#!/usr/bin/env python3
"""Puts what tool/bench.sh measured into a table.

Each line of the file is a side (here, or a version) and the JSON one run
of one screen wrote. For each side and screen the middle of its rounds is
taken; what is counted is the same every round.
"""
import json, sys

path, sides = sys.argv[1], sys.argv[2:]
runs = {}
for line in open(path, encoding='utf-8'):
    side, text = line.split(' ', 1)
    one = json.loads(text)
    runs.setdefault((side, one['screen']), []).append(one)

def middle(values):
    values = sorted(values)
    return values[len(values) // 2]

screens = []
for (side, screen) in runs:
    if screen not in screens:
        screens.append(screen)

def name(side):
    return 'This checkout' if side == 'here' else side

print('## What it costs to build 300 rows\n')
print('Times are from a test run, with Flutter\'s checks on: slower than an app, and only')
print('worth comparing with each other, from this one machine. The counts are exact.\n')
for screen in screens:
    print(f'### {screen.replace("_", " ")}\n')
    print('| | ' + ' | '.join(name(s) for s in sides) + ' |')
    print('|---|' + '---|' * len(sides))
    rows = [
        ('Widgets in the tree (elements)', 'elements', '{:,}'),
        ('Render objects', 'render_objects', '{:,}'),
        ('Building it from nothing', 'first_build_ms', '{:.1f} ms'),
        ('Building every row again', 'rebuild_ms', '{:.1f} ms'),
    ]
    for label, key, form in rows:
        cells = []
        for side in sides:
            got = runs.get((side, screen))
            cells.append(form.format(middle([one[key] for one in got])) if got else 'n/a')
        print(f'| {label} | ' + ' | '.join(cells) + ' |')
    here = runs.get(('here', screen))
    notes = []
    for side in sides[1:]:
        got = runs.get((side, screen))
        if here and got:
            mine = middle([one['rebuild_ms'] for one in here])
            theirs = middle([one['rebuild_ms'] for one in got])
            if theirs > 0:
                notes.append(f'{(mine / theirs - 1) * 100:+.0f}% against {side}')
    if notes:
        print('\nBuilding every row again, this checkout: ' + ', '.join(notes) + '.')
    spread = []
    for side in sides:
        got = runs.get((side, screen))
        if got and len(got) > 1:
            values = sorted(one['rebuild_ms'] for one in got)
            spread.append(f'{name(side)} {values[0]:.1f} to {values[-1]:.1f} ms')
    if spread:
        print('Each side\'s rounds ran from: ' + '; '.join(spread) + '.')
    print()
