import 'package:hive_flutter/hive_flutter.dart';

import '../models/checklist_item.dart';
import '../models/note.dart';

/// จัดการ Hive box ของโน้ตทั้งหมด (local storage)
class NoteLocalDataSource {
  NoteLocalDataSource(this._box, this._meta);

  static const boxName = 'notes_box';
  static const metaBoxName = 'app_meta';
  static const _seedVersionKey = 'seedVersion';

  final Box<Note> _box;

  /// ค่าตั้งค่าเล็ก ๆ ของแอป เช่น เวอร์ชันข้อมูลตัวอย่างที่ใส่ไปแล้ว
  final Box<dynamic> _meta;

  /// เรียกครั้งเดียวตอนเปิดแอป (ใน main)
  static Future<NoteLocalDataSource> init() async {
    await Hive.initFlutter();
    if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(NoteAdapter());
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(ChecklistItemAdapter());
    }
    final box = await Hive.openBox<Note>(boxName);
    final meta = await Hive.openBox<dynamic>(metaBoxName);
    return NoteLocalDataSource(box, meta);
  }

  List<Note> getAll() => _box.values.toList();

  bool get isEmpty => _box.isEmpty;

  int get seedVersion => _meta.get(_seedVersionKey, defaultValue: 0) as int;

  Future<void> setSeedVersion(int v) => _meta.put(_seedVersionKey, v);

  Future<void> put(Note note) => _box.put(note.id, note);

  Future<void> putAll(Iterable<Note> notes) =>
      _box.putAll({for (final n in notes) n.id: n});

  Future<void> delete(String id) => _box.delete(id);

  Future<void> clear() => _box.clear();

  /// แจ้งเตือนทุกครั้งที่ box มีการเปลี่ยนแปลง
  Stream<BoxEvent> watch() => _box.watch();
}
