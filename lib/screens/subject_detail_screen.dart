import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';

import '../controllers/app_controller.dart';
import 'common.dart';

class SubjectDetailScreen extends StatelessWidget {
  const SubjectDetailScreen({super.key, required this.controller, required this.subjectId});
  final AppController controller;
  final String subjectId;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (BuildContext context, _) {
        final Map<String, dynamic>? subject = controller.subjectById(subjectId);
        if (subject == null) return const Scaffold(body: Center(child: Text('تعذّر العثور على المادة.')));
        return DefaultTabController(
          length: 4,
          child: Scaffold(
            appBar: AppBar(
              title: Text(subject['name'] as String, maxLines: 1, overflow: TextOverflow.ellipsis),
              bottom: const TabBar(
                isScrollable: true,
                tabs: <Widget>[
                  Tab(icon: Icon(Icons.calendar_month_outlined), text: 'الجدول'),
                  Tab(icon: Icon(Icons.photo_library_outlined), text: 'صور السبورة'),
                  Tab(icon: Icon(Icons.mic_none_rounded), text: 'التسجيلات'),
                  Tab(icon: Icon(Icons.assignment_outlined), text: 'الاختبارات'),
                ],
              ),
            ),
            body: TabBarView(
              children: <Widget>[
                _ScheduleTab(controller: controller, subject: subject),
                _PhotosTab(controller: controller, subject: subject),
                _RecordingsTab(controller: controller, subject: subject),
                _AssessmentsTab(controller: controller, subject: subject),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ScheduleTab extends StatelessWidget {
  const _ScheduleTab({required this.controller, required this.subject});
  final AppController controller;
  final Map<String, dynamic> subject;

  @override
  Widget build(BuildContext context) {
    final List<dynamic> slots = subject['schedule'] as List<dynamic>? ?? <dynamic>[];
    final List<Map<String, dynamic>> sorted = slots.map((dynamic row) => Map<String, dynamic>.from(row as Map)).toList()
      ..sort((a, b) => (a['weekday'] as int).compareTo(b['weekday'] as int));
    return ListView(
      padding: const EdgeInsets.all(18),
      children: <Widget>[
        SectionHeading(
          title: 'جدول المحاضرات',
          subtitle: 'مواعيد هذه المادة خلال الأسبوع',
          trailing: FilledButton.icon(onPressed: () => _addSchedule(context), icon: const Icon(Icons.add), label: const Text('موعد')),
        ),
        const SizedBox(height: 14),
        if (sorted.isEmpty)
          const EmptyState(icon: Icons.calendar_today_outlined, title: 'لم تضف جدولاً بعد', message: 'أضف أيام المحاضرات ووقتها ورقم القاعة.')
        else
          ...sorted.map((Map<String, dynamic> slot) => Card(
                child: ListTile(
                  leading: CircleAvatar(backgroundColor: brandTeal.withValues(alpha: .12), child: const Icon(Icons.event, color: brandTeal)),
                  title: Text(weekdayName(slot['weekday'] as int), style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text('${slot['start']} - ${slot['end']}  •  ${slot['room']}'),
                  trailing: IconButton(
                    tooltip: 'حذف الموعد',
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: () async {
                      final bool ok = await confirmAction(context, 'حذف موعد المحاضرة', 'هل تريد حذف هذا الموعد من الجدول؟');
                      if (!ok) return;
                      final List<Map<String, dynamic>> updated = sorted.where((Map<String, dynamic> item) => !identical(item, slot) && !(item['weekday'] == slot['weekday'] && item['start'] == slot['start'] && item['room'] == slot['room'])).toList();
                      final Map<String, dynamic> copy = Map<String, dynamic>.from(subject)..['schedule'] = updated;
                      await controller.saveSubject(copy);
                    },
                  ),
                ),
              )),
      ],
    );
  }

  Future<void> _addSchedule(BuildContext context) async {
    final Map<String, dynamic>? slot = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const _ScheduleEditorDialog(),
    );
    if (slot == null) return;
    final List<dynamic> existing = List<dynamic>.from(subject['schedule'] as List<dynamic>? ?? <dynamic>[]);
    existing.add(slot);
    final Map<String, dynamic> copy = Map<String, dynamic>.from(subject)..['schedule'] = existing;
    await controller.saveSubject(copy);
  }
}

class _ScheduleEditorDialog extends StatefulWidget {
  const _ScheduleEditorDialog();

  @override
  State<_ScheduleEditorDialog> createState() => _ScheduleEditorDialogState();
}

class _ScheduleEditorDialogState extends State<_ScheduleEditorDialog> {
  int _day = 1;
  TimeOfDay _start = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 9, minute: 30);
  final TextEditingController _room = TextEditingController();

  @override
  void dispose() {
    _room.dispose();
    super.dispose();
  }

  String _format(TimeOfDay time) => '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('إضافة محاضرة إلى الجدول'),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            DropdownButtonFormField<int>(
              value: _day,
              decoration: const InputDecoration(labelText: 'اليوم'),
              items: List<DropdownMenuItem<int>>.generate(7, (int index) => DropdownMenuItem<int>(value: index + 1, child: Text(weekdayName(index + 1)))),
              onChanged: (int? value) => setState(() => _day = value ?? 1),
            ),
            const SizedBox(height: 8),
            Row(children: <Widget>[
              Expanded(child: OutlinedButton.icon(onPressed: () async { final TimeOfDay? value = await showTimePicker(context: context, initialTime: _start); if (value != null) setState(() => _start = value); }, icon: const Icon(Icons.schedule), label: Text('من ${_format(_start)}'))),
              const SizedBox(width: 8),
              Expanded(child: OutlinedButton.icon(onPressed: () async { final TimeOfDay? value = await showTimePicker(context: context, initialTime: _end); if (value != null) setState(() => _end = value); }, icon: const Icon(Icons.schedule_outlined), label: Text('إلى ${_format(_end)}'))),
            ]),
            TextField(controller: _room, decoration: const InputDecoration(labelText: 'القاعة / المختبر')),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton(onPressed: () {
          if (_end.hour * 60 + _end.minute <= _start.hour * 60 + _start.minute) {
            showMessage(context, 'وقت الانتهاء يجب أن يكون بعد وقت البداية.');
            return;
          }
          Navigator.pop(context, <String, dynamic>{'weekday': _day, 'start': _format(_start), 'end': _format(_end), 'room': _room.text.trim()});
        }, child: const Text('حفظ')),
      ],
    );
  }
}

class _PhotosTab extends StatefulWidget {
  const _PhotosTab({required this.controller, required this.subject});
  final AppController controller;
  final Map<String, dynamic> subject;

  @override
  State<_PhotosTab> createState() => _PhotosTabState();
}

class _PhotosTabState extends State<_PhotosTab> {
  final ImagePicker _picker = ImagePicker();
  bool _busy = false;

  Future<void> _addPhoto(ImageSource source) async {
    try {
      setState(() => _busy = true);
      final XFile? file = await _picker.pickImage(source: source, imageQuality: 88, maxWidth: 2400);
      if (file == null) return;
      final Uint8List bytes = await file.readAsBytes();
      if (!mounted) return;
      final TextEditingController note = TextEditingController();
      final bool? save = await showDialog<bool>(
        context: context,
        builder: (BuildContext dialogContext) => AlertDialog(
          title: const Text('ملاحظة على صورة السبورة'),
          content: TextField(controller: note, maxLines: 3, decoration: const InputDecoration(hintText: 'اكتب ملاحظة قصيرة (اختياري)')),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('حفظ الصورة')),
          ],
        ),
      );
      if (save == true) {
        await widget.controller.saveMedia(<String, dynamic>{
          'id': widget.controller.newId(),
          'subjectId': widget.subject['id'],
          'type': 'photo',
          'title': file.name,
          'note': note.text.trim(),
          'createdAt': DateTime.now().millisecondsSinceEpoch,
          'mimeType': file.mimeType ?? 'image/jpeg',
          'bytes': bytes,
        });
      }
      note.dispose();
    } catch (error) {
      if (mounted) showMessage(context, 'تعذّر إضافة الصورة: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> photos = widget.controller.mediaFor(widget.subject['id'] as String, 'photo');
    return ListView(
      padding: const EdgeInsets.all(18),
      children: <Widget>[
        SectionHeading(
          title: 'صور السبورة',
          subtitle: 'التقط الصورة أو اخترها من معرضك',
          trailing: PopupMenuButton<String>(
            enabled: !_busy,
            icon: const Icon(Icons.add_a_photo_outlined),
            onSelected: (String value) => _addPhoto(value == 'camera' ? ImageSource.camera : ImageSource.gallery),
            itemBuilder: (_) => const <PopupMenuEntry<String>>[
              PopupMenuItem<String>(value: 'camera', child: Text('التقاط صورة بالكاميرا')),
              PopupMenuItem<String>(value: 'gallery', child: Text('اختيار من المعرض')),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (_busy) const LinearProgressIndicator(),
        if (photos.isEmpty)
          const EmptyState(icon: Icons.photo_camera_back_outlined, title: 'لا توجد صور محفوظة', message: 'احفظ صور المحاضرات هنا للرجوع إليها دون اتصال بالإنترنت.')
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: photos.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: .9),
            itemBuilder: (BuildContext context, int index) {
              final Map<String, dynamic> photo = photos[index];
              final Uint8List bytes = photo['bytes'] as Uint8List;
              return Card(
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => _showPhoto(photo),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Expanded(child: Image.memory(bytes, fit: BoxFit.cover)),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
                        child: Row(children: <Widget>[
                          Expanded(child: Text((photo['note'] as String?)?.isNotEmpty == true ? photo['note'] as String : 'صورة سبورة', maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall)),
                          IconButton(visualDensity: VisualDensity.compact, onPressed: () => _deletePhoto(photo), icon: const Icon(Icons.delete_outline, size: 19)),
                        ]),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  void _showPhoto(Map<String, dynamic> photo) {
    showDialog<void>(
      context: context,
      builder: (_) => Dialog.fullscreen(
        child: Stack(
          children: <Widget>[
            Positioned.fill(child: Container(color: Colors.black, child: InteractiveViewer(child: Center(child: Image.memory(photo['bytes'] as Uint8List, fit: BoxFit.contain))))),
            Positioned(top: 18, left: 18, child: IconButton.filledTonal(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close))),
            if ((photo['note'] as String?)?.isNotEmpty == true)
              Positioned(bottom: 20, right: 18, left: 18, child: Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(12)), child: Text(photo['note'] as String, style: const TextStyle(color: Colors.white), textAlign: TextAlign.center))),
          ],
        ),
      ),
    );
  }

  Future<void> _deletePhoto(Map<String, dynamic> photo) async {
    final bool ok = await confirmAction(context, 'حذف الصورة', 'هل تريد حذف هذه الصورة نهائياً؟');
    if (ok) await widget.controller.deleteMedia(photo['id'] as String);
  }
}

class _RecordingsTab extends StatefulWidget {
  const _RecordingsTab({required this.controller, required this.subject});
  final AppController controller;
  final Map<String, dynamic> subject;

  @override
  State<_RecordingsTab> createState() => _RecordingsTabState();
}

class _RecordingsTabState extends State<_RecordingsTab> {
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<Uint8List>? _subscription;
  final List<int> _buffer = <int>[];
  bool _recording = false;
  bool _paused = false;
  bool _playing = false;
  DateTime? _recordStartedAt;

  Future<void> _start() async {
    try {
      if (!await _recorder.hasPermission()) {
        if (mounted) showMessage(context, 'اسمح باستخدام الميكروفون من إعدادات المتصفح.');
        return;
      }
      _buffer.clear();
      final Stream<Uint8List> stream = await _recorder.startStream(const RecordConfig(encoder: AudioEncoder.pcm16bits, sampleRate: 16000, numChannels: 1));
      _subscription = stream.listen((Uint8List chunk) => _buffer.addAll(chunk));
      setState(() { _recording = true; _paused = false; _recordStartedAt = DateTime.now(); });
    } catch (error) {
      if (mounted) showMessage(context, 'تعذّر بدء التسجيل: $error');
    }
  }

  Future<void> _pauseOrResume() async {
    try {
      if (_paused) {
        await _recorder.resume();
      } else {
        await _recorder.pause();
      }
      if (mounted) setState(() => _paused = !_paused);
    } catch (error) {
      if (mounted) showMessage(context, 'تعذّر إيقاف التسجيل مؤقتاً: $error');
    }
  }

  Future<void> _stopAndSave() async {
    try {
      await _recorder.stop();
      await _subscription?.cancel();
      _subscription = null;
      final Uint8List pcm = Uint8List.fromList(_buffer);
      if (pcm.isEmpty) {
        if (mounted) showMessage(context, 'لم يتم التقاط صوت.');
        return;
      }
      final Uint8List bytes = _wrapPcm16AsWav(pcm, sampleRate: 16000, channels: 1);
      if (mounted) setState(() { _recording = false; _paused = false; });
      if (!mounted) return;
      final TextEditingController title = TextEditingController(text: 'تسجيل ${formatDateTime(DateTime.now())}');
      final bool? save = await showDialog<bool>(
        context: context,
        builder: (BuildContext dialogContext) => AlertDialog(
          title: const Text('حفظ التسجيل الصوتي'),
          content: TextField(controller: title, decoration: const InputDecoration(labelText: 'عنوان التسجيل')),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('حذف')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('حفظ')),
          ],
        ),
      );
      if (save == true) {
        await widget.controller.saveMedia(<String, dynamic>{
          'id': widget.controller.newId(),
          'subjectId': widget.subject['id'],
          'type': 'audio',
          'title': title.text.trim().isEmpty ? 'تسجيل صوتي' : title.text.trim(),
          'note': '',
          'createdAt': DateTime.now().millisecondsSinceEpoch,
          'mimeType': 'audio/wav',
          'bytes': bytes,
          'durationSeconds': DateTime.now().difference(_recordStartedAt ?? DateTime.now()).inSeconds,
        });
        if (mounted) showMessage(context, 'تم حفظ التسجيل في جهازك.');
      }
      title.dispose();
    } catch (error) {
      if (mounted) showMessage(context, 'تعذّر حفظ التسجيل: $error');
    }
  }


  Uint8List _wrapPcm16AsWav(Uint8List pcm, {required int sampleRate, required int channels}) {
    final ByteData header = ByteData(44);
    void writeAscii(int offset, String value) {
      for (var i = 0; i < value.length; i++) {
        header.setUint8(offset + i, value.codeUnitAt(i));
      }
    }
    final int byteRate = sampleRate * channels * 2;
    final int blockAlign = channels * 2;
    writeAscii(0, 'RIFF');
    header.setUint32(4, 36 + pcm.length, Endian.little);
    writeAscii(8, 'WAVE');
    writeAscii(12, 'fmt ');
    header.setUint32(16, 16, Endian.little);
    header.setUint16(20, 1, Endian.little);
    header.setUint16(22, channels, Endian.little);
    header.setUint32(24, sampleRate, Endian.little);
    header.setUint32(28, byteRate, Endian.little);
    header.setUint16(32, blockAlign, Endian.little);
    header.setUint16(34, 16, Endian.little);
    writeAscii(36, 'data');
    header.setUint32(40, pcm.length, Endian.little);
    final Uint8List wav = Uint8List(44 + pcm.length);
    wav.setRange(0, 44, header.buffer.asUint8List());
    wav.setRange(44, wav.length, pcm);
    return wav;
  }

  Future<void> _play(Map<String, dynamic> item) async {
    try {
      await _player.stop();
      await _player.play(BytesSource(item['bytes'] as Uint8List, mimeType: item['mimeType'] as String?));
      setState(() => _playing = true);
      _player.onPlayerComplete.first.then((_) { if (mounted) setState(() => _playing = false); });
    } catch (error) {
      if (mounted) showMessage(context, 'تعذّر تشغيل التسجيل: $error');
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _recorder.dispose();
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> recordings = widget.controller.mediaFor(widget.subject['id'] as String, 'audio');
    return ListView(
      padding: const EdgeInsets.all(18),
      children: <Widget>[
        SectionHeading(title: 'التسجيلات الصوتية', subtitle: 'سجّل المحاضرة واحفظها للاستماع لاحقاً'),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainer, borderRadius: BorderRadius.circular(18)),
          child: Column(
            children: <Widget>[
              Icon(_recording ? Icons.graphic_eq_rounded : Icons.mic_none_rounded, size: 38, color: _recording ? Colors.redAccent : brandTeal),
              const SizedBox(height: 8),
              Text(_recording ? (_paused ? 'التسجيل متوقف مؤقتاً' : 'جارٍ تسجيل المحاضرة...') : 'مسجل الصوت', style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              if (!_recording)
                FilledButton.icon(onPressed: _start, icon: const Icon(Icons.fiber_manual_record), label: const Text('بدء التسجيل'))
              else
                Wrap(
                  spacing: 8,
                  alignment: WrapAlignment.center,
                  children: <Widget>[
                    OutlinedButton.icon(onPressed: _pauseOrResume, icon: Icon(_paused ? Icons.play_arrow : Icons.pause), label: Text(_paused ? 'متابعة' : 'إيقاف مؤقت')),
                    FilledButton.icon(onPressed: _stopAndSave, icon: const Icon(Icons.stop), label: const Text('إيقاف وحفظ')),
                  ],
                ),
              const SizedBox(height: 8),
              Text('يتطلب التسجيل السماح بالميكروفون واتصالاً آمناً عبر HTTPS.', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).hintColor), textAlign: TextAlign.center),
            ],
          ),
        ),
        const SizedBox(height: 18),
        SectionHeading(title: 'التسجيلات المحفوظة', subtitle: '${recordings.length} تسجيلات'),
        const SizedBox(height: 8),
        if (recordings.isEmpty)
          const EmptyState(icon: Icons.headphones_outlined, title: 'لا توجد تسجيلات بعد', message: 'ابدأ التسجيل أثناء المحاضرة وسيظهر هنا.')
        else
          ...recordings.map((Map<String, dynamic> item) => Card(
                child: ListTile(
                  leading: CircleAvatar(backgroundColor: brandTeal.withValues(alpha: .12), child: const Icon(Icons.play_arrow_rounded, color: brandTeal)),
                  title: Text(item['title'] as String, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(formatDateTime(DateTime.fromMillisecondsSinceEpoch(item['createdAt'] as int))),
                  trailing: PopupMenuButton<String>(
                    onSelected: (String value) async {
                      if (value == 'play') {
                        await _play(item);
                      } else {
                        final bool ok = await confirmAction(context, 'حذف التسجيل', 'هل تريد حذف هذا التسجيل الصوتي نهائياً؟');
                        if (ok) await widget.controller.deleteMedia(item['id'] as String);
                      }
                    },
                    itemBuilder: (_) => const <PopupMenuEntry<String>>[
                      PopupMenuItem<String>(value: 'play', child: Text('تشغيل')),
                      PopupMenuItem<String>(value: 'delete', child: Text('حذف')),
                    ],
                  ),
                  onTap: () => _play(item),
                ),
              )),
        if (_playing) Padding(padding: const EdgeInsets.only(top: 6), child: Text('يتم تشغيل تسجيل صوتي…', style: Theme.of(context).textTheme.labelMedium?.copyWith(color: brandTeal))),
      ],
    );
  }
}

class _AssessmentsTab extends StatelessWidget {
  const _AssessmentsTab({required this.controller, required this.subject});
  final AppController controller;
  final Map<String, dynamic> subject;

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> items = controller.assessmentsFor(subject['id'] as String);
    return ListView(
      padding: const EdgeInsets.all(18),
      children: <Widget>[
        SectionHeading(
          title: 'الاختبارات والتسليمات',
          subtitle: 'تابع مواعيد الاختبارات والواجبات والمشاريع',
          trailing: FilledButton.icon(onPressed: () => _add(context), icon: const Icon(Icons.add), label: const Text('إضافة')),
        ),
        const SizedBox(height: 12),
        if (items.isEmpty)
          const EmptyState(icon: Icons.assignment_turned_in_outlined, title: 'لا توجد مهام حالياً', message: 'أضف موعد اختبار أو تسليم واجب أو مشروع.')
        else
          ...items.map((Map<String, dynamic> item) {
            final int dueAt = item['dueAt'] as int;
            final DateTime date = DateTime.fromMillisecondsSinceEpoch(dueAt);
            return Card(
              child: ListTile(
                leading: CircleAvatar(backgroundColor: brandTeal.withValues(alpha: .12), child: Icon(_kindIcon(item['kind'] as String), color: brandTeal)),
                title: Text(item['title'] as String, style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text('${item['kind']} • ${formatDateTime(date)} • ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}'),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Text(formatRemaining(dueAt), style: Theme.of(context).textTheme.labelSmall?.copyWith(color: brandTeal, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.delete_outline, size: 19), onPressed: () async {
                      final bool ok = await confirmAction(context, 'حذف الموعد', 'هل تريد حذف هذا الموعد؟');
                      if (ok) await controller.deleteAssessment(item['id'] as String);
                    }),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  IconData _kindIcon(String kind) {
    switch (kind) {
      case 'اختبار': return Icons.quiz_outlined;
      case 'مشروع': return Icons.work_outline;
      default: return Icons.assignment_outlined;
    }
  }

  Future<void> _add(BuildContext context) async {
    final Map<String, dynamic>? result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _AssessmentEditorDialog(id: controller.newId()),
    );
    if (result == null) return;
    await controller.saveAssessment(<String, dynamic>{...result, 'subjectId': subject['id']});
  }
}

class _AssessmentEditorDialog extends StatefulWidget {
  const _AssessmentEditorDialog({required this.id});
  final String id;

  @override
  State<_AssessmentEditorDialog> createState() => _AssessmentEditorDialogState();
}

class _AssessmentEditorDialogState extends State<_AssessmentEditorDialog> {
  final TextEditingController _title = TextEditingController();
  String _kind = 'اختبار';
  DateTime _date = DateTime.now().add(const Duration(days: 7));
  TimeOfDay _time = const TimeOfDay(hour: 9, minute: 0);

  @override
  void dispose() { _title.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('إضافة اختبار أو تسليم'),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(controller: _title, decoration: const InputDecoration(labelText: 'عنوان الموعد')),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _kind,
              decoration: const InputDecoration(labelText: 'النوع'),
              items: const <DropdownMenuItem<String>>[
                DropdownMenuItem<String>(value: 'اختبار', child: Text('اختبار')),
                DropdownMenuItem<String>(value: 'واجب', child: Text('واجب')),
                DropdownMenuItem<String>(value: 'مشروع', child: Text('مشروع')),
              ],
              onChanged: (String? value) => setState(() => _kind = value ?? 'اختبار'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                final DateTime? value = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime.now().subtract(const Duration(days: 1)), lastDate: DateTime.now().add(const Duration(days: 3650)));
                if (value != null) setState(() => _date = value);
              },
              icon: const Icon(Icons.calendar_month),
              label: Text('التاريخ: ${formatDateTime(_date)}'),
            ),
            OutlinedButton.icon(
              onPressed: () async { final TimeOfDay? value = await showTimePicker(context: context, initialTime: _time); if (value != null) setState(() => _time = value); },
              icon: const Icon(Icons.schedule),
              label: Text('الوقت: ${_time.format(context)}'),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton(onPressed: () {
          if (_title.text.trim().isEmpty) { showMessage(context, 'اكتب عنوان الموعد.'); return; }
          final DateTime due = DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);
          Navigator.pop(context, <String, dynamic>{'id': widget.id, 'title': _title.text.trim(), 'kind': _kind, 'dueAt': due.millisecondsSinceEpoch});
        }, child: const Text('حفظ')),
      ],
    );
  }
}
