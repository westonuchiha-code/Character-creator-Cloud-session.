p='tool/street_close_test.dart'; s=open(p).read()
a=s.index("    final hero = s.hero;"); b=s.index("    final rec = ui.PictureRecorder();")
s=s[:a]+'''    // What the player sees at the start, then from behind and before her.
    Future<void> seen() async {
      for (var i = 0; i < 2; i++) {
        final img = await renderer.renderImage(
          s.scene,
          s.camera.camera,
          s.options,
          width: w,
          height: h,
        );
        if (i == 1) {
          final rec = ui.PictureRecorder();
          final c = ui.Canvas(rec)..drawImage(img, ui.Offset.zero, ui.Paint());
          hud.paint(c, ui.Size(w * 1.0, h * 1.0), s, 1);
          shots.add(await rec.endRecording().toImage(w, h));
        }
      }
    }

    final hero = s.hero;
    p.wait(0.4);
    await seen();
    p.wait(1.3);
    await seen();
    p.wait(1.5);
    await seen();
    p.to(27, 58.6);
    await seen();
    // The dogs.
    p
      ..to(41.7, 49.5)
      ..to(41.7, 46.6);
    for (var i = 0; i < 400 && s.run.hits == 0; i++) {
      p.run(0, -1);
    }
    for (var i = 0; i < 4; i++) {
      await shot(hero.x, 0.7, hero.z - 0.6, 1.9, back: 3.2, pitch: -0.15);
      p.wait(0.12);
    }
    p.wait(3);
    // The cat.
    p
      ..to(47, 49.8)
      ..to(59.8, 48.6)
      ..to(59.8, 38);
    final cat = s.cat;
    final before = s.run.hits;
    for (var i = 0; i < 300 && cat.does != CatDoes.leaps; i++) {
      p.to(65.2, 36, seconds: 0.01);
      if (i == 60) await seen();
    }
    for (var i = 0; i < 200 && s.run.hits == before; i++) {
      p.to(65.2, 36, seconds: 0.01);
      if (i == 40) await seen();
    }
    for (var i = 0; i < 6; i++) {
      await shot(hero.x, 0.8, hero.z, 1.2, back: 3, pitch: -0.2);
      p.wait(0.15);
    }
    p.wait(3);
    // The man.
    p
      ..to(65.2, 36)
      ..to(65.7, 27);
    final man = s.man;
    await seen();
    p.to(65.7, 23.5);
    await seen();
    await shot(man.x, 1.1, man.z, 0, back: 2.6);
    await shot(man.x, 1.1, man.z, 1.2, back: 2.6);
    s.again();
    // The van.
    p
      ..wait(0.1)
      ..to(27, 58.6)
      ..to(37.9, 57.4, near: 0.3, stop: () => s.run.hits > 0)
      ..wait(0.05);
    for (var i = 0; i < 200 && s.run.hits == 0; i++) {
      p.wait(0.01);
    }
    for (var i = 0; i < 4; i++) {
      await shot(hero.x, 0.8, hero.z, 1.6, back: 4, pitch: -0.25);
      p.wait(0.15);
    }
'''+s[b:]
s=s.replace("final (s, _) = await","final (s, hud) = await")
open(p,'w').write(s)
