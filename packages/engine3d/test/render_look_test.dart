import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the render block carries the PS1 look numbers', () {
    final j = renderLookJson();
    const o = RenderOptions();
    expect(j['preset'], 'ps1');
    expect(j['lowResHeight'], o.lowRes);
    expect(j['wobble'], true);
    expect(j['drawDistance'], o.drawDistance);
    expect(j['textureFilter'], 'nearest');
    final fog = j['fog'] as Map;
    expect(fog['near'], 12);
    expect(fog['far'], 40);
    expect(fog['color'], '#2A3550');
    expect(j['lighting'], 'vertex');
  });

  test('the clean look and a file\'s own filter', () {
    final j = renderLookJson(options: RenderOptions.clean);
    expect(j['preset'], 'clean');
    expect(j['lowResHeight'], 0);
    expect(j['wobble'], false);
    expect(j['textureFilter'], 'linear');
    expect(j['lighting'], 'pixel');
    expect(renderLookJson(nearest: false)['textureFilter'], 'linear');
  });
}
