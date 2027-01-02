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
