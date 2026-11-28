import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'engine/migration.dart' as migration;
import 'engine/actions.dart';
import 'engine/careers.dart';
import 'engine/dynasty.dart';
import 'engine/era_dynasty.dart';
import 'engine/engine.dart';
import 'engine/eras.dart';
import 'engine/legends.dart';
import 'engine/past.dart';
import 'engine/timeline.dart';
import 'engine/health.dart' show endThisLifeRules;
import 'engine/meta.dart';
import 'engine/community.dart' show emigrateTo;
import 'engine/currency.dart';
import 'engine/models.dart';
import 'engine/realty.dart' show propertySceneIds;
import 'engine/relationships.dart';
import 'engine/storylet.dart';
import 'engine/variants.dart';
import 'engine/profile.dart';
import 'engine/scenes.dart';
import 'engine/world.dart';
import 'sound.dart';
import 'engine/watchlist.dart';

/// Holds the current life, talks to the engine and saves on the device
/// after every change (offline-first; cloud sync comes in Phase 3).
class GameController extends ChangeNotifier {
  /// Money everywhere is shown in the currency of where you live.
  @override
  void notifyListeners() {
    if (life != null) activeCountry = life!.country;
    super.notifyListeners();
  }

  static const _saveKey = 'relivable.life.v1';

  /// The player's one world, saved apart from the current life so it
  /// survives every life that ends.
  static const _worldKey = 'relivable.world.v1';
  static const _profileKey = 'relivable.profile.v1';

  /// The Timeline of the current Legend or timeline life (timeline.dart).
  static const _timelineKey = 'relivable.timeline.v1';

  /// The last few birthdays of the current life, for Rewind.
  static const _rewindKey = 'relivable.rewind.v1';
  static const _rewindDepth = 6;

  Profile profile = Profile();
  final List<Map<String, dynamic>> _snapshots = [];

  GameEngine? engine;
  Life? life;
  Storylet? pendingEvent;
  Outcome? lastOutcome;
  bool loading = true;

  String? loadError;

  Future<void> load() async {
    try {
      await _load();
    } catch (e, st) {
      loadError = '$e';
      debugPrint('Relivable load failed: $e\n$st');
      loading = false;
      notifyListeners();
    }
  }

  Future<void> _load() async {
    final list = <Storylet>[
      for (final file in storyletFiles)
        ...(jsonDecode(
          await rootBundle.loadString('assets/storylets/$file'),
        ) as List).map((e) => Storylet.fromJson(Map<String, dynamic>.from(e))),
    ];
    // Eras and Legends (eras.dart, legends.dart): their events are tagged,
    // so modern lives never see them.
    for (final file in eraFiles) {
      registerEra(
        EraRules.fromJson(
          jsonDecode(await rootBundle.loadString('assets/eras/$file')),
        ),
      );
    }
    for (final file in legendFiles) {
      registerLegend(
        Legend.fromJson(
          jsonDecode(await rootBundle.loadString('assets/legends/$file')),
        ),
      );
    }
    list.addAll(timelineStorylets());
    engine = GameEngine(list);
    final prefs = await SharedPreferences.getInstance();
    final tl = prefs.getString(_timelineKey);
    if (tl != null) {
      try {
        engine!.timeline = Timeline.fromJson(jsonDecode(tl));
      } catch (_) {}
    }
    Sound.instance.enabled = prefs.getBool('relivable.sound') ?? true;
    final world = prefs.getString(_worldKey);
    if (world != null) {
      try {
        engine!.world = World.fromJson(jsonDecode(world));
      } catch (_) {
        // A damaged world file starts a fresh history rather than blocking play.
      }
    }
    final prof = prefs.getString(_profileKey);
    if (prof != null) {
      try {
        profile = Profile.fromJson(jsonDecode(prof));
      } catch (_) {}
    }
    final snaps = prefs.getString(_rewindKey);
    if (snaps != null) {
      try {
        _snapshots.addAll([
          for (final s in jsonDecode(snaps) as List)
            Map<String, dynamic>.from(s),
        ]);
      } catch (_) {}
    }
    final saved = prefs.getString(_saveKey);
    if (saved != null) {
      Map<String, dynamic>? j;
      try {
        j = jsonDecode(saved) as Map<String, dynamic>;
        life = Life.fromJson(Map<String, dynamic>.from(j['life']));
      } catch (_) {
        life = null;
        // Keep the unreadable save aside instead of overwriting it, so it
        // can be recovered by a later version.
        await prefs.setString('$_saveKey.unreadable', saved);
      }
      // An unfinished event is rebuilt from its full key; if that fails the
      // life carries on without it rather than being lost.
      final pid = j?['pending'] as String?;
      if (life != null && pid != null) {
        try {
          pendingEvent = pid.startsWith('scene:')
              ? buildScene(life!.currentScene ?? pid.substring(6), life!)
              : engine!.storylets.where((s) => s.id == pid).firstOrNull;
        } catch (_) {
          pendingEvent = null;
        }
        if (pendingEvent == null) {
          life!.currentScene = null;
          life!.feed.add(
            FeedEntry(
              life!.age,
              'An unfinished moment from last time could not be picked up again.',
              kind: 'nudge',
            ),
          );
        }
      }
    }
    loading = false;
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    if (engine != null) {
      await prefs.setString(_worldKey, jsonEncode(engine!.world.toJson()));
    }
    await prefs.setString(_profileKey, jsonEncode(profile.toJson()));
    await prefs.setString(_rewindKey, jsonEncode(_snapshots));
    final t = engine?.timeline;
    if (t != null) {
      await prefs.setString(_timelineKey, jsonEncode(t.toJson()));
    } else {
      await prefs.remove(_timelineKey);
    }
    if (life == null) {
      await prefs.remove(_saveKey);
      return;
    }
    await prefs.setString(
      _saveKey,
      jsonEncode({'life': life!.toJson(), 'pending': pendingEvent?.id}),
    );
  }

  void startLife({
    String? firstName,
    String? gender,
    String? country,
    int? seed,
    String? family,
    String? identity,
    String? pronouns,
    String? interest,
  }) {
    life =
        engine!.newLife(
            seed: seed,
            firstName: firstName,
            gender: gender,
            countryName: country,
            family: family,
          )
          ..genderIdentity = identity ?? ''
          ..pronouns = pronouns ?? ''
          ..attractedTo = interest ?? ''
          ..difficulty = profile.difficulty
          ..ironman = profile.ironman
          ..classic = profile.classic;
    _snapshots.clear();
    pendingEvent = null;
    lastOutcome = null;
    _save();
    notifyListeners();
  }

  // ---------------- Legends (legends.dart, past.dart) ----------------

  /// The Legend of the current life, if any.
  Legend? get legend => legendRegistry[life?.legendId];

  /// Legends you can start. Test Legends show only in debug builds.
  List<Legend> get playableLegends => [
    for (final l in legendRegistry.values)
      if (!l.test || kDebugMode) l,
  ];

  /// Starts a Legend's life on a new Timeline of its era.
  void startLegendLife(String id, {int? seed}) {
    final l = legendRegistry[id]!;
    final era = eraRegistry[l.era]!;
    final t = Timeline(
      id: '${l.id}_${DateTime.now().millisecondsSinceEpoch}',
      era: l.era,
      startYear: era.from,
      legendId: l.id,
    );
    engine!.timeline = t;
    life = startLegend(l, t, seed: seed)
      ..difficulty = profile.difficulty
      ..ironman = profile.ironman;
    _snapshots.clear();
    pendingEvent = null;
    lastOutcome = null;
    _save();
    notifyListeners();
  }

  /// Debug: an ordinary person of the era (Phase 2 test bed; players get
  /// these with Beyond Time).
  void startEraLife({
    String era = 'renaissance',
    int? year,
    String? region,
    int? seed,
  }) {
    final rules = eraRegistry[era]!;
    final born = year ?? rules.from;
    final t = Timeline(
      id: '${era}_${DateTime.now().millisecondsSinceEpoch}',
      era: era,
      startYear: born,
    );
    engine!.timeline = t;
    life = startTimelineLife(rules, t, seed: seed, year: born, regionId: region)
      ..difficulty = profile.difficulty
      ..ironman = profile.ironman;
    _snapshots.clear();
    pendingEvent = null;
    lastOutcome = null;
    _save();
    notifyListeners();
  }

  /// Beyond Time 3A: found a house in the era's first year. The charter
  /// (era_charter_screen.dart) picks the place, the family you are born
  /// into, your name and the house's name.
  void foundHouse({
    required String region,
    required int status,
    required String gender,
    required String firstName,
    required String surname,
    String era = 'renaissance',
    int? seed,
  }) {
    final rules = eraRegistry[era]!;
    final s = seed ?? Random().nextInt(1 << 30);
    final house = eraHouseName(rules, region, surname);
    final t = Timeline(
      id: '${era}_${DateTime.now().millisecondsSinceEpoch}',
      era: era,
      startYear: rules.from,
      house: house,
    );
    engine!.timeline = t;
    final l = startTimelineLife(
      rules,
      t,
      seed: s,
      year: rules.from,
      regionId: region,
      status: status,
      gender: gender,
      firstName: firstName,
      surname: surname,
    )
      ..difficulty = profile.difficulty
      ..ironman = profile.ironman;
    l.eraWorld['house'] = house;
    t.log.add('${rules.from}: $house was founded in ${l.city}.');
    life = l;
    _snapshots.clear();
    pendingEvent = null;
    lastOutcome = null;
    _save();
    notifyListeners();
  }

  /// Who can carry the house on when an era life ends.
  List<EraHeir> eraHeirs() {
    final l = life;
    final era = eraRegistry[l?.era];
    if (l == null || era == null) return const [];
    return eraHeirsOf(l, era);
  }

  /// Why the house can't go on (the era's end, the cap), or null.
  String? eraHeirBlocked() {
    final l = life;
    final era = eraRegistry[l?.era];
    if (l == null || era == null || engine?.timeline == null) {
      return 'This life has no house to carry on.';
    }
    return eraHeirLock(l, era);
  }

  /// Continues the house as [heir] in the same Timeline. With [leap], a
  /// young heir's childhood is skipped and the Chronicle of those years
  /// is returned.
  List<EraChronicleLine> continueEraHeir(EraHeir heir, {bool leap = false}) {
    final old = life!;
    final era = eraRegistry[old.era]!;
    final t = engine!.timeline!;
    final next = eraHeirLife(old, heir, era, t);
    final chronicle = leap ? eraLeap(next, era, t) : <EraChronicleLine>[];
    life = next;
    pendingEvent = null;
    lastOutcome = null;
    _snapshots.clear();
    _save();
    notifyListeners();
    return chronicle;
  }

  /// Beyond Time is for playtesters until store purchases exist: a code in
  /// Settings switches it on.
  bool get beyondTimeOpen => profile.beyondTime || kDebugMode;

  /// Checks a playtester code; true when it opened Beyond Time.
  bool tryPlaytesterCode(String code) {
    if (code.trim().toUpperCase() != beyondTimeCode) return false;
    updateProfile((p) => p.beyondTime = true);
    return true;
  }

  /// Places a timeline life can travel to this year (eras.dart), or none
  /// if it already made a journey this year.
  List<Journey> journeys() {
    final l = life;
    final era = eraRegistry[l?.era];
    if (l == null || era == null || !l.alive) return const [];
    if (l.flags.containsKey('journey_${l.year}')) return const [];
    return journeysFrom(l, era);
  }

  /// Makes a journey in a timeline life.
  ActionResult journey(Journey j) {
    final busy = busyReason;
    if (busy != null) return ActionResult(busy);
    final l = life!;
    final era = eraRegistry[l.era]!;
    _snapshot();
    final text = makeJourney(l, era, j, Random(l.seed ^ (l.year * 7919)));
    l.feed.add(FeedEntry(l.age, text, kind: 'action'));
    _save();
    notifyListeners();
    return ActionResult(text);
  }

  /// Work and school in an era life (era_path.dart): takes a job, rises
  /// in the trade, enrols at school and so on.
  ActionResult eraAct(String Function(Life, EraRules, Random) act) {
    final busy = busyReason;
    if (busy != null) return ActionResult(busy);
    final l = life!;
    final era = eraRegistry[l.era]!;
    _snapshot();
    final text = act(
      l,
      era,
      Random(l.seed ^ (l.year * 6271) ^ l.usedActions.length),
    );
    _save();
    notifyListeners();
    return ActionResult(text);
  }

  /// The law, health and faith in an era life (era_justice, era_health,
  /// era_faith): like [eraAct], and a hearing it queues opens at once on
  /// the Life tab.
  ActionResult eraLifeAct(String Function(Life, EraRules, Random) act) {
    final r = eraAct(act);
    if (life != null && life!.sceneQueue.isNotEmpty) {
      _sceneAfterAction();
      _save();
      notifyListeners();
    }
    return r;
  }

  /// The past the last finished Legend life left behind, ready to link.
  PastRecord? lastLegendPast;

  bool get pastLinked => engine?.world.past != null;

  /// Debug: links the saved sample past (assets/past) as this world's
  /// history, or unlinks it.
  Future<void> toggleSamplePast() async {
    final w = engine!.world;
    if (w.past != null) {
      w.unlinkPast();
    } else {
      w.linkPast(
        PastRecord.fromJson(
          jsonDecode(
            await rootBundle.loadString('assets/past/sample_renaissance.json'),
          ),
        ),
      );
    }
    _save();
    notifyListeners();
  }

  /// Links the last Legend life's timeline as this world's history.
  void linkLastLegendPast() {
    final p = lastLegendPast;
    if (p == null) return;
    engine!.world.linkPast(p);
    _save();
    notifyListeners();
  }

  void endLife() {
    final ended = life;
    if (ended != null && ended.era != null) {
      // A timeline life never writes into the modern world; its past can
      // be linked as history instead.
      final l = legendRegistry[ended.legendId];
      final t = engine!.timeline;
      if (l != null && t != null && ended.fate != null) {
        lastLegendPast = PastRecord.fromLegendLife(ended, t, l);
      }
      engine!.timeline = null;
      life = null;
    }
    if (life != null) engine!.world.recordLife(life!);
    life = null;
    pendingEvent = null;
    lastOutcome = null;
    _snapshots.clear();
    _save();
    notifyListeners();
  }

  /// The life is over (death, or the very rare 120-year limit).
  bool get sliceFinished =>
      life != null &&
      (!life!.alive ||
          (life!.age >= sliceEndAge &&
              pendingEvent == null &&
              lastOutcome == null));

  // ---------------- Dynasty (plan Social §4) ----------------

  int get generationCap => dynastyCap(plus: profile.plus);

  /// Continue the family as one of the children.
  void continueAsHeir(Npc heir) {
    final old = life!;
    recordLifeEnd(old, profile);
    engine!.world.recordLife(old);
    life = heirLife(old, heir);
    engine!.world.ensureYear(life!.year, life!.country, life!.city);
    life!.quotes = Map.of(engine!.world.pricesFor(life!.year));
    pendingEvent = null;
    lastOutcome = null;
    _snapshots.clear();
    _save();
    notifyListeners();
  }

  /// "End this life" (plan HE: neutral, out of character): straight to the
  /// recap. The helpline panel shows once per session before it.
  bool helplineShown = false;

  void endThisLife() {
    if (life == null) return;
    endThisLifeRules(life!);
    recordLifeEnd(life!, profile);
    pendingEvent = null;
    lastOutcome = null;
    _save();
    notifyListeners();
  }

  /// Why nothing else can start right now, or null. An event on screen, or
  /// the next step of one, has to be finished first.
  String? get busyReason {
    final l = life;
    if (l == null) return null;
    if (!l.alive) return 'This life is over.';
    if (pendingEvent != null) return 'Finish the event on the Life tab first.';
    if (l.sceneQueue.isNotEmpty) {
      return lastOutcome != null
          ? 'Tap Continue on the Life tab to finish what you started.'
          : 'Something is waiting for you on the Life tab.';
    }
    return null;
  }

  // ---- Sunset Strip: the look of Wealth › Real estate ----
  int _hubTab = 0;
  bool _realtyPage = false;

  /// True while the Real estate page is on screen: the game wears Sunset
  /// Strip (theme.dart) until you leave it.
  ///
  /// Property scenes (house hunting, viewings, auctions, tenants, sales...)
  /// and their outcomes wear it too, on whichever tab they play.
  bool get sunsetLook =>
      (_realtyPage && _hubTab == 3) ||
      _isPropertyScene(pendingEvent) ||
      (lastOutcome != null && _propertyOutcome);

  /// Whether the outcome on screen came from a property scene.
  bool _propertyOutcome = false;

  static bool _isPropertyScene(Storylet? s) =>
      s != null &&
      s.id.startsWith('scene:') &&
      propertySceneIds.contains(s.id.substring(6).split(':').first);

  /// The hub's visible tab (3 is Wealth).
  set hubTab(int i) {
    final was = sunsetLook;
    _hubTab = i;
    if (sunsetLook != was) notifyListeners();
  }

  /// Whether the Wealth tab is showing its Real estate section.
  set realtyPage(bool on) {
    final was = sunsetLook;
    _realtyPage = on;
    if (sunsetLook != was) notifyListeners();
  }

  // ---- Back Alley: the look of Activities › Crime ----
  bool _crimePage = false;

  /// Whether the outcome on screen came from a crime scene.
  bool _crimeOutcome = false;

  /// True while the Crime activities page is open, a crime scene (a job,
  /// a heist, a crew, an arrest) is waiting, or its outcome is showing.
  bool get alleyLook =>
      _crimePage ||
      _isCrimeScene(pendingEvent) ||
      (lastOutcome != null && _crimeOutcome);

  static bool _isCrimeScene(Storylet? s) =>
      s != null && s.category.toLowerCase() == 'crime';

  /// Whether Activities is showing its Crime category.
  set crimePage(bool on) {
    final was = alleyLook;
    _crimePage = on;
    if (alleyLook != was) notifyListeners();
  }

  /// Set when the Life tab should come to the front (an event opened from
  /// another tab or screen). The hub reads and clears it.
  bool wantLifeTab = false;

  void goToEvent() {
    wantLifeTab = true;
    notifyListeners();
  }

  /// Shows any scene queued from a screen (identity changes...).
  void showQueued() {
    _sceneAfterAction();
    _save();
    notifyListeners();
  }

  /// Queues a scene from a screen (Health screen "Get support"...) and
  /// shows it on the Life tab.
  void openScene(String id) {
    if (life == null || busyReason != null) return;
    life!.sceneQueue.add(id);
    _sceneAfterAction();
    _save();
    notifyListeners();
  }

  // ---------------- Rewind (plan CL-021/023) ----------------

  /// Ages you can go back to (start of that year), newest first.
  List<int> get rewindAges => [
    for (final s in _snapshots.reversed) s['age'] as int,
  ];

  /// Null when Rewind is allowed, otherwise why not.
  String? get rewindLock {
    final l = life;
    if (l == null) return 'No life';
    if (l.ironman) return 'Ironman lives cannot rewind';
    if (_snapshots.isEmpty) return 'Nothing to rewind to yet';
    if (!profile.plus && l.rewindsUsed >= 1) {
      return 'Your free Rewind for this life is used (Plus: unlimited)';
    }
    return null;
  }

  void rewindTo(int age) {
    if (rewindLock != null) return;
    final i = _snapshots.lastIndexWhere((s) => s['age'] == age);
    if (i < 0) return;
    final used = life!.rewindsUsed + 1;
    life = Life.fromJson(Map<String, dynamic>.from(_snapshots[i]['life']))
      ..rewindsUsed = used;
    life!.feed.add(
      FeedEntry(
        life!.age,
        'You rewound time to age ${life!.age}.',
        kind: 'milestone',
      ),
    );
    _snapshots.removeRange(i, _snapshots.length);
    pendingEvent = null;
    lastOutcome = null;
    _save();
    notifyListeners();
  }

  void _snapshot() {
    final l = life!;
    if (!l.alive) return;
    _snapshots.add({'age': l.age, 'life': jsonDecode(jsonEncode(l.toJson()))});
    if (_snapshots.length > _rewindDepth) _snapshots.removeAt(0);
  }

  // ---------------- Settings ----------------

  void updateProfile(void Function(Profile p) change) {
    change(profile);
    if (life != null) life!.classic = profile.classic;
    _save();
    notifyListeners();
  }

  /// After an activity, a queued scene (interview, trial...) opens at once.
  void _sceneAfterAction() {
    if (pendingEvent == null && life != null && life!.sceneQueue.isNotEmpty) {
      pendingEvent = engine!.nextScene(life!);
    }
  }

  /// The big things from the last birthday (deaths, arrests, diagnoses,
  /// births...), shown in a pop-up so they are not lost in the feed.
  List<String> yearHighlights = const [];

  /// Pins or unpins a watchlist item (watchlist.dart).
  void togglePinned(String key) {
    if (life == null) return;
    togglePin(life!, key);
    _save();
    notifyListeners();
  }

  void ageUp() {
    if (life == null || pendingEvent != null) return;
    lastOutcome = null;
    if (life!.sceneQueue.isNotEmpty) {
      _sceneAfterAction();
      _save();
      notifyListeners();
      return;
    }
    Sound.instance.ageUp();
    _snapshot();
    final seen = life!.feed.length;
    pendingEvent = engine!.ageUp(life!);
    yearHighlights = bigNews(life!.feed.skip(seen));
    final freeze = recordPlayDay(profile, DateTime.now());
    if (freeze != null) toasts.add(freeze);
    _meta(['age']);
    _save();
    notifyListeners();
  }

  // ---------------- Meta (achievements, goals, challenges) ----------------

  /// Short notices shown at the top of the screen, oldest first.
  final List<String> toasts = [];

  late final Set<String> _storyIds = {for (final s in engine!.storylets) s.id};

  void _meta(List<String> events) {
    final l = life;
    if (l == null) return;
    final now = DateTime.now();
    for (final e in events) {
      toasts.addAll(trackGoal(profile, e, now));
    }
    toasts.addAll(checkMeta(l, profile, storyIds: _storyIds));
    toasts.addAll(trackChallenge(profile, l, now));
    if (!l.alive) recordLifeEnd(l, profile);
  }

  /// Counts an event that happens outside actions (a social post...).
  void trackEvent(String event) {
    _meta([event]);
    _save();
    notifyListeners();
  }

  /// Plays an archived weekly challenge (null = this week).
  void playChallenge(String? week) {
    profile.activeWeek = week;
    _save();
    notifyListeners();
  }

  void choose(Choice choice, {double? score}) {
    // A second tap on a card that is already fading away does nothing.
    if (life == null ||
        pendingEvent == null ||
        !pendingEvent!.choices.contains(choice)) {
      return;
    }
    _propertyOutcome = _isPropertyScene(pendingEvent);
    _crimeOutcome = _isCrimeScene(pendingEvent);
    lastOutcome = engine!.choose(life!, pendingEvent!, choice, score: score);
    Sound.instance.outcome(
      lastOutcome!.tone,
      text: lastOutcome!.text,
      money: lastOutcome!.moneyDelta,
    );
    pendingEvent = null;
    _meta(['choice']);
    _save();
    notifyListeners();
  }

  /// "Continue" on an outcome: the next step of the same story follows
  /// straight away.
  void dismissOutcome() {
    lastOutcome = null;
    _sceneAfterAction();
    _save();
    notifyListeners();
  }

  /// Runs a Wealth-tab money action (deposit, loan, sell...) and saves.
  T wealth<T>(T Function(Life life) action) {
    final r = action(life!);
    _sceneAfterAction();
    _meta(const []);
    _save();
    notifyListeners();
    return r;
  }

  // Results play their own good/bad sound when the pop-up opens.
  ActionResult applyForJob(Career career) {
    final busy = busyReason;
    if (busy != null) return ActionResult(busy);
    final r = engine!.applyForJob(life!, career);
    _sceneAfterAction();
    _save();
    notifyListeners();
    return r;
  }

  ActionResult runAction(
    GameAction action, {
    double? score,
    ActionVariant? variant,
    Npc? who,
  }) {
    final busy = busyReason;
    if (busy != null) return ActionResult(busy);
    final r = engine!.runAction(
      life!,
      action,
      score: score,
      variant: variant,
      who: who,
    );
    _sceneAfterAction();
    _meta([
      'action:${action.id}',
      'category:${action.category}',
      if (action.category == 'Crime') 'crime',
    ]);
    _save();
    notifyListeners();
    return r;
  }

  /// Moving abroad to [country], chosen on the Move abroad screen: the
  /// same activity (energy, once a year, the feed) with the country set.
  ActionResult emigrate(String country) {
    final a = engine!.actions.firstWhere((x) => x.id == 'emigrate');
    return runAction(
      GameAction(
        id: a.id,
        label: a.label,
        category: a.category,
        keywords: a.keywords,
        minAge: a.minAge,
        extraCheck: a.extraCheck,
        run: (l, rng) => ActionResult(emigrateTo(l, country, rng)),
      ),
    );
  }

  /// Crossing to [country] without a visa by [route] (migration.dart),
  /// from the Move abroad screen: counts as this year's move.
  ActionResult migrateIllegally(String country, String route) {
    final a = engine!.actions.firstWhere((x) => x.id == 'emigrate');
    return runAction(
      GameAction(
        id: a.id,
        label: 'Cross without a visa',
        category: a.category,
        keywords: a.keywords,
        minAge: 16,
        extraCheck: (l) => migration.migrateLock(l, route),
        run: (l, rng) =>
            ActionResult(migration.migrateIllegally(l, country, route, rng)),
      ),
    );
  }

  /// Runs a person interaction from the People tab or the action search.
  ActionResult interact(
    Npc npc,
    Interaction interaction, {
    InteractionVariant? variant,
  }) {
    final busy = busyReason;
    if (busy != null) return ActionResult(busy);
    final r = engine!.interact(life!, npc, interaction, variant: variant);
    _sceneAfterAction();
    _meta(['interaction:${npc.circle}']);
    _save();
    notifyListeners();
    return r;
  }

  bool get soundOn => Sound.instance.enabled;

  Future<void> setSound(bool on) async {
    Sound.instance.enabled = on;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('relivable.sound', on);
  }
}

const _bigKinds = {
  'news',
  'milestone',
  'serious',
  'chronic',
  'mind',
  'title',
  'career',
  'risk',
  'house',
  'grudge',
};

final _bigWords = RegExp(
  r'\b(died|dies|death|passed away|funeral|arrest|prison|released|parole|'
  r'fired|laid off|diagnos|divorc|born|pregnan|inherit|evict|bankrupt|'
  r'warrant|recaptur|solitary|burgl|stolen|flood|fire|crash|accident|'
  r'cancer|heart attack|engaged|married|broke up|left you|it is over|'
  r'promot|lottery|lawsuit|sued|deport|amnesty|asylum|legal status|'
  r'billionaire|richest|rich list|Lieutenant|Underboss|Boss of|informant|'
  r'grandchild|grandparent|will is read|estate)',
  caseSensitive: false,
);

/// The feed lines worth stopping the player for, at most five.
List<String> bigNews(Iterable<FeedEntry> entries) => [
  for (final e in entries)
    if (e.kind != 'summary' &&
        e.kind != 'action' &&
        e.kind != 'world' &&
        (_bigKinds.contains(e.kind) || _bigWords.hasMatch(e.text)))
      e.text,
].take(5).toList();
