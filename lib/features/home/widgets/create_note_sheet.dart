import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/thai_date.dart';
import '../bloc/home_bloc.dart';

/// bottom sheet สำหรับสร้างโน้ตใหม่ (บันทึกลง Hive ผ่าน HomeBloc)
class CreateNoteSheet extends StatefulWidget {
  const CreateNoteSheet({super.key});

  static Future<void> show(BuildContext context) {
    final bloc = context.read<HomeBloc>();
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) =>
          BlocProvider.value(value: bloc, child: const CreateNoteSheet()),
    );
  }

  @override
  State<CreateNoteSheet> createState() => _CreateNoteSheetState();
}

class _CreateNoteSheetState extends State<CreateNoteSheet> {
  final _title = TextEditingController();
  final _content = TextEditingController();
  final _tag = TextEditingController();
  final _checklist = TextEditingController();
  DateTime? _reminderAt;

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    _tag.dispose();
    _checklist.dispose();
    super.dispose();
  }

  Future<void> _pickReminder() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 365 * 2)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(now.add(const Duration(hours: 1))),
    );
    if (time == null) return;
    setState(
      () => _reminderAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      ),
    );
  }

  void _save() {
    final title = _title.text.trim();
    if (title.isEmpty) return;
    final tag = _tag.text.trim().replaceAll('#', '');
    context.read<HomeBloc>().add(
      HomeNoteCreated(
        title: title,
        content: _content.text.trim(),
        tag: tag.isEmpty ? null : tag,
        checklist: _checklist.text
            .split('\n')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList(),
        reminderAt: _reminderAt,
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    InputDecoration deco(String hint) => InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: const Color(0xFFF6F7FB),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'เขียนโน้ตใหม่',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _title,
              autofocus: true,
              decoration: deco('หัวข้อ'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _content,
              maxLines: 3,
              decoration: deco('รายละเอียด'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _tag,
              decoration: deco('แท็ก เช่น งาน, บ้าน'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _checklist,
              maxLines: 3,
              decoration: deco('เช็กลิสต์ (บรรทัดละ 1 รายการ)'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _pickReminder,
              icon: const Icon(Icons.alarm),
              label: Text(
                _reminderAt == null
                    ? 'ตั้งเวลาเตือนความจำ'
                    : ThaiDate.relativeDayTime(_reminderAt!),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: _save,
              child: const Text('บันทึก'),
            ),
          ],
        ),
      ),
    );
  }
}
