import 'package:equatable/equatable.dart';
import 'package:hive/hive.dart';

import 'checklist_item.dart';

/// รูปแบบการเตือนซ้ำ
enum ReminderRepeat { none, daily, weekly }

class Note extends Equatable {
  const Note({
    required this.id,
    required this.title,
    this.content = '',
    this.tag,
    this.isPinned = false,
    this.isImportant = false,
    this.isFavorite = false,
    this.imagePaths = const [],
    this.imageCaptions = const [],
    this.checklist = const [],
    this.reminderAt,
    this.reminderStatus,
    this.reminderDone = false,
    this.hasAttachment = false,
    this.audioSeconds,
    this.amount,
    this.nextDueDate,
    this.repeat = ReminderRepeat.none,
    this.remindBeforeMinutes,
    this.location,
    this.reminderDoneLog = const [],
    this.colorValue,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String content;

  /// แท็กหลักของโน้ต เช่น "งาน", "บ้าน" (เก็บแบบไม่มี #)
  final String? tag;
  final bool isPinned;
  final bool isImportant;
  final bool isFavorite;

  /// path ของรูปในเครื่อง (ถ้าไฟล์ไม่มีอยู่จะแสดง placeholder)
  final List<String> imagePaths;

  /// ชื่อรูปที่ผู้ใช้ตั้งเอง (ตำแหน่งตรงกับ [imagePaths], '' = ยังไม่ตั้งชื่อ)
  final List<String> imageCaptions;
  final List<ChecklistItem> checklist;

  final DateTime? reminderAt;

  /// ข้อความสถานะใต้การ์ดเตือนความจำ เช่น "รอส่งใบรับรองแพทย์"
  final String? reminderStatus;
  final bool reminderDone;
  final bool hasAttachment;

  /// ความยาวไฟล์เสียงสรุป (วินาที)
  final int? audioSeconds;

  /// ยอดเงิน (บาท) เช่น ใบเสร็จ
  final double? amount;

  /// วันครบกำหนดรอบถัดไป เช่น เปลี่ยนถ่ายน้ำมันเครื่อง
  final DateTime? nextDueDate;

  /// เตือนซ้ำทุกวัน/ทุกสัปดาห์ (นับจากวันของ [reminderAt])
  final ReminderRepeat repeat;

  /// แจ้งเตือนล่วงหน้ากี่นาที (null = ตรงเวลา)
  final int? remindBeforeMinutes;

  /// สถานที่ เช่น "ตึกสาทร สแควร์ ชั้น 14"
  final String? location;

  /// เวลาที่กด "ทำแล้ว" แต่ละรอบ (สำหรับเตือนซ้ำ: 1 รายการต่อวัน)
  final List<DateTime> reminderDoneLog;

  /// สีกำกับแท็ก (ARGB) เลือกจากหน้า Editor, null = สีปกติ
  final int? colorValue;

  final DateTime createdAt;
  final DateTime updatedAt;

  int get checklistDone => checklist.where((e) => e.isDone).length;
  bool get hasChecklist => checklist.isNotEmpty;

  /// ชื่อที่ตั้งเองของรูปลำดับ [i] (null = ยังไม่ได้ตั้ง)
  String? imageCaptionAt(int i) {
    if (i < 0 || i >= imageCaptions.length) return null;
    final c = imageCaptions[i].trim();
    return c.isEmpty ? null : c;
  }

  Note copyWith({
    String? title,
    String? content,
    String? tag,
    bool? isPinned,
    bool? isImportant,
    bool? isFavorite,
    List<String>? imagePaths,
    List<String>? imageCaptions,
    List<ChecklistItem>? checklist,
    DateTime? reminderAt,
    String? reminderStatus,
    bool? reminderDone,
    bool? hasAttachment,
    int? audioSeconds,
    double? amount,
    DateTime? nextDueDate,
    ReminderRepeat? repeat,
    int? remindBeforeMinutes,
    String? location,
    List<DateTime>? reminderDoneLog,
    int? colorValue,
    DateTime? updatedAt,

    /// ลบการเตือนออกจากโน้ต (ตัวโน้ตยังอยู่)
    bool clearReminder = false,
  }) {
    return Note(
      id: id,
      title: title ?? this.title,
      content: content ?? this.content,
      tag: tag ?? this.tag,
      isPinned: isPinned ?? this.isPinned,
      isImportant: isImportant ?? this.isImportant,
      isFavorite: isFavorite ?? this.isFavorite,
      imagePaths: imagePaths ?? this.imagePaths,
      imageCaptions: imageCaptions ?? this.imageCaptions,
      checklist: checklist ?? this.checklist,
      reminderAt: clearReminder ? null : reminderAt ?? this.reminderAt,
      reminderStatus: reminderStatus ?? this.reminderStatus,
      reminderDone: clearReminder ? false : reminderDone ?? this.reminderDone,
      hasAttachment: hasAttachment ?? this.hasAttachment,
      audioSeconds: audioSeconds ?? this.audioSeconds,
      amount: amount ?? this.amount,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      repeat: clearReminder ? ReminderRepeat.none : repeat ?? this.repeat,
      remindBeforeMinutes: clearReminder
          ? null
          : remindBeforeMinutes ?? this.remindBeforeMinutes,
      location: location ?? this.location,
      reminderDoneLog: clearReminder
          ? const []
          : reminderDoneLog ?? this.reminderDoneLog,
      colorValue: colorValue ?? this.colorValue,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [
    id,
    title,
    content,
    tag,
    isPinned,
    isImportant,
    isFavorite,
    imagePaths,
    imageCaptions,
    checklist,
    reminderAt,
    reminderStatus,
    reminderDone,
    hasAttachment,
    audioSeconds,
    amount,
    nextDueDate,
    repeat,
    remindBeforeMinutes,
    location,
    reminderDoneLog,
    colorValue,
    createdAt,
    updatedAt,
  ];
}

/// Hive adapter (typeId: 0) – field index ห้ามเปลี่ยนเมื่อมีข้อมูลจริงแล้ว
/// ถ้าจะเพิ่ม field ให้ใช้ index ใหม่ต่อท้ายเสมอ
class NoteAdapter extends TypeAdapter<Note> {
  @override
  final int typeId = 0;

  @override
  Note read(BinaryReader reader) {
    final count = reader.readByte();
    final f = <int, dynamic>{
      for (var i = 0; i < count; i++) reader.readByte(): reader.read(),
    };
    return Note(
      id: f[0] as String,
      title: f[1] as String,
      content: f[2] as String? ?? '',
      tag: f[3] as String?,
      isPinned: f[4] as bool? ?? false,
      isImportant: f[5] as bool? ?? false,
      isFavorite: f[6] as bool? ?? false,
      imagePaths: (f[7] as List?)?.cast<String>() ?? const [],
      checklist: (f[8] as List?)?.cast<ChecklistItem>() ?? const [],
      reminderAt: f[9] as DateTime?,
      reminderStatus: f[10] as String?,
      reminderDone: f[11] as bool? ?? false,
      hasAttachment: f[12] as bool? ?? false,
      audioSeconds: f[13] as int?,
      amount: f[14] as double?,
      nextDueDate: f[15] as DateTime?,
      createdAt: f[16] as DateTime,
      updatedAt: f[17] as DateTime,
      repeat: ReminderRepeat.values[f[18] as int? ?? 0],
      remindBeforeMinutes: f[19] as int?,
      location: f[20] as String?,
      reminderDoneLog: (f[21] as List?)?.cast<DateTime>() ?? const [],
      colorValue: f[22] as int?,
      imageCaptions: (f[23] as List?)?.cast<String>() ?? const [],
    );
  }

  @override
  void write(BinaryWriter writer, Note obj) {
    writer
      ..writeByte(24)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.content)
      ..writeByte(3)
      ..write(obj.tag)
      ..writeByte(4)
      ..write(obj.isPinned)
      ..writeByte(5)
      ..write(obj.isImportant)
      ..writeByte(6)
      ..write(obj.isFavorite)
      ..writeByte(7)
      ..write(obj.imagePaths)
      ..writeByte(8)
      ..write(obj.checklist)
      ..writeByte(9)
      ..write(obj.reminderAt)
      ..writeByte(10)
      ..write(obj.reminderStatus)
      ..writeByte(11)
      ..write(obj.reminderDone)
      ..writeByte(12)
      ..write(obj.hasAttachment)
      ..writeByte(13)
      ..write(obj.audioSeconds)
      ..writeByte(14)
      ..write(obj.amount)
      ..writeByte(15)
      ..write(obj.nextDueDate)
      ..writeByte(16)
      ..write(obj.createdAt)
      ..writeByte(17)
      ..write(obj.updatedAt)
      ..writeByte(18)
      ..write(obj.repeat.index)
      ..writeByte(19)
      ..write(obj.remindBeforeMinutes)
      ..writeByte(20)
      ..write(obj.location)
      ..writeByte(21)
      ..write(obj.reminderDoneLog)
      ..writeByte(22)
      ..write(obj.colorValue)
      ..writeByte(23)
      ..write(obj.imageCaptions);
  }
}
