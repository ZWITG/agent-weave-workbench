import 'package:flutter/material.dart';

/// A full era page drawn as a place of its own (the night street, the
/// apothecary, the church window, the proclamation board): a painted
/// background, a back arrow in the page's colours and a scrolling column.
class EraScene extends StatelessWidget {
  const EraScene({
    super.key,
    required this.background,
    required this.ink,
    required this.children,
    this.painter,
    this.padding = const EdgeInsets.fromLTRB(18, 0, 18, 32),
  });

  /// The flat colour (or the bottom colour behind the painter).
  final Color background;

  /// The colour of the back arrow.
  final Color ink;
  final CustomPainter? painter;
  final List<Widget> children;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: background,
    body: Stack(
      children: [
        if (painter != null)
          Positioned.fill(child: CustomPaint(painter: painter)),
        SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: padding,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      tooltip: 'Back',
                      icon: Icon(Icons.arrow_back, color: ink),
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  ),
                  ...children,
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// "THE LAW · FLORENCE 1478" in spaced capitals.
Widget sceneKicker(String text, Color color) => Text(
  text.toUpperCase(),
  style: TextStyle(
    fontFamily: 'IMFellDWPica',
    fontSize: 12,
    letterSpacing: 3,
    color: color,
  ),
);

TextStyle sceneHand(double size, Color color, {double height = 1.05}) =>
    TextStyle(
      fontFamily: 'Caveat',
      fontWeight: FontWeight.w700,
      fontSize: size,
      color: color,
      height: height,
    );

TextStyle sceneFell(double size, Color color, {bool italic = false, double height = 1.3}) =>
    TextStyle(
      fontFamily: 'IMFellDWPica',
      fontSize: size,
      color: color,
      height: height,
      fontStyle: italic ? FontStyle.italic : FontStyle.normal,
    );

/// A small rounded chip: a price, a risk, a "Done".
class SceneChip extends StatelessWidget {
  const SceneChip(this.text, {super.key, required this.color, this.filled = true, this.ink});
  final String text;
  final Color color;
  final bool filled;
  final Color? ink;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: filled ? color : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: color, width: 1.4),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontFamily: 'Sora',
        fontWeight: FontWeight.w700,
        fontSize: 11,
        color: filled ? (ink ?? Colors.white) : color,
      ),
    ),
  );
}

/// A sheet of paper pinned to a wall, a little crooked.
class PinnedNotice extends StatelessWidget {
  const PinnedNotice({
    super.key,
    required this.child,
    this.angle = -0.025,
    this.paper = const Color(0xFFEFE1C0),
    this.pin = const Color(0xFF7E2F1D),
  });
  final Widget child;
  final double angle;
  final Color paper;
  final Color pin;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: angle,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 6),
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
          decoration: BoxDecoration(
            color: paper,
            boxShadow: const [
              BoxShadow(color: Color(0x66000000), blurRadius: 10, offset: Offset(0, 4)),
            ],
          ),
          child: child,
        ),
        Positioned(
          top: -5,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              width: 11,
              height: 11,
              decoration: BoxDecoration(
                color: pin,
                shape: BoxShape.circle,
                boxShadow: const [BoxShadow(color: Color(0x55000000), offset: Offset(0, 2))],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
