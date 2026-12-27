/// Blood worn by a design: which picture ([look], vfx_kit's body blood),
/// its colour, whether it has dried, and how much of it is left ([opacity],
/// 1 all of it, less as it fades away).
class BloodWear {
  const BloodWear(
    this.look, {
    this.colour = 'red',
    this.dried = false,
    this.opacity = 1,
  });
  final String look, colour;
  final bool dried;
  final double opacity;

  static BloodWear? fromJson(Object? j) => j is Map && j['look'] is String
      ? BloodWear(
          j['look'] as String,
          colour: j['colour'] is String ? j['colour'] as String : 'red',
          dried: j['dried'] == true,
          opacity: j['opacity'] is num
              ? (j['opacity'] as num).toDouble().clamp(0.0, 1.0)
              : 1,
        )
      : null;

  Map<String, Object?> toJson() => {
    'look': look,
    'colour': colour,
    if (dried) 'dried': true,
    if (opacity < 1) 'opacity': opacity,
  };

  BloodWear copyWith({
    String? look,
    String? colour,
    bool? dried,
    double? opacity,
  }) => BloodWear(
    look ?? this.look,
    colour: colour ?? this.colour,
    dried: dried ?? this.dried,
    opacity: opacity ?? this.opacity,
  );

  @override
  bool operator ==(Object other) =>
      other is BloodWear &&
      other.look == look &&
      other.colour == colour &&
      other.dried == dried &&
      other.opacity == opacity;

  @override
  int get hashCode => Object.hash(look, colour, dried, opacity);
}
