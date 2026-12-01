import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/thai_date.dart';
import '../../../data/models/note.dart';
import '../../../data/models/reminder_occurrence.dart';
import '../bloc/reminders_bloc.dart';

const _snoozeDefault = Duration(hours: 1);

/// การ์ดเตือนความจำ 1 รอบ: ปัดซ้าย = เลื่อน 1 ชม., ปัดขวา = ลบการเตือน
class ReminderTimelineCard extends StatelessWidget {
  const ReminderTimelineCard({
    super.key,
    required this.occurrence,
    required this.now,
  });

  final ReminderOccurrence occurrence;
  final DateTime now;

  Note get _note => occurrence.note;

  // ---------- actions (ใช้ร่วมกันระหว่างปุ่ม / เมนู / swipe) ----------

  static void toggleDone(BuildContext context, ReminderOccurrence o) {
    context.read<RemindersBloc>().add(
      ReminderDoneToggled(o.note.id, dateOnly(o.at)),
    );
  }

  static void snooze(
    BuildContext context,
    ReminderOccurrence o,
    Duration by,
    DateTime now,
  ) {
    context.read<RemindersBloc>().add(ReminderSnoozed(o.note.id, o.at, by));
    final from = o.at.isBefore(now) ? now : o.at;
    final target = from.add(by);
    _toast(
      context,
      'เลื่อนเตือนไป ${ThaiDate.relativeDay(target, now: now)} ${ThaiDate.time(target)}',
    );
  }

  static void remove(BuildContext context, Note note) {
    final bloc = context.read<RemindersBloc>()..add(ReminderRemoved(note.id));
    _toast(
      context,
      'ลบการเตือน "${note.title}" แล้ว',
      action: SnackBarAction(
        label: 'เลิกทำ',
        onPressed: () => bloc.add(ReminderRestored(note)),
      ),
    );
  }

  static void _toast(
    BuildContext context,
    String message, {
    SnackBarAction? action,
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: action,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final o = occurrence;
    final showActions = !o.isDone && (o.isOverdue(now) || o.isDueSoon(now));

    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 16),
      decoration: BoxDecoration(
        color: o.isDone ? const Color(0xFFF4F5F7) : AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: o.isDone
            ? null
            : const [
                BoxShadow(
                  color: Color(0x0D000000),
                  blurRadius: 12,
                  offset: Offset(0, 3),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _StatusRow(occurrence: o, now: now),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: _TitleBlock(occurrence: o),
          ),
          if (_note.imagePaths.isNotEmpty && !o.isDone) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.only(left: 34, right: 8),
              child: _note.imagePaths.length == 1
                  ? _AttachmentChip(path: _note.imagePaths.first)
                  : _ImageStrip(paths: _note.imagePaths),
            ),
          ],
          if (_note.location != null && !o.isDone) ...[
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(left: 34, right: 8),
              child: _LocationRow(occurrence: o),
            ),
          ],
          if (_note.tag != null && !o.isDone && !showActions) ...[
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(left: 34),
              child: _TagChip(tag: _note.tag!),
            ),
          ],
          if (showActions) ...[
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => toggleDone(context, o),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        minimumSize: const Size.fromHeight(42),
                        shape: const StadiumBorder(),
                      ),
                      icon: const Icon(Icons.check, size: 18),
                      label: const Text(
                        'ทำแล้ว',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => snooze(context, o, _snoozeDefault, now),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        backgroundColor: const Color(0xFFF1F2F6),
                        side: BorderSide.none,
                        minimumSize: const Size.fromHeight(42),
                        shape: const StadiumBorder(),
                      ),
                      icon: const Icon(Icons.snooze, size: 18),
                      label: const Text(
                        'เลื่อน 1 ชม.',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );

    return Dismissible(
      key: ValueKey('${_note.id}@${o.at.toIso8601String()}'),
      direction: o.isDone
          ? DismissDirection.startToEnd
          : DismissDirection.horizontal,
      background: const _SwipeBackground(
        alignment: Alignment.centerLeft,
        color: AppColors.urgent,
        icon: Icons.delete_outline,
        label: 'ลบการเตือน',
      ),
      secondaryBackground: const _SwipeBackground(
        alignment: Alignment.centerRight,
        color: AppColors.primary,
        icon: Icons.snooze,
        label: 'เลื่อน 1 ชม.',
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.endToStart) {
          snooze(context, o, _snoozeDefault, now);
          return false; // การ์ดยังอยู่ แค่เวลาเปลี่ยน
        }
        return true;
      },
      onDismissed: (_) => remove(context, _note),
      child: card,
    );
  }
}

// ---------------- status chip + time + menu ----------------

class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.occurrence, required this.now});

  final ReminderOccurrence occurrence;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final o = occurrence;
    final note = o.note;
    final time = ThaiDate.time(o.at);

    final (IconData icon, String label, Color fg, Color bg) chip;
    final String timeText;
    final Color timeColor;

    if (o.isDone) {
      chip = (
        Icons.check_circle_outline,
        'เสร็จสิ้นแล้ว',
        Colors.white,
        const Color(0xFF3F7D5C),
      );
      timeText = o.doneAt == null
          ? time
          : '$time (เสร็จเมื่อ ${ThaiDate.time(o.doneAt!)})';
      timeColor = AppColors.textSecondary;
    } else if (o.isOverdue(now)) {
      chip = (
        Icons.priority_high_rounded,
        'เลยเวลากำหนด',
        AppColors.urgent,
        AppColors.urgentSoft,
      );
      timeText = '$time (เลยมา ${ThaiDate.span(now.difference(o.at))})';
      timeColor = AppColors.urgent;
    } else if (note.repeat != ReminderRepeat.none) {
      chip = (
        Icons.sync,
        note.repeat == ReminderRepeat.daily
            ? 'เตือนซ้ำทุกวัน'
            : 'เตือนซ้ำทุกสัปดาห์',
        AppColors.primary,
        AppColors.primarySoft,
      );
      timeText = time;
      timeColor = AppColors.textSecondary;
    } else if (note.remindBeforeMinutes != null) {
      chip = (
        Icons.alarm,
        'ล่วงหน้า ${ThaiDate.span(Duration(minutes: note.remindBeforeMinutes!))}',
        AppColors.primary,
        AppColors.primarySoft,
      );
      timeText = '$time ${ThaiDate.relativeDay(o.at, now: now)}';
      timeColor = AppColors.primary;
    } else {
      chip = (
        Icons.schedule,
        'อีก ${ThaiDate.span(o.at.difference(now))}',
        AppColors.textPrimary,
        const Color(0xFFF1F2F6),
      );
      timeText = '$time ${ThaiDate.relativeDay(o.at, now: now)}';
      timeColor = AppColors.textSecondary;
    }

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: chip.$4,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(chip.$1, size: 13, color: chip.$3),
              const SizedBox(width: 4),
              Text(
                chip.$2,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: chip.$3,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            timeText,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: timeColor,
            ),
          ),
        ),
        _CardMenu(occurrence: o, now: now),
      ],
    );
  }
}

class _CardMenu extends StatelessWidget {
  const _CardMenu({required this.occurrence, required this.now});

  final ReminderOccurrence occurrence;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final o = occurrence;
    return SizedBox(
      width: 32,
      height: 28,
      child: PopupMenuButton<String>(
        padding: EdgeInsets.zero,
        tooltip: 'ตัวเลือก',
        icon: const Icon(
          Icons.more_vert,
          size: 20,
          color: AppColors.textSecondary,
        ),
        onSelected: (v) => switch (v) {
          'done' => ReminderTimelineCard.toggleDone(context, o),
          's15' => ReminderTimelineCard.snooze(
            context,
            o,
            const Duration(minutes: 15),
            now,
          ),
          's60' => ReminderTimelineCard.snooze(context, o, _snoozeDefault, now),
          'tomorrow' => ReminderTimelineCard.snooze(
            context,
            o,
            const Duration(days: 1),
            now,
          ),
          'remove' => ReminderTimelineCard.remove(context, o.note),
          _ => null,
        },
        itemBuilder: (_) => [
          _item(
            'done',
            o.isDone ? Icons.undo : Icons.check,
            o.isDone ? 'ยกเลิก "ทำแล้ว"' : 'ทำแล้ว',
          ),
          if (!o.isDone) ...[
            _item('s15', Icons.snooze, 'เลื่อน 15 นาที'),
            _item('s60', Icons.snooze, 'เลื่อน 1 ชม.'),
            _item('tomorrow', Icons.event_repeat, 'เลื่อนไปพรุ่งนี้'),
          ],
          const PopupMenuDivider(),
          _item('remove', Icons.delete_outline, 'ลบการเตือน'),
        ],
      ),
    );
  }

  PopupMenuItem<String> _item(String value, IconData icon, String label) =>
      PopupMenuItem(
        value: value,
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.textSecondary),
            const SizedBox(width: 10),
            Text(label),
          ],
        ),
      );
}

// ---------------- title + check circle ----------------

class _TitleBlock extends StatelessWidget {
  const _TitleBlock({required this.occurrence});

  final ReminderOccurrence occurrence;

  @override
  Widget build(BuildContext context) {
    final o = occurrence;
    final done = o.isDone;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          checked: done,
          label: done ? 'ยกเลิกทำแล้ว' : 'ทำเครื่องหมายว่าทำแล้ว',
          child: InkResponse(
            radius: 20,
            onTap: () => ReminderTimelineCard.toggleDone(context, o),
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Icon(
                  done ? Icons.check_circle : Icons.circle_outlined,
                  key: ValueKey(done),
                  size: 24,
                  color: done ? const Color(0xFF3F7D5C) : AppColors.border,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                o.note.title,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  height: 1.3,
                  color: done ? AppColors.textSecondary : AppColors.textPrimary,
                  decoration: done ? TextDecoration.lineThrough : null,
                ),
              ),
              if (o.note.content.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  o.note.content,
                  maxLines: done ? 2 : 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: done
                        ? const Color(0xFF9CA3AF)
                        : AppColors.textSecondary,
                    decoration: done ? TextDecoration.lineThrough : null,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------- attachments ----------------

String _fileName(String path) => path.split(RegExp(r'[/\\]')).last;

String _caption(String path) {
  final name = _fileName(path);
  final dot = name.lastIndexOf('.');
  return dot > 0 ? name.substring(0, dot) : name;
}

bool _fileExists(String path) =>
    !kIsWeb && path.contains('/') && File(path).existsSync();

void _previewImage(BuildContext context, String path) {
  showDialog<void>(
    context: context,
    builder: (_) => Dialog(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AspectRatio(aspectRatio: 3 / 4, child: _ImageOrPlaceholder(path)),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              _fileName(path),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ImageOrPlaceholder extends StatelessWidget {
  const _ImageOrPlaceholder(this.path);
  final String path;

  @override
  Widget build(BuildContext context) {
    if (_fileExists(path)) return Image.file(File(path), fit: BoxFit.cover);
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFE9E4DA), Color(0xFFA89C88)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Icon(Icons.description_outlined, size: 36, color: Colors.white),
      ),
    );
  }
}

class _AttachmentChip extends StatelessWidget {
  const _AttachmentChip({required this.path});
  final String path;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Material(
        color: const Color(0xFFF1F2F6),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _previewImage(context, path),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 30,
                    height: 30,
                    child: _ImageOrPlaceholder(path),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    _fileName(path),
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.visibility_outlined,
                  size: 18,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ImageStrip extends StatelessWidget {
  const _ImageStrip({required this.paths});
  final List<String> paths;

  @override
  Widget build(BuildContext context) {
    final shown = paths.take(2).toList();
    final extra = paths.length - shown.length;
    return Row(
      children: [
        for (var i = 0; i < shown.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: GestureDetector(
              onTap: () => _previewImage(context, shown[i]),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AspectRatio(
                  aspectRatio: 1.35,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _ImageOrPlaceholder(shown[i]),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.center,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Color(0x99000000)],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 8,
                        right: 8,
                        bottom: 6,
                        child: Text(
                          _caption(shown[i]),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (extra > 0 && i == shown.length - 1)
                        ColoredBox(
                          color: Colors.black45,
                          child: Center(
                            child: Text(
                              '+$extra',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ---------------- location / tag ----------------

class _LocationRow extends StatelessWidget {
  const _LocationRow({required this.occurrence});
  final ReminderOccurrence occurrence;

  @override
  Widget build(BuildContext context) {
    final note = occurrence.note;
    return Row(
      children: [
        const Icon(
          Icons.location_on_outlined,
          size: 16,
          color: AppColors.primary,
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            note.location!,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
        ),
        TextButton(
          onPressed: () => _ReminderDetailSheet.show(context, occurrence),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            minimumSize: const Size(0, 28),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text(
            'ดูรายละเอียด',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.tag});
  final String tag;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.successSoft,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '#$tag',
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Color(0xFF166534),
        ),
      ),
    );
  }
}

// ---------------- swipe background ----------------

class _SwipeBackground extends StatelessWidget {
  const _SwipeBackground({
    required this.alignment,
    required this.color,
    required this.icon,
    required this.label,
  });

  final Alignment alignment;
  final Color color;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------- detail sheet ----------------

class _ReminderDetailSheet extends StatelessWidget {
  const _ReminderDetailSheet({required this.occurrence});
  final ReminderOccurrence occurrence;

  static Future<void> show(BuildContext context, ReminderOccurrence o) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _ReminderDetailSheet(occurrence: o),
    );
  }

  @override
  Widget build(BuildContext context) {
    final o = occurrence;
    final n = o.note;
    Widget row(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 14))),
        ],
      ),
    );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              n.title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            row(Icons.schedule, ThaiDate.relativeDayTime(o.at)),
            if (n.remindBeforeMinutes != null)
              row(
                Icons.alarm,
                'แจ้งเตือนล่วงหน้า ${ThaiDate.span(Duration(minutes: n.remindBeforeMinutes!))} (${ThaiDate.time(o.alertAt)})',
              ),
            if (n.repeat != ReminderRepeat.none)
              row(
                Icons.sync,
                n.repeat == ReminderRepeat.daily
                    ? 'เตือนซ้ำทุกวัน'
                    : 'เตือนซ้ำทุกสัปดาห์',
              ),
            if (n.location != null)
              row(Icons.location_on_outlined, n.location!),
            if (n.content.isNotEmpty) row(Icons.notes, n.content),
          ],
        ),
      ),
    );
  }
}
