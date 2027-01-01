def ed(p,*rs):
    s=open(p).read()
    for a,b in rs:
        assert s.count(a)==1,(p,s.count(a),a); s=s.replace(a,b)
    open(p,'w').write(s)
A='../../apps/modern_synth/'
import re
p=A+'lib/src/controller.dart'; s=open(p).read()
s=s.replace("(Patch, List<(Audio?, Audio?)>, List<PlayedNote>, double?) a,","(Patch, List<(Audio?, Audio?)>, List<PlayedNote>, double?, int) a,",1)
i=s.index("(Uint8List, Map<String, Object?>) _render("); j=s.index("return (writeWav(out)",i)
b=s[i:j].replace("seconds: loop,","seconds: loop,\n          seed: a.$5,").replace("          notes: a.$3,","          notes: a.$3,\n          seed: a.$5,")
assert b.count('seed')==2,b
s=s[:i]+b+s[j:]
a=s.index("  /// The sound as a WAV, and what it measures. With"); e=s.index("  ));\n",a)+len("  ));\n")
s=s[:a]+"""  /// The sound as a WAV, and what it measures. With [loop], the keys are
  /// held for a loop of that many seconds.
  Future<(Uint8List, Map<String, Object?>)> toWav(
    List<PlayedNote> notes, {
    double? loop,
  }) => _toWav(_patch, notes, loop, 1);

  Future<(Uint8List, Map<String, Object?>)> _toWav(
    Patch p,
    List<PlayedNote> notes,
    double? loop,
    int seed,
  ) => runInBackground(_render, (
    p,
    [for (final r in _recs) (r.$1?.audio, r.$2?.audio)],
    notes,
    loop,
    seed,
  ));

  /// Saves [notes] as WAVs in the Locker: [versions] of them, each a little
  /// different (as far as [apart]), and on every key of [across] in place of
  /// the first note's. Tells [made] about each as it is saved. What they
  /// measure is given back, by their names.
  Future<Map<String, Map<String, Object?>>> saveWavs(
    AssetLocker locker,
    List<PlayedNote> notes, {
    double? loop,
    int versions = 1,
    double apart = 0.4,
    List<int>? across,
    void Function(int done, int of)? made,
  }) async {
    final p = _patch, first = notes.first.key;
    final all = versionsOf(p, versions, apart: apart);
    final keys = across ?? [first], many = keys.length * all.length;
    final out = <String, Map<String, Object?>>{};
    for (final key in keys) {
      for (final (i, v) in all.indexed) {
        made?.call(out.length, many);
        final (wav, report) = await _toWav(
          v.patch,
          [
            for (final n in notes)
              PlayedNote(
                (n.key + key - first).clamp(0, 127),
                n.at,
                n.length,
                n.velocity * v.touch,
              ),
          ],
          loop,
          v.seed,
        );
        final name = [
          p.name,
          if (across != null) noteFileName(key),
          if (versions > 1) '${i + 1}',
        ].join(' ');
        await locker.save(
          type: AssetType.sample,
          name: name,
          bytes: wav,
          extension: 'wav',
          // For a program that gathers the set again.
          extra: many == 1
              ? const {}
              : {
                  'set': p.name,
                  if (across != null) 'key': key,
                  if (versions > 1) 'version': i + 1,
                },
        );
        out[name] = report;
      }
    }
    return out;
  }
"""+s[e:]
open(p,'w').write(s)
p=A+'lib/src/ui/sound_menu.dart'; s=open(p).read()
a=s.index("      final (Uint8List wav, report) = await widget.c.toWav("); b=s.index("    } catch (e) {",a)
s=s[:a]+"""      final made = await widget.c.saveWavs(
        widget.locker,
        _mine
            ? _played
            : [
                for (final n in _chords[_chord]!)
                  if (_key + n < 128)
                    PlayedNote(_key + n, 0, _lengths[_length]),
              ],
        loop: _mine || _loop == 0 ? null : barSeconds(widget.c.patch, _loop),
        versions: _versions,
        apart: _apart,
        across: _mine || !_across ? null : _keys,
        made: (done, of) {
          if (mounted) setState(() => _done = of == 1 ? null : (done, of));
        },
      );
      if (mounted) setState(() => _made = made);
"""+s[b:]
s=s.replace("  Map<String, Object?>? _made;\n","""  Map<String, Map<String, Object?>>? _made;

  static const _many = [1, 3, 5, 8];
  int _versions = 1;
  double _apart = 0.4;

  /// On keys all over the keyboard instead of the one chosen.
  bool _across = false;
  static final _keys = keysAcross(36, 84, 3);

  /// Files saved so far, and how many there will be.
  (int, int)? _done;
""",1)
s=s.replace("      return WavResult(name: widget.c.patch.name, report: made);","""      return made.length == 1
          ? WavResult(name: made.keys.single, report: made.values.single)
          : WavSetResult(name: widget.c.patch.name, reports: made);""",1)
# versions block after the held part
s=s.replace("            else ..._held(),\n","""            else
              ..._held(),
            const SizedBox(height: 14),
            _heading('VERSIONS, FOR A SOUND A GAME REPEATS'),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              children: [
                for (final n in _many)
                  _pick(
                    'versions:$n',
                    n == 1 ? 'Just one' : '$n',
                    _versions == n,
                    () => _versions = n,
                  ),
              ],
            ),
            if (_versions > 1) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                children: [
                  for (final (at, name) in const [
                    (0.2, 'A little apart'),
                    (0.4, 'Apart'),
                    (0.8, 'Far apart'),
                  ])
                    _pick('apart:$at', name, _apart == at, () => _apart = at),
                ],
              ),
            ],
""",1)
s=s.replace("""    const SizedBox(height: 14),
    _heading('A LOOP THAT""","""    const SizedBox(height: 14),
    _heading('ON WHICH KEYS'),
    const SizedBox(height: 4),
    Wrap(
      spacing: 6,
      children: [
        _pick('keys:one', 'This one', !_across, () => _across = false),
        _pick(
          'keys:across',
          'Every third, ${noteName(_keys.first)} to ${noteName(_keys.last)}',
          _across,
          () => _across = true,
        ),
      ],
    ),
    const SizedBox(height: 14),
    _heading('A LOOP THAT""",1)
s=s.replace("Expanded(child: Text('Playing it into the file\\u2026')),","""Expanded(
                      child: Text(
                        switch (_done) {
                          (final done, final of) =>
                            'Playing file ${done + 1} of $of\\u2026',
                          null => 'Playing it into the file\\u2026',
                        },
                      ),
                    ),""",1)
s=s.rstrip()+"""

/// What a set of saved WAVs measures.
class WavSetResult extends StatelessWidget {
  const WavSetResult({super.key, required this.name, required this.reports});

  final String name;
  final Map<String, Map<String, Object?>> reports;

  @override
  Widget build(BuildContext context) {
    num of(Map<String, Object?> r, String k) => r[k] as num? ?? 0;
    final clipped = [
      for (final e in reports.entries)
        if (of(e.value, 'clipped_samples') > 0) e.key,
    ];
    return AlertDialog(
      scrollable: true,
      title: const Text('Saved to the Locker'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${reports.length} files of "$name" are with your samples.'),
            const SizedBox(height: 10),
            for (final e in reports.entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Expanded(child: Text(e.key)),
                    Text(
                      '${e.value['seconds']} s',
                      style: const TextStyle(
                        color: Look.dim,
                        fontFeatures: Look.figures,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            Text(
              clipped.isEmpty
                  ? 'None of them clipped.'
                  : 'Clipped, and will sound harsh: ${clipped.join(', ')}. '
                        'Turn Volume down and save them again.',
              key: const ValueKey('clip'),
              style: TextStyle(
                color: clipped.isEmpty ? Look.mint : Look.coral,
              ),
            ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
"""
open(p,'w').write(s)
ed(A+'test/widget_test.dart',("    final mine = await save(['wav-played']);\n    expect(mine.seconds, lessThan(1.5));\n","""    final mine = await save(['wav-played']);
    expect(mine.seconds, lessThan(1.5));

    // A set: every version is a file of its own that says what it is.
    Future<List<AssetInfo>> files() async =>
        (await tester.runAsync(() => b.services.locker.list()))!;
    final before = (await files()).length;
    await save(['versions:3', 'apart:0.8']);
    final set = [
      for (final a in await files())
        if (a.extra['set'] == b.c.patch.name) a,
    ];
    expect((await files()).length, before + 3);
    expect({for (final a in set) a.extra['version']}, {1, 2, 3});
    expect({for (final a in set) a.name}, {
      for (var i = 1; i < 4; i++) '${b.c.patch.name} $i',
    });
"""))
ed(A+'test/controller_test.dart',("  test('layers: the knobs turn","""  test('a set over the keyboard: a file for each key, at its pitch', () async {
    await c.init();
    await c.open(
      Patch(
        name: 'Tone',
        values: {
          'osc1.wave': 0,
          'voice.drift': 0,
          'amp.release': 0.01,
        },
      ),
    );
    final locker = services.locker;
    final told = <(int, int)>[];
    final got = await c.saveWavs(
      locker,
      const [PlayedNote(60, 0, 0.4)],
      across: const [48, 61, 72],
      made: (done, of) => told.add((done, of)),
    );
    expect(got.keys, ['Tone C3', 'Tone Cs4', 'Tone C5']);
    expect(told, [(0, 3), (1, 3), (2, 3)]);
    for (final a in await locker.list()) {
      final key = a.extra['key'];
      if (key is! int) continue;
      final r = Report.of(readWav((await locker.read(a))!)).toJson();
      expect(
        r['pitch_hz'],
        closeTo(440 * math.pow(2, (key - 69) / 12), 3),
        reason: a.name,
      );
    }
  });

  test('layers: the knobs turn"""))
