import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:relivable/engine/era_justice.dart';
import 'package:relivable/engine/era_prison_life.dart';
import 'package:relivable/engine/eras.dart';
import 'package:relivable/engine/models.dart';

import 'timeline_fixtures.dart';

/// Life inside an era prison: each place has its own look and words, and
/// the things to do inside work the way a modern prison's yard does.
void main() {
  setUpAll(loadTimelineContent);

  Life heldIn(String city, String kind, {int left = 2, int debt = 0}) {
    final l = blankEraLife(city: city, year: 1520);
    l.eraWorld['inside'] = {
      'kind': kind,
      'name': 'the prison',
      'left': left,
      'debt': debt,
      'fed': true,
      'since': 1520,
      'why': 'a test',
    };
    return l;
  }

  EraRules era() => eraRegistry['renaissance']!;

  test('each place wears its own prison', () {
    expect(eraPrisonStyle(heldIn('Florence', 'prison'), era()), 'stone');
    expect(eraPrisonStyle(heldIn('London', 'prison'), era()), 'newgate');
    expect(eraPrisonStyle(heldIn('Fez', 'prison'), era()), 'qadi');
    expect(eraPrisonStyle(heldIn('Venice', 'galleys'), era()), 'galleys');
    expect(eraPrisonStyle(blankEraLife(city: 'Florence', year: 1520), era()), isNull);
  });

  test('the yard has places and things to do, in the place\'s words', () {
    final newgate = eraYard(heldIn('London', 'prison'), era());
    expect(newgate.map((p) => p.title), contains('The common side'));
    final labels = [for (final p in newgate) for (final a in p.actions) a.label];
    expect(labels, contains('Pick oakum'));
    expect(labels, contains('Break out through the chimney'));
    final galleys = eraYard(heldIn('Venice', 'galleys'), era());
    final g = [for (final p in galleys) for (final a in p.actions) a.id];
    expect(g, isNot(contains('beg')));
    expect(g, contains('escape'));
  });

  test('every action runs once a year and does something', () {
    for (final (city, kind) in [('Florence', 'prison'), ('London', 'debt'), ('Fez', 'prison'), ('Venice', 'galleys')]) {
      final l = heldIn(city, kind, debt: kind == 'debt' ? 50 : 0)..money = 500;
      for (final p in eraYard(l, era())) {
        for (final a in p.actions) {
          if (!eraInside(l)) break;
          final out = doEraYard(l, era(), a.id, Random(3));
          expect(out, isNotEmpty, reason: '$city ${a.id}');
        }
      }
    }
  });

  test('work pays off a debt, and a used action waits a year', () {
    final l = heldIn('Florence', 'debt', debt: 20);
    doEraYard(l, era(), 'work', Random(1));
    expect(eraInsideOf(l)!['debt'], lessThan(20));
    expect(eraYardLock(l, era(), 'work'), 'Next year.');
  });

  test('an escape frees you with every officer looking, or adds time', () {
    var freed = false;
    var caught = false;
    for (var s = 0; s < 40 && !(freed && caught); s++) {
      final l = heldIn('Florence', 'prison');
      doEraYard(l, era(), 'escape', Random(s));
      if (eraInside(l)) {
        caught = true;
        expect(eraInsideOf(l)!['left'], 3);
      } else {
        freed = true;
        expect(eraHeat(l), 5);
        expect(eraRecord(l).last, contains('escaped'));
      }
    }
    expect(freed && caught, isTrue);
  });

  test('every action says what it gives, and the ways out have odds', () {
    for (final (city, kind) in [('Florence', 'prison'), ('London', 'debt'), ('Venice', 'galleys')]) {
      final l = heldIn(city, kind, debt: kind == 'debt' ? 20 : 0);
      for (final p in eraYard(l, era())) {
        for (final a in p.actions) {
          expect(eraYardEffects(l, era(), a.id), isNotEmpty, reason: '$city ${a.id}');
        }
      }
      final ways = eraWaysOut(l, era());
      expect(ways.map((w) => w.id), contains('escape'));
      for (final w in ways) {
        expect(w.odds, inInclusiveRange(0, 1));
      }
      expect(ways.any((w) => w.id == 'paydebt'), kind == 'debt');
    }
  });

  test('the tally counts what you did this year', () {
    final l = heldIn('Florence', 'prison');
    expect(eraYardDone(l), 0);
    doEraYard(l, era(), 'pray', Random(1));
    doEraYard(l, era(), 'read', Random(1));
    expect(eraYardDone(l), 2);
    expect(eraYardUsed(l, 'pray'), isTrue);
  });
}
