import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';

class FitnessProgressDashboard extends StatefulWidget {
  const FitnessProgressDashboard({super.key});
  static String weekStartKey(DateTime date) {
    final monday = DateTime(date.year, date.month, date.day)
        .subtract(Duration(days: date.weekday - 1));
    return '${monday.year.toString().padLeft(4,'0')}-${monday.month.toString().padLeft(2,'0')}-${monday.day.toString().padLeft(2,'0')}';
  }
  @override
  State<FitnessProgressDashboard> createState() => _FitnessProgressDashboardState();
}

class _FitnessProgressDashboardState extends State<FitnessProgressDashboard> {
  late Future<_FitnessSeries> _data;
  @override
  void initState() { super.initState(); _data = _load(); }

  Future<_FitnessSeries> _load() async {
    final db = await AppDatabase.instance.database;
    final weights = await db.query('fitness_measurements',
      columns: ['recorded_date','value'], where: "measurement_key='body_weight'",
      orderBy: 'recorded_date ASC');
    final benchmarks = await db.query('fitness_benchmarks',
      columns: ['metric_key','recorded_date','value'], orderBy: 'recorded_date ASC');
    final workouts = await db.query('workouts', columns: ['date']);
    final now = DateTime.now();
    final week = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final counts = <String, Set<String>>{};
    for (final row in workouts) {
      final date = DateTime.tryParse(row['date'] as String? ?? '');
      if (date == null) continue;
      final key = FitnessProgressDashboard.weekStartKey(date);
      counts.putIfAbsent(key, () => <String>{}).add(row['date'] as String);
    }
    final consistency = <double>[];
    for (var i = 7; i >= 0; i--) {
      final d = week.subtract(Duration(days: 7 * i));
      final key = FitnessProgressDashboard.weekStartKey(d);
      consistency.add((counts[key]?.length ?? 0).toDouble());
    }
    List<_Point> points(String key) => benchmarks.where((r) => r['metric_key'] == key)
      .map((r) => _Point(DateTime.parse(r['recorded_date'] as String), (r['value'] as num).toDouble())).toList();
    return _FitnessSeries(
      weights.map((r) => _Point(DateTime.parse(r['recorded_date'] as String), (r['value'] as num).toDouble())).toList(),
      points('pushups_max'), points('plank_seconds'), consistency);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_FitnessSeries>(
    future: _data,
    builder: (context, snapshot) {
      if (snapshot.hasError) return const Card(child: Padding(
        padding: EdgeInsets.all(16), child: Text('Progress charts could not be loaded.')));
      if (!snapshot.hasData) return const Card(child: Padding(
        padding: EdgeInsets.all(16), child: LinearProgressIndicator()));
      final d = snapshot.data!;
      return Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Progress dashboard', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text('Charts use recorded results only. Missing entries are not estimated.',
            style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          _SeriesChart(title: 'Body weight', unit: 'kg', points: d.weights,
            empty: 'Add weekly weights to see your trend.'),
          const Divider(height: 24),
          _SeriesChart(title: 'Maximum clean push-ups', unit: 'reps', points: d.pushups,
            empty: 'Your 20-rep starting baseline will appear after the baseline is stored.'),
          const Divider(height: 24),
          _SeriesChart(title: 'Plank hold', unit: 'seconds', points: d.plank,
            empty: 'Record plank tests to see progress.'),
          const Divider(height: 24),
          _SeriesChart(title: 'Workout consistency', unit: 'days/week',
            points: [for (var i=0;i<d.consistency.length;i++)
              _Point(DateTime.now().subtract(Duration(days: 7*(7-i))), d.consistency[i])],
            empty: 'Log workouts to see weekly consistency.'),
        ])));
    });
}

class _FitnessSeries {
  final List<_Point> weights, pushups, plank;
  final List<double> consistency;
  const _FitnessSeries(this.weights, this.pushups, this.plank, this.consistency);
}
class _Point {
  final DateTime date;
  final double value;
  const _Point(this.date, this.value);
}

class _SeriesChart extends StatelessWidget {
  final String title, unit, empty;
  final List<_Point> points;
  const _SeriesChart({required this.title, required this.unit,
    required this.points, required this.empty});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final valid = points.length > 1;
    final latest = points.isEmpty ? null : points.last.value;
    final first = points.isEmpty ? null : points.first.value;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: theme.textTheme.titleSmall),
      if (points.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(empty, style: theme.textTheme.bodySmall))
      else ...[
        const SizedBox(height: 4),
        Row(children: [
          Text('${latest!.toStringAsFixed(unit == 'kg' ? 1 : 0)} $unit',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const Spacer(),
          if (points.length > 1) Text('${points.length} records',
            style: theme.textTheme.bodySmall),
        ]),
        const SizedBox(height: 8),
        SizedBox(height: 104, width: double.infinity,
          child: CustomPaint(painter: _LinePainter(points.map((p) => p.value).toList(),
            theme.colorScheme.primary, theme.colorScheme.outlineVariant))),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(_date(points.first.date), style: theme.textTheme.labelSmall),
          Text(_date(points.last.date), style: theme.textTheme.labelSmall),
        ]),
        if (!valid) Text('One record saved; add another to establish a trend.',
          style: theme.textTheme.bodySmall),
        if (valid && first != null) Text(
          '${latest > first ? '+' : ''}${(latest-first).toStringAsFixed(unit == 'kg' ? 1 : 0)} $unit since first record',
          style: theme.textTheme.bodySmall),
      ],
    ]);
  }
  String _date(DateTime d) => '${d.day.toString().padLeft(2,'0')}/${d.month.toString().padLeft(2,'0')}';
}

class _LinePainter extends CustomPainter {
  final List<double> values;
  final Color line, grid;
  _LinePainter(this.values, this.line, this.grid);
  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()..color = grid..strokeWidth = 0.7;
    for (var i=0;i<4;i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0,y), Offset(size.width,y), gridPaint);
    }
    if (values.isEmpty) return;
    final min = values.reduce((a,b)=>a<b?a:b);
    final max = values.reduce((a,b)=>a>b?a:b);
    final range = max-min == 0 ? 1.0 : max-min;
    final path = Path();
    final points = <Offset>[];
    for (var i=0;i<values.length;i++) {
      final x = values.length == 1 ? size.width/2 : size.width*i/(values.length-1);
      final y = size.height - 8 - ((values[i]-min)/range)*(size.height-16);
      final p = Offset(x,y); points.add(p);
      if (i==0) { path.moveTo(p.dx,p.dy); } else { path.lineTo(p.dx,p.dy); }
    }
    canvas.drawPath(path, Paint()..color=line..strokeWidth=2.5
      ..style=PaintingStyle.stroke..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round);
    final dot = Paint()..color=line;
    for (final p in points) canvas.drawCircle(p, 3.5, dot);
  }
  @override
  bool shouldRepaint(covariant _LinePainter old) =>
    old.values != values || old.line != line || old.grid != grid;
}
