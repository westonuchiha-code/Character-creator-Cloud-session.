import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:character_kit/facet.dart' show FacetLook;

void main() {
  test('n', () async {
    final kind = MonsterKit.of(
      const String.fromEnvironment('K', defaultValue: 'scorpionCrab'),
    )!;
    final d0 = kind.presets.firstWhere(
      (d) => d.parts['elementSkin'] == 'rockMade',
    );
    final ds = [
      d0,
      if (const String.fromEnvironment('K') == '')
        MonsterKit.repair(
          d0.copyWith(
            parts: {
              ...d0.parts,
              'claws': 'spiny',
              'plates': 'spines',
              'legType': 'spiky',
              'tailTip': 'pincer',
              'elementParts': 'rockGeodes',
            },
          ),
        ),
    ];
    for (final d in ds) buildMonsterModel(d, FacetLook.ps1);
    final info = await Service.getInfo();
    final ws = await WebSocket.connect('${info.serverWebSocketUri}');
    final id = Service.getIsolateId(Isolate.current);
    var n = 0;
    final got = ws
        .map((s) => jsonDecode(s as String) as Map)
        .asBroadcastStream();
    Future<Map> ask(String m, Map p) async {
      final i = '${n++}';
      final f = got.firstWhere((r) => r['id'] == i);
      ws.add(jsonEncode({'jsonrpc': '2.0', 'id': i, 'method': m, 'params': p}));
      return await f;
    }

    await ask('setFlag', {'name': 'profiler', 'value': 'true'});
    await ask('clearCpuSamples', {'isolateId': id});
    final w = Stopwatch()..start();
    for (var i = 0; i < 6; i++) {
      for (final d in ds) buildMonsterModel(d, FacetLook.ps1);
    }
    print('T ms each ${w.elapsedMilliseconds / 6 / ds.length}');
    final r =
        (await ask('getCpuSamples', {
              'isolateId': id,
              'timeOriginMicros': 0,
              'timeExtentMicros': 1 << 52,
            }))['result']
            as Map?;
    final fn = r!['functions'] as List;
    String name(int i) {
      final f = fn[i]['function'] as Map;
      final o = f['owner'];
      return '${o is Map ? o['name'] : ''}.${f['name']}';
    }

    final self = <String, int>{}, inc = <String, int>{};
    final ss = r['samples'] as List;
    for (final s in ss) {
      final st = (s['stack'] as List).cast<int>();
      self.update(name(st.first), (v) => v + 1, ifAbsent: () => 1);
      for (final q in {for (final i in st) name(i)})
        inc.update(q, (v) => v + 1, ifAbsent: () => 1);
    }
    for (final (t, m) in [('SELF', self), ('INCL', inc)]) {
      final l = m.entries.toList()..sort((a, b) => b.value - a.value);
      for (final e
          in l
              .where(
                (e) =>
                    t == "SELF" ||
                    (!e.key.startsWith("_") &&
                            !e.key.contains("dart.") &&
                            !e.key.contains("anonymous") ||
                        e.key.startsWith("._")),
              )
              .take(t == "SELF" ? 22 : 45))
        print(
          'T $t ${(100 * e.value / ss.length).toStringAsFixed(1)} ${e.key}',
        );
    }
    await ws.close();
  }, timeout: Timeout.none);
}
