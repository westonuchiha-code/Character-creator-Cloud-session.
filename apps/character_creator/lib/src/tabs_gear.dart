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
/// (a shield) or the left hand (a second sword).
enum _Slot {
  rightHand(WeaponCarry.rightHand),
  leftArm(WeaponCarry.leftForearm),
  leftHand(WeaponCarry.rightHand);

  const _Slot(this.carry);

  /// The kind of weapon that goes there (a left hand takes a sword).
  final WeaponCarry carry;

  WeaponDesign? on(CharacterDesign d) =>
      this == leftHand ? d.leftHand : d.weaponAt(carry);

  CharacterDesign put(CharacterDesign d, WeaponDesign? w) =>
      this == leftHand ? d.withLeftHand(w) : d.withWeapon(carry, w);

  /// Whether [w] may go there (a left hand: swords, not wands).
  bool takes(WeaponDesign w) =>
      w.carry == carry &&
      (this != leftHand || w.weaponTypeOf?.kind == WeaponKind.sword);
}

/// The colourways of the built-in carried at [slot], if one is.
ChoiceRow? _colours(
  TabCtx ctx,
  String label,
  _Slot slot, {
  required String id,
}) {
  final d = ctx.d;
  final on = slot.on(d);
  final t = on?.weaponTypeOf;
  if (on == null || t == null || on.name.isNotEmpty) return null;
  final thumbs = ctx.weaponThumbs;
  return ChoiceRow(
    label,
    [
      for (final c in t.colourways)
        Choice(
          c.label,
          selected: t.colourway(on.colourway).id == c.id,
          swatch: c.main,
          pick: () => ctx.set(slot.put(d, on.copyWith(colourway: c.id))),
          preview: () => ctx.controller.startPreview(
            slot.put(ctx.d, on.copyWith(colourway: c.id)),
          ),
          picture: thumbs == null
              ? null
              : () => WeaponThumb(
                  thumbs: thumbs,
                  design: on.copyWith(colourway: c.id),
                  look: ctx.look,
                ),
        ),
    ],
    id: id,
    endPreview: ctx.controller.endPreview,
  );
}

ChoiceRow _carried(TabCtx ctx, String label, _Slot slot, {required String id}) {
  final d = ctx.d;
  final on = slot.on(d);
  final mine = [
    for (final w in ctx.weapons?.items ?? const <WeaponDesign>[])
      if (slot.takes(w)) w,
  ];
  final options = <(String, WeaponDesign?)>[
    ('Nothing', null),
    for (final w in mine) (w.name, w),
    // (The carried built-in stands in for its design, in its colours.)
    for (final w in builtInWeapons(slot.carry).where(slot.takes))
      if (on != null && on.name.isEmpty && on.type == w.type)
        (on.weaponTypeOf!.label, on)
      else
        (w.weaponTypeOf!.label, w),
  ];
  final thumbs = ctx.weaponThumbs;
  return ChoiceRow(
    label,
    [
      for (final (name, w) in options)
        Choice(
          name,
          selected: on == w,
          pick: () => ctx.set(slot.put(d, w)),
          preview: () => ctx.controller.startPreview(slot.put(ctx.d, w)),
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
                    : WeaponThumb(thumbs: thumbs, design: w, look: ctx.look),
        ),
    ],
    id: id,
    none: on?.label ?? 'Nothing',
    endPreview: ctx.controller.endPreview,
  );
}

List<PageRow> _weapons(TabCtx ctx) => [
  _carried(ctx, 'Right hand', _Slot.rightHand, id: 'rightHand'),
  ?_colours(ctx, 'Sword colours', _Slot.rightHand, id: 'rightColours'),
  _carried(ctx, 'Left arm', _Slot.leftArm, id: 'leftArm'),
  ?_colours(ctx, 'Shield colours', _Slot.leftArm, id: 'leftColours'),
  // (A second sword: two swords. It and a shield take each other's place.)
  _carried(ctx, 'Left hand', _Slot.leftHand, id: 'leftHand'),
  ?_colours(ctx, 'Left sword colours', _Slot.leftHand, id: 'leftHandColours'),
  if (ctx.onLockerWeapon != null)
    ActionRow(
      'From the Asset Locker…',
      icon: Icons.folder_open_outlined,
      id: 'lockerWeapon',
      run: (_) => ctx.onLockerWeapon!(),
    ),
  NoteRow(
    'Make your own in the Weapon Creator (Start menu); its saves show '
    'here. A sword in the left hand makes two swords (no shield with '
    'it). Moves play for what is carried.',
  ),
];
