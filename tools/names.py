#!/usr/bin/env python3
"""Two branches that use one name for two things merge without a word, pass the linter, and then a whole file fails to load. This reads all scripts and says where a class has something that its parent has already
under the same name, or a function that takes other things than the parent's, and where the game asks a kit something that kit.gd doesn't know: tools/names.py"""
import glob
import os
import re

HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'game')


def read(path):
    t = open(path).read()
    base = re.search(r'^extends\s+"?([^"\n]+?)"?\s*$', t, re.M)
    name = re.search(r'^class_name\s+(\w+)', t, re.M)
    funcs = {}
    for m in re.finditer(r'^(?:static )?func (\w+)\((.*?)\)(?:\s*->\s*([\w\[\], .]+))?:', t, re.M | re.S):
        args, deep, one = [], 0, ''
        for c in m[2] + ',':
            deep += (c in '([{') - (c in ')]}')
            if c == ',' and deep == 0:
                if one.strip():
                    args.append(one.strip())
                one = ''
            else:
                one += c
        kinds = [(re.search(r':\s*([\w\[\].]+)', a.split('=')[0]) or [None, ''])[1] if ':=' not in a else '?' for a in args]
        funcs.setdefault(m[1], []).append((kinds, sum('=' in a for a in args), (m[3] or '').strip(), t[:m.start()].count('\n') + 1))
    plain = {}
    for m in re.finditer(r'^(?:static )?(?:var|const|signal|enum) (\w+)', t, re.M):
        plain.setdefault(m[1], []).append(t[:m.start()].count('\n') + 1)
    return {'path': path, 'extends': base[1] if base else 'RefCounted', 'name': name[1] if name else None, 'funcs': funcs, 'plain': plain, 'text': t}


def main():
    all_ = [read(p) for p in sorted(glob.glob(HERE + '/*.gd') + glob.glob(HERE + '/dev/*.gd'))]
    by = {s['name']: s for s in all_ if s['name']}
    by.update({'res://' + os.path.relpath(s['path'], HERE): s for s in all_})
    bad = []
    for s in all_:
        me = os.path.relpath(s['path'], HERE)
        for n, d in s['funcs'].items():
            if len(d) > 1 or n in s['plain']:
                bad.append('%s:%d  %s is there twice' % (me, d[-1][3], n))
        for n, d in s['plain'].items():
            if len(d) > 1:
                bad.append('%s:%d  %s is there twice' % (me, d[-1], n))
        up = by.get(s['extends'])
        while up:
            of = os.path.basename(up['path'])
            for n, d in s['plain'].items():
                if n in up['plain'] or n in up['funcs']:
                    bad.append('%s:%d  %s: %s has that already' % (me, d[0], n, of))
            for n, d in s['funcs'].items():
                if n in up['plain']:
                    bad.append('%s:%d  %s(): in %s that is a variable' % (me, d[0][3], n, of))
                elif n in up['funcs'] and n != '_init':
                    a, b = d[0], up['funcs'][n][0]
                    if len(a[0]) - a[1] > len(b[0]) or len(a[0]) < len(b[0]) or any(x != y and '?' not in (x, y) and x and y for x, y in zip(a[0], b[0])) or a[2] != b[2] and 'void' in (a[2], b[2]):
                        bad.append('%s:%d  %s(%s) -> %s, but in %s (%s) -> %s' % (me, a[3], n, ', '.join(a[0]), a[2], of, ', '.join(b[0]), b[2]))
            up = by.get(up['extends'])
    kit = by['Kit']
    known = set(kit['funcs']) | set(kit['plain']) | {'queue_free', 'free', 'get', 'has_method', 'add_child', 'name'}
    own = {n for s in all_ if os.path.basename(s['path']).startswith('kit_') or s['name'] in ('Flight', 'FishKit') for n in list(s['funcs']) + list(s['plain'])}
    for s in all_:
        for m in re.finditer(r'\bkit\.(\w+)', s['text']):
            line = s['text'][s['text'].rfind('\n', 0, m.start()) + 1:s['text'].find('\n', m.start())]
            if m[1] not in known and m[1] not in own and m[1] != 'gd' and '#' not in line[:line.find(m[0])]:
                bad.append('%s:%d  kit.%s: kit.gd has nothing of that name' % (os.path.relpath(s['path'], HERE), s['text'][:m.start()].count('\n') + 1, m[1]))
    print('\n'.join(bad))
    print('%d scripts, %d names that clash' % (len(all_), len(bad)))
    return bool(bad)


raise SystemExit(main())
