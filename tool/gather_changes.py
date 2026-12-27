#!/usr/bin/env python3
"""Moves the notes in each package's changes/ folder into its CHANGELOG.md.

Run from the repository root at release time: python3 tool/gather_changes.py
The notes go under the first version heading of the changelog, and the
note files are removed.
"""
import glob, os

for folder in sorted(glob.glob('packages/*/changes')):
    notes = sorted(f for f in glob.glob(os.path.join(folder, '*.md')) if not f.endswith('README.md'))
    if not notes:
        continue
    changelog = os.path.join(os.path.dirname(folder), 'CHANGELOG.md')
    text = open(changelog, encoding='utf-8').read()
    head = text.index('\n## ') + 1
    after = text.index('\n', head) + 1
    added = ''.join(open(n, encoding='utf-8').read().rstrip() + '\n' for n in notes)
    rest = text[after:].lstrip('\n')
    # A heading that follows directly (a version with no notes yet) needs a blank line before it.
    gap = '\n' if rest.startswith('#') else ''
    open(changelog, 'w', encoding='utf-8').write(text[:after] + '\n' + added + gap + rest)
    for n in notes:
        os.remove(n)
    print(f'{changelog}: {len(notes)} notes gathered')
