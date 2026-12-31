import 'package:flutter/material.dart';

import '../controllers/app_controller.dart';
import 'common.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.controller, required this.onNavigate});
  final AppController controller;
  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> events = controller.upcomingEvents.take(4).toList();
    final int totalCredits = controller.subjects.fold<int>(0, (int total, Map<String, dynamic> item) => total + (item['credits'] as int? ?? 0));
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: <Color>[Color(0xFF6E9D91), Color(0xFF456F67)]),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('أهلاً بك 👋', style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white70)),
              const SizedBox(height: 8),
              Text('رتّب دراستك،\nوتابع إنجازك الجامعي.', style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w800, height: 1.35)),
              const SizedBox(height: 20),
              Row(
                children: <Widget>[
                  _HeroStat(label: 'المواد', value: '${controller.subjects.length}'),
                  const SizedBox(width: 12),
                  _HeroStat(label: 'الساعات', value: '$totalCredits'),
                  const SizedBox(width: 12),
                  _HeroStat(label: 'المواعيد', value: '${controller.assessments.length}'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        SectionHeading(
          title: 'الوصول السريع',
          subtitle: 'كل أدواتك الدراسية في مكان واحد',
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.65,
          children: <Widget>[
            _QuickAction(icon: Icons.menu_book_rounded, label: 'المواد الدراسية', onTap: () => onNavigate(1)),
            _QuickAction(icon: Icons.notifications_active_outlined, label: 'التنبيهات والمواعيد', onTap: () => onNavigate(2)),
            _QuickAction(icon: Icons.calculate_outlined, label: 'حساب المعدل', onTap: () => onNavigate(3)),
            _QuickAction(icon: Icons.settings_outlined, label: 'الإعدادات', onTap: () => onNavigate(4)),
          ],
        ),
        const SizedBox(height: 24),
        SectionHeading(
          title: 'المواعيد القادمة',
          subtitle: 'أقرب محاضراتك وتسليماتك',
          trailing: TextButton(onPressed: () => onNavigate(2), child: const Text('عرض الكل')),
        ),
        const SizedBox(height: 8),
        if (events.isEmpty)
          const EmptyState(icon: Icons.event_available_outlined, title: 'لا توجد مواعيد قريبة', message: 'أضف اختباراً أو تسليماً أو جدول محاضراتك ليظهر هنا.')
        else
          ...events.map((Map<String, dynamic> event) => _EventCard(event: event)),
        const SizedBox(height: 24),
        SectionHeading(title: 'موادك الدراسية', subtitle: 'تابع آخر المواد التي أضفتها'),
        const SizedBox(height: 8),
        if (controller.subjects.isEmpty)
          const EmptyState(icon: Icons.library_books_outlined, title: 'لا توجد مواد بعد', message: 'ابدأ بإضافة موادك الجامعية.')
        else
          ...controller.subjects.take(3).map((Map<String, dynamic> subject) => Card(
                child: ListTile(
                  leading: CircleAvatar(backgroundColor: Color(subject['color'] as int), child: const Icon(Icons.book_outlined, color: Colors.white)),
                  title: Text(subject['name'] as String, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${subject['code']} • ${subject['credits']} ساعات'),
                  trailing: const Icon(Icons.chevron_left_rounded),
                  onTap: () => onNavigate(1),
                ),
              )),
      ],
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: .14), borderRadius: BorderRadius.circular(14)),
          child: Column(
            children: <Widget>[
              Text(value, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
            ],
          ),
        ),
      );
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: <Widget>[
                Icon(icon, color: brandTeal, size: 25),
                const SizedBox(width: 10),
                Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13))),
              ],
            ),
          ),
        ),
      );
}

class _EventCard extends StatelessWidget {
  const _EventCard({required this.event});
  final Map<String, dynamic> event;

  @override
  Widget build(BuildContext context) {
    final DateTime due = DateTime.fromMillisecondsSinceEpoch(event['dueAt'] as int);
    final bool lecture = event['type'] == 'lecture';
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: brandTeal.withValues(alpha: .12),
          child: Icon(lecture ? Icons.school_outlined : Icons.assignment_outlined, color: brandTeal),
        ),
        title: Text(event['title'] as String, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text('${event['kind']} • ${formatDateTime(due)} ${due.hour.toString().padLeft(2, '0')}:${due.minute.toString().padLeft(2, '0')}'),
        trailing: Text(formatRemaining(event['dueAt'] as int), style: Theme.of(context).textTheme.labelSmall?.copyWith(color: brandTeal, fontWeight: FontWeight.w800)),
      ),
    );
  }
}
