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

  /// id ใหม่สำหรับโน้ตที่สร้างจากหน้า Editor
  String newId() => _uuid.v4();

  Note? findNote(String id) {
    for (final n in _local.getAll()) {
      if (n.id == id) return n;
    }
    return null;
  }

  /// แท็กทั้งหมดที่เคยใช้ เรียงตามความถี่
  List<String> allTags() {
    final count = <String, int>{};
    for (final n in _local.getAll()) {
      if (n.tag case final t? when t.isNotEmpty) count[t] = (count[t] ?? 0) + 1;
    }
    return count.keys.toList()..sort((a, b) => count[b]!.compareTo(count[a]!));
  }

  Future<void> deleteNote(String id) => _local.delete(id);

  /// ลบโน้ตทั้งหมด (ข้อมูลตัวอย่างจะไม่ถูกใส่กลับมาอีก เพราะ seedVersion ยังอยู่)
  Future<void> deleteAllNotes() => _local.clear();

  /// ใส่โน้ตกลับ (ใช้กับปุ่ม "เลิกทำ")
  Future<void> restoreNotes(List<Note> notes) => _local.putAll(notes);

  /// เวอร์ชันข้อมูลตัวอย่างล่าสุด
  /// v2 = ตัวอย่างหน้าเตือนความจำ, v3 = ตัวอย่างคลังรูปภาพ
  static const _latestSeedVersion = 3;

  /// ใส่ข้อมูลตัวอย่างตอนเปิดแอปครั้งแรก และเติมตัวอย่างใหม่ให้เครื่องที่เคยเปิดแล้ว
  Future<void> seedIfNeeded() async {
    final version = _local.seedVersion;
    if (version >= _latestSeedVersion) return;
    final notes = [
      if (_local.isEmpty) ..._seedNotes(),
      if (version < 2) ..._seedReminders(),
      if (version < 3) ..._seedMedia(),
    ];
    await _local.putAll(notes);
    await _local.setSeedVersion(_latestSeedVersion);
  }

  List<Note> _seedMedia() {
    final now = DateTime.now();
    final lastMonth = DateTime(now.year, now.month - 1);
    Note n(
      String title,
      String content,
      String tag,
      List<String> images,
      DateTime at, {
      double? amount,
    }) => Note(
      id: _uuid.v4(),
      title: title,
      content: content,
      tag: tag,
      imagePaths: images,
      hasAttachment: true,
      amount: amount,
      createdAt: at,
      updatedAt: at,
    );

    return [
      n(
        'บิลมื้อค่ำกับทีม',
        'เลี้ยงฉลองปิดโปรเจกต์ หารคนละ 595 บาท',
        'การเงิน',
        ['บิลมื้อค่ำ.jpg'],
        now.subtract(const Duration(hours: 20)),
        amount: 2380,
      ),
      n(
        'คอนเซปต์โลโก้ร้านกาแฟ',
        'สเก็ตช์ไอคอนเมล็ดกาแฟ + ใบไม้ เลือก 2 แบบส่งลูกค้า',
        'ออกแบบ',
        ['คอนเซปต์โลโก้.jpg', 'สเก็ตช์โลโก้ v2.jpg'],
        now.subtract(const Duration(hours: 30)),
      ),
      n(
        'ของแต่งบ้านที่อยากได้',
        'แจกันเซรามิกสีครีม ชั้นวางไม้โอ๊ก',
        'บ้าน',
        ['ของแต่งบ้าน.jpg', 'แจกันเซรามิก.jpg'],
        now.subtract(const Duration(hours: 40)),
      ),
      n(
        'ใบสั่งซื้อ PO อุปกรณ์สำนักงาน',
        'PO-2025-0412 จอ 27 นิ้ว 4 เครื่อง รออนุมัติฝ่ายจัดซื้อ',
        'งาน',
        ['ใบสั่งซื้อ PO.jpg'],
        now.subtract(const Duration(hours: 4)),
        amount: 31960,
      ),
      n(
        'เมล็ดกาแฟคั่วกลาง',
        'ดอยช้าง คั่วกลาง กลิ่นช็อกโกแลต เหมาะกับ cold brew',
        'สูตรอาหาร',
        ['เมล็ดกาแฟ.jpg'],
        now.subtract(const Duration(hours: 6)),
      ),
      n(
        'สปรินต์ไอเดียแคมเปญ Q2',
        'โพสต์อิทจากเวิร์กช็อป จัดกลุ่มเป็น 3 ธีม',
        'ไอเดีย',
        ['สปรินต์ไอเดีย.jpg', 'โพสต์อิทบอร์ด.jpg'],
        now.subtract(const Duration(hours: 10)),
      ),
      n(
        'บัตรจอดรถคอนโด',
        'ช่องจอด B2-114 หมดอายุสิ้นปี',
        'รถยนต์',
        ['บัตรจอดรถ.jpg'],
        lastMonth.add(const Duration(days: 4, hours: 9)),
      ),
      n(
        'นามบัตรคุณภัทรา (Apex Media)',
        'ผู้จัดการฝ่ายการตลาด สนใจแพ็กเกจรายปี',
        'งาน',
        ['นามบัตรคุณภัทรา.jpg'],
        lastMonth.add(const Duration(days: 11, hours: 14)),
      ),
      n(
        'ทริปเที่ยวน่าน',
        'ดอยเสมอดาว ทะเลหมอกสวยมาก วัดภูมินทร์ช่วงเย็นคนน้อย',
        'ท่องเที่ยว',
        ['ทริปเที่ยวน่าน.jpg', 'ดอยเสมอดาว.jpg', 'วัดภูมินทร์.jpg'],
        lastMonth.add(const Duration(days: 20, hours: 8)),
      ),
    ];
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
