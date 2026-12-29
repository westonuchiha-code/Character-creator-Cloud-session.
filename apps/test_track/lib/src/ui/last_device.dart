/// What the player used last: a controller, the keyboard, or a finger or
/// a mouse. The menus show their button prompts for it.
library;

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:pad_input/pad_input.dart' show PadKeys, isGameButtonKey;

enum InputKind { pad, keyboard, pointer }

class LastDevice extends ValueNotifier<InputKind> {
  LastDevice._()
    : super(Platform.isAndroid ? InputKind.pointer : InputKind.keyboard);

  static final LastDevice instance = LastDevice._();

  int _watchers = 0;
  late PadKeys _keys;

  /// Listens to keys and touches while some screen shows prompts.
  /// (Controllers read apart from the keys say so themselves: [used].)
  void watch() {
    if (_watchers++ > 0) return;
    _keys = PadKeys(android: defaultTargetPlatform == TargetPlatform.android);
    HardwareKeyboard.instance.addHandler(_key);
    GestureBinding.instance.pointerRouter.addGlobalRoute(_pointer);
  }

  void unwatch() {
    if (--_watchers > 0) return;
    HardwareKeyboard.instance.removeHandler(_key);
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_pointer);
  }

  void used(InputKind kind) => value = kind;

  bool _key(KeyEvent e) {
    final k = e.logicalKey;
    // (A controller's presses also come as keys: on Android as they are,
    // on Windows as game buttons.)
    value = isGameButtonKey(k) || _keys.buttonFor(k) != null
        ? InputKind.pad
        : InputKind.keyboard;
    return false;
  }

  void _pointer(PointerEvent e) {
    if (e is PointerDownEvent) value = InputKind.pointer;
  }
}
