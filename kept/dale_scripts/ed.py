import re
def sub(s,a,b,n=1):
    assert a in s, a[:80]
    return s.replace(a,b,n) if n else s.replace(a,b)
p='lib/src/ui/hud_view.dart';s=open(p).read()
a=s.index("    return hudPlan(kit.style"); b=s.index("  @override\n  void didUpdateWidget(HudView")
s=s[:a]+"""    return hudPlan(
      kit.style,
      (id) => kit.maybe(id)?.file,
      (id, frame) => _inkOf(kit.piece(id), frame),
      laps: widget.course != null,
    );
  }

  /// What of a piece is seen: its picture, what lights up in it, and what
  /// the game writes on it.
  static Rect _inkOf(KitPiece p, String? frame) {
    final i = frame == null
        ? 0
        : p.file.frame(frame) ?? p.file.frame('${frame}_back') ?? 0;
    var ink = p.ink(i);
    if (p.file.gauge?.bar ?? false) ink = ink.expandToInclude(p.ink(1));
    for (final s in p.file.slots) {
      final (x, y, w, h) = s.rect;
      ink = ink.expandToInclude(Rect.fromLTWH(x, y, w, h));
    }
    return ink;
  }

"""+s[b:]
open(p,'w').write(s)

p='lib/src/ui/hud_layout.dart';s=open(p).read()
s=sub(s,"""  final lines = [
    for (final l in style.layout)
      if (l.show) l,
  ];
""","""  final all = [
    for (final l in style.layout)
      if (l.show) l,
  ];
  final hasSpeedo = all.any((l) => l.kind == 'speedo');
  bool used(HudLine l) => switch (l.kind) {
    'tacho' => !hasSpeedo,
    'speedo' || 'speed_digital' || 'boost' => true,
    'time' => laps && const [null, 'time', 'lap', 'best'].contains(l.frame),
    _ => laps && hudKindsKnown.contains(l.kind),
  };
  // What is left in a corner moves up into it.
  HudLine closed(HudLine l) {
    final corner = all.where((o) => o.anchor == l.anchor);
    double gap(double Function(HudLine) edge, bool low, bool high) {
      if (!low && !high) return 0;
      double most(Iterable<HudLine> of) =>
          of.map(edge).reduce(low ? math.min : math.max);
      return most(corner) - most(corner.where(used));
    }

    return l.copyWith(
      dx: l.dx + gap((o) => o.dx, l.left, l.right),
      dy: l.dy + gap((o) => o.dy, l.top, l.bottom),
    );
  }

  final lines = [for (final l in all.where(used)) closed(l)];
""")
s=sub(s,"  final hasSpeedo = lines.any((l) => l.kind == 'speedo');\n","")
s=sub(s,"(l.kind != 'tacho' || hasSpeedo)","l.kind != 'tacho'")
s=sub(s,"    if (!hudKindsKnown.contains(l.kind)) continue;\n","")
s=s.replace(" when laps:",":")
open(p,'w').write(s)
p='lib/src/exports/ui_export.dart';s=open(p).read()
s=sub(s,"    String? id,\n    double? dy,","    String? id,\n    double? dx,\n    double? dy,")
s=sub(s,"    dx: dx,\n    dy: dy ?? this.dy,","    dx: dx ?? this.dx,\n    dy: dy ?? this.dy,")
open(p,'w').write(s)

p='lib/src/game/drive_page.dart';s=open(p).read()
s=sub(s,"""    (_touchKey.currentContext as Element?)?.visitChildren(look);
""","""    (_touchKey.currentContext as Element?)?.visitChildren(look);
    // (The pedals are one place: nothing goes between them.)
    if (found.length > 2) {
      final pedals = found.skip(1).reduce((a, b) => a.expandToInclude(b));
      found
        ..length = 1
        ..add(pedals);
    }
""")
open(p,'w').write(s)

p='lib/src/game/car_stage.dart';s=open(p).read()
s=sub(s,"      skyHorizon: kit.piece('button').middles[0],","      skyHorizon: Color.lerp(Color(kit.panel), Color(kit.rim), 0.75)!\n          .toARGB32(),")
s=sub(s,"1.0 / up * 1.25","1.0 / up * 1.02")
open(p,'w').write(s)

p='lib/src/game/pick_page.dart';s=open(p).read()
s=sub(s,"""      child: Row(
        children: [
          Expanded(
            child: KitButton(
              text: 'A car""","""      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: KitButton(
              text: 'A car""")
s=sub(s,"""              title: true,
              onTap: go,""","""              title: true,
              prompt: const KitPrompt(PromptFor.start, label: 'Start'),
              onTap: go,""")
a=s.index("        const Expanded(\n          child: Align("); b=s.index("        KitRoundButton(")
s=s[:a]+"""        const Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: KitPrompt(PromptFor.pick, label: 'Pick'),
          ),
        ),
        SizedBox(width: 8 * dot),
"""+s[b:]
s=sub(s,"              foregroundColor: Color(kit.inkOn(kit.panel)),","              foregroundColor: Color(kit.inkOn(kit.panel)),\n              iconSize: 20 * dot,")
s=sub(s,"    final foot = SizedBox(\n      height: 40 * dot,","    Widget foot(double high) => SizedBox(\n      height: high * dot,")
a=s.index("          builder: (context, box) {\n            final w = box")
s=s[:a]+"""          builder: (context, box) {
            final w = box.maxWidth / dot, h = box.maxHeight / dot;
            final bar = h < 400 ? 34.0 : 40.0;
            final middle = h - 34 - bar - 10;
            final beside = w >= 560 && w > h * 1.25;
            // One under the other: the lists take what they need, the car
            // the rest (at least a quarter).
            final need = math.min(
              middle * 0.75,
              _need(w - 20, c.cars.length, areas.length, h > w ? 40 : 26),
            );
            return Column(
              children: [
                SizedBox(height: 34 * dot, child: head),
                SizedBox(height: 5 * dot),
                Expanded(
                  child: beside
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: stage),
                            SizedBox(width: 6 * dot),
                            SizedBox(
                              width: w * 0.56 * dot,
                              child: lists(w * 0.56 - 20, middle),
                            ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: stage),
                            SizedBox(height: 4 * dot),
                            SizedBox(
                              height: need * dot,
                              child: lists(w - 20, need),
                            ),
                          ],
                        ),
                ),
                SizedBox(height: 5 * dot),
                foot(bar),
              ],
            );
          },
        ),
      ),
    );
  }

  static int _across(double wide) => wide >= 330 ? 3 : 2;

  /// How high the two lists are in a window [wide] dots wide, [high] dots
  /// a row (with their titles and the room round them).
  static double _need(double wide, int cars, int places, double high) {
    final n = _across(wide);
    return ((cars + n - 1) ~/ n + (places + n - 1) ~/ n) * high + _listsFixed;
  }

  static const _listsFixed = 64.0;
}
"""
s=sub(s,"      final across = wide >= 330 ? 3 : 2;\n      int rows(int n) => (n + across - 1) ~/ across;\n      final n = rows(c.cars.length) + rows(areas.length);\n","      final across = _across(wide);\n      final n =\n          _need(wide, c.cars.length, areas.length, 1) - _listsFixed;\n")
s=sub(s,"((tall - 28 - 40) / n).clamp(26.0, 40.0)","((tall - _listsFixed) / n).clamp(26.0, 48.0)")
s=sub(s,"            alignment: Alignment.bottomCenter,","            alignment: Alignment.bottomLeft,")
s=sub(s,"library;\n","library;\n\nimport 'dart:math' as math;\n")
open(p,'w').write(s)

p='tool/ui_shot_test.dart';s=open(p).read()
s=sub(s,"""        for (final (shot, touch) in""","""        MockStreamHandlerEventSink? stick;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockStreamHandler(
              AndroidPad.channel,
              MockStreamHandler.inline(onListen: (_, to) => stick = to),
            );
        for (final (shot, touch) in""")
s=sub(s,"android: false,","android: true,")
s=sub(s,"""          page.session = s;
""","""          page.session = s;
          if (!touch) stick!.success([0.0, 0.0, 0.0, 0.0, 0.0, 0.4, 0.0, 0.0]);
""")
s=sub(s,"""            page.pause();
""","""            FocusManager.instance.highlightStrategy =
                FocusHighlightStrategy.alwaysTraditional;
            page.pause();
""")
s=sub(s,"import 'package:test_track/src/game/drive_page.dart';","import 'package:test_track/src/game/android_pad.dart';\nimport 'package:test_track/src/game/drive_page.dart';")
open(p,'w').write(s)
