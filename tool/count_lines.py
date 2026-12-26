#!/usr/bin/env python3
"""Counts the code of the two sides of examples/compare.

A line counts when it is not blank and not only a comment. Run from the
repository root: python3 tool/count_lines.py
"""
import os, re, sys

def count(path):
    n = 0
    for line in open(path, encoding='utf-8'):
        s = line.strip()
        if s and not s.startswith('//'):
            n += 1
    return n

def side(root, sub, skip=()):
    rows = []
    for d, _, files in sorted(os.walk(os.path.join(root, sub))):
        for f in sorted(files):
            if f.endswith('.dart') and f not in skip:
                p = os.path.join(d, f)
                rows.append((os.path.relpath(p, root), count(p)))
    return rows

def deps(root):
    text = open(os.path.join(root, 'pubspec.yaml')).read()
    block = text.split('dependencies:', 1)[1].split('dev_dependencies:', 1)[0]
    return [m for m in re.findall(r'^  ([a-z_]+):', block, re.M) if m != 'flutter']

base = 'examples/compare'
for name, skip in (('featherline', ('samples.dart',)), ('classic', ())):
    root = os.path.join(base, name)
    lib = side(root, 'lib', skip)
    print(f'== {name}')
    for path, n in lib:
        print(f'  {n:4}  {path}')
    print(f'  {sum(n for _, n in lib):4}  app code in {len(lib)} files')
    extra = [r for r in side(root, 'lib') if os.path.basename(r[0]) in skip]
    for path, n in extra:
        print(f'  {n:4}  {path} (sample data for examples; the other side keeps its fake in test/)')
    tests = side(root, 'test')
    print(f'  {sum(n for _, n in tests):4}  test code in {len(tests)} files')
    print(f'  packages: {", ".join(deps(root))}')
