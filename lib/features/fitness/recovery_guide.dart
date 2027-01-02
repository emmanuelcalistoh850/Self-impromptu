import 'package:flutter/material.dart';

/// Recovery guidance uses existing sleep records; it does not create a second log.
class RecoveryGuide extends StatelessWidget {
  final List<Map<String, Object?>> sleepLogs;
  const RecoveryGuide({super.key, required this.sleepLogs});

  static double? averageHours(List<Map<String, Object?>> logs, DateTime now) {
    final cutoff = now.subtract(const Duration(days: 7));
    final hours = <double>[];
    for (final row in logs) {
      final start = DateTime.tryParse(row['start_at'] as String? ?? '');
      final end = DateTime.tryParse(row['end_at'] as String? ?? '');
      if (start == null || end == null || !end.isAfter(start) ||
          end.isBefore(cutoff) || end.isAfter(now)) continue;
      final duration = end.difference(start).inMinutes / 60;
      if (duration <= 24) hours.add(duration);
    }
    return hours.isEmpty ? null : hours.reduce((a, b) => a + b) / hours.length;
  }

  @override
  Widget build(BuildContext context) {
    final average = averageHours(sleepLogs, DateTime.now());
    return Card(child: ExpansionTile(
      leading: const Icon(Icons.spa_outlined),
      title: const Text('Recovery & daily care'),
      subtitle: Text(average == null ? 'No recent sleep records' :
        '7-day logged sleep average: ${average.toStringAsFixed(1)} h'),
      children: [
        const ListTile(title: Text('Sleep and recovery'),
          subtitle: Text('Keep a consistent sleep schedule. Most adults need 7–9 hours. '
            'Use the existing sleep log to track duration and quality.')),
        const ListTile(title: Text('Training readiness'),
          subtitle: Text('If unusually tired or sore, reduce intensity or take a rest day. '
            'Stop for sharp pain, dizziness or unusual breathlessness.')),
        const ListTile(title: Text('Daily care'),
          subtitle: Text('Brush teeth, wash gently, change sweaty clothes and use sunscreen '
            'when available. Avoid harsh scrubs and untested skin-lightening products.')),
        const ListTile(title: Text('Nutrition and hydration'),
          subtitle: Text('Include affordable protein such as eggs, beans, ndengu or omena '
            'with meals; add vegetables and drink according to thirst and activity.')),
      ],
    ));
  }
}
