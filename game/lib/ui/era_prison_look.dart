import 'dart:math';

import 'package:flutter/material.dart';

import '../engine/era_justice.dart';
import '../engine/era_prison_life.dart';
import '../engine/eras.dart';
import '../engine/models.dart';
import '../game_controller.dart';
import '../theme.dart';
import 'era_kit.dart' show eraRun;
import 'legend_look.dart';

/// While an era life is held, the whole game wears that prison's look,
/// the way a modern life wears Yard Time: the Stinche's stone and
/// candlelight, Newgate's soot and iron, the qadi's mud-brick and zellige,
/// or the galley's tarred deck and sea. The tabs, the activities, the
/// stamps on what happens and the wall behind it all change with it.

LegendLook _look(
  String id,
  String name,
  NFPalette p, {
  required Color cardTop,
  required Color cardBottom,
  required Color ink,
  required Color accent,
  required String motif,
}) => LegendLook(
  id: id,
  name: name,
  palette: p,
  bodyFont: 'IMFellDWPica',
  handFont: 'Caveat',
  cardTop: cardTop,
  cardBottom: cardBottom,
  ink: ink,
  accent: accent,
  motif: motif,
  nav: const [
    (Icons.edit_note_outlined, Icons.edit_note),
    (Icons.groups_outlined, Icons.groups),
    (Icons.settings_outlined, Icons.settings),
    (Icons.toll_outlined, Icons.toll),
    (Icons.menu_book_outlined, Icons.menu_book),
  ],
);

final eraPrisonLooks = <String, LegendLook>{
  'prison_stone': _look(
    'prison_stone',
    'The Stinche',
    const NFPalette(
      bg: Color(0xFF5B564E),
      surface: Color(0xFF3A3630),
      surface2: Color(0xFF46413A),
      card: Color(0xFF3F3A33),
      nav: Color(0xFF2D2924),
      border: Color(0xFF6E675C),
      borderStrong: Color(0xFF8E8676),
      text: Color(0xFFEFE6D4),
      muted: Color(0xFFB3A994),
      soft: Color(0xFFD8CFBC),
      blue: Color(0xFFF2C46A),
      orange: Color(0xFFE5A85A),
    ),
    cardTop: const Color(0xFF3B3731),
    cardBottom: const Color(0xFF2F2C27),
    ink: const Color(0xFF8E8676),
    accent: const Color(0xFFF2C46A),
    motif: 'IIII  IIII  IIII  II',
  ),
  'prison_newgate': _look(
    'prison_newgate',
    'Newgate',
    const NFPalette(
      bg: Color(0xFF16171A),
      surface: Color(0xFF222428),
      surface2: Color(0xFF2A2C31),
      card: Color(0xFF24262B),
      nav: Color(0xFF2A2C31),
      border: Color(0xFF3E4148),
      borderStrong: Color(0xFF55585F),
      text: Color(0xFFD9D4C6),
      muted: Color(0xFF8E8F95),
      soft: Color(0xFFB9B4A6),
      blue: Color(0xFFD6BE5A),
      orange: Color(0xFFC9583C),
    ),
    cardTop: const Color(0xFF2A2C31),
    cardBottom: const Color(0xFF1F2125),
    ink: const Color(0xFF55585F),
    accent: const Color(0xFFD6BE5A),
    motif: 'The Calendar of Prisoners',
  ),
  'prison_qadi': _look(
    'prison_qadi',
    'The qadi\'s prison',
    const NFPalette(
      bg: Color(0xFFC8925C),
      surface: Color(0xFFF3E2BD),
      surface2: Color(0xFFE8D3A6),
      card: Color(0xFFF3E2BD),
      nav: Color(0xFFE8D3A6),
      border: Color(0x661F5C5A),
      borderStrong: Color(0xFF1F5C5A),
      text: Color(0xFF2E1D10),
      muted: Color(0xFF5E4026),
      soft: Color(0xFF4A3220),
      blue: Color(0xFF1F5C5A),
      orange: Color(0xFFA3452E),
    ),
    cardTop: const Color(0xFFF6E8C8),
    cardBottom: const Color(0xFFEBD6AA),
    ink: const Color(0xFF1F5C5A),
    accent: const Color(0xFF1F5C5A),
    motif: 'by order of the qadi',
  ),
  'prison_galleys': _look(
    'prison_galleys',
    'The galleys',
    const NFPalette(
      bg: Color(0xFF3B2616),
      surface: Color(0xFF4A301C),
      surface2: Color(0xFF553820),
      card: Color(0xFF4A301C),
      nav: Color(0xFF2A1A0D),
      border: Color(0xFF6B4A2A),
      borderStrong: Color(0xFF8A6038),
      text: Color(0xFFF0E2C3),
      muted: Color(0xFFB59C76),
      soft: Color(0xFFD9C6A0),
      blue: Color(0xFFE8C66C),
      orange: Color(0xFF8FB3BB),
    ),
    cardTop: const Color(0xFF553820),
    cardBottom: const Color(0xFF45301C),
    ink: const Color(0xFF8A6038),
    accent: const Color(0xFFE8C66C),
    motif: 'stroke · stroke · stroke',
  ),
};

/// The prison style of a held era life (stone, newgate, qadi, galleys).
String? eraPrisonStyleOf(Life? l) {
  if (l == null || l.era == null || !l.alive || !eraInside(l)) return null;
  final era = eraRegistry[l.era];
  return era == null ? null : eraPrisonStyle(l, era);
}

/// The look a held era life wears, or null.
LegendLook? eraPrisonLookFor(Life? l) {
  final s = eraPrisonStyleOf(l);
  return s == null ? null : eraPrisonLooks['prison_$s'];
}

/// The style being worn right now, from the active look.
String? get activeEraPrison =>
    NF.legend != null && NF.legend!.startsWith('prison_')
    ? NF.legend!.substring(7)
    : null;

/// The tabs while held: Life, the place itself, Visitors (Letters on the
/// galleys) and Me.
List<(IconData, IconData, String)> eraInsideDestinationsFor(String? style) => [
  (Icons.edit_note_outlined, Icons.edit_note, 'Life'),
  (
    style == 'galleys' ? Icons.sailing_outlined : Icons.grid_on_outlined,
    style == 'galleys' ? Icons.sailing : Icons.grid_on,
    switch (style) {
      'newgate' => 'The hold',
      'qadi' => 'The habs',
      'galleys' => 'The bench',
      _ => 'The cell',
    },
  ),
  style == 'galleys'
      ? (Icons.mail_outline, Icons.mail, 'Letters')
      : (Icons.groups_outlined, Icons.groups, 'Visitors'),
  (Icons.menu_book_outlined, Icons.menu_book, 'Me'),
];

/// The stamp on what happens inside, in the place's words.
String eraPrisonStamp(String style) => switch (style) {
  'newgate' => 'ENTERED AT NEWGATE',
  'qadi' => 'SEALED BY THE QADI',
  'galleys' => 'THE COMITO\'S LOG',
  _ => 'THE JAILER\'S BOOK',
};

/// A small rotated stamp in the look's accent.
class EraPrisonStampMark extends StatelessWidget {
  const EraPrisonStampMark(this.style, {super.key});
  final String style;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: style == 'qadi' ? -0.08 : 0.06,
    child: Container(
      padding: const EdgeInsets.fromLTRB(7, 3, 7, 2),
      decoration: BoxDecoration(
        color: NF.surface,
        borderRadius: BorderRadius.circular(style == 'qadi' ? 20 : 2),
        border: Border.all(color: NF.blue, width: 2),
      ),
      child: Text(
        eraPrisonStamp(style),
        style: TextStyle(
          fontFamily: 'Sora',
          fontWeight: FontWeight.w800,
          fontSize: 10,
          letterSpacing: 1.5,
          color: NF.blue,
        ),
      ),
    ),
  );
}

/// The wall behind the whole game while held.
class EraPrisonBackdrop extends StatelessWidget {
  const EraPrisonBackdrop({super.key, required this.style, required this.child});
  final String style;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: CustomPaint(painter: _WallPainter(style, NF.bg)),
      ),
      child,
    ],
  );
}

class _WallPainter extends CustomPainter {
  _WallPainter(this.style, this.bg);
  final String style;
  final Color bg;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = bg);
    switch (style) {
      case 'newgate':
        // Soot-black planks and the glow of one lantern.
        final line = Paint()..color = const Color(0xFF1F2125)..strokeWidth = 2;
        for (var x = 0.0; x < size.width; x += 42) {
          canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
        }
        canvas.drawCircle(
          Offset(size.width * 0.82, 120),
          220,
          Paint()
            ..shader = RadialGradient(
              colors: [
                const Color(0xFFD6BE5A).withValues(alpha: 0.18),
                const Color(0x00D6BE5A),
              ],
            ).createShader(
              Rect.fromCircle(center: Offset(size.width * 0.82, 120), radius: 220),
            ),
        );
      case 'qadi':
        // Courses of mud brick.
        final line = Paint()..color = const Color(0x40603418)..strokeWidth = 2;
        for (var y = 0.0; y < size.height; y += 24) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
          final off = (y ~/ 24).isEven ? 0.0 : 30.0;
          for (var x = off; x < size.width; x += 60) {
            canvas.drawLine(Offset(x, y), Offset(x, y + 24), line);
          }
        }
      case 'galleys':
        // Tarred deck planks.
        final line = Paint()..color = const Color(0xFF2E1D0F)..strokeWidth = 2;
        for (var y = 0.0; y < size.height; y += 28) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
        }
        final nail = Paint()..color = const Color(0xFF6B4A2A);
        for (var y = 14.0; y < size.height; y += 56) {
          for (var x = 20.0; x < size.width; x += 120) {
            canvas.drawCircle(Offset(x, y), 1.6, nail);
          }
        }
      default:
        // Stone blocks with dark mortar.
        final mortar = Paint()..color = const Color(0xFF403B35)..strokeWidth = 3;
        const h = 46.0;
        const w = 92.0;
        for (var y = 0.0; y < size.height; y += h) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), mortar);
          final off = (y ~/ h).isEven ? 0.0 : w / 2;
          for (var x = off; x < size.width; x += w) {
            canvas.drawLine(Offset(x, y), Offset(x, y + h), mortar);
          }
        }
        final rnd = Random(7);
        final speck = Paint()..color = const Color(0x22000000);
        for (var i = 0; i < 120; i++) {
          canvas.drawCircle(
            Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height),
            1 + rnd.nextDouble() * 2,
            speck,
          );
        }
    }
  }

  @override
  bool shouldRepaint(_WallPainter old) => old.style != style || old.bg != bg;
}

/// The strip across the top of the game while held: iron bars, rivets, a
/// band of zellige, or the sea.
class EraPrisonStrip extends StatelessWidget {
  const EraPrisonStrip({super.key, required this.style});
  final String style;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: style == 'galleys' ? 26 : 12,
    width: double.infinity,
    child: CustomPaint(painter: _StripPainter(style)),
  );
}

class _StripPainter extends CustomPainter {
  _StripPainter(this.style);
  final String style;

  @override
  void paint(Canvas canvas, Size size) {
    switch (style) {
      case 'qadi':
        const colors = [
          Color(0xFF1F5C5A),
          Color(0xFFE8C66C),
          Color(0xFFF3E2BD),
          Color(0xFFA3452E),
        ];
        var i = 0;
        for (var x = -size.height; x < size.width; x += 9, i++) {
          final p = Path()
            ..moveTo(x, size.height)
            ..lineTo(x + size.height, 0)
            ..lineTo(x + size.height + 9, 0)
            ..lineTo(x + 9, size.height)
            ..close();
          canvas.drawPath(p, Paint()..color = colors[i % 4]);
        }
      case 'galleys':
        canvas.drawRect(
          Offset.zero & size,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF9BB4BA), Color(0xFF4D6B73)],
            ).createShader(Offset.zero & size),
        );
        final wave = Path()..moveTo(0, size.height);
        for (var x = 0.0; x <= size.width; x += 20) {
          wave.quadraticBezierTo(x + 10, size.height - 12, x + 20, size.height - 6);
        }
        wave
          ..lineTo(size.width, size.height)
          ..close();
        canvas.drawPath(wave, Paint()..color = const Color(0xFF3D5A63));
      case 'newgate':
        canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF2A2C31));
        final rivet = Paint()..color = const Color(0xFF6A6D74);
        for (var x = 10.0; x < size.width; x += 28) {
          canvas.drawCircle(Offset(x, size.height / 2), 2.6, rivet);
        }
      default:
        canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF2D2924));
        final bar = Paint()..color = const Color(0xFF15130F);
        for (var x = 6.0; x < size.width; x += 22) {
          canvas.drawRect(Rect.fromLTWH(x, 0, 5, size.height), bar);
        }
    }
  }

  @override
  bool shouldRepaint(_StripPainter old) => old.style != style;
}

/// The activities while held: a drawn map of the prison (tap a room to
/// jump to it), a chalk tally of what you have done this year, then each
/// room's things to do as illustrated tiles showing what they give and
/// what they risk, as in a modern prison's yard.
class EraYardPanel extends StatefulWidget {
  const EraYardPanel({super.key, required this.controller, this.scroll});
  final GameController controller;
  final ScrollController? scroll;

  @override
  State<EraYardPanel> createState() => _EraYardPanelState();
}

class _EraYardPanelState extends State<EraYardPanel> {
  final _keys = <int, GlobalKey>{};

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final life = controller.life!;
    final era = eraRegistry[life.era]!;
    final style = eraPrisonStyle(life, era) ?? 'stone';
    final m = eraInsideOf(life)!;
    final look = eraPrisonLooks['prison_$style']!;
    final places = eraYard(life, era);
    final title = switch (style) {
      'newgate' => 'The day in Newgate',
      'qadi' => 'Your days in the habs',
      'galleys' => 'At the bench',
      _ => 'What will you do inside?',
    };
    final done = eraYardDone(life);
    int open(EraYardPlace p) => p.actions.where((a) => eraYardLock(life, era, a.id) == null).length;
    return Container(
      color: NF.surface,
      child: ListView(
        controller: widget.scroll,
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
        children: [
          Text(title, style: legendHand(look, 30)),
          Text(
            '${eraCapName(m['name'] as String)} · ${life.city} ${life.year}. A year inside is long. Pick how to spend it.',
            style: TextStyle(fontFamily: look.bodyFont, fontSize: 13.5, color: NF.soft),
          ),
          const SizedBox(height: 10),
          EraPrisonMap(
            style: style,
            rooms: [for (final p in places) p.title],
            badges: [for (final p in places) open(p)],
            onTap: (i) {
              final ctx = _keys[i]?.currentContext;
              if (ctx != null) {
                Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic);
              }
            },
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                done == 0 ? '–' : List.filled(done, 'I').join(),
                style: legendHand(look, 24, color: look.accent),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  done == 0
                      ? 'Nothing done yet this year'
                      : '$done ${done == 1 ? 'thing' : 'things'} done this year · the rest wait for Age +1',
                  style: TextStyle(fontFamily: look.bodyFont, fontSize: 12.5, color: NF.muted),
                ),
              ),
            ],
          ),
          for (final (i, place) in places.indexed)
            if (place.actions.isNotEmpty) ...[
              Padding(
                key: _keys.putIfAbsent(i, GlobalKey.new),
                padding: const EdgeInsets.only(top: 12, bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(place.title, style: legendHand(look, 24)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          place.sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontFamily: look.bodyFont, fontSize: 12.5, color: NF.muted),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              LayoutBuilder(
                builder: (context, box) {
                  final w = (box.maxWidth - 8) / 2;
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final a in place.actions)
                        SizedBox(
                          width: w,
                          child: _YardTile(
                            style: style,
                            look: look,
                            id: a.id,
                            label: a.label,
                            effects: eraYardEffects(life, era, a.id),
                            risk: eraYardRisk(a.id),
                            used: eraYardUsed(life, a.id),
                            lock: eraYardLock(life, era, a.id),
                            onTap: () => eraRun(
                              context,
                              controller,
                              a.label,
                              (l, e, rng) => doEraYard(l, e, a.id, rng),
                              icon: _yardIcon(a.id, style),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          const SizedBox(height: 14),
          Text('Everything else waits until you are out.', style: legendHand(look, 20, color: NF.muted)),
        ],
      ),
    );
  }
}

String eraCapName(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

IconData _yardIcon(String id, String style) => switch (id) {
  'cellmate' => Icons.forum_outlined,
  'pray' => style == 'qadi' ? Icons.mosque_outlined : Icons.church_outlined,
  'read' => Icons.menu_book_outlined,
  'fit' => style == 'galleys' ? Icons.music_note_outlined : Icons.directions_walk,
  'work' => style == 'galleys' ? Icons.rowing : Icons.handyman_outlined,
  'learn' => Icons.school_outlined,
  'dice' => Icons.casino_outlined,
  'trade' => Icons.shopping_bag_outlined,
  'letter' => Icons.mail_outline,
  'bribe' => Icons.payments_outlined,
  'escape' => Icons.directions_run,
  'paydebt' => Icons.lock_open,
  'petition' => Icons.history_edu,
  'beg' => Icons.front_hand_outlined,
  _ => Icons.circle_outlined,
};

class _YardTile extends StatelessWidget {
  const _YardTile({
    required this.style,
    required this.look,
    required this.id,
    required this.label,
    required this.effects,
    required this.risk,
    required this.used,
    required this.lock,
    required this.onTap,
  });
  final String style;
  final LegendLook look;
  final String id;
  final String label;
  final List<(String, bool)> effects;
  final String? risk;
  final bool used;
  final String? lock;
  final VoidCallback onTap;

  static const _bad = Color(0xFFB5462F);

  @override
  Widget build(BuildContext context) {
    final border = switch (style) {
      'newgate' => Border.all(color: NF.border, width: 2),
      'galleys' => Border.all(color: look.ink, width: 2),
      'qadi' => Border(
        top: BorderSide(color: look.ink, width: 4),
        left: BorderSide(color: look.ink.withValues(alpha: 0.3)),
        right: BorderSide(color: look.ink.withValues(alpha: 0.3)),
        bottom: BorderSide(color: look.ink.withValues(alpha: 0.3)),
      ),
      _ => Border(
        left: BorderSide(color: look.accent, width: 4),
        top: BorderSide(color: look.ink.withValues(alpha: 0.5)),
        right: BorderSide(color: look.ink.withValues(alpha: 0.5)),
        bottom: BorderSide(color: look.ink.withValues(alpha: 0.5)),
      ),
    };
    final usable = lock == null;
    return Semantics(
      button: true,
      label: '$label. ${lock ?? effects.map((e) => e.$1).join(', ')}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: usable ? onTap : null,
        child: Opacity(
          opacity: usable ? 1 : 0.5,
          child: Container(
            constraints: const BoxConstraints(minHeight: 112),
            padding: const EdgeInsets.fromLTRB(10, 9, 9, 9),
            decoration: BoxDecoration(
              color: look.cardTop,
              borderRadius: style == 'galleys'
                  ? BorderRadius.circular(10)
                  : style == 'newgate'
                  ? BorderRadius.circular(3)
                  : null,
              border: border,
            ),
            child: Stack(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(_yardIcon(id, style), size: 26, color: look.accent),
                    const SizedBox(height: 4),
                    Text(label, style: legendHand(look, 19, color: NF.text)),
                    const SizedBox(height: 5),
                    if (lock != null && !used)
                      Text(lock!, style: TextStyle(fontFamily: look.bodyFont, fontSize: 11.5, color: NF.muted))
                    else
                      Wrap(
                        spacing: 3,
                        runSpacing: 3,
                        children: [
                          for (final (t, bad) in effects)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(
                                color: bad ? _bad : look.accent,
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: Text(
                                t,
                                style: TextStyle(
                                  fontFamily: 'Sora',
                                  fontWeight: FontWeight.w700,
                                  fontSize: 9.5,
                                  color: bad ? Colors.white : NF.surface,
                                ),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
                if (used)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Icon(Icons.check_rounded, size: 20, color: look.accent),
                  )
                else if (risk != null)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(border: Border.all(color: _bad, width: 1.5)),
                      child: Text(
                        risk!,
                        style: const TextStyle(
                          fontFamily: 'Sora',
                          fontWeight: FontWeight.w800,
                          fontSize: 8.5,
                          letterSpacing: 1,
                          color: _bad,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A drawn plan of the prison: rooms with their names and a badge for
/// what is still open in each. The galleys are drawn from the side.
class EraPrisonMap extends StatelessWidget {
  const EraPrisonMap({
    super.key,
    required this.style,
    required this.rooms,
    required this.badges,
    required this.onTap,
  });
  final String style;
  final List<String> rooms;
  final List<int> badges;
  final ValueChanged<int> onTap;

  /// Each room's box on a 342 x 190 plan, in the order of the places.
  static List<Rect> boxes(String style) => switch (style) {
    'newgate' => const [
      Rect.fromLTWH(10, 10, 150, 70),
      Rect.fromLTWH(10, 88, 96, 92),
      Rect.fromLTWH(168, 10, 164, 70),
      Rect.fromLTWH(114, 88, 120, 92),
      Rect.fromLTWH(242, 88, 90, 92),
    ],
    'qadi' => const [
      Rect.fromLTWH(10, 10, 150, 80),
      Rect.fromLTWH(10, 98, 150, 80),
      Rect.fromLTWH(168, 10, 164, 100),
      Rect.fromLTWH(168, 118, 164, 60),
    ],
    'galleys' => const [
      Rect.fromLTWH(40, 70, 170, 46),
      Rect.fromLTWH(60, 118, 150, 34),
      Rect.fromLTWH(256, 20, 80, 96),
    ],
    _ => const [
      Rect.fromLTWH(10, 10, 110, 80),
      Rect.fromLTWH(10, 98, 110, 80),
      Rect.fromLTWH(128, 10, 110, 168),
      Rect.fromLTWH(246, 10, 86, 80),
      Rect.fromLTWH(246, 98, 86, 80),
    ],
  };

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 342 / 190,
    child: LayoutBuilder(
      builder: (context, box) {
        final s = box.maxWidth / 342;
        final rects = boxes(style);
        return Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _MapPainter(style, rects, rooms, badges)),
            ),
            for (var i = 0; i < rects.length && i < rooms.length; i++)
              Positioned(
                left: rects[i].left * s,
                top: rects[i].top * s,
                width: rects[i].width * s,
                height: rects[i].height * s,
                child: Semantics(
                  button: true,
                  label: '${rooms[i]}, ${badges[i]} to do',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onTap(i),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

class _MapPainter extends CustomPainter {
  _MapPainter(this.style, this.rects, this.rooms, this.badges);
  final String style;
  final List<Rect> rects;
  final List<String> rooms;
  final List<int> badges;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 342, size.height / 190);
    final look = eraPrisonLooks['prison_$style']!;
    final accent = look.accent;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = look.ink;
    final faint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = look.ink.withValues(alpha: 0.5);
    const full = Rect.fromLTWH(0, 0, 342, 190);
    if (style == 'galleys') {
      canvas.drawRect(full, Paint()..color = const Color(0xFF9BB4BA));
      canvas.drawRect(const Rect.fromLTWH(0, 118, 342, 72), Paint()..color = const Color(0xFF4D6B73));
      // The port on the horizon.
      canvas.drawPath(
        Path()
          ..moveTo(266, 60)
          ..lineTo(290, 30)
          ..lineTo(314, 60)
          ..close(),
        Paint()..color = const Color(0xFF7A8F88),
      );
      canvas.drawRect(const Rect.fromLTWH(272, 60, 40, 44), Paint()..color = const Color(0xFFCDBB96));
      // The hull, the sail and the oars.
      canvas.drawPath(
        Path()
          ..moveTo(14, 92)
          ..lineTo(244, 92)
          ..lineTo(222, 134)
          ..lineTo(40, 134)
          ..close(),
        Paint()..color = const Color(0xFF4A301C),
      );
      canvas.drawPath(
        Path()
          ..moveTo(120, 92)
          ..lineTo(120, 20)
          ..lineTo(190, 84)
          ..close(),
        Paint()..color = const Color(0xFFEFE1C0),
      );
      final oar = Paint()
        ..color = const Color(0xFF2A1A0D)
        ..strokeWidth = 3;
      for (var x = 50.0; x <= 190; x += 20) {
        canvas.drawLine(Offset(x, 100), Offset(x - 12, 150), oar);
      }
    } else {
      canvas.drawRect(full, Paint()..color = look.cardBottom);
      canvas.drawRect(full.deflate(1.5), line..strokeWidth = 3);
      line.strokeWidth = 2;
      for (final r in rects) {
        canvas.drawRect(r, Paint()..color = look.cardTop);
        canvas.drawRect(r, line);
      }
      // Furniture: bunks, a well or a fig tree, bars, benches.
      switch (style) {
        case 'newgate':
          for (var y = 100.0; y < 176; y += 12) {
            canvas.drawLine(Offset(120, y), Offset(228, y), faint);
          }
          canvas.drawCircle(const Offset(300, 150), 16, Paint()..color = accent.withValues(alpha: 0.15));
        case 'qadi':
          canvas.drawCircle(const Offset(270, 64), 22, Paint()..color = const Color(0xFF5D6B3A).withValues(alpha: 0.6));
          canvas.drawLine(const Offset(270, 64), const Offset(270, 96), line);
          for (var x = 20.0; x < 150; x += 26) {
            canvas.drawRect(Rect.fromLTWH(x, 30, 18, 8), faint);
          }
        default:
          for (var y = 22.0; y < 50; y += 10) {
            canvas.drawLine(Offset(18, y), Offset(40, y), faint);
            canvas.drawLine(Offset(60, y), Offset(82, y), faint);
          }
          canvas.drawCircle(const Offset(183, 120), 14, faint);
          canvas.drawLine(const Offset(183, 106), const Offset(183, 96), faint);
          for (var x = 276.0; x <= 304; x += 14) {
            canvas.drawLine(Offset(x, 30), Offset(x, 70), faint);
          }
      }
    }
    // Names and badges.
    for (var i = 0; i < rects.length && i < rooms.length; i++) {
      final r = rects[i];
      final dark = style == 'galleys';
      final tp = TextPainter(
        text: TextSpan(
          text: rooms[i],
          style: TextStyle(
            fontFamily: style == 'newgate' ? look.bodyFont : 'Caveat',
            fontWeight: style == 'newgate' ? FontWeight.w400 : FontWeight.w700,
            fontSize: style == 'newgate' ? 12 : 16,
            color: dark ? const Color(0xFF2A1A0D) : accent,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 2,
      )..layout(maxWidth: r.width - 12);
      tp.paint(
        canvas,
        style == 'galleys'
            ? Offset(r.left + 4, r.top - tp.height + 2)
            : Offset(r.left + 6, r.bottom - tp.height - 4),
      );
      final n = badges[i];
      final c = Offset(r.right - 10, r.top + 10);
      canvas.drawCircle(c, 9, Paint()..color = n == 0 ? look.ink : accent);
      final bp = TextPainter(
        text: TextSpan(
          text: '$n',
          style: TextStyle(
            fontFamily: 'Sora',
            fontWeight: FontWeight.w800,
            fontSize: 10,
            color: style == 'qadi' ? const Color(0xFFF3E2BD) : const Color(0xFF1D1A16),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      bp.paint(canvas, c - Offset(bp.width / 2, bp.height / 2));
    }
  }

  @override
  bool shouldRepaint(_MapPainter old) =>
      old.style != style || old.badges.join() != badges.join();
}

/// The window of the cell (bars and the moon; a carved lattice in the
/// qadi's prison; the sea from the bench), with the years served scratched
/// beside it.
class EraCellWindow extends StatelessWidget {
  const EraCellWindow({super.key, required this.style, required this.served});
  final String style;
  final int served;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 130,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: SizedBox(
            width: 180,
            height: 124,
            child: CustomPaint(painter: _WindowPainter(style)),
          ),
        ),
        if (served >= 0) ...[
        const SizedBox(width: 18),
        Text(
          served == 0 ? '|' : List.filled(served, '|').join(),
          style: TextStyle(
            fontFamily: 'Caveat',
            fontWeight: FontWeight.w700,
            fontSize: 40,
            letterSpacing: 3,
            color: NF.soft,
          ),
        ),
        ],
      ],
    ),
  );
}

class _WindowPainter extends CustomPainter {
  _WindowPainter(this.style);
  final String style;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    canvas.clipRect(r);
    if (style == 'galleys') {
      canvas.drawRect(
        r,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFB5CACE), Color(0xFF4D6B73)],
          ).createShader(r),
      );
      final hull = Path()
        ..moveTo(30, 80)
        ..lineTo(150, 80)
        ..lineTo(136, 96)
        ..lineTo(44, 96)
        ..close();
      canvas.drawPath(hull, Paint()..color = const Color(0xFF2A1A0D));
      canvas.drawPath(
        Path()
          ..moveTo(90, 80)
          ..lineTo(90, 30)
          ..lineTo(126, 72)
          ..close(),
        Paint()..color = const Color(0xFFEFE1C0),
      );
      final oar = Paint()
        ..color = const Color(0xFF2A1A0D)
        ..strokeWidth = 2;
      for (var x = 50.0; x < 136; x += 14) {
        canvas.drawLine(Offset(x, 90), Offset(x - 10, 112), oar);
      }
      canvas.drawRect(
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..color = const Color(0xFF2A1A0D),
      );
      return;
    }
    canvas.drawRect(
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0.4, -0.4),
          colors: [Color(0xFF3D4E6D), Color(0xFF1B2337)],
        ).createShader(r),
    );
    canvas.drawCircle(Offset(size.width * 0.7, size.height * 0.3), 12, Paint()..color = const Color(0xFFF7F1CF));
    final bar = Paint()
      ..color = style == 'qadi' ? const Color(0xFF5A3A1E) : const Color(0xFF15130F)
      ..strokeWidth = style == 'qadi' ? 5 : 7;
    if (style == 'qadi') {
      // A carved lattice.
      for (var d = -size.height; d < size.width; d += 22) {
        canvas.drawLine(Offset(d, size.height), Offset(d + size.height, 0), bar);
        canvas.drawLine(Offset(d, 0), Offset(d + size.height, size.height), bar);
      }
    } else {
      for (var x = size.width / 5; x < size.width; x += size.width / 5) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), bar);
      }
      canvas.drawLine(Offset(0, size.height / 2), Offset(size.width, size.height / 2), bar);
    }
    canvas.drawRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..color = style == 'qadi' ? const Color(0xFF1F5C5A) : const Color(0xFF2D2924),
    );
  }

  @override
  bool shouldRepaint(_WindowPainter old) => old.style != style;
}
