import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';

import '../controllers/app_controller.dart';
import '../services/sync_service.dart';
import 'common.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller, required this.onLock});
  final AppController controller;
  final VoidCallback onLock;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
      children: <Widget>[
        const SectionHeading(title: 'الإعدادات', subtitle: 'إدارة المظهر والخصوصية ونسخ بياناتك'),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.lock_outline_rounded, color: brandTeal),
                title: const Text('قفل التطبيق برمز سري', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(controller.hasPin ? 'القفل مفعّل — رمز من 4 أرقام' : 'حماية التطبيق برمز من 4 أرقام'),
                trailing: const Icon(Icons.chevron_left_rounded),
                onTap: () => _configurePin(context),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              if (controller.hasPin)
                ListTile(
                  leading: const Icon(Icons.phonelink_lock_outlined, color: brandTeal),
                  title: const Text('قفل التطبيق الآن'),
                  subtitle: const Text('يتطلب إدخال الرمز لفتح التطبيق مجدداً'),
                  trailing: const Icon(Icons.chevron_left_rounded),
                  onTap: onLock,
                ),
              if (controller.hasPin) const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.palette_outlined, color: brandTeal),
                title: const Text('المظهر'),
                subtitle: Text(controller.isDark ? 'الوضع الداكن' : 'الوضع الفاتح'),
                trailing: Switch.adaptive(value: controller.isDark, onChanged: (_) => controller.toggleTheme()),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.cloud_sync_outlined, color: brandTeal),
                title: const Text('حسابي والمزامنة', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('تسجيل الدخول والنسخ السحابي'),
                trailing: const Icon(Icons.chevron_left_rounded),
                onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const AccountSyncScreen())),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.backup_outlined, color: brandTeal),
                title: const Text('تصدير نسخة احتياطية'),
                subtitle: const Text('حفظ المواد والصور والتسجيلات والدرجات في ملف JSON'),
                trailing: const Icon(Icons.download_outlined),
                onTap: () => _export(context),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.restore_outlined, color: brandTeal),
                title: const Text('استعادة نسخة احتياطية'),
                subtitle: const Text('استبدال البيانات الحالية بمحتويات ملف النسخة'),
                trailing: const Icon(Icons.upload_file_outlined),
                onTap: () => _import(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
              const Text('حول التطبيق', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              const Text('المساعد الجامعي الشامل • الإصدار 1.0.0'),
              const SizedBox(height: 4),
              Text('يعمل محلياً دون الحاجة إلى تسجيل دخول. بياناتك محفوظة في مساحة المتصفح لهذا الموقع.', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).hintColor)),
            ]),
          ),
        ),
      ],
    );
  }

  Future<void> _configurePin(BuildContext context) async {
    if (controller.hasPin) {
      final bool? action = await showDialog<bool>(
        context: context,
        builder: (_) => _VerifyPinDialog(controller: controller),
      );
      if (action == null || !action) return;
      final bool remove = await confirmAction(context, 'إلغاء قفل التطبيق', 'هل تريد إزالة رمز الحماية؟');
      if (remove) {
        await controller.removePin();
        if (context.mounted) showMessage(context, 'تم إلغاء قفل التطبيق.');
      }
      return;
    }

    final String? pin = await showDialog<String>(context: context, builder: (_) => const _PinSetupDialog());
    if (pin == null) return;
    await controller.setPin(pin);
    if (context.mounted) showMessage(context, 'تم تفعيل قفل التطبيق.');
  }

  Future<void> _export(BuildContext context) async {
    try {
      final Uint8List bytes = await controller.exportBackup();
      await FileSaver.instance.saveFile(
        name: 'university-assistant-backup-${DateTime.now().millisecondsSinceEpoch}',
        bytes: bytes,
        fileExtension: 'json',
        mimeType: MimeType.custom,
        customMimeType: 'application/json',
      );
      if (context.mounted) showMessage(context, 'تم تجهيز النسخة الاحتياطية. احتفظ بالملف في مكان آمن.');
    } catch (error) {
      if (context.mounted) showMessage(context, 'تعذّر تصدير النسخة: $error');
    }
  }

  Future<void> _import(BuildContext context) async {
    final bool ok = await confirmAction(context, 'استعادة نسخة احتياطية', 'سيتم استبدال جميع بيانات التطبيق الحالية ببيانات الملف. صدّر نسخة من بياناتك الحالية أولاً.');
    if (!ok) return;
    try {
      final List<PlatformFile> files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: <String>['json'],
      );
      if (files.isEmpty) return;
      final Uint8List bytes = await files.single.readAsBytes();
      // Validate JSON before touching the current database.
      final dynamic parsed = jsonDecode(utf8.decode(bytes));
      if (parsed is! Map || parsed['format'] != 'university-assistant-backup') {
        throw const FormatException('صيغة الملف غير مدعومة.');
      }
      await controller.importBackup(bytes);
      if (context.mounted) showMessage(context, 'تمت استعادة النسخة الاحتياطية بنجاح.');
    } catch (error) {
      if (context.mounted) showMessage(context, 'تعذّرت استعادة النسخة: $error');
    }
  }
}

class _PinSetupDialog extends StatefulWidget {
  const _PinSetupDialog();
  @override
  State<_PinSetupDialog> createState() => _PinSetupDialogState();
}

class _PinSetupDialogState extends State<_PinSetupDialog> {
  final TextEditingController _pin = TextEditingController();
  final TextEditingController _confirm = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() { _pin.dispose(); _confirm.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('تفعيل رمز الحماية'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(controller: _pin, keyboardType: TextInputType.number, maxLength: 4, obscureText: _obscure, decoration: InputDecoration(labelText: 'رمز سري من 4 أرقام', suffixIcon: IconButton(icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off), onPressed: () => setState(() => _obscure = !_obscure)))),
            TextField(controller: _confirm, keyboardType: TextInputType.number, maxLength: 4, obscureText: _obscure, decoration: const InputDecoration(labelText: 'تأكيد الرمز')),
          ],
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          FilledButton(onPressed: () {
            if (!RegExp(r'^\d{4}$').hasMatch(_pin.text)) { showMessage(context, 'يجب أن يتكون الرمز من أربعة أرقام.'); return; }
            if (_pin.text != _confirm.text) { showMessage(context, 'الرمزان غير متطابقين.'); return; }
            Navigator.pop(context, _pin.text);
          }, child: const Text('تفعيل')),
        ],
      );
}

class _VerifyPinDialog extends StatefulWidget {
  const _VerifyPinDialog({required this.controller});
  final AppController controller;
  @override
  State<_VerifyPinDialog> createState() => _VerifyPinDialogState();
}

class _VerifyPinDialogState extends State<_VerifyPinDialog> {
  final TextEditingController _pin = TextEditingController();
  String? _error;
  @override
  void dispose() { _pin.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('أدخل الرمز الحالي'),
        content: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
          TextField(controller: _pin, keyboardType: TextInputType.number, maxLength: 4, obscureText: true, decoration: const InputDecoration(labelText: 'الرمز السري')),
          if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
        ]),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () {
            if (widget.controller.verifyPin(_pin.text)) { Navigator.pop(context, true); } else { setState(() => _error = 'الرمز غير صحيح.'); }
          }, child: const Text('تحقق')),
        ],
      );
}

class AccountSyncScreen extends StatelessWidget {
  const AccountSyncScreen({super.key});
  static const SyncService _sync = SyncService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('حسابي والمزامنة')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: <Widget>[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: <Widget>[
                  const CircleAvatar(radius: 32, backgroundColor: Color(0xFFE5EFEB), child: Icon(Icons.cloud_off_outlined, color: brandTeal, size: 34)),
                  const SizedBox(height: 12),
                  const Text('حالة الاتصال', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                  const SizedBox(height: 8),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: <Widget>[
                    const Icon(Icons.circle, size: 10, color: Colors.orange),
                    const SizedBox(width: 6),
                    Text(_sync.isConnected ? 'متصل' : 'غير متصل', style: const TextStyle(fontWeight: FontWeight.w700)),
                  ]),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => showDialog<void>(context: context, builder: (_) => AlertDialog(
                        title: const Text('تسجيل الدخول عبر جوجل'),
                        content: const Text('زر تسجيل الدخول جاهز مكانياً، لكن ربط OAuth لم يُفعّل بعد. أضف مفاتيح مشروع Supabase وإعداد Google Provider قبل استخدامه.'),
                        actions: <Widget>[TextButton(onPressed: () => Navigator.pop(context), child: const Text('حسناً'))],
                      )),
                      icon: const Icon(Icons.login_rounded),
                      label: const Text('تسجيل الدخول عبر جوجل'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('يعمل التطبيق كاملاً دون حساب. تسجيل الدخول السحابي ميزة اختيارية.', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).hintColor)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Card(child: Padding(padding: EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
            Text('تجهيز Supabase', style: TextStyle(fontWeight: FontWeight.w800)),
            SizedBox(height: 8),
            Text('1. أنشئ مشروعاً في Supabase.\n2. فعّل Google ضمن Authentication ثم Providers.\n3. أضف عنوان الموقع ضمن Redirect URLs.\n4. ضع SUPABASE_URL وSUPABASE_ANON_KEY في إعدادات البناء.\n5. نفّذ مزامنة آمنة للبيانات والملفات عبر جدول خاص بكل مستخدم.'),
          ]))),
        ],
      ),
    );
  }
}
