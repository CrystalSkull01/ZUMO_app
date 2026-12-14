import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';
import 'location_type.dart';
import 'map_location.dart';

/// Which animal to draw for a place, picked from words in its name.
/// The first match wins, so more specific words come first.
const _animals = <(String, String)>[
  ('aquarium', '🐠'),
  ('butterfly', '🦋'),
  ('snake', '🐍'),
  ('macaw', '🦜'),
  ('swan', '🦢'),
  ('crane', '🦩'),
  ('eagle', '🦅'),
  ('kite', '🦅'),
  ('hawk', '🦅'),
  ('ostrich', '🦤'),
  ('emu', '🦤'),
  ('cassowary', '🦤'),
  ('bird', '🦜'),
  ('tiger', '🐅'),
  ('jaguar', '🐆'),
  ('jungle cat', '🐈'),
  ('lion', '🦁'),
  ('sloth bear', '🐻'),
  ('bear', '🐻'),
  ('fox', '🦊'),
  ('otter', '🦦'),
  ('meerkat', '🦡'),
  ('capybara', '🦫'),
  ('chimpanzee', '🦍'),
  ('lemur', '🐒'),
  ('monkey', '🐒'),
  ('langur', '🐒'),
  ('macaque', '🐒'),
  ('baboon', '🐒'),
  ('hippo', '🦛'),
  ('rhino', '🦏'),
  ('elephant', '🐘'),
  ('camel', '🐫'),
  ('llama', '🦙'),
  ('boar', '🐗'),
  ('sheep', '🐑'),
  ('mule', '🐴'),
  ('donkey', '🐴'),
  ('horse', '🐎'),
  ('oryx', '🦌'),
  ('kudu', '🦌'),
  ('lechwe', '🦌'),
  ('nilgai', '🦌'),
  ('deer', '🦌'),
];

/// The animal emoji for [location], or null when it isn't an animal place.
String? animalFor(MapLocation location) {
  if (location.type != LocationType.enclosure) return null;
  final name = location.name.toLowerCase();
  for (final (word, emoji) in _animals) {
    if (name.contains(word)) return emoji;
  }
  return '🐾';
}

/// A little animal standing on a round grassy base, tilted towards the
/// viewer so it reads as 3D on a flat map. [bob] (0–1, repeating) makes it
/// breathe; [phase] keeps neighbours from moving in step.
class AnimalToken extends StatelessWidget {
  const AnimalToken({
    super.key,
    required this.emoji,
    required this.size,
    this.bob,
    this.phase = 0,
  });

  final String emoji;
  final double size;
  final Animation<double>? bob;
  final double phase;

  @override
  Widget build(BuildContext context) {
    final bob = this.bob;
    if (bob == null) return _token(0);
    return AnimatedBuilder(
      animation: bob,
      builder: (_, _) => _token(math.sin((bob.value + phase) * 2 * math.pi)),
    );
  }

  /// [lift] runs from -1 to 1.
  Widget _token(double lift) {
    final baseWidth = size * 1.25;
    final baseHeight = size * 0.5;
    final hop = (lift + 1) / 2 * size * 0.12;

    return SizedBox(
      width: baseWidth,
      height: size * 1.3,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          // Shadow on the ground; smaller while the animal is up.
          Positioned(
            bottom: -baseHeight * 0.12,
            child: Container(
              width: baseWidth * (1 - lift * 0.04),
              height: baseHeight * 0.7,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.all(
                  Radius.elliptical(baseWidth, baseHeight),
                ),
                boxShadow: const [
                  BoxShadow(color: Color(0x55000000), blurRadius: 8),
                ],
              ),
            ),
          ),
          // Side of the base, then its top: a thick grassy disc.
          _disc(baseWidth, baseHeight, 0, ZooColors.forestDeep),
          _disc(
            baseWidth,
            baseHeight,
            baseHeight * 0.22,
            null,
            gradient: const RadialGradient(
              center: Alignment(-0.3, -0.5),
              radius: 0.9,
              colors: [Color(0xFFA9CF8E), Color(0xFF4E8A52)],
            ),
          ),
          // The animal, tilted back a little like it stands on the map.
          Positioned(
            bottom: baseHeight * 0.45 + hop,
            child: Transform(
              alignment: Alignment.bottomCenter,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.004)
                ..rotateX(-0.35)
                ..rotateZ(lift * 0.04),
              child: Text(
                emoji,
                style: TextStyle(
                  fontSize: size * 0.95,
                  height: 1,
                  shadows: const [
                    Shadow(
                      color: Color(0x66000000),
                      blurRadius: 4,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _disc(
    double width,
    double height,
    double bottom,
    Color? color, {
    Gradient? gradient,
  }) {
    return Positioned(
      bottom: bottom,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: color,
          gradient: gradient,
          borderRadius: BorderRadius.all(Radius.elliptical(width, height)),
          border: gradient == null
              ? null
              : Border.all(color: Colors.white.withValues(alpha: 0.7)),
        ),
      ),
    );
  }
}

/// A big animal on a turntable. Drag sideways to spin it around; let go and
/// it eases back to face you.
class AnimalStage extends StatefulWidget {
  const AnimalStage({super.key, required this.emoji});

  final String emoji;

  @override
  State<AnimalStage> createState() => _AnimalStageState();
}

class _AnimalStageState extends State<AnimalStage>
    with SingleTickerProviderStateMixin {
  /// Turn around the vertical axis, in radians.
  double _angle = 0;

  late final AnimationController _settle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..addListener(() => setState(() => _angle = _settleTween.evaluate(_curve)));
  late final _curve = CurvedAnimation(
    parent: _settle,
    curve: Curves.elasticOut,
  );
  Tween<double> _settleTween = Tween(begin: 0, end: 0);

  @override
  void initState() {
    super.initState();
    // Start a little turned and swing round to say hello.
    _angle = -0.9;
    _settleBack();
  }

  @override
  void dispose() {
    _settle.dispose();
    super.dispose();
  }

  void _settleBack() {
    // Snap to the nearest full turn so it never spins the long way round.
    final target = (_angle / (2 * math.pi)).round() * 2 * math.pi;
    _settleTween = Tween(begin: _angle, end: target);
    _settle.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    // Past a quarter turn you see the animal's other side: mirror it.
    final facingAway = math.cos(_angle) < 0;

    return Semantics(
      label: 'Animal on a turntable. Drag sideways to turn it.',
      child: GestureDetector(
        onHorizontalDragStart: (_) => _settle.stop(),
        onHorizontalDragUpdate: (d) =>
            setState(() => _angle += d.delta.dx / 60),
        onHorizontalDragEnd: (_) => _settleBack(),
        child: Container(
          height: 190,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFEAF3E4), Color(0xFFD7E6CF)],
            ),
          ),
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              // Turntable: rim, then a grassy top that turns with the animal.
              Positioned(
                bottom: 18,
                child: _ellipse(200, 54, ZooColors.forestDeep),
              ),
              Positioned(
                bottom: 28,
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()..rotateZ(_angle * 0.15),
                  child: _ellipse(
                    200,
                    54,
                    null,
                    gradient: const RadialGradient(
                      center: Alignment(-0.3, -0.6),
                      colors: [Color(0xFFB8DA9F), Color(0xFF4E8A52)],
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 50,
                child: Transform(
                  alignment: Alignment.bottomCenter,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0015)
                    ..rotateY(_angle)
                    ..scaleByDouble(facingAway ? -1 : 1, 1, 1, 1),
                  child: Text(
                    widget.emoji,
                    style: const TextStyle(
                      fontSize: 104,
                      height: 1,
                      shadows: [
                        Shadow(
                          color: Color(0x55000000),
                          blurRadius: 12,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const Positioned(
                top: 10,
                right: 14,
                child: Row(
                  children: [
                    Icon(Icons.swipe, size: 16, color: ZooColors.muted),
                    SizedBox(width: 4),
                    Text(
                      'Drag to turn',
                      style: TextStyle(fontSize: 12, color: ZooColors.muted),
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

  Widget _ellipse(
    double width,
    double height,
    Color? color, {
    Gradient? gradient,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        gradient: gradient,
        borderRadius: BorderRadius.all(Radius.elliptical(width, height)),
      ),
    );
  }
}
