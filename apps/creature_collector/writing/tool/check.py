#!/usr/bin/env python3
"""Checks a draft against the demo: python3 writing/tool/check.py writing/data/<draft>

- every key the demo has, and no other; the same number of pages where the
  demo says a list page by page; the same speaker before each colon;
- only blanks ({you}, {it}...) the demo fills in at that place;
- every page fits its box: the Dialog font's own letter widths
  (packages/font_kit), the box 280 dots wide as in lib/src/game/hud.dart,
  broken at spaces as the game breaks it, with the longest names put in.
  (Kerning is left out, so this is a little stricter than the game.)
Prints every fault; exit code 1 if there is one."""
import json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
FONT = os.path.join(HERE, '..', '..', '..', '..', 'packages', 'font_kit', 'lib',
                    'src', 'dialog')
CURRENT = os.path.join(HERE, '..', 'data', 'current')
ROOM = 280          # dots across, inside the text box
TALK, FIGHT = 3, 2  # rows: walking about, in a fight
NAME = 'WWWWWWW'    # a name is at most seven letters; W is the widest
ANYWHERE = {'{you}', '{rival}', '{mine}', '{theirs}'}


def advances():
    adv = {' ': 4}
    for f in ('latin.dart', 'latin_extra.dart'):
        src = open(os.path.join(FONT, f)).read()
        for m in re.finditer(
                r"""^\s*r?(?:'((?:[^'\\]|\\.)+)'|"((?:[^"\\]|\\.)+)"):\s*'(\d+):([#./]*)'""",
                src, re.M):
            ch = (m.group(1) or m.group(2)).replace('\\', '') or '\\'
            if len(ch) == 1:
                adv[ch] = max(len(r) for r in m.group(4).split('/')) + 1
    return adv


ADV = advances()
faults = []


def fault(where, what):
    faults.append(f'{where}: {what}')


def wide(text, where):
    w = 0
    for ch in text:
        if ch not in ADV:
            fault(where, f'the font has no {ch!r}')
            w += 7
        else:
            w += ADV[ch]
    return w


def rows(text, where, room=ROOM):
    n, x = 1, 0
    for i, word in enumerate(text.split(' ')):
        w = wide(word, where)
        if w > room:
            fault(where, f'one word is wider than the box: {word}')
        if i and x + 4 + w <= room:
            x += 4 + w
        elif i:
            n, x = n + 1, w
        else:
            x = w
    return n


def filled(text, longest):
    for k, v in longest.items():
        text = text.replace(k, v)
    return text


def page(text, where, most, longest, allowed):
    if not isinstance(text, str) or not text.strip():
        return fault(where, 'empty')
    for b in re.findall(r'\{\w*\}', text):
        if b not in allowed:
            fault(where, f'{b} is not filled in here')
    if text != text.strip() or '  ' in text:
        fault(where, 'stray spaces')
    n = rows(filled(text, longest), where)
    if n > most:
        fault(where, f'{n} rows, room for {most}: {text}')


def speaker(text):
    m = re.match(r"^([^:]{1,24}): ", text)
    return m.group(1) if m else None


def load(d, name):
    try:
        return json.load(open(os.path.join(d, name + '.json')))
    except FileNotFoundError:
        fault(name, 'file missing')
    except json.JSONDecodeError as e:
        fault(name, f'not valid JSON: {e}')


def same_keys(a, b, where):
    for k in a:
        if k not in b:
            fault(where, f'missing: {k}')
    for k in b:
        if k not in a:
            fault(where, f'not in the demo: {k}')
    return [k for k in a if k in b]


# Said in a fight's two-row box.
IN_FIGHT = {'wildComes', 'rivalSendsOut', 'youSendOut', 'youWon', 'youLost',
            'allDown', 'toStorage', 'rivalLost', 'rivalWon'}
# Labels in lists and on plates: one row, no wider than the demo's own.
LABELS = {'readyNames', 'readyRivals', 'hiker', 'jumper', 'takeOut', 'putIn',
          'buys', 'sells', 'leaves', 'inFirst', 'onRoad', 'inSecond'}


def main(draft):
    cur = {n: json.load(open(os.path.join(CURRENT, n + '.json')))
           for n in ('words', 'things', 'items', 'moves', 'monsters')}
    new = {n: load(draft, n) for n in cur}
    if faults:
        return
    kinds = new['monsters']
    longest_kind = max((k['name'] for k in kinds.values()),
                       key=lambda s: wide(s, 'monsters'))
    longest = {'{you}': NAME, '{rival}': NAME, '{mine}': longest_kind,
               '{theirs}': longest_kind, '{it}': longest_kind,
               '{wild}': longest_kind, '{out}': NAME + 'WWW',
               '{much}': '$999,999', '{where}': ''}
    w, c = new['words'], cur['words']
    longest['{where}'] = max((w.get(k, '') for k in ('inFirst', 'onRoad', 'inSecond')), key=len)

    for k in same_keys(c, w, 'words'):
        if k == 'townsfolk':
            for who in same_keys(c[k], w[k], k):
                p = w[k][who]
                if wide(p['name'], who) > 80:
                    fault(f'{k}.{who}', f'name too wide: {p["name"]}')
                if bool(p['says']) != bool(c[k][who]['says']):
                    fault(f'{k}.{who}', 'has lines where the demo has none, or the other way round')
                for i, t in enumerate(p['says']):
                    page(f'{p["name"]}: {t}', f'{k}.{who}[{i}]', TALK, longest, ANYWHERE)
        elif k == 'wardenWords':
            for who in same_keys(c[k], w[k], k):
                p = w[k][who]
                if wide(p['name'], who) > wide('Stone Turner Ollie', who) + 12:
                    fault(f'{k}.{who}', f'name too wide: {p["name"]}')
                for i, t in enumerate(p['before'] + [p['beaten']] + p['after']):
                    page(f'{p["name"]}: {t}', f'{k}.{who}[{i}]',
                         FIGHT if t == p['beaten'] else TALK, longest, ANYWHERE)
        elif k in LABELS:
            a, b = c[k], w[k]
            for x, y in zip(a if isinstance(a, list) else [a], b if isinstance(b, list) else [b]):
                if k in ('readyNames', 'readyRivals'):
                    if not re.fullmatch(r"[A-Za-z]{1,7}", y):
                        fault(k, f'a name is one to seven letters: {y}')
                elif wide(y, k) > max(wide(x, k) + 24, 110) or '{' in y:
                    fault(k, f'label too wide: {y}')
            if isinstance(a, list) and len(a) != len(b):
                fault(k, 'not as many as the demo has')
        else:
            a, b = c[k], w[k]
            if isinstance(a, str) != isinstance(b, str):
                fault(k, 'a single line in the demo, a list here (or the other way round)')
                continue
            la, lb = ([a], [b]) if isinstance(a, str) else (a, b)
            if len(la) != len(lb):
                fault(k, f'{len(lb)} pages, the demo has {len(la)}')
            allowed = ANYWHERE | set(re.findall(r'\{\w*\}', ' '.join(la)))
            for i, t in enumerate(lb):
                if i < len(la) and speaker(la[i]) != speaker(t):
                    fault(f'{k}[{i}]', f'the demo has {speaker(la[i]) or "nobody"} speaking here')
                page(t, f'{k}[{i}]', FIGHT if k in IN_FIGHT else TALK, longest, allowed)

    for place in same_keys(cur['things'], new['things'], 'things'):
        for name in same_keys(cur['things'][place], new['things'][place], place):
            lines = new['things'][place][name]
            if not lines:
                fault(f'{place}.{name}', 'empty')
            for i, t in enumerate(lines):
                page(t, f'things.{place}.{name}[{i}]', TALK, longest, ANYWHERE)

    for what, most_name, most_rows in (('items', 'Strong Move Drink', FIGHT),
                                       ('moves', 'Long Look', FIGHT),
                                       ('monsters', 'Blue Crystal Stinger', TALK)):
        seen = {}
        for k in same_keys(cur[what], new[what], what):
            r = new[what][k]
            name = r.get('name', '')
            if not name or '{' in name:
                fault(f'{what}.{k}', 'no name')
            if what == 'moves':
                # A move's box is narrow: no wider than the demo's widest.
                widest = max(wide(m['name'], what) for m in cur[what].values())
                if wide(name, k) > widest:
                    fault(f'{what}.{k}', f'name too wide: {name}')
            elif wide(name, k) > wide(most_name, k) + 8:
                fault(f'{what}.{k}', f'name too wide: {name}')
            if name in seen:
                fault(f'{what}.{k}', f'same name as {seen[name]}: {name}')
            seen[name] = k
            page(r.get('about', ''), f'{what}.{k}.about', most_rows, longest, set())
            if 'charges' in cur[what][k]:
                if not r.get('charges'):
                    fault(f'{what}.{k}', 'charges missing')
                else:
                    page(f'{longest_kind} {r["charges"]}', f'{what}.{k}.charges', FIGHT, longest, set())
        if what == 'items':
            for k, r in new[what].items():
                t = re.search(r"teaches: '(\w+)'", cur[what].get(k, {}).get('is', ''))
                if t and new['moves'].get(t.group(1), {}).get('name', '') not in r.get('name', ''):
                    fault(f'items.{k}', f'its name should end with the move it teaches: {new["moves"][t.group(1)]["name"]}')

    def texts(v, key=None):
        if isinstance(v, str):
            if key != 'is':
                yield v
        elif isinstance(v, list):
            for x in v:
                yield from texts(x)
        elif isinstance(v, dict):
            for k, x in v.items():
                yield from texts(x, k)

    catching = [new['words']] + [new['items'].get(k, {}) for k in ('ball', 'betterBall', 'bestBall')]
    for bad, why, where in (
            ('colour', 'American spelling', new), ('defence', 'American spelling', new),
            ('paralyse', 'American spelling', new), ('grey', 'American spelling', new),
            ('\u2014', 'no long dashes: the font has none', new),
            ('\u2019', 'straight apostrophes only', new),
            ('trainer', 'say Warden', new), ('Trainer', 'say Warden', new),
            ('ball', 'no balls: say catch without naming a thing', catching),
            ('Ball', 'no balls: say catch without naming a thing', catching)):
        for t in texts(where):
            if bad in t:
                fault('anywhere', f'{why}: {t}')


def life(draft):
    """The extra life (life.json, if the draft has one): every page fits."""
    path = os.path.join(draft, 'life.json')
    if not os.path.exists(path):
        return
    try:
        data = json.load(open(path))
    except json.JSONDecodeError as e:
        return fault('life', f'not valid JSON: {e}')
    longest = {'{you}': NAME, '{rival}': NAME}

    def walk(v, where, says=''):
        if isinstance(v, str):
            page(says + v, where, TALK, longest, {'{you}', '{rival}'})
            for bad in ('\u2014', '\u2019', 'trainer', 'Trainer', 'colour', 'grey'):
                if bad in v:
                    fault(where, f'not allowed: {bad}')
        elif isinstance(v, list):
            for i, x in enumerate(v):
                walk(x, f'{where}[{i}]', says)
        else:
            for k, x in v.items():
                walk(x, f'{where}.{k}', says)

    for who, p in data.get('people', {}).items():
        for k, x in p.items():
            if k != 'name':
                walk(x, f'life.people.{who}.{k}', p['name'] + ': ')
    for k, x in data.items():
        if k != 'people':
            walk(x, f'life.{k}')


if __name__ == '__main__':
    draft = sys.argv[1] if len(sys.argv) > 1 else CURRENT
    life(draft)
    if not (len(sys.argv) > 2 and sys.argv[2] == 'life'):
        main(draft)
    for f in faults:
        print(f)
    print(f'{len(faults)} faults')
    sys.exit(1 if faults else 0)
