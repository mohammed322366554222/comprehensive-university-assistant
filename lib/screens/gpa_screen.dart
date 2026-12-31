import 'package:flutter/material.dart';

import '../controllers/app_controller.dart';
import 'common.dart';

class GpaScreen extends StatefulWidget {
  const GpaScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<GpaScreen> createState() => _GpaScreenState();
}

class _GpaScreenState extends State<GpaScreen> {
  final TextEditingController _semester = TextEditingController(text: 'الفصل الأول');
  final Map<String, TextEditingController> _scores = <String, TextEditingController>{};
  String _scale = '4';
  double? _semesterGpa;
  double? _cumulativeGpa;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _loadScores();
    _calculateFromHistory();
  }

  @override
  void dispose() {
    _semester.dispose();
    for (final TextEditingController controller in _scores.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _loadScores() {
    for (final TextEditingController value in _scores.values) {
      value.dispose();
    }
    _scores.clear();
    for (final Map<String, dynamic> subject in widget.controller.subjects) {
      final Map<String, dynamic>? grade = _findGrade(subject['id'] as String, _semester.text.trim());
      _scores[subject['id'] as String] = TextEditingController(text: grade == null ? '' : '${grade['score']}');
      if (grade != null) _scale = grade['scale'] as String? ?? _scale;
    }
  }

  Map<String, dynamic>? _findGrade(String subjectId, String semester) {
    for (final Map<String, dynamic> grade in widget.controller.grades) {
      if (grade['subjectId'] == subjectId && grade['semester'] == semester) return grade;
    }
    return null;
  }

  double _toFour(double value, String scale) => scale == '100' ? (value / 100) * 4 : value;

  void _calculateFromHistory() {
    double weighted = 0;
    int credits = 0;
    for (final Map<String, dynamic> row in widget.controller.gpaHistory) {
      final int rowCredits = row['credits'] as int? ?? 0;
      if (rowCredits <= 0) continue;
      weighted += _toFour((row['gpa'] as num).toDouble(), row['scale'] as String? ?? '4') * rowCredits;
      credits += rowCredits;
    }
    _cumulativeGpa = credits == 0 ? null : weighted / credits;
  }

  double? _calculateSemester() {
    double weighted = 0;
    int credits = 0;
    for (final Map<String, dynamic> subject in widget.controller.subjects) {
      final String id = subject['id'] as String;
      final double? score = double.tryParse(_scores[id]?.text.trim() ?? '');
      if (score == null) continue;
      final int hours = subject['credits'] as int? ?? 0;
      weighted += score * hours;
      credits += hours;
    }
    if (credits == 0) return null;
    return weighted / credits;
  }

  Future<void> _saveGrades() async {
    final String semesterName = _semester.text.trim();
    if (semesterName.isEmpty) {
      showMessage(context, 'اكتب اسم الفصل الدراسي أولاً.');
      return;
    }
    final double max = _scale == '4' ? 4 : 100;
    int totalCredits = 0;
    double weighted = 0;
    for (final Map<String, dynamic> subject in widget.controller.subjects) {
      final String id = subject['id'] as String;
      final double? score = double.tryParse(_scores[id]?.text.trim() ?? '');
      if (score == null) {
        await widget.controller.database.delete('grades', 'grade-$semesterName-$id');
        continue;
      }
      if (score < 0 || score > max) {
        showMessage(context, 'قيمة الدرجة في ${subject['name']} يجب أن تكون بين 0 و${max.toInt()}.');
        return;
      }
      final int credits = subject['credits'] as int;
      totalCredits += credits;
      weighted += score * credits;
      await widget.controller.database.put('grades', <String, dynamic>{
        'id': 'grade-$semesterName-$id',
        'subjectId': id,
        'semester': semesterName,
        'score': score,
        'scale': _scale,
      });
    }
    if (totalCredits == 0) {
      showMessage(context, 'أدخل درجة مادة واحدة على الأقل.');
      return;
    }
    final double gpa = weighted / totalCredits;
    await widget.controller.database.put('gpa_history', <String, dynamic>{
      'id': 'semester-${semesterName.toLowerCase()}',
      'semester': semesterName,
      'gpa': gpa,
      'scale': _scale,
      'credits': totalCredits,
      'savedAt': DateTime.now().millisecondsSinceEpoch,
    });
    await widget.controller.reload();
    if (!mounted) return;
    setState(() {
      _semesterGpa = gpa;
      _saved = true;
      _calculateFromHistory();
    });
    showMessage(context, 'تم حفظ درجات $semesterName وتحديث السجل التراكمي.');
  }

  @override
  Widget build(BuildContext context) {
    final double? semester = _saved ? _semesterGpa : _calculateSemester();
    final double? cumulative = _cumulativeGpa;
    final double cumulativeMultiplier = _scale == '100' ? 25 : 1;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
      children: <Widget>[
        const SectionHeading(title: 'حساب المعدل التراكمي', subtitle: 'أدخل درجاتك وسنحسب المعدل وفق الساعات المعتمدة'),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                TextField(controller: _semester, decoration: const InputDecoration(labelText: 'اسم الفصل الدراسي', prefixIcon: Icon(Icons.calendar_month_outlined)), onSubmitted: (_) => setState(() { _saved = false; _loadScores(); })),
                const SizedBox(height: 14),
                SegmentedButton<String>(
                  segments: const <ButtonSegment<String>>[
                    ButtonSegment<String>(value: '4', label: Text('مقياس 4.0')),
                    ButtonSegment<String>(value: '100', label: Text('مقياس 100%')),
                  ],
                  selected: <String>{_scale},
                  onSelectionChanged: (Set<String> values) => setState(() { _scale = values.first; _saved = false; }),
                ),
                const SizedBox(height: 12),
                Text(_scale == '4' ? 'أدخل الدرجة من 0 إلى 4 لكل مادة.' : 'أدخل الدرجة المئوية من 0 إلى 100 لكل مادة.', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).hintColor)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (widget.controller.subjects.isEmpty)
          const EmptyState(icon: Icons.calculate_outlined, title: 'أضف موادك أولاً', message: 'يحتاج حساب المعدل إلى المواد والساعات المعتمدة.')
        else
          ...widget.controller.subjects.map((Map<String, dynamic> subject) {
            final TextEditingController field = _scores.putIfAbsent(subject['id'] as String, () => TextEditingController());
            return Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                        Text(subject['name'] as String, style: const TextStyle(fontWeight: FontWeight.w800)),
                        Text('${subject['credits']} ساعات معتمدة', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).hintColor)),
                      ]),
                    ),
                    SizedBox(
                      width: 105,
                      child: TextField(
                        controller: field,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        textAlign: TextAlign.center,
                        decoration: InputDecoration(hintText: _scale == '4' ? '0 - 4' : '0 - 100', isDense: true, border: const OutlineInputBorder()),
                        onChanged: (_) => setState(() => _saved = false),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: 12),
        FilledButton.icon(onPressed: _saveGrades, icon: const Icon(Icons.calculate_rounded), label: const Text('احسب واحفظ المعدل')),
        const SizedBox(height: 14),
        Row(
          children: <Widget>[
            Expanded(child: _GpaResultCard(title: 'معدل الفصل', value: semester == null ? '—' : semester.toStringAsFixed(2), suffix: _scale == '4' ? '/ 4.00' : '%')),
            const SizedBox(width: 10),
            Expanded(child: _GpaResultCard(title: 'المعدل التراكمي', value: cumulative == null ? '—' : (cumulative * cumulativeMultiplier).toStringAsFixed(2), suffix: _scale == '4' ? '/ 4.00' : '%')),
          ],
        ),
        const SizedBox(height: 24),
        SectionHeading(title: 'سجل المعدلات', subtitle: 'الفصول الدراسية التي حفظتها على هذا الجهاز'),
        const SizedBox(height: 8),
        if (widget.controller.gpaHistory.isEmpty)
          const EmptyState(icon: Icons.history, title: 'لا يوجد سجل بعد', message: 'بعد حفظ معدل الفصل سيظهر هنا.')
        else
          ...widget.controller.gpaHistory.map((Map<String, dynamic> row) {
            final String scale = row['scale'] as String? ?? '4';
            final double value = (row['gpa'] as num).toDouble();
            return Card(
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.school_outlined)),
                title: Text(row['semester'] as String, style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text('${row['credits']} ساعات معتمدة'),
                trailing: Text('${value.toStringAsFixed(2)} ${scale == '4' ? '/ 4.00' : '%'}', style: const TextStyle(fontWeight: FontWeight.w800, color: brandTeal)),
              ),
            );
          }),
        const SizedBox(height: 8),
        Text('للمقارنة التراكمية بين فصول بمقاييس مختلفة، يحوّل التطبيق النتيجة المئوية خطياً إلى مقياس 4.0. اعتمد دائماً طريقة التحويل الرسمية في جامعتك عند إصدار المعدل النهائي.', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).hintColor)),
      ],
    );
  }
}

class _GpaResultCard extends StatelessWidget {
  const _GpaResultCard({required this.title, required this.value, required this.suffix});
  final String title;
  final String value;
  final String suffix;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: brandTeal.withValues(alpha: .12), borderRadius: BorderRadius.circular(18)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(title, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: <Widget>[
              Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900, color: brandTeal)),
              const SizedBox(width: 4),
              Text(suffix, style: Theme.of(context).textTheme.labelSmall),
            ]),
          ],
        ),
      );
}
