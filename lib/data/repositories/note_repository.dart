import 'package:uuid/uuid.dart';

import '../datasources/note_local_datasource.dart';
import '../models/checklist_item.dart';
import '../models/note.dart';

class NoteRepository {
  NoteRepository(this._local);

  final NoteLocalDataSource _local;
  final _uuid = const Uuid();

  List<Note> getNotes() => _local.getAll();

  /// stream ของรายการโน้ตล่าสุดทุกครั้งที่ Hive เปลี่ยน
  Stream<List<Note>> watchNotes() => _local.watch().map((_) => _local.getAll());

  Future<Note> createNote({
    required String title,
    String content = '',
    String? tag,
    List<String> checklist = const [],
    DateTime? reminderAt,
    ReminderRepeat repeat = ReminderRepeat.none,
    int? remindBeforeMinutes,
    String? location,
  }) async {
    final now = DateTime.now();
    final note = Note(
      id: _uuid.v4(),
      title: title,
      content: content,
      tag: tag,
      checklist: checklist.map((t) => ChecklistItem(text: t)).toList(),
      reminderAt: reminderAt,
      repeat: repeat,
      remindBeforeMinutes: remindBeforeMinutes,
      location: location,
      createdAt: now,
      updatedAt: now,
    );
    await _local.put(note);
    return note;
  }

  Future<void> saveNote(Note note) => _local.put(note);

  Future<void> deleteNote(String id) => _local.delete(id);

  /// เวอร์ชันข้อมูลตัวอย่างล่าสุด (v2 = เพิ่มตัวอย่างหน้าเตือนความจำ)
  static const _latestSeedVersion = 2;

  /// ใส่ข้อมูลตัวอย่างตอนเปิดแอปครั้งแรก และเติมตัวอย่างใหม่ให้เครื่องที่เคยเปิดแล้ว
  Future<void> seedIfNeeded() async {
    final version = _local.seedVersion;
    if (version >= _latestSeedVersion) return;
    final notes = [
      if (_local.isEmpty) ..._seedNotes(),
      if (version < 2) ..._seedReminders(),
    ];
    await _local.putAll(notes);
    await _local.setSeedVersion(_latestSeedVersion);
  }

  List<Note> _seedReminders() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    // ปัดเวลาเป็นช่วงครึ่งชั่วโมง เพื่อให้ตัวอย่างดูเป็นเวลาจริง
    DateTime roundedHalfHour(DateTime d) =>
        DateTime(d.year, d.month, d.day, d.hour, d.minute < 30 ? 0 : 30);

    return [
      Note(
        id: _uuid.v4(),
        title: 'ชำระค่าบัตรเครดิต & รอบบิลอินเทอร์เน็ต',
        content:
            'ยอดรวม 4,250 บาท โอนผ่าน K PLUS หรือ SCB ก่อนระบบตัดสัญญาณเที่ยงตรง',
        tag: 'การเงิน',
        isImportant: true,
        hasAttachment: true,
        imagePaths: const ['ใบแจ้งหนี้_พค67.jpg'],
        amount: 4250,
        reminderAt: roundedHalfHour(now.subtract(const Duration(hours: 1))),
        createdAt: now.subtract(const Duration(days: 3)),
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
      Note(
        id: _uuid.v4(),
        title: 'นัดส่งเอกสารสัญญาให้ลูกค้า (เซ็นต์ครบแล้ว)',
        content:
            'บริษัท เอเปิกซ์ มีเดีย จำกัด นัดรับเอกสารที่ล็อบบี้ตึกสาทร สแควร์ โทรหาคุณสุวิมล',
        tag: 'งาน',
        imagePaths: const ['สัญญาหน้า 1.jpg', 'สัญญาหน้า 2.jpg'],
        location: 'ตึกสาทร สแควร์ ชั้น 14',
        remindBeforeMinutes: 15,
        reminderAt: roundedHalfHour(now.add(const Duration(hours: 3))),
        createdAt: now.subtract(const Duration(days: 2)),
        updatedAt: now.subtract(const Duration(hours: 6)),
      ),
      Note(
        id: _uuid.v4(),
        title: 'กินยาวิตามินซีและแคลเซียม',
        content:
            'หลังอาหารเย็น ดื่มน้ำตามอย่างน้อย 1 แก้วใหญ่ อย่าลืมแคลเซียมเม็ดฟู่',
        tag: 'สุขภาพ',
        repeat: ReminderRepeat.daily,
        reminderAt: today
            .subtract(const Duration(days: 5))
            .add(const Duration(hours: 17, minutes: 30)),
        // ทำครบของ 2 วันก่อน (เพื่อให้จุดบนปฏิทินมีสีเสร็จแล้ว)
        reminderDoneLog: [
          today
              .subtract(const Duration(days: 2))
              .add(const Duration(hours: 17, minutes: 40)),
          today
              .subtract(const Duration(days: 1))
              .add(const Duration(hours: 17, minutes: 45)),
        ],
        createdAt: now.subtract(const Duration(days: 5)),
        updatedAt: now.subtract(const Duration(days: 5)),
      ),
      Note(
        id: _uuid.v4(),
        title: 'โทรยืนยันเวลานัดช่างแอร์',
        content:
            'ช่างสมเกียรติ ยืนยันเข้าล้างแอร์ห้องนอนวันเสาร์ 10:00 น. ค่าบริการ 500 บาท',
        tag: 'บ้าน',
        reminderAt: today.add(const Duration(hours: 8, minutes: 30)),
        reminderDone: true,
        reminderDoneLog: [today.add(const Duration(hours: 8, minutes: 35))],
        createdAt: now.subtract(const Duration(days: 1)),
        updatedAt: now.subtract(const Duration(hours: 2)),
      ),
      Note(
        id: _uuid.v4(),
        title: 'ประชุมทีมประจำสัปดาห์',
        content: 'สรุปความคืบหน้างานออกแบบ และวางแผนสปรินต์ถัดไป',
        tag: 'งาน',
        repeat: ReminderRepeat.weekly,
        remindBeforeMinutes: 10,
        reminderAt: today
            .add(const Duration(days: 2))
            .add(const Duration(hours: 9, minutes: 30)),
        createdAt: now.subtract(const Duration(days: 1)),
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
    ];
  }

  List<Note> _seedNotes() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return [
      Note(
        id: _uuid.v4(),
        title: 'ส่งเอกสารเบิกค่ารักษา',
        content: 'ฝ่ายบุคคลชั้น 4 ตรวจสอบใบเสร็จตัวจริง',
        tag: 'งาน',
        isImportant: true,
        hasAttachment: true,
        reminderAt: today.add(const Duration(hours: 14)),
        reminderStatus: 'รอส่งใบรับรองแพทย์',
        createdAt: now.subtract(const Duration(days: 2)),
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
      Note(
        id: _uuid.v4(),
        title: 'ซื้อของเข้าบ้าน',
        content: 'แซลมอน, นม, ไข่ไก่, ผักสลัด',
        tag: 'บ้าน',
        reminderAt: today.add(const Duration(hours: 18, minutes: 30)),
        checklist: const [
          ChecklistItem(text: 'แซลมอน'),
          ChecklistItem(text: 'นม'),
          ChecklistItem(text: 'ไข่ไก่'),
          ChecklistItem(text: 'ผักสลัด'),
        ],
        createdAt: now.subtract(const Duration(days: 1)),
        updatedAt: now.subtract(const Duration(hours: 5)),
      ),
      Note(
        id: _uuid.v4(),
        title: 'รายการซื้อของแต่งห้องนอนใหม่',
        tag: 'บ้าน',
        isPinned: true,
        imagePaths: const ['', '', ''],
        checklist: const [
          ChecklistItem(text: 'พรมปูพื้นขนนุ่ม', isDone: true),
          ChecklistItem(text: 'โคมไฟตั้งโต๊ะสีอบอุ่น', isDone: true),
          ChecklistItem(text: 'กระจกเงาทรงรีขอบไม้'),
          ChecklistItem(text: 'ผ้าม่านกันแสง', isDone: true),
          ChecklistItem(text: 'ชั้นวางหนังสือ'),
        ],
        reminderAt: today.add(const Duration(days: 1, hours: 10)),
        createdAt: now.subtract(const Duration(days: 4)),
        updatedAt: now.subtract(const Duration(hours: 3)),
      ),
      Note(
        id: _uuid.v4(),
        title: 'ไอเดียออกแบบ UI แอปมือถือ',
        content:
            'ปรับโครงสร้างหน้าแรกให้เข้าถึงโน้ตด่วนได้ด้วยมือเดียว เน้นการใช้ gesture และปุ่มลัด',
        tag: 'งาน',
        isImportant: true,
        imagePaths: const ['', ''],
        audioSeconds: 84,
        createdAt: now.subtract(const Duration(days: 3)),
        updatedAt: now.subtract(const Duration(hours: 1)),
      ),
      Note(
        id: _uuid.v4(),
        title: 'ใบเสร็จเปลี่ยนถ่ายน้ำมันเครื่อง',
        content: 'ระยะทาง 45,000 กม. เปลี่ยนน้ำมันสังเคราะห์แท้ 100% + ไส้กรอง',
        tag: 'รถยนต์',
        imagePaths: const [''],
        amount: 2450,
        nextDueDate: DateTime(now.year + 1, 5, 15),
        createdAt: now.subtract(const Duration(days: 6)),
        updatedAt: now.subtract(const Duration(days: 2)),
      ),
      Note(
        id: _uuid.v4(),
        title: 'สูตรกาแฟ Cold Brew',
        content: 'อัตราส่วน 1:8 กาแฟคั่วกลางบดหยาบ แช่ตู้เย็นทิ้งไว้ 16-18 ชม.',
        tag: 'สูตรอาหาร',
        isFavorite: true,
        imagePaths: const [''],
        createdAt: now.subtract(const Duration(days: 10)),
        updatedAt: now.subtract(const Duration(days: 3)),
      ),
    ];
  }
}
