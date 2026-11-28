// Renders the Beyond Time 3A screens (the house card, the charter, the
// era death page, the family tree, the Chronicle and an heir's life) to
// PNGs for a visual check. Not part of the suite:
//   flutter test tool/render_beyond_time_test.dart --dart-define=OUT=<dir>
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relivable/engine/family.dart';
import 'package:relivable/engine/legends.dart' show visibleChoices;
import 'package:relivable/engine/models.dart';
import 'package:relivable/game_controller.dart';
import 'package:relivable/main.dart';
import 'package:relivable/sound.dart';
import 'package:relivable/ui/career_curtain.dart';
import 'package:relivable/ui/era_house_screens.dart';
import 'package:relivable/ui/intro.dart';
import 'package:shared_preferences/shared_preferences.dart';

const out = String.fromEnvironment('OUT', defaultValue: 'build/beyond_time');

Future<void> _fonts() async {
  for (final (fam, file) in const [
    ('Sora', 'Sora-Variable.ttf'),
    ('Caveat', 'Caveat-Bold.ttf'),
    ('IMFellDWPica', 'IMFellDWPica-Regular.ttf'),
    ('Playfair', 'PlayfairDisplay-Variable.ttf'),
    ('MaterialIcons', null),
  ]) {
    final f = FontLoader(fam);
    if (file == null) {
      final p =
          '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
      f.addFont(Future.value(ByteData.sublistView(File(p).readAsBytesSync())));
    } else {
      f.addFont(rootBundle.load('assets/fonts/$file'));
    }
    await f.load();
  }
}

Future<void> _shot(WidgetTester t, GlobalKey key, String name) async {
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 150));
  }
  await t.runAsync(() async {
    final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(out).createSync(recursive: true);
    File('$out/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<(GameController, GlobalKey)> _app(
  WidgetTester t, {
  double h = 844,
}) async {
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({});
  await t.runAsync(_fonts);
  t.view.physicalSize = Size(390, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  CareerCurtain.enabled = false;
  late GameController c;
  await t.runAsync(() async {
    c = GameController();
    await c.load();
  });
  Sound.instance.enabled = false;
  return (c, GlobalKey());
}

/// Ages a life to [age], taking the first choice of each event.
void _grow(GameController c, int age) {
  final e = c.engine!;
  final l = c.life!;
  while (l.alive && l.age < age) {
    final s = e.ageUp(l);
    if (s != null) {
      final shown = visibleChoices(l, s);
      if (shown.isNotEmpty) e.choose(l, s, shown.first);
    }
  }
  c.pendingEvent = null;
  c.lastOutcome = null;
  l.money = 120;
  c.notifyListeners();
}

void _family(GameController c, {int kids = 3}) {
  final l = c.life!;
  // A known family for the pictures: one wife, three children.
  l.npcs.removeWhere((n) => n.circle == 'Children' || n.circle == 'Partner');
  l.npcs.add(
    Npc(
      id: 'spouse',
      role: 'Wife',
      name: 'Lucrezia Bardi',
      birthYear: l.birthYear + 3,
      circle: 'Partner',
      bond: 60,
    )..info['gender'] = 'female',
  );
  l.flags['partner'] = Memory(20, 'your marriage');
  final names = [('Lucia', 'female', 31), ('Marco', 'male', 9), ('Piero', 'male', 27)];
  for (final (n, g, a) in names.take(kids)) {
    l.npcs.add(newChild(l, Random(a), name: n, gender: g, ageNow: a));
  }
}

void _die(GameController c) {
  final l = c.life!;
  l.alive = false;
  l.causeOfDeath = 'a winter fever';
  c.pendingEvent = null;
  c.lastOutcome = null;
  c.notifyListeners();
}

void main() {
  IntroSplash.enabled = false;

  Future<void> show(WidgetTester t, GameController c, GlobalKey key) async {
    await t.pumpWidget(
      RepaintBoundary(key: key, child: RelivableApp(controller: c)),
    );
    await t.pump(const Duration(milliseconds: 300));
  }

  Future<void> push(WidgetTester t, Widget w) async {
    t.state<NavigatorState>(find.byType(Navigator).last).push(
      MaterialPageRoute(builder: (_) => w),
    );
    await t.pump(const Duration(milliseconds: 600));
  }

  Future<GameController> house(WidgetTester t, GlobalKey key, {double h = 1300}) async {
    final (c, _) = await _app(t, h: h);
    c.foundHouse(
      region: 'florence',
      status: 1,
      gender: 'male',
      firstName: 'Tommaso',
      surname: 'Vespri',
      seed: 11,
    );
    _grow(c, 58);
    return c;
  }

  testWidgets('1 New life: the house card', (t) async {
    final (c, key) = await _app(t, h: 1100);
    await show(t, c, key);
    await _shot(t, key, '1_new_life_card');
  });

  testWidgets('2 The charter', (t) async {
    final (c, key) = await _app(t, h: 1700);
    await show(t, c, key);
    await push(t, EraCharterScreen(controller: c));
    await _shot(t, key, '2_charter');
  });

  testWidgets('3 Death page of a house', (t) async {
    final key = GlobalKey();
    final c = await house(t, key, h: 1900);
    _family(c);
    _die(c);
    await show(t, c, key);
    await _shot(t, key, '3_era_recap');
  });

  testWidgets('4 The family tree', (t) async {
    final key = GlobalKey();
    final c = await house(t, key, h: 1250);
    _family(c);
    _die(c);
    await show(t, c, key);
    await push(t, EraHeirScreen(controller: c));
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 150));
    }
    await t.tap(find.textContaining('Marco').first);
    await t.pump(const Duration(milliseconds: 300));
    await _shot(t, key, '4_family_tree');
  });

  testWidgets('5 The Chronicle of a leap', (t) async {
    final key = GlobalKey();
    final c = await house(t, key, h: 1350);
    _family(c);
    _die(c);
    await show(t, c, key);
    await push(t, EraHeirScreen(controller: c));
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 150));
    }
    await t.tap(find.textContaining('Marco').first);
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.textContaining('Leap to'));
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 150));
    }
    await t.pump(const Duration(milliseconds: 600));
    await _shot(t, key, '5_chronicle');
  });

  testWidgets('6 Leonardo dies: Continue the house', (t) async {
    final (c, key) = await _app(t, h: 1250);
    c.startLegendLife('leonardo', seed: 3);
    _grow(c, 67);
    _die(c);
    await show(t, c, key);
    await push(t, EraHeirScreen(controller: c));
    await _shot(t, key, '6_leonardo_heirs');
  });

  testWidgets('7 Melzi carries on the house of da Vinci', (t) async {
    final (c, key) = await _app(t, h: 900);
    c.startLegendLife('leonardo', seed: 3);
    _grow(c, 67);
    _die(c);
    final melzi = c.eraHeirs().firstWhere((h) => h.kind == 'apprentice');
    c.continueEraHeir(melzi);
    await show(t, c, key);
    await _shot(t, key, '7_melzi_life');
  });
}
