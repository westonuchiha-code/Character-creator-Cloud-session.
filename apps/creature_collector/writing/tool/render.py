#!/usr/bin/env python3
"""Makes a draft readable: python3 writing/tool/render.py <draft folder> "<title>"
writes writing/<folder's name>.md from its data files. The data files are the
draft; the .md is only for reading."""
import json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
draft = sys.argv[1].rstrip('/')
title = sys.argv[2] if len(sys.argv) > 2 else os.path.basename(draft)


def load(n):
    p = os.path.join(draft, n + '.json')
    return json.load(open(p)) if os.path.exists(p) else None


PLACES = {
    'home_bedroom': 'Your bedroom', 'home_downstairs': 'Your house, downstairs',
    'rival_house': "The rival's house", 'rival_bedroom': "The rival's bedroom",
    'gamer_house': 'The house with the game console',
    'neighbour_house': "The neighbors' house", 'couple_house': "The old couple's house",
    'couple_bedroom': "The old couple's bedroom", 'lab_inside': 'The laboratory',
    'town': 'The first town, outdoors', 'road_1': 'The first road',
    'town_2': 'The second town, outdoors', 'heal_inside': 'The healing house',
    'store_inside': 'The shop', 'ochre_house': 'The ochre house',
    'plum_house': 'The plum house', 'plum_bedroom': 'The plum bedroom',
}
out = [f'# {title}', '',
       'A draft. Nothing here is in the demo until the owner picks.', '']


def pages(v, lead='- '):
    if isinstance(v, str):
        out.append(lead + v)
    else:
        out.append(lead + ' / '.join(v))


w = load('words')
if w:
    out += ['## What people say, in the order it comes up', '']
    for k, v in w.items():
        if k == 'townsfolk':
            out += ['', '### People to talk to', '']
            for who, p in v.items():
                if p['says']:
                    out.append(f'- **{p["name"]}** ({who}): ' + ' / '.join(p['says']))
        elif k == 'wardenWords':
            out += ['', '### Wardens on the first road', '']
            for who, p in v.items():
                out.append(f'- **{p["name"]}**: ' + ' / '.join(p['before']))
                out.append(f'  - Beaten: {p["beaten"]}')
                out.append(f'  - After: ' + ' / '.join(p['after']))
        else:
            out.append(f'**{k}**')
            for line in ([v] if isinstance(v, str) else v):
                out.append('- ' + line)
            out.append('')

t = load('things')
if t:
    out += ['', '## Things you look at', '']
    for place, rows in t.items():
        out += [f'### {PLACES.get(place, place)}', '']
        for name, v in rows.items():
            out.append(f'- *{name}*: ' + ' / '.join(v))
        out.append('')

for n, head in (('monsters', 'Monsters: the journal'), ('moves', 'Moves'),
                ('items', 'Things in the bag')):
    d = load(n)
    if d:
        out += ['', f'## {head}', '']
        for k, r in d.items():
            extra = f' (getting ready: "... {r["charges"]}")' if r.get('charges') else ''
            out.append(f'- **{r["name"]}**: {r["about"]}{extra}')
        out.append('')

life = load('life')
if life:
    out += ['', '## More life', '',
            'What people say as the story goes on (start: before you have a monster; '
            'partner: once you have one; parcel: carrying the parcel; journal: after '
            'the Journal), at night, and when talked to again.', '']

    def walk(v, depth):
        for k, x in v.items():
            if k == 'name':
                continue
            if isinstance(x, dict):
                label = f'{x["name"]} ({k})' if 'name' in x else PLACES.get(k, k)
                out.append(('#' * min(depth, 4)) + ' ' + label if depth <= 4 else f'**{label}**')
                out.append('')
                walk(x, depth + 1)
            elif x and isinstance(x[0], list):
                for i, one in enumerate(x):
                    out.append(f'- *{k}, {i + 1}*: ' + ' / '.join(one))
            else:
                out.append(f'- *{k}*: ' + ' / '.join(x))
        out.append('')

    walk(life, 3)

path = os.path.join(HERE, '..', os.path.basename(draft) + '.md')
open(path, 'w').write('\n'.join(out).replace('\n\n\n', '\n\n') + '\n')
print(os.path.normpath(path))
