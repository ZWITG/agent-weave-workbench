import 'package:flutter/material.dart';

import '../engine/currency.dart';
import '../engine/era_justice.dart';
import '../engine/eras.dart';
import '../game_controller.dart';
import 'era_kit.dart';
import 'era_scene.dart';

/// Crime and the law in an era life (Phase 2C), opened from Activities:
/// drawn as a moonlit street. The drum (or the lion's mouth) hangs under a
/// lantern; heat is five lanterns lit as your name is dropped in it; the
/// crimes of the night are chalked on a tavern slate with daggers for how
/// hard they are punished; your record is a notice nailed to the wall.
class EraLawScreen extends StatelessWidget {
  const EraLawScreen({super.key, required this.controller});
  final GameController controller;

  static const _night = Color(0xFF1D1A24);
  static const _gold = Color(0xFFE7B35A);
  static const _text = Color(0xFFE9DCC0);
  static const _muted = Color(0xFFB8AD98);
  static const _chalk = Color(0xFFF0EAD8);
  static const _red = Color(0xFFE76B4D);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final life = controller.life!;
      final era = eraRegistry[life.era]!;
      final court = eraCourt(life, era);
      final drum = court['drum'] as String;
      final heat = eraHeat(life);
      final group = era.regionOf(life).group;
      final curfew =
          group == 'italy' || group == 'islands' || group == 'england';
      final lock = eraLawLock(life);
      final record = eraRecord(life);
      final bribe = eraBribe(life, era);
      final inside = eraInsideOf(life);
      final ban = life.eraWorld['banished'] as Map?;
      final drawn = drum == 'the tamburo' || drum == "the lion's mouths";
      String? bribeLock() =>
          lock ??
          (heat == 0
              ? 'Nothing against your name to lose.'
              : life.money < bribe.cost
              ? 'Needs ${moneyIn(bribe.cost, life.country)}.'
              : life.usedActions.contains('era_bribe')
              ? 'Not again this year.'
              : null);
      return EraScene(
        background: _night,
        ink: _text,
        painter: const _NightPainter(),
        children: [
          sceneKicker('Crime and the law · ${life.city} ${life.year}', _gold),
          const SizedBox(height: 2),
          Text(
            drum == 'the tamburo'
                ? 'The drum is listening'
                : drum == "the lion's mouths"
                ? "The lion's mouths"
                : 'Your name and the law',
            style: sceneHand(42, const Color(0xFFF3D48A)),
          ),
          const SizedBox(height: 4),
          Text(court['drumAbout'] as String, style: sceneFell(14.5, _text)),
          SizedBox(
            height: drawn ? 150 : 24,
            child: drawn
                ? Center(
                    child: CustomPaint(
                      size: const Size(150, 130),
                      painter: _DrumPainter(
                        ink: _gold,
                        paper: const Color(0xFF3A2A18),
                        chalk: _gold,
                        lion: drum != 'the tamburo',
                      ),
                    ),
                  )
                : null,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < 5; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 7),
                  child: CustomPaint(
                    size: const Size(26, 38),
                    painter: _LanternPainter(lit: i < heat),
                  ),
                ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Heat $heat of 5 · ${eraCap(court['court'] as String)}',
                  style: sceneFell(13, _muted),
                ),
              ),
            ],
          ),
          if (inside != null || eraHearingOf(life) != null) ...[
            const SizedBox(height: 14),
            PinnedNotice(
              angle: 0.02,
              child: Text(
                inside != null
                    ? (inside['kind'] == 'galleys'
                          ? 'You are on the galleys. The streets will wait.'
                          : 'You are held in ${inside['name']}. The streets will wait.')
                    : 'Your hearing is waiting for you on the Life tab.',
                style: sceneFell(14, const Color(0xFF3B2A1A)),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
            decoration: BoxDecoration(
              color: const Color(0xFF2C2A2B),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: const Color(0xFF6B4A2A), width: 4),
              boxShadow: const [BoxShadow(color: Color(0x88000000), blurRadius: 18, offset: Offset(0, 6))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(curfew ? 'Tonight, after curfew' : 'Tonight, after dark', style: sceneHand(29, _chalk)),
                Text(
                  lock ?? 'Each one adds heat. The more heat, the more eyes on you.',
                  style: sceneFell(13, lock != null ? _red : _muted, italic: lock != null),
                ),
                const SizedBox(height: 4),
                for (final cr in eraCrimes(life, era))
                  _Deed(
                    label: cr.label,
                    about: cr.about,
                    daggers: cr.heat.clamp(1, 3),
                    lock:
                        lock ??
                        (life.usedActions.contains('era_crime_${cr.id}')
                            ? 'Not again this year.'
                            : null),
                    onTap: () => eraRun(
                      context,
                      controller,
                      cr.label,
                      (l, e, rng) => commitEraCrime(l, e, cr.id, rng),
                      icon: Icons.nightlight_round,
                    ),
                  ),
                _Deed(
                  label: bribe.label,
                  about: 'Clears one denunciation · ${moneyIn(bribe.cost, life.country)}',
                  daggers: 0,
                  last: true,
                  lock: bribeLock(),
                  onTap: () => eraRun(
                    context,
                    controller,
                    'A word with a clerk',
                    bribeEraClerk,
                    icon: Icons.payments_outlined,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          PinnedNotice(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your record', style: sceneHand(26, const Color(0xFF7E2F1D))),
                if (record.isEmpty)
                  Text('Nothing against your name.', style: sceneFell(14, const Color(0xFF3B2A1A))),
                for (final line in record.reversed.take(8))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text('$line.', style: sceneFell(14, const Color(0xFF3B2A1A))),
                  ),
                if (ban != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Banished from ${ban['city']} until ${ban['until']}.',
                      style: sceneFell(13.5, const Color(0xFFA3452E), italic: true),
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    },
  );
}

/// One crime chalked on the slate.
class _Deed extends StatelessWidget {
  const _Deed({
    required this.label,
    required this.about,
    required this.daggers,
    required this.lock,
    required this.onTap,
    this.last = false,
  });
  final String label;
  final String about;
  final int daggers;
  final String? lock;
  final VoidCallback onTap;
  final bool last;

  @override
  Widget build(BuildContext context) => Semantics(
    button: lock == null,
    label: '$label. ${lock ?? about}',
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: lock == null ? onTap : null,
      child: Opacity(
        opacity: lock == null ? 1 : 0.5,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            border: last
                ? null
                : Border(bottom: BorderSide(color: const Color(0xFFF0EAD8).withValues(alpha: 0.22))),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: sceneHand(22, const Color(0xFFF0EAD8))),
                    Text(
                      lock ?? about,
                      style: sceneFell(12.5, const Color(0xFFB8AD98), italic: lock != null),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (daggers == 0)
                const SceneChip('−1 heat', color: Color(0xFFE7B35A), ink: Color(0xFF1D1A24))
              else
                for (var i = 0; i < daggers; i++)
                  CustomPaint(
                    size: const Size(11, 26),
                    painter: _DaggerPainter(red: daggers >= 3),
                  ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _DaggerPainter extends CustomPainter {
  const _DaggerPainter({required this.red});
  final bool red;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    canvas.drawPath(
      Path()
        ..moveTo(w / 2, 0)
        ..lineTo(w - 2, 15)
        ..lineTo(2, 15)
        ..close(),
      Paint()..color = red ? const Color(0xFFE76B4D) : const Color(0xFFE9DCC0),
    );
    canvas.drawRect(Rect.fromLTWH(0, 15, w, 2.5), Paint()..color = const Color(0xFFE7B35A));
    canvas.drawRect(Rect.fromLTWH(w / 2 - 1.8, 17.5, 3.6, 8), Paint()..color = const Color(0xFF8A6A2C));
  }

  @override
  bool shouldRepaint(_DaggerPainter old) => old.red != red;
}

class _LanternPainter extends CustomPainter {
  const _LanternPainter({required this.lit});
  final bool lit;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = Paint()
      ..color = const Color(0xFF6B4A2A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    final body = RRect.fromRectAndRadius(Rect.fromLTWH(4, 8, size.width - 8, size.height - 14), const Radius.circular(4));
    if (lit) {
      canvas.drawCircle(body.center, 18, Paint()..color = const Color(0x33E7B35A));
    }
    canvas.drawRRect(body, Paint()..color = lit ? const Color(0xFFF3C86A) : const Color(0xFF3A3540));
    canvas.drawRRect(body, frame);
    canvas.drawLine(Offset(size.width / 2, 0), Offset(size.width / 2, 8), frame);
    canvas.drawLine(Offset(0, size.height - 5), Offset(size.width, size.height - 5), frame..strokeWidth = 3);
  }

  @override
  bool shouldRepaint(_LanternPainter old) => old.lit != lit;
}

/// The night: a moon, rooftops with a few lit windows, the drum's glow.
class _NightPainter extends CustomPainter {
  const _NightPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF1D1A24));
    final moon = Offset(w - 40, 34);
    canvas.drawCircle(moon, 26, Paint()..color = const Color(0xFFF3E6B8));
    canvas.drawCircle(moon + const Offset(12, -6), 24, Paint()..color = const Color(0xFF1D1A24));
    final roof = Paint()..color = const Color(0xFF141119);
    canvas.drawPath(
      Path()
        ..moveTo(0, 330)
        ..lineTo(0, 190)
        ..lineTo(40, 190)
        ..lineTo(40, 160)
        ..lineTo(70, 160)
        ..lineTo(70, 190)
        ..lineTo(100, 190)
        ..lineTo(100, 130)
        ..lineTo(120, 110)
        ..lineTo(140, 130)
        ..lineTo(140, 330)
        ..close(),
      roof,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w - 160, 330)
        ..lineTo(w - 160, 170)
        ..lineTo(w - 130, 170)
        ..lineTo(w - 130, 150)
        ..lineTo(w - 90, 150)
        ..lineTo(w - 90, 170)
        ..lineTo(w, 170)
        ..lineTo(w, 330)
        ..close(),
      roof,
    );
    final win = Paint()..color = const Color(0xCCE7B35A);
    canvas.drawRect(const Rect.fromLTWH(56, 205, 10, 14), win);
    canvas.drawRect(Rect.fromLTWH(w - 120, 195, 10, 14), win..color = const Color(0x99E7B35A));
    canvas.drawCircle(
      Offset(w / 2, 260),
      110,
      Paint()
        ..shader = RadialGradient(
          colors: [const Color(0xFFE7B35A).withValues(alpha: 0.14), const Color(0x00E7B35A)],
        ).createShader(Rect.fromCircle(center: Offset(w / 2, 260), radius: 110)),
    );
  }

  @override
  bool shouldRepaint(_NightPainter old) => false;
}

/// The tamburo, drawn in ink: a drum with a slot and a folded letter going
/// in. In Venice, a stone lion's mouth.
class _DrumPainter extends CustomPainter {
  _DrumPainter({
    required this.ink,
    required this.paper,
    required this.chalk,
    this.lion = false,
  });
  final Color ink;
  final Color paper;
  final Color chalk;
  final bool lion;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final line = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6;
    final fill = Paint()..color = paper;
    final red = Paint()
      ..color = chalk
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    if (lion) {
      // A stone slab with a lion's face and an open mouth.
      final slab = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, 70), width: 120, height: 110),
        const Radius.circular(10),
      );
      canvas.drawRRect(slab, fill);
      canvas.drawRRect(slab, line);
      canvas.drawCircle(Offset(cx, 58), 34, red);
      canvas.drawCircle(Offset(cx - 12, 50), 3.5, Paint()..color = ink);
      canvas.drawCircle(Offset(cx + 12, 50), 3.5, Paint()..color = ink);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, 78), width: 44, height: 12),
          const Radius.circular(6),
        ),
        Paint()..color = ink,
      );
      _letter(canvas, Offset(cx, 66), line);
      return;
    }
    final top = Rect.fromCenter(center: Offset(cx, 38), width: 110, height: 26);
    final body = Path()
      ..moveTo(cx - 55, 38)
      ..lineTo(cx - 55, 104)
      ..quadraticBezierTo(cx, 128, cx + 55, 104)
      ..lineTo(cx + 55, 38);
    canvas.drawPath(body, fill);
    canvas.drawPath(body, line);
    for (final y in [66.0, 88.0]) {
      final band = Path()
        ..moveTo(cx - 55, y)
        ..quadraticBezierTo(cx, y + 20, cx + 55, y);
      canvas.drawPath(band, red);
    }
    canvas.drawOval(top, Paint()..color = paper);
    canvas.drawOval(top, line);
    canvas.drawRect(
      Rect.fromCenter(center: Offset(cx, 38), width: 30, height: 6),
      Paint()..color = ink,
    );
    _letter(canvas, Offset(cx, 22), line);
  }

  void _letter(Canvas canvas, Offset at, Paint line) {
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(0.14);
    final r = Rect.fromCenter(center: Offset.zero, width: 18, height: 24);
    canvas.drawRect(r, Paint()..color = paper);
    canvas.drawRect(r, line..strokeWidth = 1.6);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DrumPainter old) =>
      old.ink != ink || old.lion != lion;
}
