import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:relivable/engine/dynasty.dart' show dynastyCap;
import 'package:relivable/engine/era_dynasty.dart';
import 'package:relivable/engine/era_wealth.dart';
import 'package:relivable/engine/eras.dart';
import 'package:relivable/engine/family.dart';
import 'package:relivable/engine/legends.dart';
import 'package:relivable/engine/models.dart';
import 'package:relivable/engine/timeline.dart';
import 'package:relivable/engine/world.dart';

import 'timeline_fixtures.dart';
import 'timeline_fuzz_test.dart' show anachronismsOf;

/// Beyond Time 3A: founding a house, era children, heirs in the same
/// timeline, the Era Leap and the 40-generation cap. The modern dynasty is
/// not touched.
void main() {
  setUpAll(loadTimelineContent);
  EraRules era() => eraRegistry['renaissance']!;

  Life founded(Timeline t, {int seed = 1, int status = 2}) => startTimelineLife(
    era(),
    t,
    seed: seed,
    year: 1450,
    regionId: 'florence',
    status: status,
    gender: 'male',
    firstName: 'Tommaso',
    surname: 'Vespri',
  );

  void marry(Life l) {
    l.npcs.add(
      Npc(
        id: 'spouse',
        role: 'Wife',
        name: 'Lucrezia Bardi',
        birthYear: l.birthYear + 4,
        circle: 'Partner',
        bond: 60,
      )..info['gender'] = 'female',
    );
    l.flags['partner'] = Memory(l.age, 'your marriage');
  }

  test('the charter sets the name, place and family standing', () {
    final t = newTimeline('renaissance', 1450);
    final l = founded(t, status: 3);
    expect(l.firstName, 'Tommaso');
    expect(l.surname, 'Vespri');
    expect(l.gender, 'male');
    expect(l.eraPath['status'], 3);
    expect(l.timelineId, t.id);
    expect(eraHouseName(era(), 'florence', 'Vespri'), 'Casa Vespri');
    expect(eraHouseName(era(), 'england', 'Hale'), 'The house of Hale');
    expect(eraHouseName(era(), 'fez', 'Fassi'), 'Bayt Fassi');
  });

  test('a married couple has children; some small children die', () {
    var born = 0, died = 0;
    for (var s = 0; s < 60; s++) {
      final t = newTimeline('renaissance', 1450, seed: s);
      final l = founded(t, seed: s)..age = 22;
      marry(l);
      final rng = Random(s);
      for (var y = 0; y < 20; y++) {
        l.age++;
        eraFamilyYear(l, era(), rng);
      }
      final kids = childrenOf(l);
      born += kids.length;
      died += kids.where((k) => !k.alive).length;
      expect(kids.length, lessThanOrEqualTo(10));
      for (final k in kids) {
        expect(era().region('florence').maleIn(1470) + era().region('florence').femaleIn(1470), contains(k.name));
      }
    }
    expect(born / 60, inInclusiveRange(3, 9));
    expect(died, greaterThan(0));
    expect(died / born, lessThan(0.4));
  });

  test('no children without a spouse', () {
    final t = newTimeline('renaissance', 1450);
    final l = founded(t)..age = 20;
    final rng = Random(3);
    for (var y = 0; y < 20; y++) {
      l.age++;
      eraFamilyYear(l, era(), rng);
    }
    expect(childrenOf(l), isEmpty);
  });

  test('an heir carries the house on in the same timeline', () {
    final t = newTimeline('renaissance', 1450)..house = 'Casa Vespri';
    final l = founded(t)..age = 50;
    marry(l);
    final kid = newChild(l, Random(1), name: 'Lucia', gender: 'female', ageNow: 24);
    l.npcs.add(kid);
    l.money = 900;
    eraDepositMoney(l, era(), 400);
    l.alive = false;
    final heirs = eraHeirsOf(l, era());
    expect(heirs.single.kind, 'child');
    final next = eraHeirLife(l, heirs.single, era(), t);
    expect(next.timelineId, t.id);
    expect(next.era, 'renaissance');
    expect(next.generation, 2);
    expect(next.surname, 'Vespri');
    expect(next.firstName, 'Lucia');
    expect(next.age, 24);
    expect(next.money, 500);
    expect(eraDeposit(next), 400);
    expect(next.lineage.single['name'], l.fullName);
    expect(next.who('father')?.alive, isFalse);
    expect(t.log.last, contains('Casa Vespri'));
  });

  test('a young heir\'s money waits with a guardian, and the leap hands it over', () {
    final t = newTimeline('renaissance', 1450)..house = 'Casa Vespri';
    final l = founded(t)..age = 40;
    marry(l);
    l.npcs.add(newChild(l, Random(2), name: 'Marco', gender: 'male', ageNow: 6));
    l.money = 600;
    final heir = eraHeirsOf(l, era()).single;
    final next = eraHeirLife(l, heir, era(), t);
    expect(next.money, 0);
    expect(next.eraWorld['trust'], 600);
    expect(next.eraWorld['guardian'], startsWith('Uncle '));
    final lines = eraLeap(next, era(), t);
    expect(next.age, eraComingOfAge);
    expect(next.year, 1490 + 10);
    expect(next.alive, isTrue);
    expect(next.eraWorld.containsKey('trust'), isFalse);
    expect(next.money, greaterThanOrEqualTo(600));
    expect(t.year, greaterThanOrEqualTo(next.year));
    for (final c in lines) {
      expect(c.year, inInclusiveRange(1491, 1500));
    }
  });

  test('with no children: a kinsman, and Melzi and Salaì for Leonardo', () {
    final t = newTimeline('renaissance', 1450);
    final l = founded(t)..age = 60;
    final heirs = eraHeirsOf(l, era());
    expect(heirs.single.kind, 'kin');
    expect(heirs.single.npc.ageIn(l.year), inInclusiveRange(6, 21));

    final leo = legendRegistry['leonardo']!;
    final lt = newTimeline('renaissance', 1450, legend: leo.id);
    final life = startLegend(leo, lt, seed: 4)..age = 67;
    final names = [for (final h in eraHeirsOf(life, era())) h.npc.name];
    expect(names, containsAll(['Francesco Melzi', 'Gian Giacomo Caprotti']));
    // Salaì died in 1524.
    life.age = 75;
    expect(
      [for (final h in eraHeirsOf(life, era())) h.npc.name],
      isNot(contains('Gian Giacomo Caprotti')),
    );
    final melzi = eraHeirsOf(life, era()).firstWhere((h) => h.kind == 'apprentice');
    final next = eraHeirLife(life, melzi, era(), lt);
    expect(next.surname, 'Melzi');
    expect(next.legendId, isNull);
    expect(next.eraWorld['look'], 'leonardo');
    expect(lt.house, 'The house of da Vinci');
  });

  test('the house stops at the era\'s end and at 40 generations', () {
    final t = newTimeline('renaissance', 1450);
    final l = founded(t)..age = 30;
    expect(eraHeirLock(l, era()), isNull);
    l.age = 1650 - 1450;
    expect(eraHeirLock(l, era()), contains('1650'));
    l.age = 40;
    l.generation = eraGenerationCap;
    expect(eraHeirLock(l, era()), contains('Forty generations'));
    // The modern caps are unchanged.
    expect(dynastyCap(plus: false), 4);
    expect(dynastyCap(plus: true), 8);
  });

  test('timeline house survives a save', () {
    final t = newTimeline('renaissance', 1450)..house = 'Casa Vespri';
    final back = Timeline.fromJson(jsonDecode(jsonEncode(t.toJson())));
    expect(back.house, 'Casa Vespri');
    final old = Timeline.fromJson({'id': 'x', 'era': 'renaissance', 'startYear': 1450, 'year': 1460, 'seed': 1});
    expect(old.house, isNull);
  });

  test('40 houses played across generations: no crash, no leaks', () {
    final world = World(seed: 5);
    final e = timelineEngine(world: world);
    final before = jsonEncode(world.toJson());
    final bad = anachronismsOf(era());
    var gens = 0;
    for (var s = 0; s < 40; s++) {
      final t = newTimeline('renaissance', 1450, seed: s)..house = 'Casa Vespri';
      e.timeline = t;
      var life = founded(t, seed: s, status: s % 4);
      final rng = Random(s);
      var lastYear = 1450;
      for (var g = 0; g < 6; g++) {
        if (g == 0 || rng.nextBool()) marry(life);
        playOut(e, life, (st, shown) => rng.nextInt(shown.length));
        for (final f in life.feed) {
          expect(bad.hasMatch(f.text), isFalse, reason: 'house $s gen $g: ${f.text}');
        }
        expect(life.alive, isFalse);
        expect(life.year, greaterThanOrEqualTo(lastYear));
        lastYear = life.year;
        if (eraHeirLock(life, era()) != null) break;
        final heirs = eraHeirsOf(life, era());
        expect(heirs, isNotEmpty);
        final h = heirs[rng.nextInt(heirs.length)];
        final next = eraHeirLife(life, h, era(), t);
        expect(next.generation, life.generation + 1);
        if (next.age < eraComingOfAge && rng.nextBool()) eraLeap(next, era(), t);
        life = next;
        gens++;
      }
    }
    expect(gens, greaterThan(80));
    // The modern world never moved.
    expect(jsonEncode(world.toJson()), before);
  });
}
