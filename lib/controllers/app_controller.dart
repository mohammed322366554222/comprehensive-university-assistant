import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../data/local_database.dart';
import '../services/browser_notifications.dart';

class AppController extends ChangeNotifier {
  AppController();

  final Uuid _uuid = const Uuid();
  late LocalDatabase database;
  late SharedPreferences _preferences;
  Timer? _reminderTimer;

  List<Map<String, dynamic>> subjects = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> media = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> assessments = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> grades = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> gpaHistory = <Map<String, dynamic>>[];

  bool isDark = false;
  bool notificationsEnabled = false;
  int reminderMinutes = 15;
  String? pinHash;
  String? pinSalt;
  Map<String, dynamic>? lastAlert;
  final Set<String> _sentReminderKeys = <String>{};

  bool get hasPin => pinHash != null && pinHash!.isNotEmpty && pinSalt != null;

  Future<void> initialize() async {
    database = await LocalDatabase.open();
    _preferences = await SharedPreferences.getInstance();
    isDark = _preferences.getBool('dark_mode') ?? false;
    notificationsEnabled = _preferences.getBool('notifications_enabled') ?? false;
    reminderMinutes = _preferences.getInt('reminder_minutes') ?? 15;
    pinHash = _preferences.getString('pin_hash');
    pinSalt = _preferences.getString('pin_salt');

    await reload();
    final bool seededBefore = _preferences.getBool('seeded_demo_subjects') ?? false;
    if (subjects.isEmpty && !seededBefore) {
      await _seedSubjects();
      await _preferences.setBool('seeded_demo_subjects', true);
    }
    _reminderTimer = Timer.periodic(const Duration(seconds: 30), (_) => _checkReminders());
  }

  String newId() => _uuid.v4();

  Future<void> reload() async {
    subjects = await database.all('subjects');
    media = await database.all('media');
    assessments = await database.all('assessments');
    grades = await database.all('grades');
    gpaHistory = await database.all('gpa_history');
    gpaHistory.sort((a, b) => (b['savedAt'] as int? ?? 0).compareTo(a['savedAt'] as int? ?? 0));
    subjects.sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));
    assessments.sort((a, b) => (a['dueAt'] as int).compareTo(b['dueAt'] as int));
    notifyListeners();
  }

  Future<void> _seedSubjects() async {
    final List<Map<String, dynamic>> sampleSubjects = <Map<String, dynamic>>[
      <String, dynamic>{
        'id': newId(),
        'name': 'معالجة الإشارات الرقمية',
        'code': 'COM 321',
        'professor': 'د. عبد القدوس السامعي',
        'credits': 3,
        'color': 0xFF5C8F83,
        'schedule': <Map<String, dynamic>>[
          <String, dynamic>{'weekday': 1, 'start': '08:00', 'end': '09:30', 'room': 'قاعة 204'},
          <String, dynamic>{'weekday': 3, 'start': '10:00', 'end': '11:30', 'room': 'مختبر الاتصالات'},
        ],
      },
      <String, dynamic>{
        'id': newId(),
        'name': 'الدوائر الكهربائية',
        'code': 'ECE 214',
        'professor': 'د. أحمد',
        'credits': 3,
        'color': 0xFF9B8A62,
        'schedule': <Map<String, dynamic>>[
          <String, dynamic>{'weekday': 7, 'start': '09:00', 'end': '10:30', 'room': 'قاعة 102'},
          <String, dynamic>{'weekday': 2, 'start': '11:00', 'end': '12:30', 'room': 'قاعة 102'},
        ],
      },
    ];
    for (final Map<String, dynamic> subject in sampleSubjects) {
      await database.put('subjects', subject);
    }
    await reload();
  }

  Future<void> toggleTheme() async {
    isDark = !isDark;
    await _preferences.setBool('dark_mode', isDark);
    notifyListeners();
  }

  Future<void> setNotifications(bool enabled) async {
    notificationsEnabled = enabled;
    await _preferences.setBool('notifications_enabled', enabled);
    notifyListeners();
  }

  Future<void> setReminderMinutes(int minutes) async {
    reminderMinutes = minutes;
    await _preferences.setInt('reminder_minutes', minutes);
    notifyListeners();
  }

  Future<void> setPin(String pin) async {
    final String salt = List<int>.generate(16, (_) => Random.secure().nextInt(256))
        .map((int value) => value.toRadixString(16).padLeft(2, '0'))
        .join();
    pinSalt = salt;
    pinHash = sha256.convert('$salt:$pin'.codeUnits).toString();
    await _preferences.setString('pin_salt', salt);
    await _preferences.setString('pin_hash', pinHash!);
    notifyListeners();
  }

  bool verifyPin(String pin) {
    if (!hasPin) return true;
    final String candidate = sha256.convert('${pinSalt!}:$pin'.codeUnits).toString();
    return constantTimeEquals(candidate, pinHash!);
  }

  bool constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var difference = 0;
    for (var i = 0; i < a.length; i++) {
      difference |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return difference == 0;
  }

  Future<void> removePin() async {
    pinHash = null;
    pinSalt = null;
    await _preferences.remove('pin_hash');
    await _preferences.remove('pin_salt');
    notifyListeners();
  }

  Future<void> saveSubject(Map<String, dynamic> subject) async {
    await database.put('subjects', subject);
    await reload();
  }

  Future<void> deleteSubject(String subjectId) async {
    final List<Map<String, dynamic>> associatedMedia = media
        .where((Map<String, dynamic> item) => item['subjectId'] == subjectId)
        .toList();
    final List<Map<String, dynamic>> associatedAssessments = assessments
        .where((Map<String, dynamic> item) => item['subjectId'] == subjectId)
        .toList();
    final List<Map<String, dynamic>> associatedGrades = grades
        .where((Map<String, dynamic> item) => item['subjectId'] == subjectId)
        .toList();
    for (final Map<String, dynamic> item in associatedMedia) {
      await database.delete('media', item['id'] as String);
    }
    for (final Map<String, dynamic> item in associatedAssessments) {
      await database.delete('assessments', item['id'] as String);
    }
    for (final Map<String, dynamic> item in associatedGrades) {
      await database.delete('grades', item['id'] as String);
    }
    await database.delete('subjects', subjectId);
    await reload();
  }

  Future<void> saveMedia(Map<String, dynamic> item) async {
    await database.put('media', item);
    await reload();
  }

  Future<void> deleteMedia(String id) async {
    await database.delete('media', id);
    await reload();
  }

  Future<void> saveAssessment(Map<String, dynamic> item) async {
    await database.put('assessments', item);
    await reload();
  }

  Future<void> deleteAssessment(String id) async {
    await database.delete('assessments', id);
    await reload();
  }

  Future<void> saveGrade(Map<String, dynamic> grade) async {
    await database.put('grades', grade);
    await reload();
  }

  Future<void> saveGpaHistory(Map<String, dynamic> record) async {
    await database.put('gpa_history', record);
    await reload();
  }

  List<Map<String, dynamic>> mediaFor(String subjectId, String type) => media
      .where((Map<String, dynamic> item) => item['subjectId'] == subjectId && item['type'] == type)
      .toList()
    ..sort((a, b) => (b['createdAt'] as int).compareTo(a['createdAt'] as int));

  List<Map<String, dynamic>> assessmentsFor(String subjectId) => assessments
      .where((Map<String, dynamic> item) => item['subjectId'] == subjectId)
      .toList()
    ..sort((a, b) => (a['dueAt'] as int).compareTo(b['dueAt'] as int));

  List<Map<String, dynamic>> get upcomingEvents {
    final DateTime now = DateTime.now();
    final List<Map<String, dynamic>> events = <Map<String, dynamic>>[];
    for (final Map<String, dynamic> item in assessments) {
      final int dueAt = item['dueAt'] as int;
      if (dueAt >= now.millisecondsSinceEpoch) {
        final Map<String, dynamic>? subject = subjectById(item['subjectId'] as String);
        events.add(<String, dynamic>{
          'id': 'assessment-${item['id']}',
          'title': item['title'],
          'kind': item['kind'],
          'dueAt': dueAt,
          'subject': subject?['name'] ?? 'مادة محذوفة',
          'type': 'assessment',
        });
      }
    }
    for (final Map<String, dynamic> subject in subjects) {
      final List<dynamic> schedule = (subject['schedule'] as List<dynamic>? ?? <dynamic>[]);
      for (final dynamic rawSlot in schedule) {
        if (rawSlot is! Map) continue;
        final Map<String, dynamic> slot = Map<String, dynamic>.from(rawSlot);
        final DateTime? next = _nextLecture(slot, now);
        if (next != null) {
          events.add(<String, dynamic>{
            'id': 'lecture-${subject['id']}-${slot['weekday']}-${slot['start']}',
            'title': subject['name'],
            'kind': 'محاضرة',
            'dueAt': next.millisecondsSinceEpoch,
            'subject': subject['name'],
            'room': slot['room'] ?? '',
            'type': 'lecture',
          });
        }
      }
    }
    events.sort((a, b) => (a['dueAt'] as int).compareTo(b['dueAt'] as int));
    return events;
  }

  DateTime? _nextLecture(Map<String, dynamic> slot, DateTime now) {
    final int? weekday = slot['weekday'] as int?;
    final String? start = slot['start'] as String?;
    if (weekday == null || start == null || !start.contains(':')) return null;
    final List<String> pieces = start.split(':');
    final int hour = int.tryParse(pieces[0]) ?? 0;
    final int minute = int.tryParse(pieces[1]) ?? 0;
    var daysAhead = (weekday - now.weekday + 7) % 7;
    DateTime candidate = DateTime(now.year, now.month, now.day + daysAhead, hour, minute);
    if (!candidate.isAfter(now)) candidate = candidate.add(const Duration(days: 7));
    return candidate;
  }

  Map<String, dynamic>? subjectById(String id) {
    for (final Map<String, dynamic> subject in subjects) {
      if (subject['id'] == id) return subject;
    }
    return null;
  }

  void dismissAlert() {
    lastAlert = null;
    notifyListeners();
  }

  Future<void> _checkReminders() async {
    if (!notificationsEnabled) return;
    final DateTime now = DateTime.now();
    for (final Map<String, dynamic> event in upcomingEvents) {
      final String key = '${event['id']}-${event['dueAt']}';
      if (_sentReminderKeys.contains(key)) continue;
      final DateTime due = DateTime.fromMillisecondsSinceEpoch(event['dueAt'] as int);
      final DateTime reminderAt = due.subtract(Duration(minutes: reminderMinutes));
      final bool inWindow = !now.isBefore(reminderAt) && now.isBefore(reminderAt.add(const Duration(minutes: 1)));
      if (!inWindow) continue;
      _sentReminderKeys.add(key);
      lastAlert = event;
      try {
        if (BrowserNotifications.permission == 'granted') {
          BrowserNotifications.show('تنبيه جامعي', '${event['title']} — ${event['kind']}');
        }
        await SystemSound.play(SystemSoundType.alert);
      } catch (_) {
        // Browser notification or sound can be unavailable; the in-app banner remains.
      }
      notifyListeners();
      break;
    }
  }

  Future<Uint8List> exportBackup() => database.exportJson();

  Future<void> importBackup(Uint8List bytes) async {
    await database.importJson(bytes);
    await reload();
  }

  @override
  void dispose() {
    _reminderTimer?.cancel();
    database.close();
    super.dispose();
  }
}
