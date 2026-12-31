import 'dart:convert';
import 'dart:typed_data';

import 'package:idb_shim/idb_browser.dart';
import 'package:idb_shim/idb_shim.dart';

/// IndexedDB-backed local database. Binary photo/audio data is kept as Uint8List
/// values in the `media` object store (not in localStorage).
class LocalDatabase {
  LocalDatabase._(this._db);

  final Database _db;

  static const String _name = 'comprehensive_university_assistant';
  static const int _version = 1;
  static const List<String> stores = <String>[
    'subjects',
    'media',
    'assessments',
    'grades',
    'gpa_history',
  ];

  static Future<LocalDatabase> open() async {
    final Database db = await idbFactoryWeb.open(
      _name,
      version: _version,
      onUpgradeNeeded: (VersionChangeEvent event) {
        final Database upgradingDb = event.database;
        if (event.oldVersion < 1) {
          for (final String storeName in stores) {
            upgradingDb.createObjectStore(storeName, keyPath: 'id');
          }
        }
      },
    );
    db.onVersionChange.listen((_) => db.close());
    return LocalDatabase._(db);
  }

  Future<List<Map<String, dynamic>>> all(String storeName) async {
    final Transaction txn = _db.transaction(storeName, idbModeReadOnly);
    final List<dynamic> values = await txn.objectStore(storeName).getAll();
    await txn.completed;
    return values
        .map((dynamic value) => Map<String, dynamic>.from(value as Map))
        .toList();
  }

  Future<Map<String, dynamic>?> get(String storeName, String id) async {
    final Transaction txn = _db.transaction(storeName, idbModeReadOnly);
    final dynamic value = await txn.objectStore(storeName).getObject(id);
    await txn.completed;
    if (value == null) return null;
    return Map<String, dynamic>.from(value as Map);
  }

  Future<void> put(String storeName, Map<String, dynamic> value) async {
    final Transaction txn = _db.transaction(storeName, idbModeReadWrite);
    await txn.objectStore(storeName).put(value);
    await txn.completed;
  }

  Future<void> delete(String storeName, String id) async {
    final Transaction txn = _db.transaction(storeName, idbModeReadWrite);
    await txn.objectStore(storeName).delete(id);
    await txn.completed;
  }

  Future<void> clear(String storeName) async {
    final Transaction txn = _db.transaction(storeName, idbModeReadWrite);
    await txn.objectStore(storeName).clear();
    await txn.completed;
  }

  Future<void> clearAll() async {
    final Transaction txn = _db.transactionList(stores, idbModeReadWrite);
    for (final String name in stores) {
      await txn.objectStore(name).clear();
    }
    await txn.completed;
  }

  /// JSON backup includes media bytes encoded as Base64 so one export contains
  /// metadata and binary attachments. The live database still stores bytes.
  Future<Uint8List> exportJson() async {
    final Map<String, dynamic> backup = <String, dynamic>{
      'format': 'university-assistant-backup',
      'version': _version,
      'exportedAt': DateTime.now().toIso8601String(),
    };
    for (final String storeName in stores) {
      final List<Map<String, dynamic>> rows = await all(storeName);
      backup[storeName] = rows.map((Map<String, dynamic> row) {
        final Map<String, dynamic> copy = Map<String, dynamic>.from(row);
        final dynamic bytes = copy['bytes'];
        if (bytes is Uint8List) {
          copy['bytesBase64'] = base64Encode(bytes);
          copy.remove('bytes');
        }
        return copy;
      }).toList();
    }
    return Uint8List.fromList(utf8.encode(const JsonEncoder.withIndent('  ').convert(backup)));
  }

  Future<void> importJson(Uint8List bytes) async {
    final dynamic decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! Map || decoded['format'] != 'university-assistant-backup') {
      throw const FormatException('ملف النسخة الاحتياطية غير معروف.');
    }

    await clearAll();
    for (final String storeName in stores) {
      final dynamic rawRows = decoded[storeName];
      if (rawRows is! List) continue;
      for (final dynamic rawRow in rawRows) {
        if (rawRow is! Map) continue;
        final Map<String, dynamic> row = Map<String, dynamic>.from(rawRow);
        final dynamic base64Bytes = row.remove('bytesBase64');
        if (base64Bytes is String) {
          row['bytes'] = Uint8List.fromList(base64Decode(base64Bytes));
        }
        if (row['id'] is String) {
          await put(storeName, row);
        }
      }
    }
  }

  void close() => _db.close();
}
