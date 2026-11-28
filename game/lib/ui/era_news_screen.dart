import 'package:flutter/material.dart';

import '../engine/era_news.dart';
import '../engine/eras.dart';
import '../game_controller.dart';
import 'era_scene.dart';

/// Opens the era news sheet for [year] (this year by default).
Future<void> openEraNews(
  BuildContext context,
  GameController c, {
  int? year,
}) => Navigator.of(context).push(
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => EraNewsScreen(controller: c, year: year),
  ),
);

/// The news in an era life (Phase 2C), as the place had it that year (a
/// crier's proclamation, handwritten avvisi, a printed coranto, or word
/// from the caravans), drawn as a sheet pinned to a wooden board with a
/// drop capital to each story and older issues pinned below as slips. Opened by tapping the year's news line on the Life
/// tab. Back issues are the years of this life that had news.
class EraNewsScreen extends StatefulWidget {
  const EraNewsScreen({super.key, required this.controller, this.year});
  final GameController controller;
  final int? year;

  @override
  State<EraNewsScreen> createState() => _EraNewsScreenState();
}

class _EraNewsScreenState extends State<EraNewsScreen> {
  late int? _year = widget.year;

  static const _paper = Color(0xFFF4E9CF);
  static const _ink = Color(0xFF3B2A1A);
  static const _red = Color(0xFFA3452E);

  @override
  Widget build(BuildContext context) {
    final life = widget.controller.life!;
    final era = eraRegistry[life.era]!;
    final issue = eraIssue(life, era, year: _year);
    final back = eraBackIssues(life, era).where((y) => y != issue.year).take(12).toList();
    final how = switch (issue.kind) {
      'word' => 'Heard from the caravans',
      'crier' => 'Cried in the piazza',
      _ => 'Written and sold in the street',
    };
    return EraScene(
      background: const Color(0xFF7C6A50),
      ink: _paper,
      painter: const _BoardPainter(),
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 32),
      children: [
        // The proclamation, pinned to the board.
        Container(
          decoration: const BoxDecoration(
            color: _paper,
            boxShadow: [BoxShadow(color: Color(0x73000000), blurRadius: 18, offset: Offset(0, 8))],
          ),
          padding: const EdgeInsets.all(6),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            decoration: BoxDecoration(
              border: Border.all(color: _ink, width: 2.5),
            ),
            child: Container(
              padding: const EdgeInsets.fromLTRB(4, 6, 4, 4),
              decoration: BoxDecoration(border: Border.all(color: _ink.withValues(alpha: 0.5))),
              child: Column(
                children: [
                  Row(
                    children: [
                      const SizedBox(width: 30),
                      Expanded(child: Center(child: sceneKicker(how, _red))),
                      Icon(
                        issue.kind == 'crier'
                            ? Icons.notifications_active_outlined
                            : issue.kind == 'word'
                            ? Icons.record_voice_over_outlined
                            : Icons.history_edu,
                        color: const Color(0xFFB8933F),
                        size: 28,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    issue.title,
                    textAlign: TextAlign.center,
                    style: sceneFell(36, _ink, height: 1.05),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${issue.line} · ${life.city} · ${issue.year}',
                    textAlign: TextAlign.center,
                    style: sceneFell(13, const Color(0xFF6B5440), italic: true),
                  ),
                  const SizedBox(height: 8),
                  Container(height: 1.2, color: _ink, margin: const EdgeInsets.symmetric(horizontal: 30)),
                  const SizedBox(height: 2),
                  Container(height: 1.2, color: _ink, margin: const EdgeInsets.symmetric(horizontal: 30)),
                  const SizedBox(height: 6),
                  if (issue.stories.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Text(
                        'A quiet year. Nothing the criers would cry.',
                        style: sceneHand(24, _red),
                      ),
                    ),
                  for (final (i, s) in issue.stories.indexed) _story(s, last: i == issue.stories.length - 1),
                ],
              ),
            ),
          ),
        ),
        if (back.isNotEmpty || (_year != null && _year != life.year)) ...[
          const SizedBox(height: 22),
          Center(child: Text('Older news on the board', style: sceneHand(26, _paper))),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, box) {
              final w = (box.maxWidth - 20) / 3;
              return Wrap(
                spacing: 10,
                runSpacing: 14,
                children: [
                  if (_year != null && _year != life.year)
                    _Slip(
                      width: w,
                      year: 'This year',
                      text: 'Back to ${life.year}',
                      angle: 0.03,
                      onTap: () => setState(() => _year = null),
                    ),
                  for (final (i, y) in back.indexed)
                    _Slip(
                      width: w,
                      year: '$y',
                      text: _headline(eraIssue(life, era, year: y)),
                      angle: i.isEven ? -0.04 : 0.035,
                      onTap: () => setState(() => _year = y),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          Center(child: Text('Tap a slip to read it again', style: sceneFell(12.5, _paper, italic: true))),
        ],
      ],
    );
  }

  static String _headline(EraIssue i) {
    if (i.stories.isEmpty) return 'A quiet year';
    final t = i.stories.first.text;
    final cut = t.indexOf('. ');
    final first = cut > 0 ? t.substring(0, cut) : t;
    return first.length > 54 ? '${first.substring(0, 52)}…' : first;
  }

  Widget _story(EraStory s, {required bool last}) {
    final text = s.text.trim();
    final cap = text.isEmpty ? '' : text[0];
    final rest = text.length > 1 ? text.substring(1) : '';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: last ? null : Border(bottom: BorderSide(color: _ink.withValues(alpha: 0.2))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: cap, style: sceneFell(30, _red, height: 0.9)),
                TextSpan(text: rest),
              ],
            ),
            style: sceneFell(15.5, _ink, height: 1.35),
          ),
          if (s.effect != null) ...[
            const SizedBox(height: 4),
            Text(s.effect!, style: sceneHand(19, _red)),
          ],
        ],
      ),
    );
  }
}

/// An old issue pinned to the board.
class _Slip extends StatelessWidget {
  const _Slip({required this.width, required this.year, required this.text, required this.angle, required this.onTap});
  final double width;
  final String year;
  final String text;
  final double angle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'News of $year: $text',
    child: GestureDetector(
      onTap: onTap,
      child: Transform.rotate(
        angle: angle,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: width,
              height: 92,
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 6),
              decoration: const BoxDecoration(
                color: Color(0xFFEFE0C0),
                boxShadow: [BoxShadow(color: Color(0x66000000), blurRadius: 6, offset: Offset(0, 3))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(year, style: sceneHand(20, const Color(0xFF7E2F1D))),
                  Text(text, maxLines: 3, overflow: TextOverflow.ellipsis, style: sceneFell(11.5, const Color(0xFF3B2A1A), height: 1.15)),
                ],
              ),
            ),
            Positioned(
              top: -4,
              left: width / 2 - 5,
              child: Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(color: Color(0xFF7E2F1D), shape: BoxShape.circle),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The wooden notice board.
class _BoardPainter extends CustomPainter {
  const _BoardPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF7C6A50));
    final seam = Paint()
      ..color = const Color(0xFF66563F)
      ..strokeWidth = 2;
    for (var x = 0.0; x < size.width; x += 62) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), seam);
    }
    final grain = Paint()
      ..color = const Color(0x14000000)
      ..strokeWidth = 1;
    for (var y = 12.0; y < size.height; y += 37) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y + 4), grain);
    }
  }

  @override
  bool shouldRepaint(_BoardPainter old) => false;
}
