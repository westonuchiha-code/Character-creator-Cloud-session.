/// A vehicle as the Vehicle Creator makes one: plain data, saved as its
/// own Asset Locker kind ('vehicle').
library;

/// A vehicle's design: a choice per slot ([parts], by slot id: the
/// chassis, the body and every part) and its colours ([colors], opaque
/// ARGB by channel id). What each may hold is listed by [VehicleKit].
/// Any body goes on any chassis.
class VehicleDesign {
  const VehicleDesign({
    this.name = 'Vehicle',
    this.parts = const {},
    this.colors = const {},
  });

  static const kind = 'vehicle';
  static const version = 1;

  final String name;
  final Map<String, String> parts;
  final Map<String, int> colors;

  String get chassis => parts['chassis'] ?? 'kart';
  String get body => parts['body'] ?? 'kart';

  /// The choice in [slot] ([fallback] if none).
  String part(String slot, [String fallback = 'none']) =>
      parts[slot] ?? fallback;

  VehicleDesign copyWith({
    String? name,
    Map<String, String>? parts,
    Map<String, int>? colors,
  }) => VehicleDesign(
    name: name ?? this.name,
    parts: parts ?? this.parts,
    colors: colors ?? this.colors,
  );

  /// This design with [option] in [slot].
  VehicleDesign withPart(String slot, String option) =>
      copyWith(parts: {...parts, slot: option});

  Map<String, Object?> toJson() => {
    'kind': kind,
    'version': version,
    'name': name,
    'parts': parts,
    'colors': colors,
  };

  factory VehicleDesign.fromJson(Object? j) {
    if (j is! Map || j['kind'] != kind) {
      throw const FormatException('Not a vehicle');
    }
    return VehicleDesign(
      name: j['name'] is String ? j['name'] as String : 'Vehicle',
      parts: {
        if (j['parts'] case final Map m)
          for (final e in m.entries)
            if (e.key is String && e.value is String)
              e.key as String: e.value as String,
      },
      colors: {
        if (j['colors'] case final Map m)
          for (final e in m.entries)
            // (A number past counting is no colour.)
            if (e.key is String && e.value is num && (e.value as num).isFinite)
              e.key as String: (e.value as num).toInt(),
      },
    );
  }
}
