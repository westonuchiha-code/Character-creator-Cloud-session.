/// The Gear category: the weapons the character carries in the preview
/// (a sword in the right hand, a shield on the left arm or a second
/// sword in the left hand, never both), from the built-ins, the Weapon
/// Creator's saves or the Asset Locker. Saved with the character; moves
/// play for what is carried (its loadout: gear_moves.dart).
library;

import 'package:character_kit/facet.dart';
import 'package:material_ui/material_ui.dart';

import 'catalog.dart';
import 'render.dart';
import 'rows.dart';
import 'tabs.dart';
import 'weapons/weapon_render.dart';

/// The categories this file adds to the top bar.
final List<Category> gearCategories = [
  Category('gear', 'Gear', Icons.shield_outlined, [
    SubTab('Weapons', Framing.full, _weapons),
  ], Shuffle.all),
];

/// Every built-in weapon carried at [carry]: each design in its first
/// colourway (the Colours row beside it changes that).
List<WeaponDesign> builtInWeapons(WeaponCarry carry) => [
  for (final t in weaponTypes)
    if (t.carry == carry) WeaponDesign(t.id, t.colourways.first.id),
];

/// Where a weapon is carried on the page: the right hand, the left arm
/// (a shield) or the left hand.
enum GearSlot {
  rightHand(WeaponCarry.rightHand),
  leftArm(WeaponCarry.leftForearm),
  leftHand(WeaponCarry.rightHand);

  const GearSlot(this.carry);

  /// The kind of weapon that goes there.
  final WeaponCarry carry;
}

/// A Gear page: what is carried where, and what is there to carry. The
/// Character Creator's and the non-anime one's are both this.
class GearPage {
  const GearPage({
    required this.on,
    required this.put,
    required this.preview,
    required this.endPreview,
    required this.look,
    this.mine = const [],
    this.thumbs,
    this.onLocker,
    this.leftSwordsOnly = false,
  });

  /// What is carried at a place.
  final WeaponDesign? Function(GearSlot) on;

  /// Puts a thing there (null: nothing), for good or to be looked at.
  final void Function(GearSlot, WeaponDesign?) put, preview;
  final VoidCallback endPreview;
  final FacetLook look;

  /// The Weapon Creator's saves.
  final List<WeaponDesign> mine;
  final WeaponThumbs? thumbs;

  /// Picks one from the Asset Locker (null: there is no such row).
  final VoidCallback? onLocker;

  /// Whether the left hand takes swords alone (the anime characters' moves
  /// for two swords), or anything held in a hand.
  final bool leftSwordsOnly;

  /// Whether [w] may go at [slot].
  bool takes(GearSlot slot, WeaponDesign w) =>
      w.carry == slot.carry &&
      (slot != GearSlot.leftHand ||
          !leftSwordsOnly ||
          w.weaponTypeOf?.kind == WeaponKind.sword);
}

/// The rows of [g].
List<PageRow> gearRows(GearPage g) => [
  _carried(g, 'Right hand', GearSlot.rightHand),
  ?_colours(g, GearSlot.rightHand, id: 'rightColours'),
  _carried(g, 'Left arm', GearSlot.leftArm),
  ?_colours(g, GearSlot.leftArm, id: 'leftColours'),
  // (It and a shield take each other's place.)
  _carried(g, 'Left hand', GearSlot.leftHand),
  ?_colours(g, GearSlot.leftHand, id: 'leftHandColours'),
  if (g.onLocker != null)
    ActionRow(
      'From the Asset Locker…',
      icon: Icons.folder_open_outlined,
      id: 'lockerWeapon',
      run: (_) => g.onLocker!(),
    ),
];

/// The colourways of the built-in carried at [slot], if one is.
ChoiceRow? _colours(GearPage g, GearSlot slot, {required String id}) {
  final on = g.on(slot);
  final t = on?.weaponTypeOf;
  if (on == null || t == null || on.name.isNotEmpty) return null;
  final thumbs = g.thumbs;
  final what = switch (t.kind) {
    WeaponKind.shield => 'Shield colours',
    WeaponKind.sword => 'Sword colours',
    WeaponKind.gun => 'Gun colours',
    _ => 'Colours',
  };
  return ChoiceRow(
    slot == GearSlot.leftHand ? 'Left ${what.toLowerCase()}' : what,
    [
      for (final c in t.colourways)
        Choice(
          c.label,
          selected: t.colourway(on.colourway).id == c.id,
          swatch: c.main,
          pick: () => g.put(slot, on.copyWith(colourway: c.id)),
          preview: () => g.preview(slot, on.copyWith(colourway: c.id)),
          picture: thumbs == null
              ? null
              : () => WeaponThumb(
                  thumbs: thumbs,
                  design: on.copyWith(colourway: c.id),
                  look: g.look,
                ),
        ),
    ],
    id: id,
    endPreview: g.endPreview,
  );
}

ChoiceRow _carried(GearPage g, String label, GearSlot slot) {
  final on = g.on(slot);
  final options = <(String, WeaponDesign?)>[
    ('Nothing', null),
    for (final w in g.mine)
      if (g.takes(slot, w)) (w.name, w),
    // (The carried built-in stands in for its design, in its colours.)
    for (final w in builtInWeapons(slot.carry))
      if (g.takes(slot, w))
        if (on != null && on.name.isEmpty && on.type == w.type)
          (on.weaponTypeOf!.label, on)
        else
          (w.weaponTypeOf!.label, w),
  ];
  final thumbs = g.thumbs;
  return ChoiceRow(
    label,
    [
      for (final (name, w) in options)
        Choice(
          name,
          selected: on == w,
          pick: () => g.put(slot, w),
          preview: () => g.preview(slot, w),
          picture: thumbs == null
              ? null
              : () => w == null
                    ? Center(
                        child: Icon(
                          Icons.block,
                          size: 26,
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                      )
                    : WeaponThumb(thumbs: thumbs, design: w, look: g.look),
        ),
    ],
    id: slot.name,
    none: on?.label ?? 'Nothing',
    endPreview: g.endPreview,
  );
}

List<PageRow> _weapons(TabCtx ctx) {
  CharacterDesign put(GearSlot slot, WeaponDesign? w) =>
      slot == GearSlot.leftHand
      ? ctx.d.withLeftHand(w)
      : ctx.d.withWeapon(slot.carry, w);
  return [
    // (Its fit marker, as in the exported file; nothing is refused.)
    for (final w in [ctx.d.rightHand, ctx.d.leftHand])
      if (animeGearNote(w) case final note?) NoteRow(note, warn: true),
    ...gearRows(
      GearPage(
        on: (slot) => slot == GearSlot.leftHand
            ? ctx.d.leftHand
            : ctx.d.weaponAt(slot.carry),
        put: (slot, w) => ctx.set(put(slot, w)),
        preview: (slot, w) => ctx.controller.startPreview(put(slot, w)),
        endPreview: ctx.controller.endPreview,
        look: ctx.look,
        mine: ctx.weapons?.items ?? const [],
        thumbs: ctx.weaponThumbs,
        onLocker: ctx.onLockerWeapon,
        leftSwordsOnly: true,
      ),
    ),
    NoteRow(
      'Make your own in the Weapon Creator (Start menu); its saves show '
      'here. A sword in the left hand makes two swords (no shield with '
      'it). Moves play for what is carried.',
    ),
  ];
}
