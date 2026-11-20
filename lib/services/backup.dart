import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/format.dart';
import '../data/db.dart';
import '../data/repos/base.dart';
import '../data/repos/settings_repo.dart';
import 'session.dart';
import 'telegram.dart';

/// النسخ الاحتياطي والاستعادة — حماية بيانات المحل من الضياع
class BackupService {
  static Future<List<int>> exportBytes() async {
    final data = <String, Object?>{
      'app': 'alarab',
      'version': AppDb.version,
      'created_at': nowMs(),
    };
    for (final t in AppDb.tables) {
      data[t] = await db.query(t);
    }
    return utf8.encode(jsonEncode(data));
  }

  static String fileName() {
    final n = DateTime.now();
    return 'alarab-backup-${n.year}${two(n.month)}${two(n.day)}-${two(n.hour)}${two(n.minute)}.json';
  }

  static Future<File> _writeTemp(List<int> bytes) async {
    final dir = await getTemporaryDirectory();
    final f = File(p.join(dir.path, fileName()));
    await f.writeAsBytes(bytes, flush: true);
    return f;
  }

  /// مشاركة النسخة (حفظ في الملفات / إرسال واتساب / درايف ...)
  static Future<void> share() async {
    final f = await _writeTemp(await exportBytes());
    await SharePlus.instance.share(ShareParams(
      files: [XFile(f.path, mimeType: 'application/json')],
      subject: 'نسخة احتياطية - ${SettingsRepo.instance.shopName}',
    ));
    await _recordBackup();
  }

  static Future<String?> sendToTelegram({bool auto = false}) async {
    final bytes = await exportBytes();
    final tag = auto ? '🗄 نسخة احتياطية تلقائية' : '🗄 نسخة احتياطية';
    final err = await TelegramService.instance
        .sendDocument(bytes, fileName(), '$tag — ${SettingsRepo.instance.shopName}\n${dateTimeStr(DateTime.now())}');
    if (err == null) await _recordBackup();
    return err;
  }

  static String _today() {
    final n = DateTime.now();
    return '${n.year}${two(n.month)}${two(n.day)}';
  }

  static Future<void> _recordBackup() async {
    await SettingsRepo.instance.set('last_backup_at', '${nowMs()}');
  }

  /// آخر وقت حُفظت فيه نسخة احتياطية (أي طريقة)
  static int lastBackupAt() => SettingsRepo.instance.integer('last_backup_at');

  /// عدد الأيام منذ آخر نسخة احتياطية (-1 إذا لم تُؤخذ أي نسخة)
  static int daysSinceBackup() {
    final last = lastBackupAt();
    if (last == 0) return -1;
    return DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(last)).inDays;
  }

  /// نسخة تلقائية يومية: تُحفظ داخل الجهاز (آخر 7 نسخ) وتُرسل إلى تليجرام تلقائياً إن كان مفعّلاً.
  /// هكذا تبقى بيانات المحل محفوظة حتى لو ضاع الجهاز أو أُعيد تثبيت البرنامج.
  static Future<void> autoBackup() async {
    try {
      final dir = Directory(p.join((await getApplicationDocumentsDirectory()).path, 'backups'));
      await dir.create(recursive: true);
      final f = File(p.join(dir.path, 'auto-${_today()}.json'));
      if (!await f.exists()) {
        await f.writeAsBytes(await exportBytes(), flush: true);
        final files = (await dir.list().toList()).whereType<File>().toList()..sort((a, b) => b.path.compareTo(a.path));
        for (final old in files.skip(7)) {
          await old.delete();
        }
        await _recordBackup();
      }
    } catch (_) {}
    // نسخة تلقائية إلى تليجرام مرة واحدة يومياً
    try {
      final s = SettingsRepo.instance;
      if (TelegramService.instance.enabled && s.get('auto_backup_telegram', '1') != '0' && s.get('last_tg_backup') != _today()) {
        final err = await sendToTelegram(auto: true);
        if (err == null) await s.set('last_tg_backup', _today());
      }
    } catch (_) {}
  }

  static Future<List<File>> autoBackups() async {
    final dir = Directory(p.join((await getApplicationDocumentsDirectory()).path, 'backups'));
    if (!await dir.exists()) return [];
    return (await dir.list().toList()).whereType<File>().toList()..sort((a, b) => b.path.compareTo(a.path));
  }

  static Future<List<int>?> pickFile() async {
    final f = await FilePicker.pickFile(type: FileType.any, dialogTitle: 'اختر ملف النسخة الاحتياطية');
    if (f == null) return null;
    return f.readAsBytes();
  }

  /// استعادة كاملة: تستبدل كل البيانات الحالية بمحتوى النسخة
  static Future<void> restore(List<int> bytes) async {
    final Map<String, dynamic> data;
    try {
      data = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    } catch (_) {
      throw Exception('الملف غير صالح');
    }
    if (data['app'] != 'alarab') throw Exception('هذا الملف ليس نسخة احتياطية من برنامج العراب');
    await db.transaction((txn) async {
      for (final t in AppDb.tables.reversed) {
        await txn.delete(t);
      }
      for (final t in AppDb.tables) {
        final rows = (data[t] as List?) ?? const [];
        final b = txn.batch();
        for (final r in rows) {
          b.insert(t, Map<String, Object?>.from(r as Map));
        }
        await b.commit(noResult: true);
      }
    });
    await SettingsRepo.instance.load();
    await logActivity(db, 'استعادة نسخة احتياطية', Session.instance.actor);
    changed();
  }
}
