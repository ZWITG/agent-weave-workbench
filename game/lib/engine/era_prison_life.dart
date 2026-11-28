/// Life inside an era prison: the same kinds of things a modern prisoner
/// can do in the yard (the cell, work, the yard, letters and the gate,
/// escape included), named and told the way each place had them: the
/// Stinche and the Italian prisons, Newgate, the qadi's prison of the
/// Maghreb, Egypt and the Sahel, and the galleys. Only era lives reach
/// this file; the modern prison never runs here.
library;

import 'dart:math';

import 'currency.dart';
import 'era_justice.dart';
import 'eras.dart';
import 'models.dart';

/// Which prison look and words this life wears while held: stone (the
/// Stinche, the Pozzi, Tor di Nona…), newgate (England), qadi (the qadi's
/// prison) or galleys. Null when free.
String? eraPrisonStyle(Life l, EraRules era) {
  final m = eraInsideOf(l);
  if (m == null) return null;
  if (m['kind'] == 'galleys') return 'galleys';
  return switch (era.regionOf(l).group) {
    'england' => 'newgate',
    'maghreb' || 'egypt' || 'sahel' => 'qadi',
    _ => 'stone',
  };
}

/// One thing to do inside: its id, label and what it does.
typedef EraYardAction = ({String id, String label, String about});

/// A place in the prison and what can be done there.
typedef EraYardPlace = ({String title, String sub, List<EraYardAction> actions});

// Labels and lines per style: id -> (label, about).
const _words = <String, Map<String, (String, String)>>{
  'stone': {
    'cellmate': ('Talk with your cellmate', 'Bones, stories and the news of the city'),
    'pray': ('Pray in the prison chapel', 'The confraternity says Mass on feast days'),
    'read': ('Read by the window', 'A psalter or a borrowed book'),
    'fit': ('Walk the wall', 'Forty paces, then back'),
    'work': ('Work for the jailer', 'Carry water, sweep, earn a coin'),
    'learn': ('Learn from a notary inside', 'He was a clerk before the debt'),
    'dice': ('Dice with cellmates', 'Knuckle bones for coins'),
    'trade': ('Trade in the courtyard', 'Bread, candles and favours'),
    'letter': ('Write a letter home', 'A friar carries it out'),
    'bribe': ('Pay the jailer to forget you', 'A purse for a year off'),
    'escape': ('Plan an escape', 'A loose bar and a long night'),
  },
  'newgate': {
    'cellmate': ('Talk on the Master\'s side', 'Debtors, coiners and a disgraced parson'),
    'pray': ('Hear the Ordinary preach', 'The chapel of Newgate, Sundays'),
    'read': ('Read a chapbook', 'Ballads of famous rogues'),
    'fit': ('Walk the press yard', 'A strip of sky between the walls'),
    'work': ('Pick oakum', 'Old rope for pennies'),
    'learn': ('Learn letters from a clerk', 'A forger with fine handwriting'),
    'dice': ('Cards on the common side', 'Fortunes won and lost by candle'),
    'trade': ('Trade with the turnkey', 'Beer, candles and straw at Newgate prices'),
    'letter': ('Send word to your family', 'A boy carries it for a penny'),
    'bribe': ('Pay garnish to the keeper', 'Money buys a quieter year'),
    'escape': ('Break out through the chimney', 'It has been done before'),
  },
  'qadi': {
    'cellmate': ('Talk with the other prisoners', 'Merchants, debtors and a poet'),
    'pray': ('Pray the five prayers', 'The guard lets the call to prayer in'),
    'read': ('Copy the Qur\'an', 'A page a day, by memory'),
    'fit': ('Walk the courtyard', 'Under the fig tree'),
    'work': ('Work for the gaoler', 'Grind grain, carry water'),
    'learn': ('Learn from a scholar inside', 'He taught at the madrasa'),
    'dice': ('Play a game of seeds', 'Mancala on the floor'),
    'trade': ('Trade with the guard', 'Bread, oil and news'),
    'letter': ('Send word to your family', 'A water-carrier takes it'),
    'bribe': ('Ask a notable to stand surety', 'A gift to the right man'),
    'escape': ('Slip out at the gate', 'When the guard sleeps'),
  },
  'galleys': {
    'cellmate': ('Talk with the man beside you', 'Chained to the same oar'),
    'pray': ('Pray at the bench', 'The chaplain blesses the oars'),
    'fit': ('Sing at the oar', 'The rowing songs keep the stroke'),
    'work': ('Pull at full stroke', 'The comito notices the strong'),
    'trade': ('Trade with the crew', 'Biscuit, wine and tobacco from port'),
    'dice': ('Dice below deck', 'For biscuit and wine'),
    'letter': ('Write a letter', 'Sent from the next port'),
    'bribe': ('Pay the comito', 'A lighter bench, a shorter term'),
    'escape': ('Slip the chain in port', 'When the galley takes on water'),
  },
};

const _places = <String, List<(String, String, List<String>)>>{
  'stone': [
    ('Your cell', 'Straw, a bench and your cellmate', ['cellmate', 'pray', 'read', 'fit']),
    ('The jailer\'s work', 'Work counts when the petitions are read', ['work', 'learn']),
    ('The courtyard', 'Deals and games', ['dice', 'trade']),
    ('The grate', 'The outside, through bars and paper', ['letter', 'beg']),
    ('The door', 'Some ways out are legal', ['paydebt', 'petition', 'bribe', 'escape']),
  ],
  'newgate': [
    ('The ward', 'Your corner of the Master\'s side', ['cellmate', 'pray', 'read', 'fit']),
    ('The workroom', 'Pennies for the keeper', ['work', 'learn']),
    ('The common side', 'Cards, beer and bargains', ['dice', 'trade']),
    ('The grate', 'The Newgate box and the street', ['letter', 'beg']),
    ('The lodge', 'The keeper, the courts and the King', ['paydebt', 'petition', 'bribe', 'escape']),
  ],
  'qadi': [
    ('The habs', 'Your mat by the wall', ['cellmate', 'pray', 'read', 'fit']),
    ('Work', 'The gaoler keeps a tally', ['work', 'learn']),
    ('The courtyard', 'Games and trade', ['dice', 'trade']),
    ('The door', 'Word, mercy and a way out', ['letter', 'beg', 'paydebt', 'petition', 'bribe', 'escape']),
  ],
  'galleys': [
    ('The bench', 'Chained to the oar', ['work', 'fit', 'cellmate', 'pray']),
    ('Below deck', 'The crew and their trade', ['dice', 'trade']),
    ('In port', 'Letters, petitions and the shore', ['letter', 'petition', 'bribe', 'escape']),
  ],
};

int _bribeCost(Life l, EraRules era) => eraJailerFee(l, era) * 3;

String _m(Life l, int f) => moneyIn(f, l.country);

/// The places of this prison and what you can do in each.
List<EraYardPlace> eraYard(Life l, EraRules era) {
  final style = eraPrisonStyle(l, era);
  if (style == null) return const [];
  final m = eraInsideOf(l)!;
  final words = _words[style]!;
  final group = era.regionOf(l).group;
  EraYardAction? act(String id) => switch (id) {
    'paydebt' => m['kind'] == 'debt'
        ? (
            id: id,
            label: 'Pay what you owe',
            about: 'And walk out today · ${_m(l, m['debt'] as int? ?? 0)}',
          )
        : null,
    'petition' => (
      id: id,
      label: switch (group) {
        'italy' || 'islands' => 'Petition for grace (grazia)',
        'england' => 'Petition for a pardon',
        _ => 'Ask for mercy',
      },
      about: 'Your family, your guild and your good name can sign it',
    ),
    'beg' => (id: id, label: 'Beg at the grate', about: 'Coins from passers-by'),
    'bribe' => (
      id: id,
      label: words['bribe']!.$1,
      about: '${words['bribe']!.$2} · ${_m(l, _bribeCost(l, era))}',
    ),
    _ => words[id] == null
        ? null
        : (id: id, label: words[id]!.$1, about: words[id]!.$2),
  };
  return [
    for (final (title, sub, ids) in _places[style]!)
      (
        title: title,
        sub: sub,
        actions: [
          for (final id in ids) ?act(id),
        ],
      ),
  ];
}

/// Why this can't be done now, or null.
String? eraYardLock(Life l, EraRules era, String id) {
  if (!eraInside(l)) return 'You are free.';
  final m = eraInsideOf(l)!;
  final used = switch (id) {
    'petition' => 'era_petition',
    'beg' => 'era_beg',
    _ => 'era_yard_$id',
  };
  if (id != 'paydebt' && l.usedActions.contains(used)) return 'Next year.';
  if (id == 'paydebt' && l.money < (m['debt'] as int? ?? 0)) {
    return 'Needs ${_m(l, m['debt'] as int? ?? 0)}.';
  }
  if (id == 'bribe' && l.money < _bribeCost(l, era)) {
    return 'Needs ${_m(l, _bribeCost(l, era))}.';
  }
  if (id == 'bribe' && m['kind'] == 'debt') return 'Only paying frees a debtor.';
  return null;
}

/// Does one thing inside and says what happened.
String doEraYard(Life l, EraRules era, String id, Random rng) {
  final style = eraPrisonStyle(l, era);
  if (style == null) return 'You are free.';
  switch (id) {
    case 'paydebt':
      return payEraDebt(l, era);
    case 'petition':
      return petitionFromInside(l, era, rng);
    case 'beg':
      return begAtGrate(l, era, rng);
  }
  final lock = eraYardLock(l, era, id);
  if (lock != null) return lock;
  if (!eraOnce(l, 'era_yard_$id')) return 'Next year.';
  final m = eraInsideOf(l)!;
  final galleys = style == 'galleys';
  switch (id) {
    case 'cellmate':
      l.stats.add('happiness', 4);
      if (rng.nextDouble() < 0.3) {
        l.stats.add('smarts', 1);
        return galleys
            ? 'The man beside you taught you the ports of the whole sea by name.'
            : 'Your cellmate taught you a trick or two you will not learn outside.';
      }
      return galleys
          ? 'Between strokes you traded stories with the man beside you.'
          : 'The hours passed quicker with someone to talk to.';
    case 'pray':
      l.stats.add('happiness', 3);
      l.stats.add('health', 1);
      return switch (style) {
        'qadi' => 'You kept the five prayers. The days had a shape again.',
        'newgate' => 'The Ordinary preached on the Prodigal Son. You listened.',
        'galleys' => 'The chaplain blessed the oars. You prayed for a calm sea.',
        _ => 'You knelt in the prison chapel. It was quiet there.',
      };
    case 'read':
      l.stats.add('smarts', 3);
      return style == 'qadi'
          ? 'You copied a page a day. Your hand grew steady and sure.'
          : 'You read by the light from the window until the words were yours.';
    case 'fit':
      l.stats.add('health', 3);
      l.stats.add('happiness', 1);
      return galleys
          ? 'You sang with the bench. The stroke came easier.'
          : 'You walked until your legs remembered the street.';
    case 'work':
      if (galleys) {
        l.stats.add('health', -3);
        if ((m['left'] as int? ?? 0) > 1 && rng.nextDouble() < 0.2) {
          m['left'] = (m['left'] as int) - 1;
          l.eraWorld['inside'] = m;
          return 'The comito saw how you pulled. A year comes off your term.';
        }
        return 'You pulled at full stroke all season. Your hands bled, then hardened.';
      }
      final got = 1 + rng.nextInt(2);
      if (m['kind'] == 'debt') {
        m['debt'] = max(0, (m['debt'] as int? ?? 0) - got);
        l.eraWorld['inside'] = m;
        return 'You worked for the jailer. ${_m(l, got)} comes off what you owe.';
      }
      l.money += got;
      return style == 'newgate'
          ? 'You picked oakum until your fingers were raw. You earned ${_m(l, got)}.'
          : 'You worked for the jailer and earned ${_m(l, got)}.';
    case 'learn':
      l.stats.add('smarts', 2);
      l.stats.add('happiness', 1);
      return 'Day by day you learned what he knew.';
    case 'dice':
      l.stats.add('happiness', 2);
      final stake = 1 + rng.nextInt(2);
      if (rng.nextBool()) {
        l.money += stake;
        return 'The bones fell your way. You won ${_m(l, stake)}.';
      }
      final lost = min(stake, max(0, l.money));
      l.money -= lost;
      return lost == 0
          ? 'You lost, but you had nothing to pay with. They laughed.'
          : 'You lost ${_m(l, lost)}.';
    case 'trade':
      if (rng.nextDouble() < 0.15) {
        l.stats.add('happiness', -3);
        return galleys
            ? 'The comito found your stash and threw it overboard.'
            : 'The jailer caught you trading and took the lot.';
      }
      final got = 1 + rng.nextInt(2);
      l.money += got;
      return 'You traded well. ${_m(l, got)} better off.';
    case 'letter':
      l.stats.add('happiness', 2);
      for (final n in l.npcs.where((n) => n.alive && n.circle == 'Family')) {
        n.addBond(3);
      }
      return 'Your letter reached home. They know you are alive.';
    case 'bribe':
      final cost = _bribeCost(l, era);
      l.money -= cost;
      if (rng.nextDouble() < 0.45 && (m['left'] as int? ?? 0) > 0) {
        m['left'] = (m['left'] as int) - 1;
        l.eraWorld['inside'] = m;
        if ((m['left'] as int) <= 0) {
          eraRelease(l);
          return 'The money did its work. Your name came off the book, and you walked out.';
        }
        return 'The money did its work. A year comes off your term.';
      }
      return 'They took the ${_m(l, cost)} and nothing changed.';
    case 'escape':
      final odds = galleys ? 0.15 : 0.2;
      final name = m['name'] as String;
      if (rng.nextDouble() < odds) {
        eraEscaped(l, name);
        return galleys
            ? 'In port you slipped the chain and swam for the shore. You are free, and hunted.'
            : 'You went over the wall in the dark. You are free, and every officer knows your name.';
      }
      l.stats.add('health', -6);
      if (m['kind'] == 'debt') {
        m['debt'] = (m['debt'] as int? ?? 0) + eraJailerFee(l, era);
      } else {
        m['left'] = (m['left'] as int? ?? 0) + 1;
      }
      l.eraWorld['inside'] = m;
      eraNote(l, 'caught trying to escape from $name');
      return 'They caught you on the wall. A beating, and more time.';
  }
  return 'Nothing happened.';
}

// ---------------- What each thing gives (for the tiles) ----------------

/// What an action gives, as short chips; bad ones flagged.
List<(String, bool)> eraYardEffects(Life l, EraRules era, String id) {
  final style = eraPrisonStyle(l, era);
  final m = eraInsideOf(l);
  final galleys = style == 'galleys';
  final debt = m?['kind'] == 'debt';
  return switch (id) {
    'cellmate' => [('+4 Happy', false), ('maybe +Smarts', false)],
    'pray' => [('+3 Happy', false), ('+1 Health', false)],
    'read' => [('+3 Smarts', false)],
    'fit' => [('+3 Health', false), ('+1 Happy', false)],
    'work' => galleys
        ? [('-3 Health', true), ('1 in 5: a year off', false)]
        : debt
        ? [('pays off the debt', false)]
        : [('+${_m(l, 1)} to ${_m(l, 2)}', false)],
    'learn' => [('+2 Smarts', false), ('+1 Happy', false)],
    'dice' => [('win or lose coins', false), ('+2 Happy', false)],
    'trade' => [('+${_m(l, 1)} to ${_m(l, 2)}', false)],
    'letter' => [('+3 family bond', false), ('+2 Happy', false)],
    'bribe' => [(_m(l, _bribeCost(l, era)), false), ('about 1 in 2: a year off', false)],
    'escape' => [
      (galleys ? '1 in 7' : '1 in 5', false),
      (debt ? 'fail: more debt' : 'fail: +1 year', true),
    ],
    'paydebt' => [('walk out today', false)],
    'petition' => [('a chance at freedom', false)],
    'beg' => [('+${_m(l, 1)} to ${_m(l, 2)}', false), ('-2 Happy', true)],
    _ => const [],
  };
}

/// A warning on risky things, or null.
String? eraYardRisk(String id) => switch (id) {
  'escape' => 'RISKY',
  'trade' => '15% CAUGHT',
  _ => null,
};

/// Whether this was already done this year.
bool eraYardUsed(Life l, String id) => l.usedActions.contains(switch (id) {
  'petition' => 'era_petition',
  'beg' => 'era_beg',
  _ => 'era_yard_$id',
});

/// How many things you have done inside this year.
int eraYardDone(Life l) =>
    l.usedActions
        .where((a) => a.startsWith('era_yard_') || a == 'era_petition' || a == 'era_beg')
        .length;

/// One way out of prison, as a lock on the cell door.
typedef EraWayOut = ({
  String id,
  String label,
  String line,
  double odds,
  bool bad,
  String? lock,
});

/// The ways out, each with its chance (or how far you are towards it).
List<EraWayOut> eraWaysOut(Life l, EraRules era) {
  final m = eraInsideOf(l);
  if (m == null) return const [];
  final kind = m['kind'] as String;
  final galleys = kind == 'galleys';
  final group = era.regionOf(l).group;
  final debt = m['debt'] as int? ?? 0;
  final feast = eraFeastRelease(l, era);
  final petitionOdds =
      (eraGraceOdds(l) * 0.6 + (l.job != null ? 0.08 : 0.0)).clamp(0.0, 1.0);
  return [
    if (kind == 'debt')
      (
        id: 'paydebt',
        label: 'Pay what you owe',
        line: l.money >= debt
            ? 'You can pay it today'
            : 'Needs ${_m(l, debt)} · you have ${_m(l, max(0, l.money))}',
        odds: debt <= 0 ? 1.0 : (max(0, l.money) / debt).clamp(0.0, 1.0),
        bad: false,
        lock: eraYardLock(l, era, 'paydebt'),
      ),
    (
      id: 'petition',
      label: switch (group) {
        'italy' || 'islands' => 'Petition for grace',
        'england' => 'Petition for a pardon',
        _ => 'Ask for mercy',
      },
      line: 'Family and guild sign it',
      odds: petitionOdds,
      bad: false,
      lock: eraYardUsed(l, 'petition') ? 'Next year.' : null,
    ),
    if (feast != null && kind == 'prison')
      (
        id: 'feast',
        label: 'Feast-day release',
        line: feast,
        odds: 0.25,
        bad: false,
        lock: 'Comes by itself',
      ),
    if (kind != 'debt')
      (
        id: 'bribe',
        label: _words[eraPrisonStyle(l, era)]!['bribe']!.$1,
        line: 'Needs ${_m(l, _bribeCost(l, era))}',
        odds: 0.45,
        bad: false,
        lock: eraYardLock(l, era, 'bribe'),
      ),
    (
      id: 'escape',
      label: galleys ? 'Slip the chain' : 'Escape',
      line: kind == 'debt' ? 'Risky · fail adds to the debt' : 'Risky · fail adds a year',
      odds: galleys ? 0.15 : 0.2,
      bad: true,
      lock: eraYardLock(l, era, 'escape'),
    ),
  ];
}
