// Fit checks for every hair style on the base characters
// (lib/hair_check.dart): fails when a style measures worse than the
// limits below, or the styles all told do.
//
//   flutter test test/hair_fit_test.dart
//   flutter test test/hair_fit_test.dart --dart-define=OUT=C:/some/dir
//
// OUT: also write summary.md there (every style, its worst character).
// ONLY=a,b: just those styles. LIMITS=false: report only.
import 'dart:io';
import 'dart:math' as math;

import 'package:character_kit/hair_check.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = String.fromEnvironment('OUT');
const _only = String.fromEnvironment('ONLY');
const _limits = bool.fromEnvironment('LIMITS', defaultValue: true);

/// What a style should meet (head heights; pixels per 10000 of hair).
const _target = {
  'float': 0.03,
  'rim': 0.02,
  'through': 0.03,
  'clip': 0.05,
  'clipPairs': 6.0,
  'holes': 60.0,
  'inside': 400.0,
  'skin': 3.0,
  'skinFrames': 3.0,
  'over': 150.0,
};

/// Styles still above [_target] after the shared fixes, held to what
/// they measure now until they are reshaped by hand.
const Map<String, Map<String, double>> _known = {
  'boxBraids': {'float': 0.064, 'clip': 0.264},
  'flippedBob': {'clip': 0.257, 'clipPairs': 11.0, 'over': 173.0},
  'mane80s': {'clip': 0.256, 'clipPairs': 22.0},
  'catMane': {'clip': 0.254},
  'pointBob': {'clip': 0.242, 'over': 218.0},
  'victoryRolls': {'clip': 0.218},
  'undercutSweep': {'clip': 0.216},
  'mohawk': {
    'float': 0.053,
    'clip': 0.193,
    'clipPairs': 12.0,
    'skin': 17.1,
    'over': 169.0,
  },
  'drillTails': {'clip': 0.181},
  'sweptUpSpikes': {
    'float': 0.068,
    'clip': 0.178,
    'clipPairs': 16.0,
    'skinFrames': 6.0,
  },
  'locsLong': {'clip': 0.171, 'skinFrames': 7.0},
  'ringlets': {'float': 0.061, 'clip': 0.167},
  'locsGoddess': {'float': 0.044, 'clip': 0.163},
  'spaceBuns': {'clip': 0.161, 'clipPairs': 9.0},
  'spikes': {'clip': 0.156, 'clipPairs': 14.0},
  'spikyPigtails': {'clip': 0.152, 'clipPairs': 23.0},
  'wavyBobLocks': {
    'float': 0.048,
    'clip': 0.147,
    'clipPairs': 14.0,
    'skinFrames': 7.0,
  },
  'slickedBack': {'clip': 0.134, 'skin': 13.1, 'skinFrames': 19.0},
  'pompadour': {'clip': 0.129, 'clipPairs': 9.0},
  'emoFringe': {'clip': 0.115, 'skin': 11.2, 'skinFrames': 18.0},
  'libertySpikes': {'clip': 0.113, 'skin': 10.8},
  'shaggyLayers': {'clip': 0.111},
  'choppyBob': {'clip': 0.097},
  'pigtails': {'clip': 0.096},
  'mullet': {'clip': 0.094},
  'shaggySurfer': {'clip': 0.09},
  'twistsSpiky': {'float': 0.06, 'clip': 0.084},
  'twistsFade': {'float': 0.053, 'clip': 0.077},
  'softSidePart': {'clip': 0.075, 'clipPairs': 9.0},
  'braidAntenna': {'clip': 0.074, 'skinFrames': 7.0},
  // (The same braid without the antenna strand.)
  'sideBraid': {'clip': 0.074, 'skinFrames': 7.0},
  'longWaves': {'clip': 0.071},
  'manBun': {'clip': 0.069},
  'twinDrills': {'clip': 0.063},
  'bob': {'clip': 0.063},
  'sideTail': {'clip': 0.062},
  'spikyLong': {'float': 0.059},
  'curtains90s': {'skin': 5.9, 'skinFrames': 8.0},
  'locsShort': {'float': 0.061},
  'heroSpikes': {'float': 0.045},
  'bigPerm': {'through': 0.086},
  'tomboyCrop': {'skin': 15.1, 'skinFrames': 17.0},
  'choppyPixie': {'float': 0.079},
  'bucketHat': {'float': 0.044, 'over': 545.0},
  'locsHighTop': {'float': 0.06},
  'waves360': {'holes': 67.5, 'skin': 4.3},
  'wildTufts': {'clip': 0.146, 'clipPairs': 14.0, 'holes': 90.1},
};

/// All told: no worse than when last measured.
const Map<String, double> _totalLimits = {
  'float': 1.27,
  'rim': 0.66,
  'through': 0.29,
  'clip': 5.31,
  'clipPairs': 251.31,
  'holes': 914.0,
  // (11396.4 before the three older heads' styles were added to the sum,
  // which is over every style. Their own: thinningTop 237.6, lowBun
  // 193.8, setCurls 0.0; together 143.8 a style. The 68 styles before
  // them: 163.1 a style, the middle one 208.4, the worst 391.1
  // (bucketHat), the target 400. thinningTop is a close crop on the bare
  // head's own shell and measures as its kin do: baldShadow 235.5,
  // buzzCut 223.2. None of the three is flagged.)
  'inside': 11525.3,
  'skin': 116.8,
  'skinFrames': 140.71,
  'over': 3235.91,
  'flagged styles': 46.0,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('hair fit', () {
    final cases = hairFitCases(styles: _only.isEmpty ? null : _only.split(','));
    final checker = HairChecker();
    final watch = Stopwatch()..start();
    final results = [for (final c in cases) checker.check(c)];
    final worst = <String, Map<String, double>>{};
    for (final r in results) {
      final m = worst.putIfAbsent(r.fit.style, () => {});
      for (final e in r.metrics.entries) {
        m[e.key] = math.max(m[e.key] ?? 0, e.value);
      }
    }
    final flagged = <String, List<String>>{};
    for (final e in worst.entries) {
      for (final t in _target.entries) {
        if (e.value[t.key]! > t.value + 5e-4) {
          (flagged[e.key] ??= []).add(
            '${t.key} ${e.value[t.key]!.toStringAsFixed(3)}',
          );
        }
      }
    }
    final totals = {
      for (final k in _target.keys)
        k: worst.values.fold(0.0, (a, m) => a + m[k]!),
      'flagged styles': flagged.length.toDouble(),
    };
    final report = StringBuffer()
      ..writeln(
        '# Hair fit (${cases.length} cases, '
        '${watch.elapsed.inSeconds} s)',
      )
      ..writeln()
      ..writeln(
        'Totals over styles (each its worst character): '
        '${totals.map((k, v) => MapEntry(k, v.toStringAsFixed(2)))}',
      )
      ..writeln()
      ..writeln('## Flagged (${flagged.length})')
      ..writeln();
    for (final e in flagged.entries) {
      report.writeln('- ${e.key}: ${e.value.join(', ')}');
    }
    report
      ..writeln()
      ..writeln('## Worst clips and floats')
      ..writeln();
    for (final r in results) {
      if (r.clip > _target['clip']!) report.writeln('- clip ${r.worstClip}');
      if (r.float > _target['float']!) {
        report.writeln('- float ${r.worstFloat}');
      }
    }
    report
      ..writeln()
      ..writeln(hairFitSummary(results));
    // ignore: avoid_print
    print(report.toString().split('\n## Worst').first);
    if (_out.isNotEmpty) {
      Directory(_out).createSync(recursive: true);
      File('$_out/summary.md').writeAsStringSync(report.toString());
    }
    if (!_limits) return;
    final problems = <String>[];
    for (final e in worst.entries) {
      for (final t in _target.entries) {
        final limit = _known[e.key]?[t.key] ?? t.value;
        final v = e.value[t.key]!;
        if (v > limit + 5e-4) {
          problems.add('${e.key}: ${t.key} ${v.toStringAsFixed(3)} > $limit');
        }
      }
    }
    expect(problems, isEmpty, reason: problems.take(40).join('\n'));
    if (_only.isNotEmpty) return;
    for (final e in _totalLimits.entries) {
      expect(
        totals[e.key]!,
        lessThanOrEqualTo(e.value),
        reason: '${e.key} got worse',
      );
    }
  }, timeout: const Timeout(Duration(minutes: 60)));
}
