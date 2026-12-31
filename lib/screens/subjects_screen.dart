import 'package:flutter/material.dart';

import '../controllers/app_controller.dart';
import 'common.dart';
import 'subject_detail_screen.dart';

class SubjectsScreen extends StatelessWidget {
  const SubjectsScreen({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
      children: <Widget>[
        SectionHeading(
          title: 'المواد الدراسية',
          subtitle: 'أضف موادك ونظّم ملفات كل مادة',
          trailing: FilledButton.icon(
            onPressed: () => _editSubject(context),
            icon: const Icon(Icons.add_rounded),
            label: const Text('إضافة'),
          ),
        ),
        const SizedBox(height: 16),
        if (controller.subjects.isEmpty)
          EmptyState(
            icon: Icons.library_books_outlined,
            title: 'قائمة المواد فارغة',
            message: 'ابدأ بإضافة أول مادة جامعية.',
            action: FilledButton.icon(onPressed: () => _editSubject(context), icon: const Icon(Icons.add), label: const Text('إضافة مادة')),
          )
        else
          ...controller.subjects.map((Map<String, dynamic> subject) => _SubjectCard(
                subject: subject,
                onOpen: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => SubjectDetailScreen(controller: controller, subjectId: subject['id'] as String))),
                onEdit: () => _editSubject(context, subject: subject),
                onDelete: () => _deleteSubject(context, subject),
              )),
      ],
    );
  }

  Future<void> _editSubject(BuildContext context, {Map<String, dynamic>? subject}) async {
    final Map<String, dynamic>? result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => SubjectEditorDialog(subject: subject, id: subject?['id'] as String? ?? controller.newId()),
    );
    if (result != null) await controller.saveSubject(result);
  }

  Future<void> _deleteSubject(BuildContext context, Map<String, dynamic> subject) async {
    final bool ok = await confirmAction(context, 'حذف المادة', 'سيتم حذف المادة وكل صورها وتسجيلاتها ومواعيدها ودرجاتها. هل تريد المتابعة؟');
    if (ok) {
      await controller.deleteSubject(subject['id'] as String);
      if (context.mounted) showMessage(context, 'تم حذف المادة.');
    }
  }
}

class _SubjectCard extends StatelessWidget {
  const _SubjectCard({required this.subject, required this.onOpen, required this.onEdit, required this.onDelete});
  final Map<String, dynamic> subject;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final List<dynamic> schedule = subject['schedule'] as List<dynamic>? ?? <dynamic>[];
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: <Widget>[
              Container(width: 6, height: 66, decoration: BoxDecoration(color: Color(subject['color'] as int), borderRadius: BorderRadius.circular(8))),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(subject['name'] as String, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    const SizedBox(height: 5),
                    Text('${subject['code']} • ${subject['credits']} ساعات معتمدة', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).hintColor)),
                    const SizedBox(height: 4),
                    Text(subject['professor'] as String, style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 7),
                    Text('${schedule.length} محاضرات أسبوعياً', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: brandTeal)),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (String value) => value == 'edit' ? onEdit() : onDelete(),
                itemBuilder: (_) => const <PopupMenuEntry<String>>[
                  PopupMenuItem<String>(value: 'edit', child: Text('تعديل')),
                  PopupMenuItem<String>(value: 'delete', child: Text('حذف')),
                ],
              ),
              const Icon(Icons.chevron_left_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class SubjectEditorDialog extends StatefulWidget {
  const SubjectEditorDialog({super.key, this.subject, required this.id});
  final Map<String, dynamic>? subject;
  final String id;

  @override
  State<SubjectEditorDialog> createState() => _SubjectEditorDialogState();
}

class _SubjectEditorDialogState extends State<SubjectEditorDialog> {
  late final TextEditingController _name;
  late final TextEditingController _code;
  late final TextEditingController _professor;
  late final TextEditingController _credits;
  late int _color;

  @override
  void initState() {
    super.initState();
    final Map<String, dynamic> value = widget.subject ?? <String, dynamic>{};
    _name = TextEditingController(text: value['name'] as String? ?? '');
    _code = TextEditingController(text: value['code'] as String? ?? '');
    _professor = TextEditingController(text: value['professor'] as String? ?? '');
    _credits = TextEditingController(text: '${value['credits'] ?? 3}');
    _color = value['color'] as int? ?? subjectColors.first.toARGB32();
  }

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    _professor.dispose();
    _credits.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.subject == null ? 'إضافة مادة جديدة' : 'تعديل المادة'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(controller: _name, decoration: const InputDecoration(labelText: 'اسم المادة', prefixIcon: Icon(Icons.book_outlined))),
              TextField(controller: _code, decoration: const InputDecoration(labelText: 'رمز المادة', prefixIcon: Icon(Icons.tag))),
              TextField(controller: _professor, decoration: const InputDecoration(labelText: 'اسم الدكتور', prefixIcon: Icon(Icons.person_outline))),
              TextField(controller: _credits, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الساعات المعتمدة', prefixIcon: Icon(Icons.timelapse))),
              const SizedBox(height: 16),
              Align(alignment: Alignment.centerRight, child: Text('لون المادة', style: Theme.of(context).textTheme.labelLarge)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                children: subjectColors.map((Color color) => InkWell(
                      onTap: () => setState(() => _color = color.toARGB32()),
                      borderRadius: BorderRadius.circular(40),
                      child: CircleAvatar(
                        radius: 17,
                        backgroundColor: color,
                        child: _color == color.toARGB32() ? const Icon(Icons.check, color: Colors.white, size: 18) : null,
                      ),
                    )).toList(),
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton(onPressed: _save, child: const Text('حفظ')),
      ],
    );
  }

  void _save() {
    final String name = _name.text.trim();
    final int credits = int.tryParse(_credits.text.trim()) ?? 0;
    if (name.isEmpty || credits < 1 || credits > 12) {
      showMessage(context, 'اكتب اسم المادة وحدد ساعات معتمدة صحيحة (1 إلى 12).');
      return;
    }
    final Map<String, dynamic> previous = widget.subject ?? <String, dynamic>{};
    Navigator.pop(context, <String, dynamic>{
      'id': widget.id,
      'name': name,
      'code': _code.text.trim(),
      'professor': _professor.text.trim(),
      'credits': credits,
      'color': _color,
      'schedule': previous['schedule'] ?? <Map<String, dynamic>>[],
    });
  }
}
