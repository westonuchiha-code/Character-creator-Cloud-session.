def sub(f,a,b):
    s=open(f).read(); assert s.count(a)==1,(f,a[:50],s.count(a)); open(f,'w').write(s.replace(a,b))
g='item_kit/lib/src/glb_export.dart'
sub(g,"""/// [m] as a .glb (pure: run it with `runInBackground`).
""","""/// How see-through [m]'s pieces of [surf] are in a file (1: solid): its
/// own .glb's, and a room's that it stands in.
double itemAlpha(ItemModel m, Surf surf) => switch (surf) {
  Surf.solid => 1,
  // (Frosted: by the cold, or the plastic itself.)
  Surf.body =>
    m.clearBody == null
        ? 1
        : (m.frosted || m.design.part('material') == 'frosted' ? 0.7 : 0.35),
  Surf.liquid => switch (m.clarity) {
    'clear' => 0.45,
    'translucent' => 0.62,
    'cloudy' => 0.88,
    _ => 1,
  },
  Surf.smoke => 0.4,
  Surf.gem => 0.35,
};

/// How the stage draws [m]'s see-through pieces of [surf] (engine3d's
/// Clear), as their material's `extras.clear` says it (null: solid in a
/// file).
Map<String, Object?>? itemClearJson(ItemModel m, Surf surf) {
  final look = itemAlpha(m, surf) < 1 ? itemClear(m, surf) : null;
  return look == null
      ? null
      : {
          'tint': look.tint,
          'cover': look.cover,
          'edge': look.edge,
          'shine': look.shine,
          if (look.glow) 'glow': true,
        };
}

/// [m] as a .glb (pure: run it with `runInBackground`).
""")
sub(g,"""  // (Frosted: by the cold, or the plastic itself.)
  final frosted = m.frosted || m.design.part('material') == 'frosted';
  final alphaOf = <Surf, double>{
    Surf.solid: 1,
    Surf.body: m.clearBody == null ? 1 : (frosted ? 0.7 : 0.35),
    Surf.liquid: switch (m.clarity) {
      'clear' => 0.45,
      'translucent' => 0.62,
      'cloudy' => 0.88,
      _ => 1.0,
    },
    Surf.smoke: 0.4,
    Surf.gem: 0.35,
  };
""","""  final alphaOf = {for (final s in Surf.values) s: itemAlpha(m, s)};
""")
sub(g,"""        // (How the stage draws it: engine3d's Clear.)
        if (alphaOf[s]! < 1 && m.pieces.any((p) => p.surf == s))
          if (itemClear(m, s) case final look?)
            'extras': {
              'clear': {
                'tint': look.tint,
                'cover': look.cover,
                'edge': look.edge,
                'shine': look.shine,
                if (look.glow) 'glow': true,
              },
            },
""","""        if (m.pieces.any((p) => p.surf == s))
          if (itemClearJson(m, s) case final look?) 'extras': {'clear': look},
""")
r='room_kit/lib/src/room_items.dart'
s=open(r).read()
i=s.index("\n/// How see-through each [Surf] of [m] is in a file (1: solid), as the\n")
j=s.index("  Surf.gem => 0.35,\n};\n",i)+len("  Surf.gem => 0.35,\n};\n")
assert j==len(s)
open(r,'w').write(s[:i])
sub(r,"  final lc = liquidClear(m.clarity, glow: m.info.glow);\n","  final body = itemClear(m, Surf.body), lc = itemClear(m, Surf.liquid);\n")
sub(r,"""    Surf.body: m.clearBody == null
        ? solid
        : Surface(
            texture: page,
            lit: false,
            clear: m.clearBody,
            name: 'item body',
          ),
""","""    Surf.body: body == null
        ? solid
        : Surface(texture: page, lit: false, clear: body, name: 'item body'),
""")
sub(r,"      clear: smokeClear,\n","      clear: itemClear(m, Surf.smoke),\n")
sub(r,"      clear: Clear.glass,\n","      clear: itemClear(m, Surf.gem),\n")
x='room_kit/lib/src/glb_export.dart'
sub(x,"import 'package:item_kit/item_kit.dart' show Surf;","import 'package:item_kit/item_kit.dart' show Surf, itemAlpha, itemClearJson;")
sub(x,"""        if (how == Surf.smoke) 'doubleSided': true,
""","""        if (how == Surf.smoke) 'doubleSided': true,
        if (itemClearJson(im, how) case final look?) 'extras': {'clear': look},
""")
