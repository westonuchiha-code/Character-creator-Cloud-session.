#!/usr/bin/env python3
"""Writes the demo's own words, as they stand in lib/, to writing/data/current/
in the shape every draft has. Run from anywhere: python3 writing/tool/extract.py
Only reads lib/; never changes it."""
import json, os, re

HERE = os.path.dirname(os.path.abspath(__file__))
LIB = os.path.join(HERE, '..', '..', 'lib', 'src')
OUT = os.path.join(HERE, '..', 'data', 'current')
STR = r"""(?:r?'(?:[^'\\]|\\.)*'|r?"(?:[^"\\]|\\.)*")"""


def un(lit):
    lit = lit.lstrip('r')
    return lit[1:-1].replace("\\'", "'").replace('\\"', '"')


def joined(s):
    return ''.join(un(m.group(0)) for m in re.finditer(STR, s))


def no_comments(src):
    out, i, n = [], 0, len(src)
    while i < n:
        c = src[i]
        if c in '\'"':
            j = i + 1
            while src[j] != c:
                j += 2 if src[j] == '\\' else 1
            out.append(src[i:j + 1]); i = j + 1
        elif src.startswith('//', i):
            while i < n and src[i] != '\n':
                i += 1
        else:
            out.append(c); i += 1
    return ''.join(out)


def split_top(s, sep=','):
    parts, depth, cur, i = [], 0, '', 0
    while i < len(s):
        c = s[i]
        if c in '\'"':
            j = i + 1
            while s[j] != c:
                j += 2 if s[j] == '\\' else 1
            cur += s[i:j + 1]; i = j + 1; continue
        if c in '([{<' and not (c == '<' and depth and False):
            depth += c != '<'
        elif c in ')]}':
            depth -= 1
        if c == sep and depth == 0:
            parts.append(cur); cur = ''
        else:
            cur += c
        i += 1
    if cur.strip():
        parts.append(cur)
    return [p.strip() for p in parts]


def statements(src):
    """Top-level `const ...;` statements."""
    res, i = [], 0
    for m in re.finditer(r'^const ', src, re.M):
        if m.start() < i:
            continue
        j, depth = m.end(), 0
        while True:
            c = src[j]
            if c in '\'"':
                k = j + 1
                while src[k] != c:
                    k += 2 if src[k] == '\\' else 1
                j = k
            elif c in '([{':
                depth += 1
            elif c in ')]}':
                depth -= 1
            elif c == ';' and depth == 0:
                break
            j += 1
        res.append(src[m.end():j]); i = j
    return res


def strings(v):
    v = v.strip()
    if v.startswith('['):
        return [joined(p) for p in split_top(v[1:v.rindex(']')])]
    return joined(v)


def words():
    src = no_comments(open(os.path.join(LIB, 'world', 'words.dart')).read())
    out = {}
    for st in statements(src):
        if st.lstrip().startswith('townsfolk'):
            body = st[st.index('>{') + 2:st.rindex('}')]
            folk = {}
            for row in split_top(body):
                k, v = row.split(':', 1)
                v = v.strip()[1:-1]
                name, lines = split_top(v)[:2]
                folk[joined(k)] = {'name': joined(name), 'says': strings(lines)}
            out['townsfolk'] = folk
        elif st.lstrip().startswith('wardenWords'):
            body = st[st.index('>{') + 2:st.rindex('}')]
            w = {}
            for row in split_top(body):
                k, v = row.split(':', 1)
                rec = {}
                for f in split_top(v.strip()[1:-1]):
                    a, b = f.split(':', 1)
                    rec[a.strip()] = strings(b)
                w[joined(k)] = rec
            out['wardenWords'] = w
        else:
            for part in split_top(st):
                name, v = part.split('=', 1)
                out[name.strip()] = strings(v)
    return out


def things():
    src = no_comments(open(os.path.join(LIB, 'world', 'things.dart')).read())
    st = [s for s in statements(src) if s.lstrip().startswith('things')][0]
    body = st[st.index('>{') + 2:st.rindex('}')]
    out = {}
    for row in split_top(body):
        place, v = row.split(':', 1)
        v = v.strip()
        out[joined(place)] = {}
        for r in split_top(v[1:v.rindex('}')]):
            k, lines = r.split(':', 1)
            out[joined(place)][joined(k)] = strings(lines)
    return out


def rows(path, cls, start):
    src = no_comments(open(os.path.join(LIB, path)).read())
    src = src[src.index(start):]
    res = {}
    for m in re.finditer(r"\n  '(\w+)': " + cls + r"\(", src):
        i = m.end(); depth = 1; j = i
        while depth:
            c = src[j]
            if c in '\'"':
                k = j + 1
                while src[k] != c:
                    k += 2 if src[k] == '\\' else 1
                j = k
            elif c == '(':
                depth += 1
            elif c == ')':
                depth -= 1
            j += 1
        res[m.group(1)] = split_top(src[i:j - 1])
    return res


def named(fields, key):
    for f in fields:
        if f.startswith(key + ':'):
            return joined(f.split(':', 1)[1])
    return None


def flat(fields, drop):
    return ', '.join(re.sub(r'\s+', ' ', f) for f in fields
                     if f.split(':')[0] not in drop)


def main():
    os.makedirs(OUT, exist_ok=True)
    items = {k: {'name': joined(f[0]), 'about': joined(f[1]),
                 'is': flat(f[2:], ())}
             for k, f in rows('battle/team.dart', 'Item', 'const items').items()}
    moves = {}
    for k, f in rows('battle/moves.dart', 'Move', 'const moves').items():
        moves[k] = {'name': joined(f[0]), 'about': named(f, 'about') or ''}
        if named(f, 'charges'):
            moves[k]['charges'] = named(f, 'charges')
        moves[k]['is'] = flat(f[1:], ('about', 'charges'))
    kinds = {}
    for k, f in rows('battle/monsters.dart', 'Kind', 'const kinds').items():
        kinds[k] = {'name': joined(f[0]), 'about': named(f, 'about') or '',
                    'is': flat(f[1:], ('about', 'learns', 'teachable', 'carries',
                                       'hp', 'attack', 'defence', 'speed',
                                       'specialAttack', 'specialDefence',
                                       'catchable', 'worth', 'growth', 'girls',
                                       'fondAtFirst'))}
    for name, data in [('words', words()), ('things', things()),
                       ('items', items), ('moves', moves), ('monsters', kinds)]:
        with open(os.path.join(OUT, name + '.json'), 'w') as f:
            json.dump(data, f, indent=1, ensure_ascii=False)
            f.write('\n')
        print(name, len(data))


main()
