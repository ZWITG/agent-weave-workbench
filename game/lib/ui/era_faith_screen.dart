import 'dart:math';

import 'package:flutter/material.dart';

import '../engine/actions.dart' show ActionResult;
import '../engine/currency.dart';
import '../engine/era_faith.dart';
import '../engine/eras.dart';
import '../game_controller.dart';
import 'era_kit.dart';
import 'era_scene.dart';
import 'result_popup.dart';

/// Faith in an era life (Phase 2C), drawn as a tall window glowing in a
/// dark nave: each practice this year is a stained-glass pane that lights
/// up once you keep it; your standing is a bar of coloured glass; in
/// England the choice of the parish church or the old faith is two
/// panels. Every faith is written with respect; none is shown as the
/// right one.
class EraFaithScreen extends StatelessWidget {
  const EraFaithScreen({super.key, required this.controller});
  final GameController controller;

  static const _gold = Color(0xFFD8B45A);
  static const _pale = Color(0xFFF2D68C);
  static const _text = Color(0xFFE9E1CF);
  static const _muted = Color(0xFF9C95A8);

  static const _glass = [
    [Color(0xFF3A5FA8), Color(0xFFC7452F), Color(0xFF3A5FA8)],
    [Color(0xFF7A3FB0), Color(0xFF3E7A4A), Color(0xFFC7452F)],
    [Color(0xFFC7452F), Color(0xFF3A5FA8), Color(0xFF7A3FB0)],
    [Color(0xFF3E7A4A), Color(0xFFE3B64A), Color(0xFF3A5FA8)],
  ];

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final life = controller.life!;
      final era = eraRegistry[life.era]!;
      final practices = eraPractices(life, era);
      final notes = eraFaithNotes(life, era);
      final english = eraFaithOf(life) == 'english' && life.year >= 1559;
      final standing = eraStanding(life);
      return EraScene(
        background: const Color(0xFF14182A),
        ink: _text,
        painter: const _NavePainter(),
        children: [
          const Center(child: CustomPaint(size: Size(96, 96), painter: _RosePainter())),
          const SizedBox(height: 6),
          Center(child: sceneKicker('Faith · ${life.city} ${life.year}', _gold)),
          Center(child: Text(eraFaithName(life, era), textAlign: TextAlign.center, style: sceneHand(40, _pale))),
          const SizedBox(height: 4),
          Text(
            '${eraFaithBorn(life, era)} How you keep it is up to you.',
            textAlign: TextAlign.center,
            style: sceneFell(14, _text),
          ),
          const SizedBox(height: 14),
          Center(child: Text('This year', style: sceneHand(26, _pale))),
          const SizedBox(height: 6),
          LayoutBuilder(
            builder: (context, box) {
              final cols = practices.length >= 3 ? 3 : max(1, practices.length);
              final w = min(120.0, (box.maxWidth - (cols - 1) * 10) / cols);
              return Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 12,
                children: [
                  for (final (i, p) in practices.indexed)
                    _Lancet(
                      width: w,
                      label: p.label,
                      line: life.usedActions.contains('era_faith_${p.id}')
                          ? 'Kept this year'
                          : eraPracticeLock(life, era, p) ??
                                (p.data['cost'] != null
                                    ? moneyIn(p.data['cost'] as int, life.country)
                                    : 'Tap to keep it'),
                      colours: _glass[i % _glass.length],
                      lit: life.usedActions.contains('era_faith_${p.id}'),
                      locked: !life.usedActions.contains('era_faith_${p.id}') &&
                          eraPracticeLock(life, era, p) != null,
                      onTap: () => eraRun(
                        context,
                        controller,
                        p.label,
                        (l, e, rng) => keepEraPractice(l, e, p.id, rng),
                        icon: Icons.brightness_5_outlined,
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          Text(
            'Lit panes are kept this year. Dim panes still wait for you.',
            textAlign: TextAlign.center,
            style: sceneFell(12.5, _muted, italic: true),
          ),
          const SizedBox(height: 10),
          Center(
            child: TextButton(
              onPressed: () => showResultPopup(
                context,
                ActionResult('You kept your thoughts to yourself this year. No one asked.'),
                title: 'Your own counsel',
                icon: Icons.brightness_5_outlined,
              ),
              style: TextButton.styleFrom(
                foregroundColor: _gold,
                side: const BorderSide(color: _gold, width: 1.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              ),
              child: Text('Keep your own counsel', style: sceneHand(20, _pale)),
            ),
          ),
          if (english) ...[
            const SizedBox(height: 16),
            Center(child: Text('Church or the old faith', style: sceneHand(26, _pale))),
            Text(
              'Recusants pay fines of about ${moneyIn(eraRecusantFine(life, era), life.country)} a year.',
              textAlign: TextAlign.center,
              style: sceneFell(13, _muted, italic: true),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _Panel(
                    title: 'The parish church',
                    line: 'As the law asks',
                    on: !eraRecusant(life),
                    onTap: !eraRecusant(life)
                        ? null
                        : () => eraRun(context, controller, 'Sundays', (l, e, _) => setEraRecusant(l, e, false)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Panel(
                    title: 'The old faith',
                    line: 'Mass in secret, fines in the open',
                    on: eraRecusant(life),
                    onTap: eraRecusant(life)
                        ? null
                        : () => eraRun(context, controller, 'Sundays', (l, e, _) => setEraRecusant(l, e, true)),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 18),
          Center(child: Text('Standing in ${life.city}', style: sceneHand(24, _pale))),
          const SizedBox(height: 6),
          Semantics(
            label: 'Standing $standing of 5',
            child: Container(
              height: 16,
              decoration: BoxDecoration(
                color: const Color(0xFF2B2F45),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF2A2A2A), width: 2),
              ),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: (standing / 5).clamp(0.02, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    gradient: const LinearGradient(colors: [Color(0xFF7A3FB0), Color(0xFFC7452F), Color(0xFFE3B64A)]),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Neighbours who see you at worship are slower to speak against you, and a good name helps a petition.',
            textAlign: TextAlign.center,
            style: sceneFell(13, _muted),
          ),
          if (notes.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              decoration: BoxDecoration(
                border: Border.all(color: _gold.withValues(alpha: 0.5)),
                color: const Color(0x14D8B45A),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('In ${life.city}', style: sceneHand(22, _pale)),
                  for (final n in notes)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(n, style: sceneFell(13.5, _text, italic: true)),
                    ),
                ],
              ),
            ),
          ],
        ],
      );
    },
  );
}

/// One tall pane of stained glass with a pointed arch.
class _Lancet extends StatelessWidget {
  const _Lancet({
    required this.width,
    required this.label,
    required this.line,
    required this.colours,
    required this.lit,
    required this.locked,
    required this.onTap,
  });
  final double width;
  final String label;
  final String line;
  final List<Color> colours;
  final bool lit;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: !lit && !locked,
    label: '$label. $line',
    child: GestureDetector(
      onTap: lit || locked ? null : onTap,
      child: SizedBox(
        width: width,
        child: Column(
          children: [
            SizedBox(
              width: width,
              height: width * 1.55,
              child: CustomPaint(painter: _LancetPainter(colours, lit)),
            ),
            const SizedBox(height: 5),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 3,
              style: sceneFell(13, lit ? const Color(0xFFF2D68C) : const Color(0xFFE9E1CF), height: 1.15),
            ),
            Text(
              line,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: sceneFell(11, locked ? const Color(0xFFE76B4D) : const Color(0xFF9C95A8), italic: true, height: 1.1),
            ),
          ],
        ),
      ),
    ),
  );
}

class _LancetPainter extends CustomPainter {
  const _LancetPainter(this.colours, this.lit);
  final List<Color> colours;
  final bool lit;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final arch = Path()
      ..moveTo(0, h)
      ..lineTo(0, w * 0.5)
      ..quadraticBezierTo(0, 0, w / 2, 0)
      ..quadraticBezierTo(w, 0, w, w * 0.5)
      ..lineTo(w, h)
      ..close();
    if (lit) {
      canvas.drawPath(arch.shift(Offset.zero), Paint()
        ..color = const Color(0x55F2D68C)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10));
    }
    canvas.save();
    canvas.clipPath(arch);
    final bands = [0.0, 0.34, 0.38, 0.66, 0.7, 1.0];
    final fills = [colours[0], const Color(0xFFE3B64A), colours[1], const Color(0xFFE3B64A), colours[2]];
    for (var i = 0; i < 5; i++) {
      var c = fills[i];
      if (!lit) c = Color.lerp(c, const Color(0xFF1A1D2E), 0.62)!;
      canvas.drawRect(Rect.fromLTRB(0, h * bands[i], w, h * bands[i + 1]), Paint()..color = c);
    }
    // Lead lines.
    final lead = Paint()
      ..color = const Color(0xFF1A1A1A)
      ..strokeWidth = 2;
    canvas.drawLine(Offset(w / 2, h * 0.38), Offset(w / 2, h), lead);
    for (var y = h * 0.45; y < h; y += h * 0.12) {
      canvas.drawLine(Offset(0, y), Offset(w, y + 6), lead..strokeWidth = 1.2);
    }
    canvas.restore();
    canvas.drawPath(arch, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..color = const Color(0xFF2A2A2A));
  }

  @override
  bool shouldRepaint(_LancetPainter old) => old.lit != lit;
}

/// The rose window over the door.
class _RosePainter extends CustomPainter {
  const _RosePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 3;
    const cols = [
      Color(0xFF3A5FA8), Color(0xFFC7452F), Color(0xFFE3B64A), Color(0xFF3E7A4A),
      Color(0xFF7A3FB0), Color(0xFF3A5FA8), Color(0xFFC7452F), Color(0xFFE3B64A),
    ];
    for (var i = 0; i < 8; i++) {
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), -pi / 2 + i * pi / 4, pi / 4, true, Paint()..color = cols[i]);
    }
    final lead = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xFF1A1A1A);
    for (var i = 0; i < 8; i++) {
      final a = -pi / 2 + i * pi / 4;
      canvas.drawLine(c, c + Offset(cos(a), sin(a)) * r, lead);
    }
    canvas.drawCircle(c, r, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..color = const Color(0xFFD8B45A));
    canvas.drawCircle(c, r * 0.26, Paint()..color = const Color(0xFFF2D68C));
    canvas.drawCircle(c, r * 0.26, lead);
  }

  @override
  bool shouldRepaint(_RosePainter old) => false;
}

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.line, required this.on, this.onTap});
  final String title;
  final String line;
  final bool on;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    selected: on,
    label: '$title. $line',
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: on ? const Color(0x33D8B45A) : const Color(0x14D8B45A),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: const Color(0xFFD8B45A), width: on ? 2.5 : 1.2),
        ),
        child: Column(
          children: [
            Text(title, textAlign: TextAlign.center, style: sceneHand(21, const Color(0xFFF2D68C))),
            Text(line, textAlign: TextAlign.center, style: sceneFell(12.5, const Color(0xFFE9E1CF))),
            const SizedBox(height: 4),
            Text(on ? 'Chosen' : 'Choose', style: sceneFell(12, const Color(0xFFD8B45A), italic: true)),
          ],
        ),
      ),
    ),
  );
}

/// A dark nave with light falling from the window.
class _NavePainter extends CustomPainter {
  const _NavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    canvas.drawRect(r, Paint()..color = const Color(0xFF14182A));
    final beam = Path()
      ..moveTo(size.width / 2 - 50, 0)
      ..lineTo(size.width / 2 + 50, 0)
      ..lineTo(size.width / 2 + 180, size.height)
      ..lineTo(size.width / 2 - 180, size.height)
      ..close();
    canvas.drawPath(beam, Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [const Color(0xFFF2D68C).withValues(alpha: 0.10), const Color(0x00F2D68C)],
      ).createShader(r));
    final col = Paint()..color = const Color(0xFF0E1120);
    canvas.drawRect(Rect.fromLTWH(0, 0, 18, size.height), col);
    canvas.drawRect(Rect.fromLTWH(size.width - 18, 0, 18, size.height), col);
  }

  @override
  bool shouldRepaint(_NavePainter old) => false;
}
