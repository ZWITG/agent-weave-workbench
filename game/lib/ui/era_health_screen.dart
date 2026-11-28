import 'dart:math';

import 'package:flutter/material.dart';

import '../engine/currency.dart';
import '../engine/era_health.dart';
import '../engine/eras.dart';
import '../engine/models.dart';
import '../game_controller.dart';
import '../theme.dart';
import 'era_kit.dart';
import 'era_scene.dart';
import 'health_screen.dart' show HelplinePanel;

/// Health in an era life (Phase 2C), drawn as the apothecary's shop: what
/// ails you stands on the shelf as painted jars (tap one to treat it), the
/// four humours are a balance wheel, the healers are labelled drawers and
/// the plague comes as a black-bordered warning. No insurance, fitness or
/// modern hospitals: those belong to modern lives. The real-life support
/// card stays at the bottom.
class EraHealthScreen extends StatelessWidget {
  const EraHealthScreen({super.key, required this.controller});
  final GameController controller;

  static const _gold = Color(0xFFE8C66C);
  static const _cream = Color(0xFFF0E2C3);
  static const _pale = Color(0xFFF6DFA6);
  static const _paper = Color(0xFFF3E3BF);
  static const _ink = Color(0xFF3B2A1A);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final life = controller.life!;
      final era = eraRegistry[life.era]!;
      final group = era.regionOf(life).group;
      final humours = group != 'kongo';
      final ill = eraIllnesses(life);
      final healers = eraHealers(life, era);
      final plague = eraPlagueHere(life, era);
      final chosen = eraPlagueChoice(life);
      String money(int f) => f == 0 ? 'free' : moneyIn(f, life.country);
      const glaze = [Color(0xFF3D5A7A), Color(0xFF5D6B3A), Color(0xFFA3452E), Color(0xFF7A3FB0)];
      final jars = [
        for (final id in ill)
          if (eraAilment(era, id) case final a?) (id, a),
      ];
      return EraScene(
        background: const Color(0xFF3E2817),
        ink: _cream,
        painter: const _ShopPainter(),
        children: [
          sceneKicker('Health · ${life.city} ${life.year}', _gold),
          Text(humours ? 'The four humours' : 'Body and spirit', style: sceneHand(42, _pale)),
          // The shelf.
          SizedBox(
            height: 150,
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 6,
                  child: Container(
                    height: 12,
                    decoration: const BoxDecoration(
                      color: Color(0xFF8A6038),
                      boxShadow: [BoxShadow(color: Color(0xFF2A1A0D), offset: Offset(0, 6))],
                    ),
                  ),
                ),
                Positioned.fill(
                  bottom: 18,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (jars.isEmpty)
                        for (final (i, n) in const ['Theriac', 'Rosewater', 'Senna'].indexed)
                          _Jar(label: n, glaze: glaze[i], dim: true)
                      else
                        for (final (i, (id, a)) in jars.take(4).indexed)
                          _Jar(
                            label: a['name'] as String,
                            glaze: glaze[i % glaze.length],
                            tried: life.usedActions.contains('era_heal_$id'),
                            onTap: () => _treat(context, life, era, id, a, healers),
                          ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Text(
            jars.isEmpty
                ? 'You are well. Nothing of yours is on the shelf this year.'
                : 'Tap a jar to send for someone, or to rest.',
            style: sceneFell(13, _cream, italic: true),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              if (humours) ...[
                CustomPaint(size: const Size(100, 100), painter: _HumourWheel(eraHumour(life))),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Health ${life.stats['health']}%', style: sceneHand(26, _pale)),
                    Text(
                      humours
                          ? 'Blood, phlegm, yellow bile and black bile. Your humours lean ${eraHumour(life)}.'
                          : 'Body and spirit are cared for together here.',
                      style: sceneFell(13.5, _cream),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Who to send for', style: sceneHand(28, _pale)),
          Text('The healers of ${life.city}.', style: sceneFell(13, _cream, italic: true)),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, box) {
              final w = (box.maxWidth - 16) / 3;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final h in healers)
                    Container(
                      width: w,
                      constraints: const BoxConstraints(minHeight: 96),
                      padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
                      decoration: BoxDecoration(
                        color: _paper,
                        borderRadius: BorderRadius.circular(3),
                        border: Border.all(color: const Color(0xFFB8933F), width: 2),
                      ),
                      child: Column(
                        children: [
                          Container(width: 18, height: 4, color: const Color(0xFF8A6A2C)),
                          const SizedBox(height: 4),
                          Text(h.name, textAlign: TextAlign.center, style: sceneHand(19, const Color(0xFF7E2F1D))),
                          Text(h.about, textAlign: TextAlign.center, maxLines: 3, overflow: TextOverflow.ellipsis, style: sceneFell(11.5, _ink, height: 1.15)),
                          const SizedBox(height: 3),
                          Text(money(h.fee), style: sceneFell(12.5, const Color(0xFF8A6A2C))),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
          if (plague) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
              decoration: BoxDecoration(
                color: const Color(0xFF1C1410),
                border: Border.all(color: const Color(0xFF7E2F1D), width: 3),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Plague is in the city', style: sceneHand(28, const Color(0xFFE76B4D))),
                  Text(
                    chosen == null
                        ? '${life.year} is a plague year in ${life.city}. How will you meet it?'
                        : 'You have chosen for this year. It will be settled at your next birthday.',
                    style: sceneFell(13.5, const Color(0xFFE9D7B5)),
                  ),
                  for (final p in eraPlagueChoices(life, era))
                    _PlagueRow(
                      label: p.label,
                      about: p.about,
                      chip: chosen == p.id ? 'Chosen' : (p.cost > 0 ? money(p.cost) : null),
                      on: chosen == p.id,
                      lock: chosen != null && chosen != p.id
                          ? 'You chose another way this year.'
                          : (chosen == null && life.money < p.cost ? 'Needs ${money(p.cost)}.' : null),
                      onTap: chosen != null
                          ? null
                          : () => eraRun(
                              context,
                              controller,
                              'The plague',
                              (l, e, _) => chooseEraPlague(l, e, p.id),
                              icon: Icons.coronavirus_outlined,
                            ),
                    ),
                ],
              ),
            ),
          ],
          if (life.eraWorld['hadPlague'] == true) ...[
            const SizedBox(height: 10),
            Text('You lived through the plague. Few can say it.', style: sceneFell(13.5, _cream, italic: true)),
          ],
          const SizedBox(height: 16),
          // A real-life safety card, not part of the story.
          Container(
            decoration: BoxDecoration(color: NF.surface, borderRadius: BorderRadius.circular(16)),
            child: const HelplinePanel(),
          ),
        ],
      );
    },
  );

  void _treat(
    BuildContext context,
    Life life,
    EraRules era,
    String id,
    Map<String, dynamic> a,
    List<EraHealer> healers,
  ) {
    final options = [
      (id: 'rest', name: 'Rest', about: 'Broth, warmth and time', fee: 0),
      ...healers,
    ];
    showModalBottomSheet(
      context: context,
      backgroundColor: _paper,
      builder: (sheet) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          children: [
            Text(a['name'] as String, style: sceneHand(32, const Color(0xFF7E2F1D))),
            if (a['about'] != null) Text(a['about'] as String, style: sceneFell(13.5, _ink, italic: true)),
            const SizedBox(height: 6),
            for (final h in options)
              _PlagueRow(
                label: h.name,
                about: h.about,
                chip: h.fee == 0 ? 'free' : moneyIn(h.fee, life.country),
                on: false,
                dark: false,
                lock: eraHealLock(life, h, id),
                onTap: () {
                  Navigator.of(sheet).pop();
                  eraRun(
                    context,
                    controller,
                    h.name,
                    (l, e, rng) => treatEraAilment(l, e, id, h.id, rng),
                    icon: Icons.healing_outlined,
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// An albarello jar on the shelf with its label.
class _Jar extends StatelessWidget {
  const _Jar({required this.label, required this.glaze, this.dim = false, this.tried = false, this.onTap});
  final String label;
  final Color glaze;
  final bool dim;
  final bool tried;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    label: '$label${tried ? ', tried this year' : ''}',
    child: GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: dim ? 0.55 : 1,
        child: SizedBox(
          width: 82,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CustomPaint(size: const Size(56, 76), painter: _JarPainter(glaze)),
              const SizedBox(height: 2),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: sceneHand(17, const Color(0xFFF6DFA6), height: 0.95),
              ),
              if (tried) Text('tried', style: sceneFell(11, const Color(0xFFE8C66C), italic: true)),
            ],
          ),
        ),
      ),
    ),
  );
}

class _JarPainter extends CustomPainter {
  const _JarPainter(this.glaze);
  final Color glaze;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final body = Path()
      ..moveTo(w * 0.2, h * 0.1)
      ..lineTo(w * 0.8, h * 0.1)
      ..lineTo(w * 0.8, h * 0.2)
      ..quadraticBezierTo(w * 0.96, h * 0.28, w * 0.96, h * 0.5)
      ..lineTo(w * 0.96, h * 0.88)
      ..quadraticBezierTo(w * 0.96, h, w * 0.82, h)
      ..lineTo(w * 0.18, h)
      ..quadraticBezierTo(w * 0.04, h, w * 0.04, h * 0.88)
      ..lineTo(w * 0.04, h * 0.5)
      ..quadraticBezierTo(w * 0.04, h * 0.28, w * 0.2, h * 0.2)
      ..close();
    canvas.drawPath(body, Paint()..color = const Color(0xFFE9DCC0));
    canvas.drawPath(body, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xFF3B2A1A));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.16, 0, w * 0.68, h * 0.11), const Radius.circular(2)), Paint()..color = glaze);
    canvas.save();
    canvas.clipPath(body);
    canvas.drawRect(Rect.fromLTWH(0, h * 0.52, w, 6), Paint()..color = glaze);
    canvas.drawRect(Rect.fromLTWH(0, h * 0.74, w, 6), Paint()..color = glaze);
    canvas.drawRect(Rect.fromLTWH(w * 0.2, h * 0.6, w * 0.6, h * 0.11), Paint()..color = const Color(0xFFF6ECD6));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_JarPainter old) => old.glaze != glaze;
}

/// The four humours as a wheel, the needle leaning to yours.
class _HumourWheel extends CustomPainter {
  const _HumourWheel(this.humour);
  final String humour;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 2;
    const colours = [Color(0xFFB23A2A), Color(0xFFE3C46A), Color(0xFF2C2420), Color(0xFFCFD8D6)];
    // sanguine, choleric, melancholic, phlegmatic, clockwise from the top.
    for (var i = 0; i < 4; i++) {
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), -pi / 2 + i * pi / 2, pi / 2, true, Paint()..color = colours[i]);
    }
    canvas.drawCircle(c, r, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = const Color(0xFFE8C66C));
    final i = switch (humour) {
      'sanguine' => 0,
      'choleric' => 1,
      'melancholic' => 2,
      _ => 3,
    };
    final a = -pi / 2 + i * pi / 2 + pi / 4;
    canvas.drawLine(c, c + Offset(cos(a), sin(a)) * (r - 8), Paint()
      ..color = const Color(0xFFF6DFA6)
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round);
    canvas.drawCircle(c, 9, Paint()..color = const Color(0xFF3E2817));
    canvas.drawCircle(c, 9, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xFFE8C66C));
  }

  @override
  bool shouldRepaint(_HumourWheel old) => old.humour != humour;
}

class _PlagueRow extends StatelessWidget {
  const _PlagueRow({
    required this.label,
    required this.about,
    required this.chip,
    required this.on,
    required this.lock,
    required this.onTap,
    this.dark = true,
  });
  final String label;
  final String about;
  final String? chip;
  final bool on;
  final String? lock;
  final VoidCallback? onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final text = dark ? const Color(0xFFF0E2C3) : const Color(0xFF3B2A1A);
    final muted = dark ? const Color(0xFFB59C76) : const Color(0xFF6B5440);
    const red = Color(0xFFE76B4D);
    return Semantics(
      button: onTap != null && lock == null,
      label: '$label. ${lock ?? about}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: lock == null ? onTap : null,
        child: Opacity(
          opacity: lock == null ? 1 : 0.55,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(border: Border(top: BorderSide(color: text.withValues(alpha: 0.18)))),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: sceneHand(21, text)),
                      Text(lock ?? about, style: sceneFell(12.5, lock != null ? red : muted, italic: lock != null)),
                    ],
                  ),
                ),
                if (chip != null) ...[
                  const SizedBox(width: 8),
                  SceneChip(chip!, color: dark ? const Color(0xFFE8C66C) : const Color(0xFF8A6A2C), filled: on, ink: const Color(0xFF1C1410)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The shop: dark panelled wood with a warm light from the window.
class _ShopPainter extends CustomPainter {
  const _ShopPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    canvas.drawRect(r, Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF5A3A22), Color(0xFF3E2817)],
      ).createShader(r));
    final line = Paint()..color = const Color(0x22000000)..strokeWidth = 2;
    for (var x = 0.0; x < size.width; x += 64) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
    canvas.drawCircle(Offset(size.width * 0.85, 60), 160, Paint()
      ..shader = RadialGradient(colors: [const Color(0xFFE8C66C).withValues(alpha: 0.12), const Color(0x00E8C66C)])
          .createShader(Rect.fromCircle(center: Offset(size.width * 0.85, 60), radius: 160)));
  }

  @override
  bool shouldRepaint(_ShopPainter old) => false;
}
