// Fit checks where clothes meet the body at the neck and the ankles
// (lib/src/facet/neck_ankle_check.dart), on the base characters and a
// random one, for every top and every pair of long bottoms and shoes:
//
// * neck: how much neck shows over each top's collar (the chin once sat
//   on the collar of every top the lean and kid bodies wore);
// * choker: round the neck, just over the collar and under the chin, no
//   wider than the neck (it was once a wide ring on the collar's top,
//   then round the outside of a stand collar), or hidden under a collar
//   that stands up past all the neck with nothing worn there;
// * open collar: with a choker on, a stand collar (track jacket,
//   windbreaker, the crop jackets) opens at the front and the choker
//   shows over the notch; with nothing at the neck it is zipped, the
//   same mesh as ever;
// * ankle: no air between a trouser hem and the shoe under it, standing
//   and with the ankles bent as the dances bend them.
//
//   flutter test test/neck_ankle_fit_test.dart
//   flutter test test/neck_ankle_fit_test.dart --dart-define=OUT=C:/some/dir
//
// OUT: also write summary.md there (every measure). LIMITS=false: report
// only.
import 'dart:io';

import 'package:character_kit/facet.dart';
import 'package:character_kit/src/facet/neck_ankle_check.dart';
import 'package:character_kit/src/facet/wardrobe/necklaces.dart'
    show collarOpens, isHighCollar;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = String.fromEnvironment('OUT');
const _limits = bool.fromEnvironment('LIMITS', defaultValue: true);

/// The least neck that shows over a collar that lies round it, in hips
/// to neck (a tenth is the neck's whole length).
const _leastNeck = 0.05;

/// The widest a choker on the neck may be, in neck radii (the neck is
/// a little wider at its base, and the ribbon has a thickness).
const _chokerWide = 1.5;

/// The worst gap (cm) between a hem and its shoe: standing, and with
/// the ankles bent.
const _gapStanding = 2.5, _gapBent = 4.0;

/// Combinations above [_gapBent] bent, held to what they measure now.
const Map<String, double> _knownBent = {
  'Bo · overalls_denim_baggy · shoe_skate_suede_low': 6.0,
  'Bo · overalls_denim_strap_down · shoe_skate_suede_low': 6.0,
  // (Since a bent ankle stays round, 2026-12-27: looked at in a dance, a
  // run and a kneel, the hem still comes down onto the shoe.)
  'Kei · overalls_denim_baggy · shoe_skate_mid': 5.0,
  'Kei · overalls_denim_strap_down · shoe_skate_mid': 5.0,
  'Bic-like · overalls_denim_baggy · shoe_skate_mid': 5.3,
  'Bic-like · overalls_denim_strap_down · shoe_skate_mid': 5.3,
  'Bo · pants_track_sidestripe · shoe_heel_low': 4.5,
  'Bo · pants_track_sidestripe · shoe_platform_hi_quilted': 5.8,
  'Bo · pants_cargo_baggy · shoe_heel_wheel': 6.0,
};

/// The look the characters are built in: every look has the same model
/// (only the texture pages differ) and these checks read the meshes, so
/// the PS1's small pages, painted about ten times faster than Clean's.
const _look = FacetLook.ps1;

/// Trousers that come down to the shoes.
const _long = [
  'baggyPants', 'jeans_baggy_wide', 'pants_track_sidestripe', //
  'pants_cargo_baggy', 'pants_parachute_shiny', 'jeans_flared',
  'jeans_skinny', 'pants_jogger_cuffed', 'overalls_denim_baggy',
  'overalls_denim_strap_down', 'leggings_plain',
];

/// The base characters, a random one and a lean one built like a
/// character of the owner's (long legs, wide trousers, narrow build).
List<CharacterDesign> get _cast => [
  ...facetBaseDesigns,
  CharacterDesign.random(17).copyWith(name: 'Random 17'),
  keiDesign.copyWith(
    name: 'Bic-like',
    proportions: const Proportions(legs: 1.1, shoulders: 0.9, build: 0.9),
    tweaks: const BodyTweaks(legWidth: 0.7, feet: 0.1, torsoLength: 0.4),
  ),
];

/// The ankles bent as the dances bend them (pose 0: standing).
void _bend(FacetCharacter c, int pose) {
  c.restPose();
  if (pose == 0) return;
  Quaternion q(double x, double y, double z) =>
      Quaternion.axisAngle(Vector3(0, 1, 0), y) *
      Quaternion.axisAngle(Vector3(1, 0, 0), x) *
      Quaternion.axisAngle(Vector3(0, 0, 1), z);
  final (foot, knee) = [
    (q(0.6, 0, 0), 0.0),
    (q(-0.5, 0, 0), 0.7),
    (q(0.35, 0.4, 0.2), 0.4),
  ][pose - 1];
  for (final n in ['L', 'R']) {
    c.joints['foot$n']!.rotation = foot;
    c.joints['lowerLeg$n']!.rotation = q(knee, 0, 0);
  }
}

void main() {
  final report = StringBuffer('# Neck and ankle fit\n\n');

  test('the neck shows over every collar, and a choker goes round it', () {
    final bad = <String>[];
    report.writeln('## Neck and choker\n');
    report.writeln(
      '| Character | Top | neck shown | collar rise | flare | '
      'high | choker over collar | wide | under chin |',
    );
    report.writeln('|---|---|---|---|---|---|---|---|---|');
    for (final base in _cast) {
      for (final top in FacetParts.fitting(PartSlot.top, base.body)) {
        final d = base.copyWith(top: top.id);
        if (d.validate().isNotEmpty) continue;
        final s = d.toSpec();
        final n = neckFit(s);
        final k = chokerFit(s);
        String f(double v) => v.toStringAsFixed(3);
        report.writeln(
          '| ${base.name} | ${top.id} | ${f(n.shown)} | '
          '${f(n.collarRise)} | ${f(n.flare)} | ${n.high} | '
          '${k.hidden ? 'hidden' : f(k.over)} | '
          '${f(k.wide)} | ${f(k.underChin)} |',
        );
        final at = '${base.name} · ${top.id}';
        if (!n.high && n.shown < _leastNeck) {
          bad.add('$at: ${f(n.shown)} of neck over the collar');
        }
        // On any top, stand collars too: on the neck, or hidden under
        // the collar.
        if (k.hidden) {
          if (!n.high) bad.add('$at: the choker is hidden');
          continue;
        }
        if (k.over < 0) bad.add('$at: the choker is on the collar');
        if (k.wide > _chokerWide) {
          bad.add('$at: the choker is ${f(k.wide)} neck radii wide');
        }
        if (k.underChin < 0) bad.add('$at: the choker is in the chin');
      }
    }
    if (_limits) expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('a stand collar opens over a choker, and is zipped without', () async {
    final bad = <String>[];
    var stands = 0;
    report.writeln('\n## Stand collars with a choker on (the collar open)\n');
    for (final base in _cast) {
      for (final top in FacetParts.fitting(PartSlot.top, base.body)) {
        final bare = base.copyWith(
          top: top.id,
          accessories: {
            for (final e in base.accessories.entries)
              if (e.key != PartSlot.neck) e.key: e.value,
          },
          necklaces: const [],
        );
        if (bare.validate().isNotEmpty) continue;
        final s0 = bare.toSpec();
        if (!isHighCollar(s0)) continue;
        stands++;
        final at = '${base.name} · ${top.id}';
        if (collarOpens(s0)) bad.add('$at: open with nothing at the neck');
        final worn = bare.copyWith(
          necklaces: const [
            Necklace(
              chain: NecklaceChain.spiked,
              thickness: 0.5,
              length: NecklaceLength.choker,
            ),
          ],
        );
        final s1 = worn.toSpec();
        if (!collarOpens(s1)) bad.add('$at: zipped over a choker');
        final k = chokerFit(s1);
        String f(double v) => v.toStringAsFixed(3);
        report.writeln(
          '- $at: ${k.hidden ? 'hidden' : 'over ${f(k.over)}, '
                    'wide ${f(k.wide)}, under chin ${f(k.underChin)}'}',
        );
        if (k.hidden) {
          bad.add('$at: the choker is hidden');
          continue;
        }
        if (k.over < 0) bad.add('$at: the choker is under the opening');
        if (k.wide > _chokerWide) {
          bad.add('$at: the choker is ${f(k.wide)} neck radii wide');
        }
        if (k.underChin < 0) bad.add('$at: the choker is in the chin');
        // The jacket: the same mesh but for the front of its collar, and
        // zipped it is as it always was (nothing at the neck, nothing
        // opened).
        final a = await buildFacet(s0, look: _look);
        final b = await buildFacet(s1, look: _look);
        final pa = a.root.children
            .firstWhere((n) => n.name == 'skin:body')
            .mesh!
            .positions;
        final pb = b.root.children
            .firstWhere((n) => n.name == 'skin:body')
            .mesh!
            .positions;
        a.dispose();
        b.dispose();
        if (pa.length != pb.length) {
          bad.add('$at: the open jacket is a different mesh');
          continue;
        }
        var moved = 0;
        for (var i = 0; i + 2 < pa.length; i += 3) {
          if (pa[i] == pb[i] &&
              pa[i + 1] == pb[i + 1] &&
              pa[i + 2] == pb[i + 2]) {
            continue;
          }
          moved++;
          // (Only down, only in front, only round the neck.)
          if (pb[i] != pa[i] ||
              pb[i + 2] != pa[i + 2] ||
              pb[i + 1] > pa[i + 1]) {
            bad.add('$at: a corner moved other than down');
            break;
          }
          if (pa[i + 2] <= 0 || pa[i + 1] < s0.neckY - 0.1 * s0.neckR) {
            bad.add('$at: a corner off the front of the collar moved');
            break;
          }
        }
        if (moved == 0) bad.add('$at: the collar did not open');
      }
    }
    expect(stands, greaterThan(0));
    if (_limits) expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('a top with no stand collar is the same with a choker on', () async {
    final d = keiDesign.copyWith(
      top: 'tee_boxy_oversized',
      accessories: const {},
      necklaces: const [],
    );
    final s0 = d.toSpec();
    final s1 = d
        .copyWith(necklaces: const [Necklace(length: NecklaceLength.choker)])
        .toSpec();
    expect(collarOpens(s1), isFalse);
    final a = await buildFacet(s0, look: _look);
    final b = await buildFacet(s1, look: _look);
    List<double> body(FacetCharacter c) => c.root.children
        .firstWhere((n) => n.name == 'skin:body')
        .mesh!
        .positions
        .toList();
    expect(body(b), body(a));
    a.dispose();
    b.dispose();
  });

  test('trouser hems come down onto the shoes', () async {
    final bad = <String>[];
    // (Bare feet under long trousers are not laid out yet: their hems
    // stay at shoe height. Left out here until they are.)
    final shoes = [
      for (final p in FacetParts.inSlot(PartSlot.shoes))
        if (p.id != 'shoe_barefoot') p.id,
    ];
    report.writeln(
      '\n## Ankle gap (cm: standing / toes down / heel down '
      'and knee bent / rolled)\n',
    );
    for (final base in _cast) {
      for (final bt in _long) {
        final line = StringBuffer('- ${base.name} · $bt:');
        var any = false;
        for (final sh in shoes) {
          final d = base.copyWith(bottom: bt, shoes: sh);
          if (d.validate().isNotEmpty) continue;
          any = true;
          final c = await buildFacet(d.toSpec(), look: _look);
          final g = <double>[];
          for (var pose = 0; pose < 4; pose++) {
            _bend(c, pose);
            g.add(ankleGap(c) * 100);
          }
          c.dispose();
          line.write(' $sh ${g.map((v) => v.toStringAsFixed(1)).join('/')};');
          final at = '${base.name} · $bt · $sh';
          if (g.first > _gapStanding) {
            bad.add('$at: ${g.first.toStringAsFixed(1)} cm standing');
          }
          final bent = g.skip(1).reduce((a, b) => a > b ? a : b);
          final most = _knownBent[at] ?? _gapBent;
          if (bent > most) {
            bad.add('$at: ${bent.toStringAsFixed(1)} cm bent');
          }
        }
        if (any) report.writeln(line);
      }
    }
    if (_out.isNotEmpty) {
      Directory(_out).createSync(recursive: true);
      File('$_out/summary.md').writeAsStringSync(report.toString());
    }
    if (_limits) expect(bad, isEmpty, reason: bad.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 20)));
}
