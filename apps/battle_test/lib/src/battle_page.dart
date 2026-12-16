/// The battle screen: the 3D field through the directed camera, the
/// panels over it, and the controls (keyboard, controller, touch).
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';

import 'battle.dart';
import 'director.dart';
import 'effects.dart';
import 'field.dart';
import 'hud.dart';
import 'look.dart';
import 'portraits.dart';
import 'show.dart';

enum Phase { loading, intro, command, target, acting, end }

/// Everything a fight needs, built: for tests, ready made.
class BattleKit {
  BattleKit(this.field, this.fx, this.portraits);
  final BattleField field;
  final Map<String, Flipbook> fx;
  final Map<String, ui.Image> portraits;

  static Future<BattleKit> build({bool inline = false}) async {
    await loadFonts();
    final field = await BattleField.build(inline: inline);
    final fx = await loadEffects(inline: inline);
    final portraits = await renderPortraits(field);
    return BattleKit(field, fx, portraits);
  }
}

class BattlePage extends StatefulWidget {
  const BattlePage({super.key, this.kit, this.seed, this.view = true});

  /// For tests: everything built.
  final BattleKit? kit;
  final int? seed;

  /// False (review pictures): no 3D view; the panels alone over
  /// nothing, and [BattlePageState.frame] is called by the test, which
  /// draws the 3D itself.
  final bool view;

  @override
  State<BattlePage> createState() => BattlePageState();
}

class BattlePageState extends State<BattlePage> {
  BattleKit? _kit;
  String? _error;
  late Battle battle;
  Director? _director;
  Show? show;
  Phase phase = Phase.loading;
  final _gpu = GpuRenderer();
  final _tick = ValueNotifier<int>(0);
  double _clock = 0;

  /// The command under the cursor, and the target picked.
  int cursor = 0;
  int _targetIndex = 0;
  List<Fighter> _targets = const [];
  Fighter? _lastFoe;

  /// A pause between turns (seconds) before the next one starts.
  double _wait = 0;

  /// The fighter shown in the target panel after it was hit.
  Fighter? _shownTarget;
  double _shownTargetFor = 0;

  bool _touched = false;
  PadButton? _lastPad;
  int _lastPadAt = 0;

  static const _options = RenderOptions.clean;

  @override
  void initState() {
    super.initState();
    unawaited(
      GpuRenderer.prepare().then((_) => mounted ? setState(() {}) : null),
    );
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final kit = widget.kit ?? await BattleKit.build();
      if (!mounted) {
        if (widget.kit == null) kit.field.dispose();
        return;
      }
      setState(() {
        _kit = kit;
        _start();
      });
    } catch (e, st) {
      FlutterError.reportError(FlutterErrorDetails(exception: e, stack: st));
      if (mounted) setState(() => _error = '$e');
    }
  }

  /// A new fight on the same field.
  void _start() {
    final kit = _kit!;
    battle = demoBattle(
      seed: widget.seed ?? DateTime.now().millisecondsSinceEpoch,
    );
    final field = kit.field;
    field.down.clear();
    for (final a in field.actors.values) {
      a.place(a.home, a.homeYaw);
      a.setFace(null);
      a.play(Act.idle, fade: 0);
    }
    _director = Director(field, seed: widget.seed ?? 7);
    show = Show(battle, field, _director!, kit.fx)..intro();
    phase = Phase.intro;
    _wait = 0;
    _lastFoe = null;
    _shownTarget = null;
  }

  @override
  void dispose() {
    _tick.dispose();
    _gpu.dispose();
    if (widget.kit == null) _kit?.field.dispose();
    super.dispose();
  }

  /// One frame of the fight: the show plays; when it is done the next
  /// turn starts.
  void frame(double dt) {
    final s = show;
    if (s == null) return;
    _clock += dt;
    // (The view has moved the camera already.)
    s.update(dt, camera: !widget.view);
    _shownTargetFor = math.max(0, _shownTargetFor - dt);
    if (phase == Phase.intro || phase == Phase.acting) {
      if (!s.busy) {
        _wait -= dt;
        if (_wait <= 0) _nextTurn();
      }
    }
    _tick.value++;
  }

  void _nextTurn() {
    final s = show!;
    final end = battle.end;
    if (end != null) {
      phase = Phase.end;
      end == BattleEnd.won ? s.victory() : s.defeat();
      setState(() {});
      return;
    }
    final f = battle.current!;
    if (f.side == Side.party) {
      phase = Phase.command;
      cursor = 0;
      field[f.id].play(s.idleOf(f), fade: 0.25);
      s.menu(f);
    } else {
      final out = battle.enemyTurn();
      _perform(out);
    }
    setState(() {});
  }

  BattleField get field => _kit!.field;

  void _perform(Outcome o) {
    show!.perform(o);
    phase = Phase.acting;
    _wait = 0.35;
    if (o.target != null && o.command != Command.defend) {
      _shownTarget = o.target;
      _shownTargetFor = 5;
    }
  }

  // ---- choosing

  void _move(int dy, int dx) {
    switch (phase) {
      case Phase.command:
        setState(() => cursor = (cursor + dy) % Command.values.length);
      case Phase.target:
        final n = _targets.length;
        if (n == 0) return;
        setState(() => _targetIndex = (_targetIndex + dx + dy + n) % n);
        show!.menu(battle.current!, target: _targets[_targetIndex]);
      default:
    }
  }

  void confirm() {
    switch (phase) {
      case Phase.command:
        final c = Command.values[cursor];
        if (!battle.allowed(c)) return;
        if (c == Command.defend) {
          _perform(battle.act(c));
          setState(() {});
          return;
        }
        final a = battle.current!;
        _targets = battle.targetsFor(a, c)
          ..sort((x, y) => field[x.id].home.x.compareTo(field[y.id].home.x));
        // Foes: the one aimed at last; friends: the one hurt most.
        final friendly =
            c == Command.item ||
            (c == Command.skill && a.skill.kind == SkillKind.heal);
        final want = friendly
            ? _targets.reduce(
                (x, y) => x.hp / x.maxHp <= y.hp / y.maxHp ? x : y,
              )
            : (_lastFoe != null && _targets.contains(_lastFoe)
                  ? _lastFoe!
                  : _targets.firstWhere(
                      (t) => t.id == 'spider',
                      orElse: () => _targets.first,
                    ));
        _targetIndex = _targets.indexOf(want);
        phase = Phase.target;
        show!.menu(a, target: want);
        setState(() {});
      case Phase.target:
        final t = _targets[_targetIndex];
        if (t.side == Side.enemy) _lastFoe = t;
        _perform(battle.act(Command.values[cursor], t));
        setState(() {});
      case Phase.end:
        _again();
      default:
    }
  }

  /// The fighter aimed at now (while choosing a target).
  String? get targetId =>
      phase == Phase.target ? _targets[_targetIndex].id : null;

  /// The next target along (as the right arrow).
  void nudgeTarget() => _move(0, 1);

  /// A new fight (for tests).
  void restartForTest() => _again();

  void back() {
    if (phase == Phase.target) {
      phase = Phase.command;
      show!.menu(battle.current!);
      setState(() {});
    }
  }

  void _again() {
    setState(_start);
  }

  /// Taps on the 3D view: aim at the fighter tapped (a second tap on it
  /// confirms).
  void _tapWorld(Offset p, Size size) {
    if (phase != Phase.target) return;
    final cam = _director!.camera;
    var best = -1;
    var bestD = 70.0;
    for (final (i, t) in _targets.indexed) {
      final a = field[t.id];
      final at = project(cam, size, a.pos + Vector3(0, a.middle, 0));
      if (at == null) continue;
      final d = (at.$1 - p).distance;
      if (d < bestD) {
        bestD = d;
        best = i;
      }
    }
    if (best < 0) return;
    if (best == _targetIndex) {
      confirm();
    } else {
      setState(() => _targetIndex = best);
      show!.menu(battle.current!, target: _targets[best]);
    }
  }

  void _pickCommand(int i) {
    if (phase == Phase.target) {
      if (i == cursor) return;
      phase = Phase.command;
    }
    if (phase != Phase.command) return;
    if (cursor == i) {
      confirm();
    } else {
      setState(() => cursor = i);
    }
  }

  KeyEventResult _key(FocusNode _, KeyEvent e) {
    if (e is KeyUpEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.arrowUp || k == LogicalKeyboardKey.keyW) {
      _move(-1, 0);
    } else if (k == LogicalKeyboardKey.arrowDown ||
        k == LogicalKeyboardKey.keyS) {
      _move(1, 0);
    } else if (k == LogicalKeyboardKey.arrowLeft ||
        k == LogicalKeyboardKey.keyA) {
      _move(0, -1);
    } else if (k == LogicalKeyboardKey.arrowRight ||
        k == LogicalKeyboardKey.keyD) {
      _move(0, 1);
    } else if (e is KeyDownEvent &&
        (k == LogicalKeyboardKey.enter ||
            k == LogicalKeyboardKey.space ||
            k == LogicalKeyboardKey.keyZ ||
            k == LogicalKeyboardKey.numpadEnter)) {
      confirm();
    } else if (e is KeyDownEvent &&
        (k == LogicalKeyboardKey.escape ||
            k == LogicalKeyboardKey.backspace ||
            k == LogicalKeyboardKey.keyX)) {
      back();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  void _pad(PadButton b) {
    // (A press can come twice: as a controller reading and as a key.)
    final now = DateTime.now().millisecondsSinceEpoch;
    if (b == _lastPad && now - _lastPadAt < 60) return;
    _lastPad = b;
    _lastPadAt = now;
    switch (b) {
      case PadButton.up:
        _move(-1, 0);
      case PadButton.down:
        _move(1, 0);
      case PadButton.left:
        _move(0, -1);
      case PadButton.right:
        _move(0, 1);
      case PadButton.south || PadButton.start:
        confirm();
      case PadButton.east:
        back();
      default:
    }
  }

  @override
  Widget build(BuildContext context) {
    final kit = _kit;
    return Scaffold(
      backgroundColor: widget.view ? Colors.black : Colors.transparent,
      body: PadListener(
        onButton: _pad,
        child: Focus(
          autofocus: true,
          onKeyEvent: _key,
          child: Listener(
            onPointerDown: (e) {
              if (e.kind == PointerDeviceKind.touch && !_touched) {
                setState(() => _touched = true);
              }
            },
            child: kit == null || show == null
                ? _loading()
                : LayoutBuilder(
                    builder: (context, box) => _screen(box.biggest),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _loading() => Center(
    child: _error != null
        ? Text(
            'Could not load: $_error',
            style: const TextStyle(color: Colors.white),
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(height: 14),
              Text(
                'Getting the fight ready',
                style: _fontsReady ? dialog(1, color: Hue.dim) : null,
              ),
            ],
          ),
  );

  bool get _fontsReady => _kit != null;

  /// The scale of the panels: 1 on a phone held sideways, up to 2 on a
  /// big window.
  double _unit(Size s) {
    final u = math.min(s.height / 360, s.width / 640);
    return (u * 2).floorToDouble().clamp(2.0, 5.0) / 2;
  }

  /// The screen's width (for the panels on a small one).
  double _width = 800;

  Widget _screen(Size size) {
    _width = size.width - 16;
    final u = _unit(size);
    final s = show!;
    final cam = _director!.camera;
    return Stack(
      children: [
        if (widget.view)
          Positioned.fill(
            child: Viewport3D(
              scene: field.scene,
              rig: _director!,
              options: _options,
              renderer: _gpu,
              joystick: false,
              onFrame: frame,
              onTap: _tapWorld,
            ),
          ),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: WorldPainter(
                show: s,
                camera: cam,
                u: u,
                repaint: _tick,
                clock: () => _clock,
                target: () =>
                    phase == Phase.target ? _targets[_targetIndex] : null,
                targetHp: s.hpOf,
              ),
            ),
          ),
        ),
        // Darker at the top and bottom, so the panels read.
        _vignette(),
        Positioned.fill(
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.all(8 * u),
              child: ValueListenableBuilder(
                valueListenable: _tick,
                builder: (context, _, _) => _panels(u),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _vignette() => Positioned.fill(
    child: IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: const [
              Color(0x66000000),
              Color(0x00000000),
              Color(0x00000000),
              Color(0x80000000),
            ],
            stops: const [0, 0.18, 0.62, 1],
          ),
        ),
      ),
    ),
  );

  double get _pulse => 0.5 + 0.5 * math.sin(_clock * 5);

  Widget _panels(double u) {
    final s = show!;
    final cur = battle.current;
    final choosing = phase == Phase.command || phase == Phase.target;
    final target = phase == Phase.target
        ? _targets[_targetIndex]
        : (_shownTargetFor > 0 ? _shownTarget : null);
    return Stack(
      children: [
        // Round (top left).
        Positioned(
          left: 0,
          top: 0,
          child: Band(
            slant: 8 * u,
            accent: Hue.gold,
            padding: EdgeInsets.fromLTRB(12 * u, 4 * u, 26 * u, 4 * u),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('Round', style: dialog(u, color: Hue.dim)),
                SizedBox(width: 6 * u),
                Text('${battle.round}', style: arcade(u, cells: 2)),
              ],
            ),
          ),
        ),
        // The action's name (top middle).
        if (s.label != null)
          Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: EdgeInsets.only(top: 22 * u),
              child: Band(
                slant: 10 * u,
                fadeRight: false,
                accent: s.labelSide == Side.party ? Hue.active : Hue.enemy,
                padding: EdgeInsets.fromLTRB(26 * u, 5 * u, 26 * u, 5 * u),
                child: Text(s.label!, style: dialog(u, cells: 2)),
              ),
            ),
          ),
        // Target (top right, left of the turn order).
        if (target != null)
          Positioned(
            right: 46 * u,
            top: 0,
            child: TargetPanel(f: target, hp: s.hpOf(target), u: u),
          ),
        // Turn order (right edge).
        if (phase != Phase.end)
          Positioned(
            right: 0,
            top: 0,
            child: TurnOrder(
              order: battle.upcoming(6),
              portraits: _kit!.portraits,
              u: u,
              pulse: _pulse,
            ),
          ),
        // Commands (bottom left).
        if (choosing && cur != null)
          Positioned(
            left: 0,
            bottom: 0,
            child: CommandMenu(
              actor: cur,
              cursor: cursor,
              allowed: battle.allowed,
              potions: battle.potions,
              u: u,
              pulse: _pulse,
              targeting: phase == Phase.target,
              onPick: _pickCommand,
              width: math.min(196 * u, _width * 0.42),
            ),
          ),
        if (phase == Phase.target && _touched)
          Positioned(
            left: 0,
            bottom: 134 * u,
            child: Row(
              children: [
                _touchButton('OK', confirm, u),
                SizedBox(width: 6 * u),
                _touchButton('Back', back, u),
              ],
            ),
          ),
        // The party (bottom right).
        Positioned(
          right: 0,
          bottom: 0,
          child: SizedBox(
            width: math.min(252 * u, _width * 0.53),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final f in battle.party)
                  Padding(
                    padding: EdgeInsets.only(top: 3 * u),
                    child: PartyRow(
                      f: f,
                      hp: s.hpOf(f),
                      trail: s.trailOf(f),
                      portrait: _kit!.portraits[f.id],
                      u: u,
                      active: choosing && cur == f,
                      pulse: _pulse,
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (phase == Phase.end && !s.busy) _ending(u),
      ],
    );
  }

  Widget _touchButton(String label, VoidCallback onTap, double u) =>
      GestureDetector(
        onTap: onTap,
        child: Band(
          slant: 8 * u,
          glow: 0.4,
          padding: EdgeInsets.fromLTRB(16 * u, 10 * u, 18 * u, 10 * u),
          child: Text(label, style: dialog(u)),
        ),
      );

  Widget _ending(double u) {
    final won = battle.end == BattleEnd.won;
    // (High on the screen: the party stands in the middle.)
    return Align(
      alignment: const Alignment(0, -0.5),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Band(
            slant: 18 * u,
            fadeRight: false,
            accent: won ? Hue.gold : Hue.enemy,
            padding: EdgeInsets.fromLTRB(48 * u, 10 * u, 48 * u, 10 * u),
            child: Text(
              won ? 'Victory' : 'Defeat',
              style: dialog(u, cells: 3, color: won ? Hue.gold : Hue.enemy),
            ),
          ),
          SizedBox(height: 10 * u),
          GestureDetector(
            onTap: _again,
            child: Band(
              slant: 10 * u,
              glow: 0.5 + 0.3 * _pulse,
              padding: EdgeInsets.fromLTRB(20 * u, 6 * u, 24 * u, 6 * u),
              child: Text('Fight again', style: dialog(u)),
            ),
          ),
        ],
      ),
    );
  }
}
