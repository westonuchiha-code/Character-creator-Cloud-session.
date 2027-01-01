S='/tmp/scratch/keep/'
s=open(S+'zz_t2_test.dart').read()
i=s.index("    for (final id in only.split(','))"); j=s.index("  }, timeout: const Timeout.factor(20));")
s=s[:i]+"""
    const wides = [(ui.Size(720, 450), 1440, 900), (ui.Size(412, 612), 824, 1224)];
    Future<void> shot2(String n) async {
      final (sz, pw, ph) = wides[tallOne ? 1 : 0];
      final bare = await r.renderImage(s.scene, s.camera, worldOptions, width: pw, height: ph);
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec)..drawImage(bare, ui.Offset.zero, ui.Paint()..colorFilter = tinted(s.tint));
      c.scale(ratio);
      HudPainter(hud, () => w.box, () => s.battle, () => s.black, () => s.time, ratio, null, ValueNotifier(0)).paint(c, sz);
      final img = await rec.endRecording().toImage(pw, ph);
      File('$out/$n.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
      final e = s.camera.position;
      print('NN $n you ${w.you.x.toStringAsFixed(1)} ${w.you.z.toStringAsFixed(1)} eye ${e.x.toStringAsFixed(1)} ${e.y.toStringAsFixed(1)} ${e.z.toStringAsFixed(1)} yaw ${s.camera.yaw.toStringAsFixed(2)} pitch ${s.camera.pitch.toStringAsFixed(2)}');
    }
    s.shape(wides[tallOne ? 1 : 0].$1, () => const []);
    if (doors) {
      for (final (id, at) in const [('plum_house','start_0'),('ochre_house','start_0'),('store_inside','start_0'),('heal_inside','start_0'),('plum_bedroom','start_0'),('plum_house','start_1'),('home_downstairs','start_0'),('home_downstairs','start_1'),('home_bedroom','start_0'),('lab_inside','start_0'),('rival_house','start_0'),('rival_bedroom','start_0'),('gamer_house','start_0'),('neighbour_house','start_0'),('couple_house','start_0'),('couple_bedroom','start_0')]) {
        if (w.places[id]?.spot(at) == null) { print('NN no $id $at'); continue; }
        w..box = null..black = 0..goTo(id, at);
        run(.8); w.box = null; w.black = 0;
        await shot2('d_${id}_$at');
      }
      return;
    }
    for (final p in w.people.where((p) => const ['heal_inside','store_inside','ochre_house','plum_house'].contains(p.place)).toList()) {
      await talk(p, 'skip');
      if (w.box == null) { print('NN none ${p.id}'); continue; }
      run(1.5);
      await shot2('c_${p.id}');
    }
"""+s[j:]
s=s.replace("const only =","const tallOne = bool.fromEnvironment('TALL'), doors = bool.fromEnvironment('DOORS');\nconst only =")
open('/home/user/Character-creator-Cloud-session./apps/creature_collector/test/zz_c_test.dart','w').write(s)
