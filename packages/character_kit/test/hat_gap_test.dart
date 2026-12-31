import 'package:character_kit/facet.dart';
import 'package:character_kit/hat_check.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

/// Open by design: the UFO hovers over the head, and a crown's points
/// stand apart.
const _open = {'hat_ufo', 'hat_crown_king'};

/// The most daylight between a hat and the head (head heights square, all
/// of it from the worst side): a hair line at most. Before hats were
/// lined, the wizard's hat showed 0.05.
const _most = 0.004;

const _sizes = [
  ('slim', Proportions(height: 0.94, head: 1.08)),
  ('lean', Proportions(build: 1.15, height: 0.9)),
  ('kid', Proportions()),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final hats = [
    for (final p in FacetParts.inSlot(PartSlot.head))
      if (p is AccessoryPart && p.hatLine != null && !_open.contains(p.id)) p,
  ];

  CharacterDesign wearing(
    String body,
    Proportions sizes,
    String hair,
    String? hat,
  ) => facetBaseDesigns
      .firstWhere((d) => d.body == body)
      .copyWith(
        proportions: sizes,
        hair: hair,
        accessories: {PartSlot.head: ?hat},
      );

  void check(HatView v, String why) {
    final w = v.worst(around: 8, steps: 7);
    expect(w.all, lessThan(_most), reason: '$why: $w');
  }

  test('no daylight between any hat and the head, all round', () {
    expect(hats.length, greaterThan(30));
    for (final (body, sizes) in _sizes) {
      for (final hat in hats) {
        // (Close hair, a braid, big hair whose cap hides the scalp.)
        for (final hair in const ['baldShadow', 'sideBraid', 'afro']) {
          final m = FacetModel.build(
            wearing(body, sizes, hair, hat.id).toSpec(),
          );
          check(HatView.of(m), '${hat.id} over $hair on $body');
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('nor under a brim over any hair', () {
    final (body, sizes) = _sizes.first;
    for (final hair in FacetParts.fitting(PartSlot.hair, body)) {
      final m = FacetModel.build(
        wearing(body, sizes, hair.id, 'hat_wizard').toSpec(),
      );
      check(HatView.of(m), 'hat_wizard over ${hair.id}');
    }
    // (The hair style that comes with a hat of its own.)
    final own = FacetModel.build(
      wearing(body, sizes, 'bucketHat', null).toSpec(),
    );
    check(HatView.of(own), 'bucketHat');
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('nor in the exported .glb', () async {
    final (body, sizes) = _sizes.first;
    for (final hat in hats) {
      final m = FacetModel.build(
        wearing(body, sizes, 'sideBraid', hat.id).toSpec(),
      );
      final file = await loadGltfModel(exportFacetGlb(m), name: hat.id);
      check(HatView.ofExport(m.spec, file.node), '${hat.id}, exported');
    }
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('the check sees a gap: the same hat without its lining', () {
    final (body, sizes) = _sizes.first;
    final m = FacetModel.build(
      wearing(body, sizes, 'sideBraid', 'hat_wizard').toSpec(),
    );
    // (The lining is the last 16 triangles of the hat.)
    final w = HatView.of(m, without: 16).worst(around: 8, steps: 7);
    expect(w.all, greaterThan(0.03));
  });
}
