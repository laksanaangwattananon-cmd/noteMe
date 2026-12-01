import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/thai_date.dart';
import '../../../data/models/note.dart';

const _sheetShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
);

Widget _sheetTitle(String text) => Padding(
  padding: const EdgeInsets.only(bottom: 12),
  child: Text(
    text,
    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
  ),
);

/// กล้องใช้ได้เฉพาะมือถือ (เดสก์ท็อปมีแค่เลือกไฟล์)
bool get cameraSupported =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

// ---------------- photo source ----------------

abstract final class PhotoSourceSheet {
  /// คืน null ถ้าผู้ใช้ปิด sheet
  static Future<ImageSource?> show(BuildContext context) {
    if (!cameraSupported) return Future.value(ImageSource.gallery);
    return showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: _sheetShape,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(
                Icons.photo_camera_outlined,
                color: AppColors.primary,
              ),
              title: const Text('ถ่ายภาพ'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(
                Icons.photo_library_outlined,
                color: AppColors.primary,
              ),
              title: const Text('เลือกจากคลังรูปภาพ'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

// ---------------- reminder ----------------

class ReminderSettings {
  const ReminderSettings({
    required this.at,
    this.repeat = ReminderRepeat.none,
    this.remindBeforeMinutes,
  });

  final DateTime at;
  final ReminderRepeat repeat;
  final int? remindBeforeMinutes;
}

/// ผลลัพธ์: ReminderSettings = ตั้งใหม่, [ReminderSheet.cleared] = ลบการเตือน, null = ยกเลิก
class ReminderSheet extends StatefulWidget {
  const ReminderSheet({
    super.key,
    required this.initial,
    required this.hasReminder,
  });

  final ReminderSettings initial;
  final bool hasReminder;

  static const cleared = Object();

  static Future<Object?> show(
    BuildContext context, {
    DateTime? at,
    ReminderRepeat repeat = ReminderRepeat.none,
    int? remindBeforeMinutes,
  }) {
    final now = DateTime.now();
    final initial = ReminderSettings(
      at: at ?? DateTime(now.year, now.month, now.day, now.hour + 1),
      repeat: repeat,
      remindBeforeMinutes: remindBeforeMinutes,
    );
    return showModalBottomSheet<Object>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: _sheetShape,
      builder: (_) => ReminderSheet(initial: initial, hasReminder: at != null),
    );
  }

  @override
  State<ReminderSheet> createState() => _ReminderSheetState();
}

class _ReminderSheetState extends State<ReminderSheet> {
  late DateTime _at = widget.initial.at;
  late ReminderRepeat _repeat = widget.initial.repeat;
  late int? _before = widget.initial.remindBeforeMinutes;

  static const _beforeOptions = <int?>[null, 5, 15, 30, 60];

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _at,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
    );
    if (d != null) {
      setState(
        () => _at = DateTime(d.year, d.month, d.day, _at.hour, _at.minute),
      );
    }
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_at),
    );
    if (t != null) {
      setState(
        () => _at = DateTime(_at.year, _at.month, _at.day, t.hour, t.minute),
      );
    }
  }

  void _quick(Duration fromNow) {
    final t = DateTime.now().add(fromNow);
    setState(() => _at = DateTime(t.year, t.month, t.day, t.hour, t.minute));
  }

  void _tomorrowMorning() {
    final n = DateTime.now();
    setState(() => _at = DateTime(n.year, n.month, n.day + 1, 9));
  }

  @override
  Widget build(BuildContext context) {
    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
      ),
    );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetTitle('ตั้งการแจ้งเตือน'),
            Wrap(
              spacing: 8,
              children: [
                ActionChip(
                  label: const Text('อีก 1 ชม.'),
                  onPressed: () => _quick(const Duration(hours: 1)),
                ),
                ActionChip(
                  label: const Text('อีก 3 ชม.'),
                  onPressed: () => _quick(const Duration(hours: 3)),
                ),
                ActionChip(
                  label: const Text('พรุ่งนี้ 09:00'),
                  onPressed: _tomorrowMorning,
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
            Row(
              children: [
                if (widget.hasReminder) ...[
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.urgent,
                    ),
                    onPressed: () =>
                        Navigator.pop(context, ReminderSheet.cleared),
                    icon: const Icon(Icons.notifications_off_outlined),
                    label: const Text('ลบการเตือน'),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: () => Navigator.pop(
                      context,
                      ReminderSettings(
                        at: _at,
                        repeat: _repeat,
                        remindBeforeMinutes: _before,
                      ),
                    ),
                    child: const Text(
                      'ตั้งเตือน',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------- tag ----------------

/// ผลลัพธ์: แท็กที่เลือก, '' = ไม่มีแท็ก, null = ยกเลิก
abstract final class TagSheet {
  static Future<String?> show(
    BuildContext context, {
    required List<String> tags,
    String? current,
  }) {
    final controller = TextEditingController();
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: _sheetShape,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          MediaQuery.viewInsetsOf(ctx).bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetTitle('เลือกแท็ก'),
            TextField(
              controller: controller,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                hintText: 'สร้างแท็กใหม่ เช่น จัดงานเลี้ยง',
                prefixIcon: const Icon(Icons.tag),
                filled: true,
                fillColor: AppColors.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onSubmitted: (v) {
                if (v.trim().isNotEmpty) Navigator.pop(ctx, v.trim());
              },
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                ChoiceChip(
                  label: const Text('ไม่มีแท็ก'),
                  selected: current == null,
                  onSelected: (_) => Navigator.pop(ctx, ''),
                ),
                for (final t in tags)
                  ChoiceChip(
                    label: Text('#$t'),
                    selected: current == t,
                    onSelected: (_) => Navigator.pop(ctx, t),
                  ),
              ],
            ),
          ],
        ),
      ),
    ).whenComplete(controller.dispose);
  }
}

// ---------------- color ----------------

/// ผลลัพธ์: ARGB ของสี, -1 = สีปกติ, null = ยกเลิก
abstract final class TagColorSheet {
  static Future<int?> show(BuildContext context, {int? current}) {
    return showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: _sheetShape,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sheetTitle('สีกำกับแท็ก'),
              Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  _Swatch(
                    color: null,
                    selected: current == null,
                    onTap: () => Navigator.pop(ctx, -1),
                  ),
                  for (final c in AppColors.tagPalette)
                    _Swatch(
                      color: c,
                      selected: current == c.toARGB32(),
                      onTap: () => Navigator.pop(ctx, c.toARGB32()),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color? color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: color == null ? 'สีปกติ' : 'สี',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: color ?? const Color(0xFFF1F2F6),
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? AppColors.textPrimary : Colors.transparent,
              width: 3,
            ),
          ),
          child: color == null
              ? const Icon(
                  Icons.format_color_reset_outlined,
                  color: AppColors.textSecondary,
                )
              : selected
              ? const Icon(Icons.check, color: Colors.white)
              : null,
        ),
      ),
    );
  }
}
