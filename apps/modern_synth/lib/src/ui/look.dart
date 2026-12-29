// The instrument's own look: colours, type and how values are written.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:synth_engine/synth_engine.dart';

abstract final class Look {
  static const panel = Color(0xFF0F1115);
  static const bar = Color(0xFF14171C);
  static const card = Color(0xFF181B21);
  static const line = Color(0xFF292D36);
  static const well = Color(0xFF0A0B0E);
  static const text = Color(0xFFECE8E0);
  static const dim = Color(0xFF9197A4);
  static const faint = Color(0xFF5C616D);

  // One colour for each part of the instrument.
  static const gold = Color(0xFFF1B85C);
  static const coral = Color(0xFFF27D6B);
  static const mint = Color(0xFF6ED8B2);
  static const violet = Color(0xFFA79BFF);
  static const sky = Color(0xFF61B9F6);
  static const rose = Color(0xFFE98CC2);
  static const pearl = Color(0xFFDAD5C9);

  static const figures = [FontFeature.tabularFigures()];

  static const heading = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.3,
    height: 1.2,
  );
  static const label = TextStyle(
    fontSize: 11,
    height: 1.15,
    color: dim,
    fontWeight: FontWeight.w500,
  );
  static const value = TextStyle(
    fontSize: 11,
    height: 1.25,
    fontWeight: FontWeight.w600,
    fontFeatures: figures,
  );

  static ThemeData theme() {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: gold,
          brightness: Brightness.dark,
        ).copyWith(
          primary: gold,
          onPrimary: const Color(0xFF241A06),
          surface: panel,
          onSurface: text,
          onSurfaceVariant: dim,
          outline: faint,
          outlineVariant: line,
          surfaceContainer: card,
          surfaceContainerHigh: card,
          surfaceContainerHighest: const Color(0xFF20242C),
          surfaceContainerLow: bar,
        );
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: panel,
      dialogTheme: const DialogThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
          side: BorderSide(color: line),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: Color(0xFF262A33),
        contentTextStyle: TextStyle(color: text),
        behavior: SnackBarBehavior.floating,
      ),
      iconTheme: const IconThemeData(color: text, size: 22),
      dividerTheme: const DividerThemeData(color: line, space: 1),
    );
  }
}

/// Where [v] sits on its control, 0 to 1.
double toUnit(Param p, double v) {
  final u = p.log
      ? math.log(v / p.min) / math.log(p.max / p.min)
      : (v - p.min) / (p.max - p.min);
  return u.clamp(0.0, 1.0).toDouble();
}

double fromUnit(Param p, double u) => p.log
    ? p.min * math.pow(p.max / p.min, u).toDouble()
    : p.min + (p.max - p.min) * u;

/// A setting's name in plain words: `ladder_low24` is "Ladder low 24",
/// `1/8t` "1/8 triplet".
String choiceName(String raw) {
  if (lengths.contains(raw)) {
    return raw.replaceFirst('d', ' dotted').replaceFirst('t', ' triplet');
  }
  final s = raw
      .replaceAll('_', ' ')
      .replaceAllMapped(RegExp(r'([a-z])(\d)'), (m) => '${m[1]} ${m[2]}');
  return s[0].toUpperCase() + s.substring(1);
}

/// The value as a person reads it, with its unit.
String showValue(Param p, double v) {
  final c = p.choices;
  if (c != null) return choiceName(c[v.round().clamp(0, c.length - 1)]);
  if (p.id == 'rec.root') return noteName(v.round());
  if (p.name == 'pan' && p.min < 0) {
    final n = (v.abs() * 100).round();
    return n == 0 ? 'Centre' : '${v < 0 ? 'Left' : 'Right'} $n';
  }
  if (p.id == 'rec.stretch') return '\u00d7${v.toStringAsFixed(2)}';
  String signed(int digits) =>
      '${v > 0 && p.min < 0 ? '+' : ''}${v.toStringAsFixed(digits)}';
  if (p.whole) {
    final n = v.round();
    final s = '${n > 0 && p.min < 0 ? '+' : ''}$n';
    return p.unit.isEmpty ? s : '$s ${p.unit}';
  }
  switch (p.unit) {
    case 'Hz':
      if (v >= 1000) return '${(v / 1000).toStringAsFixed(2)} kHz';
      return '${v.toStringAsFixed(v >= 100 ? 0 : (v >= 10 ? 1 : 2))} Hz';
    case 's':
      if (v < 0.9995) return '${(v * 1000).round()} ms';
      return '${v.toStringAsFixed(2)} s';
    case 'dB':
    case 'ct':
      return '${signed(1)} ${p.unit}';
    case '':
      return signed(2);
    default:
      return '${signed(2)} ${p.unit}';
  }
}

/// The plain number a person types for it.
String typedValue(Param p, double v) {
  if (p.whole) return '${v.round()}';
  final s = v.toStringAsFixed(v.abs() >= 100 ? 1 : 3);
  return s.contains('.') ? s.replaceFirst(RegExp(r'\.?0+$'), '') : s;
}
