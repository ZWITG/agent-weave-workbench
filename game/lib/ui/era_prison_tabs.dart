import 'package:flutter/material.dart';

import '../engine/currency.dart';
import '../engine/era_justice.dart';
import '../engine/eras.dart';
import '../game_controller.dart';
import '../theme.dart';
import '../engine/era_prison_life.dart';
import 'era_kit.dart';
import 'era_prison_look.dart';
import 'legend_look.dart';

/// The pages of an era life held in prison or on the galleys (Phase 2C),
/// worn in that prison's look (era_prison_look.dart).

class EraPrisonTab extends StatelessWidget {
  const EraPrisonTab({super.key, required this.controller});
  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final life = controller.life!;
    final era = eraRegistry[life.era]!;
    final m = eraInsideOf(life);
    if (m == null) return const SizedBox.shrink();
    final style = eraPrisonStyle(life, era) ?? 'stone';
    final look = eraPrisonLooks['prison_$style']!;
    final kind = m['kind'] as String;
    final name = m['name'] as String;
    final left = m['left'] as int? ?? 0;
    final debt = m['debt'] as int? ?? 0;
    final served = life.year - (m['since'] as int? ?? life.year);
    final fee = eraJailerFee(life, era);
    final fed = m['fed'] == true;
    final count = kind == 'debt'
        ? 'Owed: ${moneyIn(debt, life.country)}'
        : 'Year ${served + 1} of ${served + left}';
    final ways = eraWaysOut(life, era);
    final open = ways.where((w) => w.lock == null || w.id == 'feast');
    final best = open.isEmpty
        ? null
        : open.reduce((a, b) => b.odds > a.odds ? b : a).id;
    TextStyle body(double s, {Color? color}) =>
        TextStyle(fontFamily: look.bodyFont, fontSize: s, color: color ?? NF.soft, height: 1.3);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: [
        eraKicker('${eraCap(name)} · ${life.city} ${life.year}'),
        const SizedBox(height: 4),
        Text(
          kind == 'galleys' ? 'At the oar' : 'Inside $name',
          style: legendHand(look, 38),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            SizedBox(
              width: 136,
              child: EraCellWindow(style: style, served: -1),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(count, style: legendHand(look, 36)),
                  Text(
                    served <= 0 ? '|' : List.filled(served, '|').join(),
                    style: legendHand(look, 30, color: NF.text),
                  ),
                  Text(eraCap(m['why'] as String), style: body(13)),
                ],
              ),
            ),
          ],
        ),
        if (kind != 'galleys') ...[
          const SizedBox(height: 14),
          _Panel(
            look: look,
            title: 'The jailer',
            note: 'Food, a blanket and a dry place cost money inside.',
            child: Row(
              children: [
                Expanded(
                  child: _Plate(
                    look: look,
                    full: true,
                    on: fed,
                    label: 'Bread and a blanket',
                    line: '${moneyIn(fee, life.country)} a year',
                    lock: !fed && life.money < fee ? 'Needs ${moneyIn(fee, life.country)}' : null,
                    onTap: fed
                        ? null
                        : () => eraRun(context, controller, 'The jailer', (l, e, _) => setEraFed(l, e, true),
                            icon: Icons.bakery_dining_outlined),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _Plate(
                    look: look,
                    full: false,
                    on: !fed,
                    label: 'Go without',
                    line: 'Health falls',
                    onTap: !fed
                        ? null
                        : () => eraRun(context, controller, 'The jailer', (l, e, _) => setEraFed(l, e, false),
                            icon: Icons.bakery_dining_outlined),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        _Panel(
          look: look,
          title: 'Getting out',
          note: 'Each lock is a way out. The bar shows your chance, or how close you are.',
          child: LayoutBuilder(
            builder: (context, box) {
              final w = (box.maxWidth - 8) / 2;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final way in ways)
                    SizedBox(
                      width: w,
                      child: _Lock(
                        look: look,
                        way: way,
                        best: way.id == best,
                        onTap: way.lock != null
                            ? null
                            : () => eraRun(
                                context,
                                controller,
                                way.label,
                                (l, e, rng) => doEraYard(l, e, way.id, rng),
                                icon: Icons.lock_open,
                              ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Each year inside passes with Age +1. Work and school wait for you.',
          style: body(13, color: NF.muted),
        ),
      ],
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.look, required this.title, this.note, required this.child});
  final LegendLook look;
  final String title;
  final String? note;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
    decoration: BoxDecoration(
      color: look.cardBottom.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(4),
      border: Border.all(color: look.ink),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: legendHand(look, 25)),
        if (note != null)
          Text(note!, style: TextStyle(fontFamily: look.bodyFont, fontSize: 12.5, color: NF.muted)),
        const SizedBox(height: 8),
        child,
      ],
    ),
  );
}

class _Plate extends StatelessWidget {
  const _Plate({
    required this.look,
    required this.full,
    required this.on,
    required this.label,
    required this.line,
    this.lock,
    this.onTap,
  });
  final LegendLook look;
  final bool full;
  final bool on;
  final String label;
  final String line;
  final String? lock;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    selected: on,
    label: '$label, $line',
    child: GestureDetector(
      onTap: lock == null ? onTap : null,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: on ? look.accent.withValues(alpha: 0.14) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: on ? look.accent : look.ink, width: 2),
        ),
        child: Column(
          children: [
            SizedBox(
              width: 48,
              height: 26,
              child: CustomPaint(painter: _PlatePainter(full, on ? look.accent : look.ink)),
            ),
            const SizedBox(height: 4),
            Text(label, textAlign: TextAlign.center, style: TextStyle(fontFamily: look.bodyFont, fontSize: 12.5, color: NF.text)),
            Text(
              lock ?? (on ? 'Chosen · $line' : line),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Sora',
                fontWeight: FontWeight.w700,
                fontSize: 10.5,
                color: full ? look.accent : const Color(0xFFD9785F),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _PlatePainter extends CustomPainter {
  _PlatePainter(this.full, this.color);
  final bool full;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final plate = Rect.fromCenter(center: Offset(size.width / 2, size.height - 7), width: size.width - 4, height: 12);
    if (full) {
      canvas.drawPath(
        Path()
          ..moveTo(size.width * 0.22, size.height - 9)
          ..quadraticBezierTo(size.width / 2, -4, size.width * 0.78, size.height - 9)
          ..close(),
        Paint()..color = const Color(0xFFC99A52),
      );
    }
    canvas.drawOval(
      plate,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_PlatePainter old) => old.full != full || old.color != color;
}

class _Lock extends StatelessWidget {
  const _Lock({required this.look, required this.way, required this.best, this.onTap});
  final LegendLook look;
  final EraWayOut way;
  final bool best;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    const bad = Color(0xFFC95B40);
    final colour = way.bad ? bad : (way.lock == null || way.id == 'feast' ? look.accent : look.ink);
    return Semantics(
      button: onTap != null,
      label: '${way.label}. ${way.lock ?? way.line}. About ${(way.odds * 100).round()} percent.',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(9, 8, 9, 9),
          decoration: BoxDecoration(
            color: look.cardTop,
            borderRadius: BorderRadius.circular(6),
            border: best ? Border.all(color: look.accent, width: 2) : null,
          ),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(way.lock == null && way.id != 'feast' ? Icons.lock_open : Icons.lock, size: 24, color: colour),
                  const SizedBox(height: 4),
                  Text(way.label, style: legendHand(look, 19, color: NF.text)),
                  Text(
                    way.lock != null && way.id != 'feast' ? way.lock! : way.line,
                    maxLines: 2,
                    style: TextStyle(fontFamily: look.bodyFont, fontSize: 11.5, color: NF.muted),
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: way.odds,
                      minHeight: 6,
                      backgroundColor: Colors.black.withValues(alpha: 0.35),
                      valueColor: AlwaysStoppedAnimation(colour),
                    ),
                  ),
                ],
              ),
              if (best)
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(color: look.accent, borderRadius: BorderRadius.circular(6)),
                    child: Text(
                      'BEST',
                      style: TextStyle(fontFamily: 'Sora', fontWeight: FontWeight.w800, fontSize: 9, color: NF.surface),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Who might come to see you inside.
class EraVisitorsTab extends StatelessWidget {
  const EraVisitorsTab({super.key, required this.controller});
  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final life = controller.life!;
    final m = eraInsideOf(life);
    final people = [
      for (final n in life.npcs)
        if (n.alive) n,
    ];
    return EraBody(
      life: life,
      kicker: 'Visitors · ${life.city} ${life.year}',
      title: 'Who will come?',
      sub: m?['kind'] == 'galleys'
          ? 'Few visitors reach a galley. A letter might.'
          : 'Visitors bring bread, news and courage.',
      children: [
        EraCard(
          life: life,
          title: 'Your people',
          note: people.isEmpty ? 'There is no one to send for.' : null,
          children: [
            for (final (i, n) in people.indexed)
              EraRow(
                first: i == 0,
                title: n.name,
                sub: '${n.role} · ${n.bondLabel}',
                pill: life.usedActions.contains('era_visit_${n.id}')
                    ? 'Asked'
                    : 'Ask',
                lock: m?['kind'] == 'galleys' ? 'Too far away.' : null,
                onTap: life.usedActions.contains('era_visit_${n.id}')
                    ? null
                    : () => eraRun(
                        context,
                        controller,
                        'A visit',
                        (l, e, rng) => askToVisit(l, n, rng),
                        icon: Icons.groups_outlined,
                      ),
              ),
          ],
        ),
      ],
    );
  }
}
