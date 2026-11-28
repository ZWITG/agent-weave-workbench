/// Beyond Time 3A: houses that outlive a life. A timeline life can found a
/// house, have children in the era's way, and when it ends the house goes
/// on with an heir in the same Timeline, keeping every fact, the Great
/// Houses and the house's money. Up to 40 generations, in timelines only:
/// the modern dynasty (dynasty.dart, 4 and 8 generations) is not touched.
/// An Era Leap skips a young heir's childhood with a light simulation and
/// returns a Chronicle of what happened meanwhile.
library;

import 'dart:math';

import 'era_houses.dart' show eraOnTheList;
import 'era_path.dart' show eraJobOf;
import 'era_wealth.dart';
import 'eras.dart';
import 'family.dart' show childrenOf, newChild;
import 'legends.dart';
import 'love.dart' show partnerOf;
import 'models.dart';
import 'timeline.dart';

/// A house in a timeline can run for 40 generations.
const eraGenerationCap = 40;

/// The age an heir takes the house in their own hands.
const eraComingOfAge = 16;

/// The words for "house" where you live: Casa Vespri, the house of Vespri.
String eraHouseName(EraRules era, String regionId, String surname) {
  final group = era.region(regionId).group;
  return switch (group) {
    'italy' || 'islands' || 'iberia' => 'Casa $surname',
    'maghreb' || 'egypt' => 'Bayt $surname',
    _ => 'The house of $surname',
  };
}

/// The house this timeline life belongs to.
String eraHouseOf(Life l, Timeline? t) =>
    t?.house ??
    (l.eraWorld['house'] as String?) ??
    'The house of ${l.surname.isNotEmpty ? l.surname : l.firstName}';

/// "The house of Hale" inside a sentence: "the house of Hale".
String eraLowerThe(String house) =>
    house.startsWith('The ') ? 'the ${house.substring(4)}' : house;

// ---------------- Children (the family year) ----------------

int _int(Object? v) => (v as num?)?.toInt() ?? 0;

/// One family year in an era life: babies come to a married couple as
/// they did then (no planning), small children are at real risk, and an
/// heir's inheritance held by a guardian is handed over at 16.
List<String> eraFamilyYear(Life l, EraRules era, Random rng) {
  final out = <String>[];
  final p = partnerOf(l);
  final kids = childrenOf(l);
  // The mother's age decides the odds.
  final motherAge = l.gender == 'female'
      ? l.age
      : (p == null ? 0 : p.ageIn(l.year));
  final married = p != null && l.flags.containsKey('partner');
  if (married && motherAge >= 16 && motherAge <= 42 && kids.length < 10) {
    final odds = motherAge <= 30 ? 0.34 : (motherAge <= 36 ? 0.24 : 0.12);
    if (rng.nextDouble() < odds) {
      final r = era.regionOf(l);
      final g = rng.nextBool() ? 'female' : 'male';
      final names = g == 'female' ? r.femaleIn(l.year) : r.maleIn(l.year);
      final child = newChild(
        l,
        rng,
        name: names[rng.nextInt(names.length)],
        gender: g,
        otherParent: p.name,
      );
      l.npcs.add(child);
      l.stats.add('happiness', 6);
      out.add(
        '${g == 'female' ? 'A daughter' : 'A son'} was born: ${child.name}. '
        'The godparents came to the font the same week.',
      );
    }
  }
  // Fevers, the flux and accidents took many small children.
  for (final c in kids.where((c) => c.alive)) {
    final a = c.ageIn(l.year);
    final risk = a < 1 ? 0.09 : (a < 5 ? 0.03 : (a < 10 ? 0.008 : 0.0));
    if (risk > 0 && rng.nextDouble() < risk) {
      c.alive = false;
      c.info['died'] = l.year;
      l.stats.add('happiness', -10);
      out.add(
        'Your ${c.role.toLowerCase()} ${c.name} died of a fever, '
        'aged $a. The bell rang the short peal for a child.',
      );
    }
  }
  // The guardian hands over what was held in trust.
  final held = _int(l.eraWorld['trust']);
  if (held > 0 && l.age >= eraComingOfAge) {
    l.money += held;
    l.eraWorld.remove('trust');
    final g = l.eraWorld.remove('guardian') as String?;
    if (g != null) l.eraWorld['guardianWas'] = g;
    out.add(
      'You came of age. ${g ?? 'Your guardian'} handed over the '
      '${eraM(l, held)} held for you.',
    );
  }
  return out;
}

// ---------------- Heirs ----------------

/// Someone who can carry the house on: a child, a kinsman, or (in a
/// Legend's house) a real apprentice who was like a son.
typedef EraHeir = ({Npc npc, String kind, String note});

/// The heirs of an era life. Children first; with none, a kinsman of the
/// same name (and a Legend's real heirs: Melzi and Salaì for Leonardo).
List<EraHeir> eraHeirsOf(Life l, EraRules era) {
  final out = <EraHeir>[
    for (final c in childrenOf(l).where((c) => c.alive))
      (npc: c, kind: 'child', note: _childNote(c, l)),
  ];
  if (out.isNotEmpty) return out;
  final legend = legendRegistry[l.legendId];
  for (final h in legend?.heirs ?? const <Map<String, dynamic>>[]) {
    final born = h['birthYear'] as int;
    final died = h['died'] as int?;
    if (born > l.year - 6 || (died != null && died <= l.year)) continue;
    out.add((
      npc: Npc(
        id: 'heir_${h['id']}',
        role: h['role'] ?? 'Apprentice',
        name: h['name'],
        birthYear: born,
        circle: 'Friends',
        bond: h['bond'] ?? 70,
      )..info.addAll({
          'gender': h['gender'] ?? 'male',
          'surname': h['surname'],
          'died': ?died,
        }),
      kind: 'apprentice',
      note: h['note'] ?? 'Like a son to you.',
    ));
  }
  out.add(_kinsman(l, era));
  return out;
}

String _childNote(Npc c, Life l) {
  final a = c.ageIn(l.year);
  if (c.bond >= 80) return '"You were always there."';
  if (a < 8) return '"I barely knew you."';
  if (c.bond < 40) return '"We hardly spoke."';
  return '"I remember you fondly, mostly."';
}

/// A nephew or niece who takes the name, so a house never has to die
/// with a childless head unless the player lets it.
EraHeir _kinsman(Life l, EraRules era) {
  final rng = Random(l.seed ^ 0x4B1);
  final r = era.regionOf(l);
  final g = rng.nextDouble() < 0.7 ? 'male' : 'female';
  final names = g == 'female' ? r.femaleIn(l.year) : r.maleIn(l.year);
  final age = 6 + rng.nextInt(16);
  return (
    npc: Npc(
      id: 'heir_kin',
      role: g == 'female' ? 'Niece' : 'Nephew',
      name: names[rng.nextInt(names.length)],
      birthYear: l.year - age,
      circle: 'Family',
      bond: 45 + rng.nextInt(20),
    )..info['gender'] = g,
    kind: 'kin',
    note: 'Your cousin\'s ${g == 'female' ? 'daughter' : 'son'}. Takes the name.',
  );
}

/// The keys of a life's era money and things that pass to the heir.
const _houseKeys = [
  'bank',
  'loan',
  'homes',
  'home',
  'homeCity',
  'owned',
  'pawned',
  'ventures',
  'dowryFund',
  'pages',
  'look',
];

/// Whether the house can go on: an heir, years left in the era, and the
/// 40-generation cap.
String? eraHeirLock(Life l, EraRules era) {
  if (l.generation >= eraGenerationCap) {
    return 'Forty generations of ${l.surname}s: the house is complete.';
  }
  if (l.year >= era.to) {
    return '${era.name} ends in ${era.to}. This is as far as a house can '
        'go until the next era opens.';
  }
  return null;
}

/// The heir's life, in the same Timeline: the house's money and homes go
/// with the name. A minor's money is held by a guardian until 16.
Life eraHeirLife(Life old, EraHeir heir, EraRules era, Timeline t) {
  final h = heir.npc;
  final age = h.ageIn(old.year);
  final rng = Random(old.seed * 31 + h.id.hashCode);
  final stats = Stats.random(rng);
  final inherited = Map<String, dynamic>.from(h.info['stats'] ?? {});
  inherited.forEach((k, v) => stats.values[k] = (v as int).clamp(0, 100));
  final g = (h.info['gender'] as String?) ??
      (h.role == 'Daughter' || h.role == 'Niece' ? 'female' : 'male');
  final surname = heir.kind == 'apprentice'
      ? ((h.info['surname'] as String?) ?? old.surname)
      : old.surname;
  final npcs = <Npc>[];
  if (heir.kind == 'child') {
    final parentId = old.gender == 'female' ? 'mother' : 'father';
    npcs.add(
      Npc(
        id: parentId,
        role: old.gender == 'female' ? 'Mother' : 'Father',
        name: old.firstName,
        birthYear: old.birthYear,
        bond: h.bond,
        memories: h.memories,
      )..alive = false,
    );
    final other = partnerOf(old);
    if (other != null) {
      npcs.add(
        Npc(
          id: parentId == 'mother' ? 'father' : 'mother',
          role: parentId == 'mother' ? 'Father' : 'Mother',
          name: other.name.split(' ').first,
          birthYear: other.birthYear,
          bond: 70,
        ),
      );
    }
    var sib = 0;
    for (final c in childrenOf(old).where((c) => c.alive && c != h)) {
      sib++;
      npcs.add(
        Npc(
          id: sib == 1 ? 'sibling' : 'sibling$sib',
          role: c.role == 'Daughter' ? 'Sister' : 'Brother',
          name: c.name,
          birthYear: c.birthYear,
          bond: 60,
        ),
      );
    }
  } else {
    npcs.add(
      Npc(
        id: 'benefactor',
        role: heir.kind == 'kin'
            ? (old.gender == 'female' ? 'Aunt' : 'Uncle')
            : (old.gender == 'female' ? 'Mistress' : 'Master'),
        name: old.firstName,
        birthYear: old.birthYear,
        bond: h.bond,
      )..alive = false,
    );
  }
  final life =
      Life(
          seed: old.seed * 31 + h.id.hashCode,
          firstName: h.name.split(' ').first,
          surname: surname,
          gender: g,
          country: old.country,
          city: old.city,
          birthYear: h.birthYear,
          stats: stats,
          npcs: npcs,
          age: age,
        )
        ..era = old.era
        ..timelineId = t.id
        ..generation = old.generation + 1
        ..difficulty = old.difficulty
        ..ironman = old.ironman
        ..classic = old.classic;
  // Standing: the house's rank, raised by a fortune on the Great Houses list.
  var status = _int(old.eraPath['status']);
  if (eraOnTheList(old, era)) status = max(status, 2);
  life.eraPath
    ..['status'] = status
    ..['family'] =
        eraJobOf(old, era)?.id ?? old.eraPath['family'] ?? old.eraPath['job'];
  if (old.eraPath['reads'] != null && age >= 12) {
    life.eraPath['reads'] = old.eraPath['reads'];
  }
  // A Legend's house keeps that Legend's look for its heirs.
  final look = legendRegistry[old.legendId]?.look ?? old.eraWorld['look'];
  if (look != null) life.eraWorld['look'] = look;
  // The house goes with the name: money, bank, homes, ventures, debts.
  for (final k in _houseKeys) {
    if (old.eraWorld.containsKey(k)) life.eraWorld[k] = old.eraWorld[k];
  }
  final faith = old.eraWorld['faith'];
  if (faith != null) life.eraWorld['faith'] = faith;
  final purse = max(0, old.money);
  if (age >= eraComingOfAge) {
    life.money = purse;
  } else {
    life.eraWorld['trust'] = purse;
    final guardian = _guardianName(old, era, rng);
    life.eraWorld['guardian'] = guardian;
  }
  final houseName = eraHouseOf(old, t);
  t.house ??= houseName;
  life.eraWorld['house'] = t.house;
  life.lineage
    ..addAll(old.lineage)
    ..add({
      'name': old.fullName,
      'born': old.birthYear,
      'died': old.year,
      'title': old.job ?? '',
      'cause': old.causeOfDeath ?? '',
      'job': old.job ?? '',
      if (old.legendId != null) 'legend': old.legendId,
    });
  life.flags['heir'] = Memory(age, 'inheriting from ${old.firstName}');
  final heldLine = age >= eraComingOfAge
      ? (purse > 0 ? ' You inherited ${eraM(life, purse)} and the house.' : '')
      : ' ${life.eraWorld['guardian']} keeps ${eraM(life, purse)} for you '
            'until you are $eraComingOfAge.';
  life.feed.add(
    FeedEntry(
      age,
      'You are ${life.firstName} $surname, generation ${life.generation} of '
      '${eraLowerThe(t.house!)}.$heldLine',
      kind: 'milestone',
    ),
  );
  t.log.add(
    '${old.year}: ${old.firstName} ${old.surname} died; '
    '${life.firstName} carries on ${t.house}.',
  );
  t.advanceTo(old.year);
  return life;
}

String _guardianName(Life old, EraRules era, Random rng) {
  final r = era.regionOf(old);
  final m = r.maleIn(old.year);
  return 'Uncle ${m[rng.nextInt(m.length)]}';
}

// ---------------- Era Leap ----------------

/// One line of the Chronicle an Era Leap returns.
typedef EraChronicleLine = ({int year, String text, bool house});

/// Skips a young heir's years until they come of age: the era's year runs
/// for them (school, the news, plague, the house's money) without choices
/// and without them dying, as their guardian keeps them. Returns the
/// Chronicle of the years skipped, the house's own lines marked.
List<EraChronicleLine> eraLeap(Life l, EraRules era, Timeline t) {
  final out = <EraChronicleLine>[];
  final years = max(0, min(25, eraComingOfAge - l.age));
  final rng = Random(l.seed ^ 0x1EA9);
  for (var i = 0; i < years; i++) {
    l.age += 1;
    final before = l.feed.length;
    final lines = eraYear(l, era, t, rng);
    final world = [
      for (final f in l.feed.skip(before))
        if (f.kind == 'world') f.text,
    ];
    for (final w in world.take(1)) {
      out.add((year: l.year, text: w, house: false));
    }
    for (final line in lines) {
      if (_worthTelling(line)) out.add((year: l.year, text: line, house: true));
    }
    for (final n in l.npcs.where((n) => n.alive)) {
      final a = n.ageIn(l.year);
      final p = a < 40 ? 0.004 : (a < 60 ? 0.02 : (a < 75 ? 0.07 : 0.18));
      if (rng.nextDouble() < p) {
        n.alive = false;
        out.add((
          year: l.year,
          text: '${n.name}, your ${n.role.toLowerCase()}, died aged $a.',
          house: true,
        ));
      }
    }
    for (final line in lines) {
      l.feed.add(FeedEntry(l.age, line, kind: 'nudge'));
    }
  }
  if (!out.any((c) => c.text.contains('came of age'))) {
    out.add((year: l.year, text: 'You came of age and took the house.', house: true));
  }
  l.eraWorld['leapt'] = years;
  t.log.add(
    '${l.year}: ${l.firstName} ${l.surname} came of age and took ${eraLowerThe(t.house ?? 'the house')}.',
  );
  return out;
}

bool _worthTelling(String line) {
  final s = line.toLowerCase();
  return const [
    'ruler',
    'proclaimed',
    'plague',
    'bank',
    'venture',
    'came home',
    'lost',
    'died',
    'born',
    'came of age',
    'school',
    'apprentic',
    'wreck',
    'great houses',
  ].any(s.contains);
}
