/// A far backdrop round an outdoor area: what closes the view past its
/// edge, so a road never runs out into empty sky. Silhouettes standing
/// in the haze (build.dart's `area_backdrop` part: unlit, their haze in
/// their colours, darker under a dark sky, their windows and beacons lit
/// at night), on a skirt of ground (or water) from the area's edge out
/// under them. Looks only: nothing to drive on or hit.
library;

/// The kinds of backdrop.
enum AreaBackdrop {
  none('None'),

  /// Two rows of low green hills.
  hills('Far hills'),

  /// Wooded ridges, their tops jagged with trees, higher ridges behind.
  woodedHills('Wooded hills'),

  /// Wooded foothills under far rocky peaks, their tops pale.
  mountains('Mountains'),

  /// A town's roofs and a city's towers behind them, windows lit at
  /// night.
  skyline('City skyline'),

  /// Water out to a harbour: sheds, tanks, ships, dock cranes and
  /// chimneys, a city behind; beacons and windows lit at night.
  harbour('Harbour'),

  /// Low dunes, flat-topped rocks standing far behind them in banded
  /// red stone, higher ones hazy behind those.
  mesas('Desert rocks');

  const AreaBackdrop(this.label);
  final String label;

  static AreaBackdrop byName(Object? v) =>
      values.firstWhere((b) => b.name == v, orElse: () => AreaBackdrop.none);
}
