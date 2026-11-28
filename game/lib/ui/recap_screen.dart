import 'package:flutter/material.dart';

import 'era_house_screens.dart';

import '../engine/dynasty.dart';
import '../engine/era_dynasty.dart';
import '../engine/legends.dart';
import '../engine/lifespan.dart';
import '../engine/models.dart';
import '../engine/recap.dart';
import '../game_controller.dart';
import '../theme.dart';
import 'life_recap.dart';
import 'me_screens.dart';
import 'widgets.dart';

/// The end of a life (plan S60/S61): tombstone with epitaph and cause, the
/// Life Title with its rule, the moments that mattered, the life's place in
/// history, then Rewind or a new life.
class RecapScreen extends StatelessWidget {
  const RecapScreen({super.key, required this.controller});
  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final life = controller.life!;
    final engine = controller.engine!;
    final title = titleFor(life);
    final closest = [...life.npcs]..sort((a, b) => b.bond.compareTo(a.bond));
    final memories = life.flags.values.toList()
      ..sort((a, b) => a.age.compareTo(b.age));
    final mine = engine.world.ledger
        .where((s) => s.person == life.fullName)
        .toList();
    final rarityColor = switch (title.rarity) {
      'Legendary' => NF.orange,
      'Rare' => NF.blue,
      'Uncommon' => const Color(0xFF5EE6A8),
      _ => NF.soft,
    };
    return Scaffold(
      backgroundColor: NF.bg,
      body: GlowBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  // Tombstone
                  Container(
                    padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
                    decoration: BoxDecoration(
                      color: NF.surface,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(120),
                        bottom: Radius.circular(18),
                      ),
                      border: Border.all(color: NF.borderStrong),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.local_florist_rounded,
                          color: NF.orange,
                          size: 28,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          life.fullName,
                          textAlign: TextAlign.center,
                          style: NF.sora(26, weight: FontWeight.w700),
                        ),
                        Text(
                          '${life.birthYear} – ${life.year}',
                          style: NF.sora(15, color: NF.soft),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          '"${title.epitaph}"',
                          textAlign: TextAlign.center,
                          style: NF
                              .sora(16, color: NF.text, height: 1.5)
                              .copyWith(fontStyle: FontStyle.italic),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          life.alive
                              ? 'Lived to ${life.age}'
                              : 'Died at ${life.age} · ${life.causeOfDeath}',
                          style: NF.sora(13, color: NF.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    style: primaryButton().copyWith(
                      minimumSize: const WidgetStatePropertyAll(
                        Size.fromHeight(52),
                      ),
                    ),
                    icon: const Icon(Icons.auto_stories_rounded),
                    label: const Text('Your Life Recap'),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => LifeRecapScreen(controller: controller),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (!life.alive) ...[
                    _funeral(funeralFor(life)),
                    const SizedBox(height: 12),
                  ],
                  // Your house's history from the linked past (past.dart).
                  if (recapHouse(life).isNotEmpty) ...[
                    NFCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            recapHouse(life).first,
                            style: NF.sora(15, weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 6),
                          for (final line in recapHouse(life).skip(1))
                            Text(line, style: NF.sora(13, color: NF.soft)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  // Life Title with transparent scoring
                  NFCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.workspace_premium_rounded,
                              color: rarityColor,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Life Title',
                                style: NF.sora(13, color: NF.muted),
                              ),
                            ),
                            Text(
                              title.rarity,
                              style: NF.sora(
                                12,
                                weight: FontWeight.w700,
                                color: rarityColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          title.name,
                          style: NF.sora(22, weight: FontWeight.w700),
                        ),
                        Text(
                          'Earned for: ${title.why}',
                          style: NF.sora(13, color: NF.soft),
                        ),
                        for (final t in minorTitles(life))
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              'Also: ${t.name} · ${t.why}',
                              style: NF.sora(13, color: NF.soft),
                            ),
                          ),
                        if (almostTitle(life) case (final t, final p))
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              'Almost: ${t.name} (${(p * 100).round()}%) · ${t.why}',
                              style: NF.sora(13, color: NF.muted),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  NFCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${life.job ?? (life.retired ? 'Retired' : 'No job')} · net worth ${money(life.netWorth)}',
                          style: NF.sora(15, color: NF.soft),
                        ),
                        if (closest.isNotEmpty)
                          Text(
                            'Closest to ${closest.first.name} (${closest.first.bond}%)',
                            style: NF.sora(15, color: NF.soft),
                          ),
                        const SizedBox(height: 16),
                        SectionLabel('Moments that mattered', color: NF.blue),
                        const SizedBox(height: 8),
                        if (memories.isEmpty)
                          Text(
                            'A quiet life.',
                            style: NF.sora(14, color: NF.muted),
                          ),
                        for (final m in memories.take(8))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              'Age ${m.age} · ${engine.fill(m.label, life)}',
                              style: NF.sora(14, color: NF.soft),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Your place in history (plan WL-006)
                  NFCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.public_rounded,
                              color: NF.blue,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Your place in history',
                                style: NF.sora(15, weight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        // A Legend: the Fate this life met, and how close
                        // it stayed to history.
                        if (legendFate(life) case final f?) ...[
                          Text(
                            f.title,
                            style: NF.sora(16, weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(f.text, style: NF.sora(14, color: NF.soft)),
                          const SizedBox(height: 6),
                          Text(
                            'Chronicle ${life.chronicle}%: how close you stayed to history.',
                            style: NF.sora(13, color: NF.muted),
                          ),
                        ] else if (mine.isEmpty)
                          Text(
                            'The papers never wrote about you. The people who loved you will remember.',
                            style: NF.sora(14, color: NF.soft),
                          ),
                        for (final s in mine)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              '${s.year} · ${s.headline}',
                              style: NF.sora(14, color: NF.soft),
                            ),
                          ),
                        if (engine.world.reputation(life.surname) != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            engine.world.reputation(life.surname)!,
                            style: NF.sora(13, color: NF.muted),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (life.lineage.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _dynastyRecap(life),
                  ],
                  const SizedBox(height: 20),
                  if (controller.rewindLock == null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: OutlinedButton.icon(
                        style: secondaryButton().copyWith(
                          minimumSize: const WidgetStatePropertyAll(
                            Size.fromHeight(52),
                          ),
                        ),
                        icon: const Icon(Icons.history_toggle_off_rounded),
                        label: const Text('Rewind'),
                        onPressed: () => showRewind(context, controller),
                      ),
                    ),
                  if (life.era == null) ...[
                    _dynasty(context, life),
                    const SizedBox(height: 10),
                  ] else ...[
                    // Beyond Time: the house goes on in the same timeline.
                    _eraHouse(context, life),
                    const SizedBox(height: 10),
                  ],
                  // A Legend's timeline can become the modern world's
                  // history (past.dart): its house, feuds and inventions.
                  if (life.legendId != null && life.fate != null) ...[
                    FilledButton.icon(
                      style: primaryButton().copyWith(
                        minimumSize: const WidgetStatePropertyAll(
                          Size.fromHeight(56),
                        ),
                      ),
                      icon: const Icon(Icons.auto_stories_rounded),
                      label: const Text("Make this your world's history"),
                      onPressed: () {
                        controller.endLife();
                        controller.linkLastLegendPast();
                      },
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Your modern lives will be born into the world this '
                      'life left behind: its family, feuds and inventions.',
                      textAlign: TextAlign.center,
                      style: NF.sora(12, color: NF.muted),
                    ),
                    const SizedBox(height: 12),
                  ],
                  FilledButton(
                    style: orangeButton().copyWith(
                      minimumSize: const WidgetStatePropertyAll(
                        Size.fromHeight(56),
                      ),
                    ),
                    onPressed: controller.endLife,
                    child: const Text('Live another life'),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    life.legendId != null
                        ? 'Your modern world carries on as it was unless you make this its history.'
                        : life.era != null
                        ? 'Your modern world carries on as it was.'
                        : 'Your world remembers this life. The next one starts in ${life.year}.',
                    textAlign: TextAlign.center,
                    style: NF.sora(12, color: NF.muted),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Who came, who spoke and who stayed away.
  Widget _funeral(Funeral f) => NFCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.local_florist_rounded, color: NF.orange, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'The funeral',
                style: NF.sora(15, weight: FontWeight.w700),
              ),
            ),
            Text(
              f.attendance == 1 ? '1 came' : '${f.attendance} came',
              style: NF.sora(12, color: NF.muted),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          '${funeralTypes[f.type] ?? 'A cremation'}.${f.speaker == null ? ' Only the officiant spoke.' : ' ${f.speaker} gave the eulogy.'}',
          style: NF.sora(14, color: NF.soft),
        ),
        for (final line in f.eulogy)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              line,
              style: NF
                  .sora(14, color: NF.text, height: 1.45)
                  .copyWith(fontStyle: FontStyle.italic),
            ),
          ),
        if (f.absent.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              '${f.absent.join(' and ')} did not come.',
              style: NF.sora(13, color: NF.muted),
            ),
          ),
      ],
    ),
  );

  /// Every generation of the family on one card.
  Widget _dynastyRecap(Life life) => NFCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.account_tree_rounded, color: NF.blue, size: 20),
            const SizedBox(width: 8),
            Text(
              'The ${life.surname} dynasty',
              style: NF.sora(15, weight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (final line in dynastyLines(life))
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(line, style: NF.sora(13, color: NF.soft)),
          ),
      ],
    ),
  );

  /// Beyond Time: continue the house as an heir in the same timeline, or
  /// why it can't go on (the era's end, 40 generations).
  Widget _eraHouse(BuildContext context, Life life) {
    if (!controller.beyondTimeOpen) return const SizedBox.shrink();
    final blocked = controller.eraHeirBlocked();
    if (blocked != null) {
      return NFCard(child: Text(blocked, style: NF.sora(14, color: NF.soft)));
    }
    final house = eraHouseOf(life, controller.engine?.timeline);
    return FilledButton.icon(
      style: primaryButton().copyWith(
        minimumSize: const WidgetStatePropertyAll(Size.fromHeight(56)),
      ),
      icon: const Icon(Icons.account_tree_rounded),
      label: Text(
        'Continue $house · Generation ${life.generation + 1} of $eraGenerationCap',
        textAlign: TextAlign.center,
      ),
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => EraHeirScreen(controller: controller),
        ),
      ),
    );
  }

  /// Continue as an heir, or the dynasty's end (plan GE-001/003).
  Widget _dynasty(BuildContext context, Life life) {
    final heirs = heirsOf(life);
    final cap = controller.generationCap;
    if (heirs.isEmpty) {
      return Text(
        life.generation > 1
            ? 'The ${life.surname} line ends here, after ${life.generation} generations.'
            : 'No children to carry on the family.',
        textAlign: TextAlign.center,
        style: NF.sora(13, color: NF.muted),
      );
    }
    if (life.generation >= cap) {
      return NFCard(
        child: Text(
          cap < 8
              ? 'Generation ${life.generation} of $cap: your dynasty is saved here. Relivable Plus continues a dynasty to Generation 8.'
              : 'Dynasty complete: eight generations of ${life.surname}s. Their story is in the history books.',
          style: NF.sora(14, color: NF.soft),
        ),
      );
    }
    return FilledButton.icon(
      style: primaryButton().copyWith(
        minimumSize: const WidgetStatePropertyAll(Size.fromHeight(56)),
      ),
      icon: const Icon(Icons.family_restroom_rounded),
      label: Text(
        'Continue as an heir · Generation ${life.generation + 1} of $cap',
      ),
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => HeirPicker(controller: controller)),
      ),
    );
  }
}

/// Heir cards: age, stats, what they inherit and their memory of you
/// (plan GE-004).
class HeirPicker extends StatelessWidget {
  const HeirPicker({super.key, required this.controller});
  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final life = controller.life!;
    final heirs = heirsOf(life);
    return Scaffold(
      backgroundColor: NF.bg,
      appBar: AppBar(
        backgroundColor: NF.bg,
        title: Text(
          'Choose your heir',
          style: NF.sora(18, weight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          Text(
            'Estate after debts and tax: ${money(estateOf(life))}. The heir keeps their own memories and relationships.',
            style: NF.sora(13, color: NF.muted),
          ),
          const SizedBox(height: 12),
          for (final h in heirs)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: NFCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Avatar(initials: h.name.substring(0, 1), size: 44),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${h.name} ${life.surname}',
                                style: NF.sora(17, weight: FontWeight.w700),
                              ),
                              Text(
                                '${h.role} · age ${h.ageIn(life.year)}${h.info['adopted'] == true ? ' · adopted' : ''}',
                                style: NF.sora(13, color: NF.muted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(memoryOf(h), style: NF.sora(14, color: NF.soft)),
                    const SizedBox(height: 6),
                    Text(
                      'Inherits ${money(shareFor(life, h))}${h.ageIn(life.year) < 18 ? ' (held in trust until 18)' : ''}',
                      style: NF.sora(13, weight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final e in Map<String, dynamic>.from(
                          h.info['stats'] ?? {},
                        ).entries)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: NF.surface2,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${e.key[0].toUpperCase()}${e.key.substring(1)} ${e.value}',
                              style: NF.sora(12),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      style: orangeButton(),
                      onPressed: () {
                        Navigator.of(context).pop();
                        controller.continueAsHeir(h);
                      },
                      child: Text('Live as ${h.name}'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
