import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/checklist_item.dart';
import '../../../data/models/note.dart';
import '../../../data/repositories/note_repository.dart';

/// เนื้อหาที่แก้ไขได้ในหน้า Editor (1 snapshot = 1 ขั้นของ undo/redo)
class EditorDraft extends Equatable {
  const EditorDraft({
    this.title = '',
    this.content = '',
    this.tag,
    this.colorValue,
    this.checklist = const [],
    this.imagePaths = const [],
    this.imageCaptions = const [],
    this.reminderAt,
    this.repeat = ReminderRepeat.none,
    this.remindBeforeMinutes,
  });

  factory EditorDraft.fromNote(Note n) => EditorDraft(
    title: n.title,
    content: n.content,
    tag: n.tag,
    colorValue: n.colorValue,
    checklist: n.checklist,
    imagePaths: n.imagePaths,
    imageCaptions: n.imageCaptions,
    reminderAt: n.reminderAt,
    repeat: n.repeat,
    remindBeforeMinutes: n.remindBeforeMinutes,
  );

  final String title;
  final String content;
  final String? tag;
  final int? colorValue;
  final List<ChecklistItem> checklist;
  final List<String> imagePaths;

  /// ชื่อรูปที่ตั้งเอง (ตำแหน่งตรงกับ [imagePaths], '' = ใช้ชื่อเริ่มต้น)
  final List<String> imageCaptions;
  final DateTime? reminderAt;
  final ReminderRepeat repeat;
  final int? remindBeforeMinutes;

  bool get isEmpty =>
      title.trim().isEmpty &&
      content.trim().isEmpty &&
      checklist.isEmpty &&
      imagePaths.isEmpty;

  int get checklistDone => checklist.where((c) => c.isDone).length;

  /// [imageCaptions] ที่ยาวเท่ากับ [imagePaths] เสมอ
  List<String> get normalizedCaptions => [
    for (var i = 0; i < imagePaths.length; i++)
      i < imageCaptions.length ? imageCaptions[i] : '',
  ];

  /// จำนวนตัวอักษร (ไม่นับช่องว่าง) — ภาษาไทยไม่เว้นวรรคระหว่างคำ จึงนับเป็นตัวอักษร
  int get characterCount =>
      '$title$content${checklist.map((c) => c.text).join()}'
          .replaceAll(RegExp(r'\s'), '')
          .runes
          .length;

  EditorDraft copyWith({
    String? title,
    String? content,
    String? Function()? tag,
    int? Function()? colorValue,
    List<ChecklistItem>? checklist,
    List<String>? imagePaths,
    List<String>? imageCaptions,
    DateTime? Function()? reminderAt,
    ReminderRepeat? repeat,
    int? Function()? remindBeforeMinutes,
  }) {
    return EditorDraft(
      title: title ?? this.title,
      content: content ?? this.content,
      tag: tag != null ? tag() : this.tag,
      colorValue: colorValue != null ? colorValue() : this.colorValue,
      checklist: checklist ?? this.checklist,
      imagePaths: imagePaths ?? this.imagePaths,
      imageCaptions: imageCaptions ?? this.imageCaptions,
      reminderAt: reminderAt != null ? reminderAt() : this.reminderAt,
      repeat: repeat ?? this.repeat,
      remindBeforeMinutes: remindBeforeMinutes != null
          ? remindBeforeMinutes()
          : this.remindBeforeMinutes,
    );
  }

  @override
  List<Object?> get props => [
    title,
    content,
    tag,
    colorValue,
    checklist,
    imagePaths,
    imageCaptions,
    reminderAt,
    repeat,
    remindBeforeMinutes,
  ];
}

enum SaveStatus { idle, pending, saving, saved }

class NoteEditorState extends Equatable {
  const NoteEditorState({
    required this.draft,
    this.noteId,
    this.canUndo = false,
    this.canRedo = false,
    this.saveStatus = SaveStatus.idle,
    this.lastSavedAt,
  });

  final EditorDraft draft;

  /// null = โน้ตใหม่ที่ยังไม่เคยบันทึก
  final String? noteId;
  final bool canUndo;
  final bool canRedo;
  final SaveStatus saveStatus;
  final DateTime? lastSavedAt;

  bool get isNew => noteId == null;

  NoteEditorState copyWith({
    EditorDraft? draft,
    String? noteId,
    bool? canUndo,
    bool? canRedo,
    SaveStatus? saveStatus,
    DateTime? lastSavedAt,
  }) {
    return NoteEditorState(
      draft: draft ?? this.draft,
      noteId: noteId ?? this.noteId,
      canUndo: canUndo ?? this.canUndo,
      canRedo: canRedo ?? this.canRedo,
      saveStatus: saveStatus ?? this.saveStatus,
      lastSavedAt: lastSavedAt ?? this.lastSavedAt,
    );
  }

  @override
  List<Object?> get props => [
    draft,
    noteId,
    canUndo,
    canRedo,
    saveStatus,
    lastSavedAt,
  ];
}

/// สมองของหน้า Editor: undo/redo + บันทึกอัตโนมัติลง Hive
class NoteEditorCubit extends Cubit<NoteEditorState> {
  NoteEditorCubit({
    required this._repository,
    Note? note,
    EditorDraft? initialDraft,
    DateTime Function()? clock,
    this.autosaveDelay = const Duration(milliseconds: 800),
    this.typingCommitDelay = const Duration(milliseconds: 600),
  }) : _base = note,
       _clock = clock ?? DateTime.now,
       super(
         NoteEditorState(
           draft:
               initialDraft ??
               (note == null
                   ? const EditorDraft()
                   : EditorDraft.fromNote(note)),
           noteId: note?.id,
           lastSavedAt: note?.updatedAt,
         ),
       );

  final NoteRepository _repository;
  final DateTime Function() _clock;
  final Duration autosaveDelay;
  final Duration typingCommitDelay;

  /// โน้ตล่าสุดที่บันทึกแล้ว (ใช้เก็บ field ที่ Editor ไม่ได้แก้ เช่น ปักหมุด)
  Note? _base;

  final _past = <EditorDraft>[];
  final _future = <EditorDraft>[];
  static const _maxHistory = 100;

  /// snapshot ก่อนเริ่มพิมพ์ต่อเนื่อง (รวมการพิมพ์หลายตัวเป็น undo 1 ขั้น)
  EditorDraft? _typingBase;
  Timer? _typingTimer;
  Timer? _autosaveTimer;

  // ---------------- text ----------------

  void titleChanged(String v) => _type(state.draft.copyWith(title: v));

  void contentChanged(String v) => _type(state.draft.copyWith(content: v));

  void _type(EditorDraft next) {
    if (next == state.draft) return;
    _typingBase ??= state.draft;
    _typingTimer?.cancel();
    _typingTimer = Timer(typingCommitDelay, _commitTyping);
    _set(next);
  }

  void _commitTyping() {
    _typingTimer?.cancel();
    final base = _typingBase;
    _typingBase = null;
    if (base == null || base == state.draft) return;
    _pushHistory(base);
    _emitHistoryFlags();
  }

  // ---------------- discrete edits ----------------

  void _apply(EditorDraft next) {
    _commitTyping();
    if (next == state.draft) return;
    _pushHistory(state.draft);
    _set(next);
  }

  void _pushHistory(EditorDraft d) {
    _past.add(d);
    if (_past.length > _maxHistory) _past.removeAt(0);
    _future.clear();
  }

  List<ChecklistItem> get _items => [...state.draft.checklist];

  void toggleItem(int i) {
    final items = _items;
    items[i] = items[i].copyWith(isDone: !items[i].isDone);
    _apply(state.draft.copyWith(checklist: items));
  }

  void addItem(String text) {
    final t = text.trim();
    if (t.isEmpty) return;
    _apply(
      state.draft.copyWith(
        checklist: [
          ..._items,
          ChecklistItem(text: t),
        ],
      ),
    );
  }

  void editItem(int i, String text) {
    final t = text.trim();
    if (t.isEmpty) return removeItem(i);
    final items = _items;
    items[i] = items[i].copyWith(text: t);
    _apply(state.draft.copyWith(checklist: items));
  }

  void removeItem(int i) {
    _apply(state.draft.copyWith(checklist: _items..removeAt(i)));
  }

  /// ย้ายรายการ (newIndex = ตำแหน่งหลังเอาตัวเดิมออกแล้ว ตาม onReorderItem)
  void reorderItems(int oldIndex, int newIndex) {
    final items = _items;
    final item = items.removeAt(oldIndex);
    items.insert(newIndex, item);
    _apply(state.draft.copyWith(checklist: items));
  }

  void addImages(List<String> paths) {
    if (paths.isEmpty) return;
    final d = state.draft;
    _apply(
      d.copyWith(
        imagePaths: [...d.imagePaths, ...paths],
        imageCaptions: [...d.normalizedCaptions, for (final _ in paths) ''],
      ),
    );
  }

  void removeImage(int i) {
    final d = state.draft;
    _apply(
      d.copyWith(
        imagePaths: [...d.imagePaths]..removeAt(i),
        imageCaptions: d.normalizedCaptions..removeAt(i),
      ),
    );
  }

  /// ตั้งชื่อรูปลำดับ [i] (ข้อความว่าง = กลับไปใช้ชื่อเริ่มต้น)
  void renameImage(int i, String name) {
    final d = state.draft;
    if (i < 0 || i >= d.imagePaths.length) return;
    final captions = d.normalizedCaptions;
    captions[i] = name.trim();
    _apply(d.copyWith(imageCaptions: captions));
  }

  void setTag(String? tag) {
    final t = tag?.trim().replaceAll('#', '');
    _apply(
      state.draft.copyWith(tag: () => (t == null || t.isEmpty) ? null : t),
    );
  }

  void setColor(int? colorValue) =>
      _apply(state.draft.copyWith(colorValue: () => colorValue));

  void setReminder(
    DateTime at, {
    ReminderRepeat repeat = ReminderRepeat.none,
    int? remindBeforeMinutes,
  }) {
    _apply(
      state.draft.copyWith(
        reminderAt: () => at,
        repeat: repeat,
        remindBeforeMinutes: () => remindBeforeMinutes,
      ),
    );
  }

  void clearReminder() => _apply(
    state.draft.copyWith(
      reminderAt: () => null,
      repeat: ReminderRepeat.none,
      remindBeforeMinutes: () => null,
    ),
  );

  // ---------------- undo / redo ----------------

  void undo() {
    _commitTyping();
    if (_past.isEmpty) return;
    _future.add(state.draft);
    _set(_past.removeLast());
  }

  void redo() {
    _commitTyping();
    if (_future.isEmpty) return;
    _past.add(state.draft);
    _set(_future.removeLast());
  }

  void _emitHistoryFlags() => emit(
    state.copyWith(
      canUndo: _past.isNotEmpty || _typingBase != null,
      canRedo: _future.isNotEmpty,
    ),
  );

  void _set(EditorDraft d) {
    emit(
      state.copyWith(
        draft: d,
        canUndo: _past.isNotEmpty || _typingBase != null,
        canRedo: _future.isNotEmpty,
        saveStatus: SaveStatus.pending,
      ),
    );
    _autosaveTimer?.cancel();
    _autosaveTimer = Timer(autosaveDelay, save);
  }

  // ---------------- persistence ----------------

  /// บันทึกทันที (ใช้ทั้งปุ่ม "บันทึก" และ autosave) — คืนค่า false ถ้าโน้ตว่าง
  Future<bool> save() async {
    _autosaveTimer?.cancel();
    final d = state.draft;
    if (d.isEmpty) return false;
    if (state.saveStatus == SaveStatus.saved && !state.isNew) return true;

    if (!isClosed) emit(state.copyWith(saveStatus: SaveStatus.saving));
    final now = _clock();
    final base = _base;
    final reminderChanged =
        base == null ||
        base.reminderAt != d.reminderAt ||
        base.repeat != d.repeat;

    final note = Note(
      id: base?.id ?? _repository.newId(),
      title: d.title.trim().isEmpty ? 'โน้ตไม่มีชื่อ' : d.title.trim(),
      content: d.content.trim(),
      tag: d.tag,
      colorValue: d.colorValue,
      checklist: d.checklist,
      imagePaths: d.imagePaths,
      imageCaptions: d.normalizedCaptions,
      hasAttachment: d.imagePaths.isNotEmpty || (base?.hasAttachment ?? false),
      reminderAt: d.reminderAt,
      repeat: d.repeat,
      remindBeforeMinutes: d.remindBeforeMinutes,
      // เปลี่ยนเวลาเตือน = เริ่มรอบใหม่ (ล้างสถานะ "ทำแล้ว")
      reminderDone: reminderChanged ? false : base.reminderDone,
      reminderDoneLog: reminderChanged ? const [] : base.reminderDoneLog,
      reminderStatus: base?.reminderStatus,
      isPinned: base?.isPinned ?? false,
      isImportant: base?.isImportant ?? false,
      isFavorite: base?.isFavorite ?? false,
      audioSeconds: base?.audioSeconds,
      amount: base?.amount,
      nextDueDate: base?.nextDueDate,
      location: base?.location,
      createdAt: base?.createdAt ?? now,
      updatedAt: now,
    );
    await _repository.saveNote(note);
    _base = note;
    if (!isClosed) {
      emit(
        state.copyWith(
          noteId: note.id,
          // ถ้าระหว่างบันทึกมีการแก้ต่อ ให้คงสถานะ pending ไว้
          saveStatus: state.draft == d ? SaveStatus.saved : SaveStatus.pending,
          lastSavedAt: now,
        ),
      );
    }
    return true;
  }

  Future<void> deleteNote() async {
    _autosaveTimer?.cancel();
    _typingTimer?.cancel();
    if (state.noteId != null) await _repository.deleteNote(state.noteId!);
  }

  @override
  Future<void> close() async {
    _typingTimer?.cancel();
    // ออกจากหน้าโดยยังไม่ได้บันทึก → บันทึกให้ก่อนปิด
    if (_autosaveTimer?.isActive ?? false) await save();
    _autosaveTimer?.cancel();
    return super.close();
  }
}
