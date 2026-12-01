import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/thai_date.dart';
import '../../../data/datasources/attachment_storage.dart';
import '../../../data/models/note.dart';
import '../../../data/repositories/note_repository.dart';
import '../cubit/note_editor_cubit.dart';
import '../widgets/editor_checklist_card.dart';
import '../widgets/editor_photo_strip.dart';
import '../widgets/editor_sheets.dart';

/// หน้าเขียน/แก้ไขโน้ต (ใช้ทั้งโน้ตใหม่และโน้ตเดิม) — บันทึกอัตโนมัติลง Hive
class NoteEditorPage extends StatelessWidget {
  const NoteEditorPage({super.key, this.note, this.initialImage});

  /// null = โน้ตใหม่
  final Note? note;
  final int? initialImage;

  static Future<void> open(
    BuildContext context, {
    Note? note,
    int? initialImage,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NoteEditorPage(note: note, initialImage: initialImage),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (ctx) =>
          NoteEditorCubit(repository: ctx.read<NoteRepository>(), note: note),
      child: _EditorView(initialImage: initialImage),
    );
  }
}

class _EditorView extends StatefulWidget {
  const _EditorView({this.initialImage});
  final int? initialImage;

  @override
  State<_EditorView> createState() => _EditorViewState();
}

class _EditorViewState extends State<_EditorView> {
  late final NoteEditorCubit _cubit = context.read<NoteEditorCubit>();
  late final _title = TextEditingController(text: _cubit.state.draft.title);
  late final _content = TextEditingController(text: _cubit.state.draft.content);
  final _picker = ImagePicker();
  /// แสดงการ์ดเช็กลิสต์แม้ยังไม่มีรายการ (หลังกดปุ่มเพิ่มเช็กลิสต์)
  bool _showChecklist = false;

  /// เพิ่มค่าทุกครั้งที่กดปุ่ม เพื่อสั่งการ์ดให้เปิดช่องพิมพ์ + โฟกัส
  int _checklistFocusRequest = 0;

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    super.dispose();
  }

  /// undo/redo เปลี่ยนข้อความ → อัปเดตช่องพิมพ์ให้ตรง
  void _syncControllers(NoteEditorState s) {
    void sync(TextEditingController c, String v) {
      if (c.text == v) return;
      c.value = TextEditingValue(
        text: v,
        selection: TextSelection.collapsed(offset: v.length),
      );
    }

    sync(_title, s.draft.title);
    sync(_content, s.draft.content);
  }

  void _toast(String msg) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );

  Future<void> _addPhotos() async {
    final source = await PhotoSourceSheet.show(context);
    if (source == null) return;
    try {
      final files = source == ImageSource.camera
          ? [
              ?await _picker.pickImage(
                source: ImageSource.camera,
                imageQuality: 85,
                maxWidth: 1600,
              ),
            ]
          : await _picker.pickMultiImage(imageQuality: 85, maxWidth: 1600);
      if (files.isEmpty) return;
      final paths = await const AttachmentStorage().importAll(files);
      _cubit.addImages(paths);
    } catch (e) {
      _toast('เพิ่มรูปไม่สำเร็จ: $e');
    }
  }

  Future<void> _editReminder() async {
    final d = _cubit.state.draft;
    final result = await ReminderSheet.show(
      context,
      at: d.reminderAt,
      repeat: d.repeat,
      remindBeforeMinutes: d.remindBeforeMinutes,
    );
    if (result == ReminderSheet.cleared) {
      _cubit.clearReminder();
    } else if (result is ReminderSettings) {
      _cubit.setReminder(
        result.at,
        repeat: result.repeat,
        remindBeforeMinutes: result.remindBeforeMinutes,
      );
    }
  }

  Future<void> _editTag() async {
    final tags = context.read<NoteRepository>().allTags();
    final current = _cubit.state.draft.tag;
    final result = await TagSheet.show(context, tags: tags, current: current);
    if (result != null) _cubit.setTag(result.isEmpty ? null : result);
  }

  Future<void> _editColor() async {
    final result = await TagColorSheet.show(
      context,
      current: _cubit.state.draft.colorValue,
    );
    if (result != null) _cubit.setColor(result == -1 ? null : result);
  }

  void _addChecklist() {
    setState(() {
      _showChecklist = true;
      _checklistFocusRequest++;
    });
  }

  Future<void> _saveAndClose() async {
    FocusScope.of(context).unfocus();
    final ok = await _cubit.save();
    if (!mounted) return;
    if (!ok) return _toast('ใส่หัวข้อหรือเนื้อหาก่อนบันทึก');
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final isNew = _cubit.state.isNew;
    final ok =
        isNew ||
        await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('ลบโน้ตนี้?'),
                content: const Text(
                  'โน้ต เช็กลิสต์ และการเตือนจะถูกลบออกจากเครื่อง',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('ยกเลิก'),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.urgent,
                    ),
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('ลบ'),
                  ),
                ],
              ),
            ) ==
            true;
    if (!ok || !mounted) return;
    await _cubit.deleteNote();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<NoteEditorCubit, NoteEditorState>(
      listenWhen: (a, b) =>
          a.draft.title != b.draft.title || a.draft.content != b.draft.content,
      listener: (_, s) => _syncControllers(s),
      builder: (context, state) {
        final d = state.draft;
        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                _TopBar(
                  onBack: () => Navigator.maybePop(context),
                  onDelete: _delete,
                  isNew: state.isNew,
                ),
                _ActionRow(
                  state: state,
                  onTag: _editTag,
                  onSave: _saveAndClose,
                ),
                Expanded(
                  child: ListView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.only(bottom: 120),
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                        child: TextField(
                          controller: _title,
                          onChanged: _cubit.titleChanged,
                          autofocus: state.isNew,
                          maxLines: null,
                          textInputAction: TextInputAction.next,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            height: 1.3,
                          ),
                          decoration: const InputDecoration(
                            hintText: 'หัวข้อโน้ต',
                            border: InputBorder.none,
                            isDense: true,
                          ),
                        ),
                      ),
                      _MetaLine(state: state),
                      const SizedBox(height: 18),
                      EditorPhotoStrip(
                        paths: d.imagePaths,
                        captions: d.imageCaptions,
                        title: d.title,
                        tag: d.tag,
                        initialIndex: widget.initialImage,
                        onAdd: _addPhotos,
                        onRemove: _cubit.removeImage,
                        onRename: _cubit.renameImage,
                      ),
                      const SizedBox(height: 18),
                      if (d.checklist.isNotEmpty || _showChecklist) ...[
                        EditorChecklistCard(
                          items: d.checklist,
                          focusRequest: _checklistFocusRequest,
                        ),
                        const SizedBox(height: 14),
                      ],
                      EditorCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  Icons.edit_note,
                                  size: 18,
                                  color: AppColors.primary,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'บันทึกเพิ่มเติม',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            TextField(
                              controller: _content,
                              onChanged: _cubit.contentChanged,
                              maxLines: null,
                              minLines: 4,
                              style: const TextStyle(fontSize: 16, height: 1.6),
                              decoration: const InputDecoration(
                                hintText: 'เขียนรายละเอียด...',
                                border: InputBorder.none,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: _EditorToolbar(
            draft: d,
            onPhoto: _addPhotos,
            onReminder: _editReminder,
            onTag: _editTag,
            onColor: _editColor,
            onChecklist: _addChecklist,
          ),
        );
      },
    );
  }
}

// ---------------- header ----------------

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.onBack,
    required this.onDelete,
    required this.isNew,
  });

  final VoidCallback onBack;
  final VoidCallback onDelete;
  final bool isNew;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
      child: Row(
        children: [
          IconButton(
            tooltip: 'กลับ',
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          ),
          Container(
            width: 22,
            height: 22,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [Color(0xFF6366F1), Color(0xFF4338CA)],
              ),
            ),
            child: const Icon(
              Icons.bubble_chart,
              size: 14,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 10),
          const Text(
            'Editor',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const Spacer(),
          PopupMenuButton<String>(
            tooltip: 'ตัวเลือก',
            icon: const Icon(Icons.more_vert),
            onSelected: (_) => onDelete(),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'delete',
                child: Text(isNew ? 'ทิ้งโน้ตนี้' : 'ลบโน้ต'),
              ),
            ],
          ),
          const CircleAvatar(
            radius: 17,
            backgroundColor: Color(0xFFE0E7FF),
            child: Icon(Icons.person, color: AppColors.primary, size: 20),
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.state,
    required this.onTag,
    required this.onSave,
  });

  final NoteEditorState state;
  final VoidCallback onTag;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<NoteEditorCubit>();
    final d = state.draft;
    final tagColor = d.colorValue == null
        ? AppColors.primary
        : Color(d.colorValue!);

    Widget circle(IconData icon, String tip, VoidCallback? onTap) => IconButton(
      tooltip: tip,
      onPressed: onTap,
      style: IconButton.styleFrom(
        backgroundColor: const Color(0xFFF1F2F6),
        disabledBackgroundColor: const Color(0xFFF6F7FB),
      ),
      icon: Icon(icon, size: 18),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          circle(Icons.undo, 'เลิกทำ', state.canUndo ? cubit.undo : null),
          const SizedBox(width: 4),
          circle(Icons.redo, 'ทำซ้ำ', state.canRedo ? cubit.redo : null),
          Container(
            width: 1,
            height: 24,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            color: AppColors.border,
          ),
          Flexible(
            child: Material(
              color: tagColor.withValues(alpha: 0.12),
              shape: const StadiumBorder(),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: onTag,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.label, size: 16, color: tagColor),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          d.tag == null ? 'เพิ่มแท็ก' : '#${d.tag}',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: tagColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Icon(Icons.expand_more, size: 18, color: tagColor),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: onSave,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            ),
            icon: const Icon(Icons.check, size: 18),
            label: const Text(
              'บันทึก',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaLine extends StatelessWidget {
  const _MetaLine({required this.state});
  final NoteEditorState state;

  @override
  Widget build(BuildContext context) {
    const meta = TextStyle(fontSize: 12, color: AppColors.textSecondary);
    final (IconData icon, Color color, String label) status = switch (state
        .saveStatus) {
      SaveStatus.saving => (
        Icons.cloud_upload_outlined,
        AppColors.textSecondary,
        'กำลังบันทึก...',
      ),
      SaveStatus.pending => (
        Icons.edit_outlined,
        AppColors.amber,
        'มีการแก้ไข',
      ),
      _ => (Icons.cloud_done_outlined, AppColors.success, 'บันทึกอัตโนมัติ'),
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        runSpacing: 4,
        children: [
          Icon(status.$1, size: 16, color: status.$2),
          Text(
            state.lastSavedAt == null
                ? 'โน้ตใหม่'
                : 'แก้ไขล่าสุด ${ThaiDate.relativeDayTime(state.lastSavedAt!)}',
            style: meta,
          ),
          const Text('·', style: meta),
          Text('${state.draft.characterCount} ตัวอักษร', style: meta),
          const Text('·', style: meta),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              status.$3,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------- bottom toolbar ----------------

class _EditorToolbar extends StatelessWidget {
  const _EditorToolbar({
    required this.draft,
    required this.onPhoto,
    required this.onReminder,
    required this.onTag,
    required this.onColor,
    required this.onChecklist,
  });

  final EditorDraft draft;
  final VoidCallback onPhoto;
  final VoidCallback onReminder;
  final VoidCallback onTag;
  final VoidCallback onColor;
  final VoidCallback onChecklist;

  @override
  Widget build(BuildContext context) {
    final at = draft.reminderAt;
    final hasReminder = at != null;
    final reminderLabel = !hasReminder
        ? 'ตั้งเตือน'
        : switch (draft.repeat) {
            ReminderRepeat.daily => 'ทุกวัน ${ThaiDate.time(at)}',
            ReminderRepeat.weekly =>
              'ทุก${ThaiDate.weekdayShort[at.weekday - 1]} ${ThaiDate.time(at)}',
            ReminderRepeat.none => ThaiDate.relativeDayTime(at),
          };
    final colorDot = draft.colorValue == null ? null : Color(draft.colorValue!);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(30),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1A000000),
                blurRadius: 16,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              IconButton(
                tooltip: 'เพิ่มรูปภาพ',
                onPressed: onPhoto,
                icon: const Icon(Icons.add_photo_alternate_outlined),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Material(
                    color: hasReminder
                        ? const Color(0xFF86EFAC)
                        : const Color(0xFFF1F2F6),
                    shape: const StadiumBorder(),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: onReminder,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              hasReminder
                                  ? (draft.repeat == ReminderRepeat.none
                                        ? Icons.alarm
                                        : Icons.repeat)
                                  : Icons.alarm_add_outlined,
                              size: 18,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                reminderLabel,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'แท็ก',
                onPressed: onTag,
                icon: const Icon(Icons.label_outline),
              ),
              IconButton(
                tooltip: 'สีกำกับแท็ก',
                onPressed: onColor,
                icon: Badge(
                  isLabelVisible: colorDot != null,
                  backgroundColor: colorDot,
                  smallSize: 9,
                  child: const Icon(Icons.palette_outlined),
                ),
              ),
              const SizedBox(width: 4),
              IconButton.filled(
                tooltip: 'เพิ่มเช็กลิสต์',
                onPressed: onChecklist,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  fixedSize: const Size(44, 44),
                ),
                icon: const Icon(Icons.add_task, color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
