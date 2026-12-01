import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/thai_date.dart';
import '../../../data/models/note.dart';
import '../../../data/models/reminder_occurrence.dart';
import '../bloc/reminders_bloc.dart';

/// bottom sheet เพิ่มการเตือนความจำใหม่ (ค่าเริ่มต้น = วันที่เลือกอยู่ในปฏิทิน)
class CreateReminderSheet extends StatefulWidget {
  const CreateReminderSheet({super.key, required this.initialAt});

  final DateTime initialAt;

  static Future<void> show(BuildContext context) {
    final bloc = context.read<RemindersBloc>();
    final s = bloc.state;
    // วันนี้ → ชั่วโมงถัดไป, วันอื่น → 09:00 น.
    final initialAt = s.isTodaySelected
        ? DateTime(s.now.year, s.now.month, s.now.day, s.now.hour + 1)
        : s.selectedDay.add(const Duration(hours: 9));
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => BlocProvider.value(
        value: bloc,
        child: CreateReminderSheet(initialAt: initialAt),
      ),
    );
  }

  @override
  State<CreateReminderSheet> createState() => _CreateReminderSheetState();
}

class _CreateReminderSheetState extends State<CreateReminderSheet> {
  final _title = TextEditingController();
  final _content = TextEditingController();
  final _location = TextEditingController();
  final _tag = TextEditingController();
  late DateTime _at = widget.initialAt;
  ReminderRepeat _repeat = ReminderRepeat.none;
  int? _before;

  static const _beforeOptions = <int?>[null, 5, 15, 30, 60];

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    _location.dispose();
    _tag.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _at,
      firstDate: dateOnly(now).subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 365 * 3)),
    );
    if (d == null) return;
    setState(
      () => _at = DateTime(d.year, d.month, d.day, _at.hour, _at.minute),
    );
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_at),
    );
    if (t == null) return;
    setState(
      () => _at = DateTime(_at.year, _at.month, _at.day, t.hour, t.minute),
    );
  }

  void _save() {
    final title = _title.text.trim();
    if (title.isEmpty) return;
    String? orNull(TextEditingController c) {
      final v = c.text.trim().replaceAll('#', '');
      return v.isEmpty ? null : v;
    }

    context.read<RemindersBloc>().add(
      ReminderCreated(
        title: title,
        at: _at,
        content: _content.text.trim(),
        location: orNull(_location),
        tag: orNull(_tag),
        repeat: _repeat,
        remindBeforeMinutes: _before,
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    InputDecoration deco(String hint, IconData icon) => InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, size: 20),
      filled: true,
      fillColor: AppColors.background,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );

    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
      ),
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'เพิ่มการเตือนความจำใหม่',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _title,
              autofocus: true,
              textInputAction: TextInputAction.next,
              decoration: deco('ต้องทำอะไร?', Icons.edit_outlined),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _content,
              maxLines: 2,
              decoration: deco('รายละเอียด (ไม่บังคับ)', Icons.notes),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _location,
                    decoration: deco('สถานที่', Icons.location_on_outlined),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _tag,
                    decoration: deco('แท็ก', Icons.tag),
                  ),
                ),
              ],
            ),
            label('วันและเวลา'),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.event, size: 18),
                    label: Text(ThaiDate.relativeDay(_at)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickTime,
                    icon: const Icon(Icons.schedule, size: 18),
                    label: Text(ThaiDate.time(_at)),
                  ),
                ),
              ],
            ),
            label('เตือนซ้ำ'),
            Wrap(
              spacing: 8,
              children: [
                for (final (r, text) in const [
                  (ReminderRepeat.none, 'ไม่ซ้ำ'),
                  (ReminderRepeat.daily, 'ทุกวัน'),
                  (ReminderRepeat.weekly, 'ทุกสัปดาห์'),
                ])
                  ChoiceChip(
                    label: Text(text),
                    selected: _repeat == r,
                    onSelected: (_) => setState(() => _repeat = r),
                  ),
              ],
            ),
            label('แจ้งเตือนล่วงหน้า'),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final m in _beforeOptions)
                  ChoiceChip(
                    label: Text(
                      m == null
                          ? 'ตรงเวลา'
                          : ThaiDate.span(Duration(minutes: m)),
                    ),
                    selected: _before == m,
                    onSelected: (_) => setState(() => _before = m),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: const StadiumBorder(),
              ),
              onPressed: _title.text.trim().isEmpty ? null : _save,
              child: const Text(
                'บันทึกการเตือน',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
