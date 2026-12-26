// How loud each sound sits beside the others that a game may swap it
// for, and that no two sounds of a group are nearly the same.
import 'dart:math' as math;

import 'package:sfx_kit/sfx_kit.dart';
import 'package:test/test.dart';

void main() {
  final first = {for (final s in allSfx) s.name: render(s)};
  Iterable<Sfx> group(String g) => allSfx.where((s) => s.group == g);

  test('every thing and every voice has its listed loudness', () {
    expect({
      for (final s in group('thing')) s.tags['event'],
    }, thingLevel.keys.toSet());
    expect({
      for (final s in group('voice')) s.tags['event'],
    }, voiceLevel.keys.toSet());
    expect({
      for (final s in group('scrap')) s.tags['event'],
    }, scrapLevel.keys.toSet());
    for (final s in group('thing')) {
      expect(s.level, thingLevel[s.tags['event']], reason: s.name);
    }
    for (final s in group('voice')) {
      expect(s.level, voiceLevel[s.tags['event']], reason: s.name);
    }
  });

  test('the versions of one thing sit at a like loudness', () {
    final families = <String, List<Rendered>>{};
    for (final t in first.values) {
      final event = t.sfx.tags['event'];
      if (event == null) continue;
      (families['${t.sfx.group} $event'] ??= []).add(t);
    }
    expect(families.length, greaterThan(100));
    for (final e in families.entries) {
      final l = [for (final t in e.value) t.loudness];
      expect(
        l.reduce(math.max) - l.reduce(math.min),
        lessThanOrEqualTo(4),
        reason:
            '${e.key}: ${[for (final t in e.value) '${t.sfx.name} ${t.loudness.toStringAsFixed(1)}']}',
      );
    }
  });

  test('a loop reaches the loudness it is listed at', () {
    for (final t in first.values.where((t) => t.sfx.loop)) {
      final target = groupLoudness[t.sfx.group]! + t.sfx.level;
      expect(t.loudness, closeTo(target, 2.5), reason: t.sfx.name);
    }
  });

  test('quiet things are quieter than loud ones, by a sensible amount', () {
    double loud(String name) => first[name]!.loudness;
    for (final (quiet, louder, from, to) in const [
      ('world_paper', 'battle_explosion', 8.0, 18.0),
      ('thing_page_real', 'battle_explosion_big', 10.0, 20.0),
      ('thing_keyboard_real', 'thing_siren_real_loop', 7.0, 14.0),
      ('thing_clock_tick_real_loop', 'thing_washer_real_loop', 4.0, 12.0),
      ('voice_sigh_human', 'voice_scream_human', 7.0, 14.0),
      ('step_carpet', 'step_metal_run', 3.0, 9.0),
      ('body_cloth', 'battle_hit_flesh', 8.0, 18.0),
      ('kit_gameboy_door', 'kit_gameboy_critical', 4.0, 12.0),
      ('ui_move', 'ui_level_up', 1.0, 10.0),
      ('scrap_bolt_ping', 'scrap_collapse_big_giant', 6.0, 14.0),
      ('scrap_step_small_tin', 'scrap_step_big_plate', 3.0, 10.0),
    ]) {
      expect(
        loud(louder) - loud(quiet),
        inInclusiveRange(from, to),
        reason: '$quiet under $louder',
      );
    }
  });

  test('no two sounds of a group are nearly the same', () {
    for (final g in groupLoudness.keys) {
      final l = [
        for (final s in group(g)) (s.name, Print(first[s.name]!.channels[0])),
      ];
      for (var i = 0; i < l.length; i++) {
        for (var j = i + 1; j < l.length; j++) {
          expect(
            l[i].$2.unlike(l[j].$2),
            greaterThan(2.5),
            reason: '${l[i].$1} and ${l[j].$1} are nearly the same',
          );
        }
      }
    }
  });
}
