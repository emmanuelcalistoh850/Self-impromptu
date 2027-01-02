import 'package:flutter/material.dart';

/// Schematic movement cards, not anatomical or video demonstrations.
class MovementGuide extends StatelessWidget {
  final String exerciseKey;
  const MovementGuide({super.key, required this.exerciseKey});

  static const _cues = <String, List<String>>{
    'push_up': ['High plank', 'Lower under control', 'Press back up'],
    'pike_push_up': ['Hips raised', 'Bend elbows gently', 'Press back'],
    'close_grip_push_up': ['Hands under shoulders', 'Lower slowly', 'Press up'],
    'prone_ytw': ['Lie face down', 'Form Y, T and W', 'Lower gently'],
    'shoulder_tap': ['High plank', 'Tap opposite shoulder', 'Alternate sides'],
    'forearm_plank': ['Elbows under shoulders', 'Brace and breathe', 'Rest'],
    'side_plank': ['Elbow under shoulder', 'Lift hips', 'Lower and switch'],
    'wall_sit': ['Back against wall', 'Comfortable knee bend', 'Stand slowly'],
    'glute_bridge_hold': ['Feet flat, knees bent', 'Lift hips gently', 'Lower slowly'],
    'hollow_hold': ['Lie on back', 'Brace, breathe', 'Relax'],
    'bodyweight_squat': ['Stand tall', 'Sit hips back', 'Stand up'],
  };

  // Side-view stick figures: head, shoulder, hip, knee, ankle, elbow, wrist.
  // Coordinates are schematic and do not prescribe joint angles.
  static const _poses = <String, List<List<double>>>{
    'bodyweight_squat': [
      [45,8,45,18,45,35,45,48,45,59,53,25,62,26],
      [42,19,43,29,32,42,49,43,48,59,54,30,65,29],
      [45,8,45,18,45,35,45,48,45,59,53,25,62,26],
    ],
    'push_up': [
      [12,29,23,34,43,39,57,43,70,47,22,46,22,56],
      [12,40,23,45,43,48,57,51,70,55,34,51,23,56],
      [12,29,23,34,43,39,57,43,70,47,22,46,22,56],
    ],
    'forearm_plank': [
      [12,29,23,34,43,39,57,43,70,47,23,54,12,54],
      [12,29,23,34,43,39,57,43,70,47,23,54,12,54],
      [12,29,23,34,43,39,57,43,70,47,23,54,12,54],
    ],
  };

  @override
  Widget build(BuildContext context) {
    final cues = _cues[exerciseKey];
    if (cues == null) return const SizedBox.shrink();
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Movement sequence: ${cues.join(', ')}',
      child: ExcludeSemantics(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Movement sequence', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (var i = 0; i < cues.length; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12)),
                child: Column(children: [
                  CircleAvatar(radius: 13, backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary, child: Text('${i + 1}')),
                  const SizedBox(height: 6),
                  if (_poses.containsKey(exerciseKey)) ...[
                    SizedBox(height: 60, width: double.infinity, child: CustomPaint(
                      painter: _PosePainter(_poses[exerciseKey]![i], colors.primary))),
                    const SizedBox(height: 4),
                  ],
                  Text(cues[i], textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall),
                ]),
              )),
            ],
          ]),
          const SizedBox(height: 8),
          Text('Sequence cues only. Follow the technique and safety notes below.',
            style: Theme.of(context).textTheme.bodySmall),
        ],
      )),
    );
  }
}

class _PosePainter extends CustomPainter {
  final List<double> p;
  final Color color;
  _PosePainter(this.p, this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final scale = (size.width / 80 < size.height / 64)
        ? size.width / 80 : size.height / 64;
    canvas.translate((size.width - 80 * scale) / 2, (size.height - 64 * scale) / 2);
    canvas.scale(scale);
    final pen = Paint()..color = color..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round..style = PaintingStyle.stroke;
    Offset point(int i) => Offset(p[i * 2], p[i * 2 + 1]);
    canvas.drawCircle(point(0), 4.5, pen);
    for (final pair in const [[0,1],[1,2],[2,3],[3,4],[1,5],[5,6]]) {
      canvas.drawLine(point(pair[0]), point(pair[1]), pen);
    }
    canvas.drawLine(const Offset(5, 60), const Offset(75, 60),
      Paint()..color = color.withValues(alpha: 0.35)..strokeWidth = 1);
  }
  @override
  bool shouldRepaint(covariant _PosePainter oldDelegate) =>
      oldDelegate.p != p || oldDelegate.color != color;
}
