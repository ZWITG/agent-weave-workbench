import 'dart:math';

import 'package:flutter/material.dart';

import '../engine/era_dynasty.dart';
import '../engine/eras.dart';
import '../game_controller.dart';
import 'era_scene.dart';

/// Beyond Time 3A screens: the founding charter, the house's family tree
/// when a life ends, and the Chronicle of an Era Leap. Each is its own
/// object of the time (a sealed charter, a tree on vellum, an illuminated
/// page), never the modern look.

const _parch = Color(0xFFECD9A8);
const _ink = Color(0xFF3A2412);
const _red = Color(0xFF8B2A1A);
const _gold = Color(0xFFB8902A);
const _navy = Color(0xFF1F4A7A);
const _vellum = Color(0xFFEFE3C9);

// ---------------- The New Life card ----------------

/// "Found a house in 1450" on the New Life screen.
class FoundHouseCard extends StatelessWidget {
  const FoundHouseCard({super.key, required this.onTap, this.ribbon});
  final VoidCallback onTap;
  final String? ribbon;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Beyond Time: found a house in 1450',
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        decoration: BoxDecoration(
          gradient: const RadialGradient(
            center: Alignment(0, -0.6),
            radius: 1.6,
            colors: [Color(0xFFF6E8C4), Color(0xFFDCC28A)],
          ),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: _ink, width: 1.6),
          boxShadow: const [
            BoxShadow(color: Color(0x66000000), blurRadius: 10, offset: Offset(0, 4)),
          ],
        ),
        child: Row(
          children: [
            const WaxSeal(text: 'H', size: 60),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text('Beyond Time', style: sceneHand(18, _red)),
                      ),
                      if (ribbon != null)
                        SceneChip(ribbon!, color: _navy, ink: _parch),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text('Found a house in 1450', style: sceneFell(21, _ink, height: 1.15)),
                  const SizedBox(height: 3),
                  Text(
                    'Your family, for up to 40 generations',
                    style: sceneFell(13.5, const Color(0xFF6B4A22), italic: true),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// A red wax seal with a letter pressed in.
class WaxSeal extends StatelessWidget {
  const WaxSeal({super.key, required this.text, this.size = 60, this.label});
  final String text;
  final double size;
  final String? label;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: const RadialGradient(
        center: Alignment(-0.25, -0.35),
        colors: [Color(0xFFD4473A), Color(0xFF8E1D14), Color(0xFF5E0F0A)],
        stops: [0, 0.6, 1],
      ),
      boxShadow: [
        BoxShadow(color: const Color(0xFF4A0A06), offset: Offset(0, size / 25)),
        BoxShadow(color: const Color(0x55000000), blurRadius: size / 8, offset: Offset(0, size / 12)),
      ],
    ),
    alignment: Alignment.center,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(text, style: sceneFell(size * 0.42, const Color(0xFFF6D7B8), height: 1)),
        if (label != null)
          Text(
            label!,
            textAlign: TextAlign.center,
            style: sceneFell(size * 0.11, const Color(0xFFF6D7B8), height: 1.15),
          ),
      ],
    ),
  );
}

// ---------------- A: the charter ----------------

/// Found a house: where, born to whom, your name and the house's name,
/// then press the seal.
class EraCharterScreen extends StatefulWidget {
  const EraCharterScreen({super.key, required this.controller, this.era = 'renaissance'});
  final GameController controller;
  final String era;

  @override
  State<EraCharterScreen> createState() => _EraCharterScreenState();
}

class _EraCharterScreenState extends State<EraCharterScreen> {
  late final EraRules era = eraRegistry[widget.era]!;
  late final List<EraRegion> regions = era.regionsIn(era.from);
  late String region = regions.first.id;
  int status = 1;
  String gender = 'male';
  final first = TextEditingController();
  final surname = TextEditingController();
  final rng = Random();

  @override
  void initState() {
    super.initState();
    _names();
  }

  @override
  void dispose() {
    first.dispose();
    surname.dispose();
    super.dispose();
  }

  void _names() {
    final r = era.region(region);
    final pool = gender == 'female' ? r.femaleIn(era.from) : r.maleIn(era.from);
    first.text = pool[rng.nextInt(pool.length)];
    if (r.surnames.isNotEmpty) surname.text = r.surnames[rng.nextInt(r.surnames.length)];
  }

  Widget _label(String t) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 6),
    child: sceneKicker(t, _red),
  );

  Widget _chip(String text, bool on, VoidCallback tap) => Semantics(
    button: true,
    selected: on,
    child: GestureDetector(
      onTap: tap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: on ? _red : Colors.transparent,
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: on ? _red : const Color(0xFF6B4A22), width: 1.4),
        ),
        child: Text(text, style: sceneFell(15, on ? const Color(0xFFF6E8C4) : _ink)),
      ),
    ),
  );

  Widget _field(TextEditingController c, String hint) => TextField(
    controller: c,
    maxLength: 18,
    style: sceneFell(19, _ink),
    cursorColor: _red,
    decoration: InputDecoration(
      counterText: '',
      hintText: hint,
      isDense: true,
      filled: true,
      fillColor: const Color(0x22FFFFFF),
      enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF8B6A3A))),
      focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: _red, width: 2)),
    ),
    onChanged: (_) => setState(() {}),
  );

  @override
  Widget build(BuildContext context) {
    final r = era.region(region);
    final ranks = era.statusNames[r.group] ?? const ['Peasants', 'Craftsfolk', 'Merchants', 'Nobles'];
    final house = eraHouseName(era, region, surname.text.trim().isEmpty ? '…' : surname.text.trim());
    return EraScene(
      background: const Color(0xFFC9A964),
      ink: _ink,
      painter: _CharterPainter(),
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 40),
      children: [
        Center(child: sceneKicker('Beyond Time · a charter', _red)),
        const SizedBox(height: 8),
        Center(child: Text('Found a House', style: sceneFell(38, _ink, height: 1))),
        const SizedBox(height: 4),
        Center(
          child: Text(
            'in the year of Our Lord ${era.from}',
            style: sceneFell(16, const Color(0xFF5A3A1E), italic: true),
          ),
        ),
        const SizedBox(height: 16),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: 'B', style: sceneFell(44, _red, height: 0.9)),
              TextSpan(
                text: 'e it known that a child is born, and with them a name that may '
                    'outlive kings, or be forgotten by spring. Choose where your house begins.',
                style: sceneFell(16.5, _ink, height: 1.4),
              ),
            ],
          ),
        ),
        _label('Where'),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            for (final g in regions)
              _chip(g.nameIn(era.from), g.id == region, () => setState(() {
                region = g.id;
                _names();
              })),
          ],
        ),
        _label('Born to'),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            for (var i = 0; i < ranks.length; i++)
              _chip(ranks[i], i == status, () => setState(() => status = i)),
          ],
        ),
        _label('A daughter or a son'),
        Wrap(
          spacing: 7,
          children: [
            _chip('A daughter', gender == 'female', () => setState(() {
              gender = 'female';
              _names();
            })),
            _chip('A son', gender == 'male', () => setState(() {
              gender = 'male';
              _names();
            })),
          ],
        ),
        _label('Your name'),
        _field(first, 'First name'),
        _label('The family name'),
        _field(surname, 'Family name'),
        const SizedBox(height: 18),
        _Flourish(),
        const SizedBox(height: 10),
        Center(child: Text(house, style: sceneFell(26, _red))),
        const SizedBox(height: 4),
        Center(
          child: Text(
            'Up to $eraGenerationCap generations · the era ends in ${era.to}',
            textAlign: TextAlign.center,
            style: sceneFell(14, const Color(0xFF5A3A1E)),
          ),
        ),
        const SizedBox(height: 22),
        Center(
          child: Semantics(
            button: true,
            label: 'Seal the charter',
            child: GestureDetector(
              onTap: () {
                Navigator.of(context).pop();
                widget.controller.foundHouse(
                  era: era.id,
                  region: region,
                  status: status,
                  gender: gender,
                  firstName: first.text,
                  surname: surname.text,
                );
              },
              child: WaxSeal(
                text: (surname.text.trim().isEmpty ? 'H' : surname.text.trim()[0]).toUpperCase(),
                size: 132,
                label: 'Seal the\ncharter',
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Flourish extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Expanded(child: Divider(color: Color(0xFF8B6A3A), thickness: 1)),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Transform.rotate(
          angle: pi / 4,
          child: Container(width: 9, height: 9, color: _red),
        ),
      ),
      const Expanded(child: Divider(color: Color(0xFF8B6A3A), thickness: 1)),
    ],
  );
}

/// Parchment, darker at the edges, with a deckled frame.
class _CharterPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final r = Offset.zero & s;
    c.drawRect(
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, -0.4),
          radius: 1.1,
          colors: [Color(0xFFF6E8C4), Color(0xFFE3CC96), Color(0xFFC9A964)],
          stops: [0, 0.7, 1],
        ).createShader(r),
    );
    final frame = Paint()
      ..color = const Color(0x553A2412)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    c.drawRect(r.deflate(10), frame);
    c.drawRect(r.deflate(14), frame..strokeWidth = 0.6);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

// ---------------- B: the family tree ----------------

/// Choose who carries the name: the life that ended at the top, the heirs
/// below on the branches, and the Era Leap for a young heir.
class EraHeirScreen extends StatefulWidget {
  const EraHeirScreen({super.key, required this.controller});
  final GameController controller;

  @override
  State<EraHeirScreen> createState() => _EraHeirScreenState();
}

class _EraHeirScreenState extends State<EraHeirScreen> {
  late final List<EraHeir> heirs = widget.controller.eraHeirs();
  int pick = 0;

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final l = c.life!;
    final house = eraHouseOf(l, c.engine?.timeline);
    final h = heirs[pick];
    final age = h.npc.ageIn(l.year);
    final young = age < eraComingOfAge;
    final takeYear = l.year + (eraComingOfAge - age);
    final first = h.npc.name.split(' ').first;
    return EraScene(
      background: _vellum,
      ink: _ink,
      painter: _VellumPainter(),
      children: [
        Center(child: sceneKicker(house, const Color(0xFF7A5A2A))),
        const SizedBox(height: 6),
        Center(
          child: Text(
            'Choose who carries the name',
            textAlign: TextAlign.center,
            style: sceneFell(30, _ink, height: 1.1),
          ),
        ),
        const SizedBox(height: 4),
        Center(
          child: Text(
            'Generation ${l.generation + 1} of $eraGenerationCap',
            style: sceneHand(23, _red),
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: Container(
            width: 250,
            padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
            decoration: BoxDecoration(
              color: const Color(0xFFE6D6B2),
              border: Border.all(color: _ink, width: 2),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(125),
                bottom: Radius.circular(10),
              ),
            ),
            child: Column(
              children: [
                Text(l.fullName, textAlign: TextAlign.center, style: sceneFell(21, _ink)),
                Text(
                  '${l.birthYear} – ${l.year}${l.job == null ? '' : ' · ${l.job!.toLowerCase()}'}',
                  textAlign: TextAlign.center,
                  style: sceneFell(13.5, const Color(0xFF5A4630)),
                ),
              ],
            ),
          ),
        ),
        Center(child: Container(width: 2.5, height: 18, color: _ink)),
        Container(height: 2.5, margin: const EdgeInsets.symmetric(horizontal: 36), color: _ink),
        const SizedBox(height: 2),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 14,
          children: [
            for (var i = 0; i < heirs.length; i++)
              _HeirMedal(
                heir: heirs[i],
                year: l.year,
                picked: i == pick,
                onTap: () => setState(() => pick = i),
              ),
          ],
        ),
        const SizedBox(height: 20),
        if (young)
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFF7A5A2A), width: 1.6),
              color: const Color(0x18FFFFFF),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Era Leap', style: sceneFell(20, _red)),
                const SizedBox(height: 2),
                Text(
                  '$first is $age. Skip ${eraComingOfAge - age} years and take the house at '
                  '$eraComingOfAge, in $takeYear. A guardian keeps the house meanwhile, and '
                  'you read the Chronicle of those years.',
                  style: sceneFell(15, _ink, height: 1.35),
                ),
              ],
            ),
          ),
        const SizedBox(height: 14),
        if (young)
          _InkButton(
            label: 'Leap to $takeYear · $first comes of age',
            filled: true,
            onTap: () => _go(leap: true),
          ),
        if (young) const SizedBox(height: 10),
        _InkButton(
          label: young ? 'Play $first\'s childhood · ${l.year}' : 'Continue as $first · ${l.year}',
          filled: !young,
          onTap: () => _go(leap: false),
        ),
      ],
    );
  }

  void _go({required bool leap}) {
    final c = widget.controller;
    final before = c.life!;
    final house = eraHouseOf(before, c.engine?.timeline);
    final from = before.year;
    final lines = c.continueEraHeir(heirs[pick], leap: leap);
    final nav = Navigator.of(context);
    if (!leap) {
      nav.pop();
      return;
    }
    final now = c.life!;
    nav.pushReplacement(
      MaterialPageRoute(
        builder: (_) => EraChronicleScreen(
          house: house,
          from: from,
          to: now.year,
          heir: now.firstName,
          guardian: (now.eraWorld['guardianWas'] ?? now.eraWorld['guardian'] ?? 'a guardian') as String,
          lines: lines,
        ),
      ),
    );
  }
}

class _HeirMedal extends StatelessWidget {
  const _HeirMedal({required this.heir, required this.year, required this.picked, required this.onTap});
  final EraHeir heir;
  final int year;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final n = heir.npc;
    final age = n.ageIn(year);
    final first = n.name.split(' ').first;
    final kind = switch (heir.kind) {
      'child' => n.role,
      'apprentice' => 'Apprentice',
      _ => n.role,
    };
    return Semantics(
      button: true,
      selected: picked,
      label: '$first, $age, $kind',
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 112,
          child: Column(
            children: [
              Container(width: 2.5, height: 14, color: _ink),
              Container(
                width: 78,
                height: 78,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(colors: [Color(0xFFF5EAD0), Color(0xFFD8C29A)]),
                  border: Border.all(color: picked ? _red : _ink, width: picked ? 3.5 : 2.5),
                  boxShadow: picked
                      ? const [BoxShadow(color: Color(0x558B2A1A), spreadRadius: 5)]
                      : null,
                ),
                child: Text(first.characters.first, style: sceneFell(32, _red, height: 1)),
              ),
              const SizedBox(height: 6),
              Text('$first, $age', textAlign: TextAlign.center, style: sceneFell(17.5, _ink, height: 1.1)),
              Text(kind, textAlign: TextAlign.center, style: sceneFell(12.5, const Color(0xFF6B5638))),
              const SizedBox(height: 2),
              Text(heir.note, textAlign: TextAlign.center, style: sceneHand(16, _red, height: 1.05)),
            ],
          ),
        ),
      ),
    );
  }
}

class _InkButton extends StatelessWidget {
  const _InkButton({required this.label, required this.onTap, this.filled = true, this.colour = const Color(0xFF2A1D12)});
  final String label;
  final VoidCallback onTap;
  final bool filled;
  final Color colour;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: filled ? colour : Colors.transparent,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: colour, width: 2),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: sceneFell(19, filled ? _vellum : colour),
        ),
      ),
    ),
  );
}

/// Ruled vellum.
class _VellumPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = _vellum);
    final rule = Paint()..color = const Color(0x22A08550);
    for (var y = 32.0; y < s.height; y += 32) {
      c.drawLine(Offset(0, y), Offset(s.width, y), rule);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

// ---------------- E: the Chronicle of a leap ----------------

/// What happened while the young heir grew up: an illuminated page with a
/// coloured border, a red drop capital and the years in the margin.
class EraChronicleScreen extends StatelessWidget {
  const EraChronicleScreen({
    super.key,
    required this.house,
    required this.from,
    required this.to,
    required this.heir,
    required this.guardian,
    required this.lines,
  });
  final String house;
  final int from;
  final int to;
  final String heir;
  final String guardian;
  final List<EraChronicleLine> lines;

  @override
  Widget build(BuildContext context) {
    // The house's own lines first, then the world's, at most a dozen.
    final shown = [...lines.where((l) => l.house), ...lines.where((l) => !l.house)]
        .take(12)
        .toList()
      ..sort((a, b) => a.year.compareTo(b.year));
    final years = to - from;
    return EraScene(
      background: const Color(0xFFF3EAD6),
      ink: _ink,
      painter: _IlluminatedPainter(),
      padding: const EdgeInsets.fromLTRB(66, 0, 22, 40),
      children: [
        sceneKicker('The Chronicle · $from to $to', _red),
        const SizedBox(height: 6),
        Text('While $heir grew up', style: sceneFell(30, _ink, height: 1.05)),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 58,
              height: 58,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: _red, border: Border.all(color: _gold, width: 3)),
              child: Text(
                _words(years)[0],
                style: sceneFell(44, const Color(0xFFF3D58A), height: 1),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${_words(years).substring(1)} ${years == 1 ? 'year' : 'years'} passed. '
                '$house was kept by $guardian, who kept the accounts and the peace.',
                style: sceneFell(16, _ink, height: 1.4),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text('Quiet years. Nothing the criers thought worth a bell.', style: sceneFell(16, _navy, italic: true)),
          ),
        for (final line in shown)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 50, child: Text('${line.year}', style: sceneFell(18, _red))),
                Expanded(
                  child: Text(
                    line.text,
                    style: sceneFell(15.5, line.house ? _ink : _navy, italic: !line.house, height: 1.35),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 24),
        _InkButton(
          label: 'Begin as $heir · $to',
          colour: _red,
          onTap: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }

  static String _words(int n) => const [
    'Zero', 'One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight',
    'Nine', 'Ten', 'Eleven', 'Twelve', 'Thirteen', 'Fourteen', 'Fifteen', 'Sixteen',
  ][n.clamp(0, 16)];
}

/// The page, with a border of red, blue and gold blocks down the left.
class _IlluminatedPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFFF3EAD6));
    const colours = [_red, _navy, _gold];
    var i = 0;
    for (var y = 0.0; y < s.height; y += 40) {
      c.drawRect(Rect.fromLTWH(0, y, 48, 40), Paint()..color = colours[i++ % 3].withValues(alpha: 0.9));
    }
    c.drawLine(const Offset(48, 0), Offset(48, s.height), Paint()..color = _gold..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
