import 'package:flutter/material.dart';

import '../controllers/app_controller.dart';
import '../services/browser_notifications.dart';
import 'common.dart';

class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> events = controller.upcomingEvents;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
      children: <Widget>[
        const SectionHeading(title: 'التنبيهات والمواعيد', subtitle: 'محاضراتك واختباراتك مرتبة حسب الأقرب'),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: <Widget>[
                Container(width: 44, height: 44, decoration: BoxDecoration(color: brandTeal.withValues(alpha: .12), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.notifications_active_outlined, color: brandTeal)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                    const Text('التنبيهات المحلية', style: TextStyle(fontWeight: FontWeight.w800)),
                    Text(controller.notificationsEnabled ? 'التنبيهات مفعّلة على هذا الجهاز' : 'فعّل التنبيهات لتذكيرك بالمواعيد', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).hintColor)),
                  ]),
                ),
                Switch.adaptive(value: controller.notificationsEnabled, onChanged: (bool value) async {
                  if (value) {
                    final String permission = await _requestPermission();
                    if (permission != 'granted') {
                      if (context.mounted) showMessage(context, 'لم يتم السماح بالإشعارات. فعّلها من إعدادات المتصفح.');
                      return;
                    }
                  }
                  await controller.setNotifications(value);
                }),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: <Widget>[
                const Expanded(child: Text('وقت التذكير قبل الموعد', style: TextStyle(fontWeight: FontWeight.w700))),
                DropdownButton<int>(
                  value: controller.reminderMinutes,
                  underline: const SizedBox.shrink(),
                  items: const <DropdownMenuItem<int>>[
                    DropdownMenuItem<int>(value: 15, child: Text('15 دقيقة')),
                    DropdownMenuItem<int>(value: 60, child: Text('ساعة واحدة')),
                    DropdownMenuItem<int>(value: 1440, child: Text('يوم كامل')),
                  ],
                  onChanged: (int? value) { if (value != null) controller.setReminderMinutes(value); },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        SectionHeading(title: 'القائمة القادمة', subtitle: '${events.length} موعداً قادماً'),
        const SizedBox(height: 8),
        if (events.isEmpty)
          const EmptyState(icon: Icons.event_available_outlined, title: 'أنت على ما يرام', message: 'لا توجد مواعيد مستقبلية مسجلة. أضف مواعيد من صفحة المادة.')
        else
          ...events.map((Map<String, dynamic> event) => _ReminderCard(event: event)),
        const SizedBox(height: 12),
        Text('ملاحظة: التذكيرات المحلية تعمل عندما يكون التطبيق مفتوحاً أو في الواجهة. التذكير أثناء إغلاق المتصفح يحتاج خدمة إشعارات سحابية.', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).hintColor)),
      ],
    );
  }

  Future<String> _requestPermission() async {
    // Kept in this helper so browser permission is requested only after a tap.
    return await BrowserNotifications.requestPermission();
  }
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard({required this.event});
  final Map<String, dynamic> event;

  @override
  Widget build(BuildContext context) {
    final DateTime due = DateTime.fromMillisecondsSinceEpoch(event['dueAt'] as int);
    final bool lecture = event['type'] == 'lecture';
    final int days = due.difference(DateTime.now()).inDays;
    final Color color = days <= 1 ? const Color(0xFFC17D5B) : brandTeal;
    return Card(
      margin: const EdgeInsets.only(bottom: 9),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: <Widget>[
            Container(width: 46, height: 46, decoration: BoxDecoration(color: color.withValues(alpha: .12), borderRadius: BorderRadius.circular(14)), child: Icon(lecture ? Icons.school_outlined : Icons.assignment_outlined, color: color)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                Text(event['title'] as String, style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text('${event['kind']} • ${event['subject']}', style: Theme.of(context).textTheme.bodySmall),
                if ((event['room'] as String?)?.isNotEmpty == true) Text(event['room'] as String, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).hintColor)),
                const SizedBox(height: 4),
                Text('${formatDateTime(due)} • ${due.hour.toString().padLeft(2, '0')}:${due.minute.toString().padLeft(2, '0')}', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: Theme.of(context).hintColor)),
              ]),
            ),
            const SizedBox(width: 6),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: <Widget>[
              Text(formatRemaining(event['dueAt'] as int), style: TextStyle(fontWeight: FontWeight.w800, color: color, fontSize: 11)),
              const SizedBox(height: 4),
              Icon(Icons.notifications_none_rounded, color: color, size: 18),
            ]),
          ],
        ),
      ),
    );
  }
}
