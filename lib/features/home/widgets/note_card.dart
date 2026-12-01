import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/attachment_image.dart';
import '../../../core/utils/thai_date.dart';
import '../../../data/models/note.dart';
import '../../editor/view/note_editor_page.dart';
import '../bloc/home_bloc.dart';

class NoteCard extends StatelessWidget {
  const NoteCard({super.key, required this.note});

  final Note note;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => NoteEditorPage.open(context, note: note),
      child: _card(context),
    );
  }

  Widget _card(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(4),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardHeader(note: note),
          if (note.imagePaths.isNotEmpty) ...[
            const SizedBox(height: 8),
            _NoteImage(note: note),
          ],
          const SizedBox(height: 10),
          Text(
            note.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              height: 1.3,
            ),
          ),
          if (note.hasChecklist) ...[
            const SizedBox(height: 6),
            _ChecklistPreview(note: note),
          ] else if (note.content.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              note.content,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
          if (note.audioSeconds != null) ...[
            const SizedBox(height: 8),
            _AudioChip(seconds: note.audioSeconds!),
          ],
          const SizedBox(height: 8),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 8),
          _CardFooter(note: note),
        ],
      ),
    );
  }
}

// ---------------- header (tag + more) ----------------

class _CardHeader extends StatelessWidget {
  const _CardHeader({required this.note});
  final Note note;

  @override
  Widget build(BuildContext context) {
    Widget? badge;
    if (note.isPinned) {
      badge = const _Badge(
        icon: Icons.push_pin,
        label: 'ปักหมุด',
        fg: AppColors.primary,
        bg: AppColors.primarySoft,
      );
    } else if (note.tag != null) {
      final color = note.colorValue == null ? null : Color(note.colorValue!);
      badge = _Badge(
        label: '#${note.tag}',
        fg:
            color ??
            (note.isImportant ? AppColors.primary : AppColors.textPrimary),
        bg:
            color?.withValues(alpha: 0.12) ??
            (note.isImportant
                ? AppColors.primarySoft
                : const Color(0xFFF1F2F6)),
      );
    }

    return Row(
      children: [
        ?badge,
        const Spacer(),
        if (note.audioSeconds != null)
          const Icon(
            Icons.mic_none_rounded,
            size: 16,
            color: AppColors.primary,
          ),
        SizedBox(
          width: 28,
          height: 22,
          child: PopupMenuButton<String>(
            padding: EdgeInsets.zero,
            iconSize: 18,
            icon: const Icon(Icons.more_horiz, color: AppColors.textSecondary),
            onSelected: (v) {
              final bloc = context.read<HomeBloc>();
              if (v == 'pin') bloc.add(HomeNotePinToggled(note.id));
              if (v == 'delete') bloc.add(HomeNoteDeleted(note.id));
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'pin',
                child: Text(note.isPinned ? 'เลิกปักหมุด' : 'ปักหมุด'),
              ),
              const PopupMenuItem(value: 'delete', child: Text('ลบโน้ต')),
            ],
          ),
        ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.label,
    required this.fg,
    required this.bg,
    this.icon,
  });
  final String label;
  final Color fg;
  final Color bg;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------- image ----------------

class _NoteImage extends StatelessWidget {
  const _NoteImage({required this.note});
  final Note note;

  static const _placeholders = <String, (List<Color>, IconData)>{
    'บ้าน': ([Color(0xFFE7D8C9), Color(0xFFB79C84)], Icons.chair_outlined),
    'งาน': (
      [Color(0xFF3B3B58), Color(0xFF8B8BC7)],
      Icons.design_services_outlined,
    ),
    'รถยนต์': (
      [Color(0xFFEDE4D3), Color(0xFF9C8A6B)],
      Icons.receipt_long_outlined,
    ),
    'สูตรอาหาร': (
      [Color(0xFFF3E6D8), Color(0xFF7A4E2D)],
      Icons.local_cafe_outlined,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final image = AttachmentImage.provider(note.imagePaths.first);
    final (colors, icon) =
        _placeholders[note.tag] ??
        (const [Color(0xFFE0E7FF), Color(0xFF818CF8)], Icons.image_outlined);
    final count = note.imagePaths.length;

    return ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: AspectRatio(
        aspectRatio: note.amount != null ? 0.75 : 1.3,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (image != null)
              Image(image: image, fit: BoxFit.cover, gaplessPlayback: true)
            else
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: colors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Icon(
                  icon,
                  size: 48,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
            if (note.amount != null)
              Positioned(
                left: 8,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '฿ ${NumberFormat('#,##0').format(note.amount)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            if (count > 1)
              Positioned(
                right: 6,
                bottom: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.photo_camera_outlined,
                        size: 12,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$count',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ---------------- checklist ----------------

class _ChecklistPreview extends StatelessWidget {
  const _ChecklistPreview({required this.note});
  final Note note;

  @override
  Widget build(BuildContext context) {
    final items = note.checklist.take(3).toList();
    return Column(
      children: [
        for (var i = 0; i < items.length; i++)
          InkWell(
            onTap: () => context.read<HomeBloc>().add(
              HomeChecklistItemToggled(note.id, i),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Icon(
                    items[i].isDone ? Icons.check_circle : Icons.circle,
                    size: 18,
                    color: items[i].isDone
                        ? const Color(0xFF3F7D5C)
                        : const Color(0xFFE5E7EB),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      items[i].text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: items[i].isDone
                            ? FontWeight.w400
                            : FontWeight.w600,
                        color: items[i].isDone
                            ? AppColors.textSecondary
                            : AppColors.textPrimary,
                        decoration: items[i].isDone
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _AudioChip extends StatelessWidget {
  const _AudioChip({required this.seconds});
  final int seconds;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F2F6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.play_circle_outline,
            size: 18,
            color: AppColors.primary,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'สรุปไฟล์เสียง ${ThaiDate.duration(seconds)}',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------- footer ----------------

class _CardFooter extends StatelessWidget {
  const _CardFooter({required this.note});
  final Note note;

  @override
  Widget build(BuildContext context) {
    const meta = TextStyle(fontSize: 11.5, color: AppColors.textSecondary);

    // โน้ต checklist + reminder: แท็ก / x/y เสร็จ / เวลาเตือน
    if (note.hasChecklist) {
      final done = note.checklistDone == note.checklist.length;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (note.tag != null)
                _Badge(
                  label: '#${note.tag}',
                  fg: AppColors.textPrimary,
                  bg: const Color(0xFFF1F2F6),
                ),
              const Spacer(),
              Text(
                '${note.checklistDone}/${note.checklist.length} เสร็จ',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: done ? AppColors.success : const Color(0xFF3F7D5C),
                ),
              ),
            ],
          ),
          if (note.reminderAt != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.event_outlined,
                  size: 14,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 4),
                Text(
                  ThaiDate.relativeDayTime(note.reminderAt!),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ],
      );
    }

    if (note.nextDueDate != null) {
      return Row(
        children: [
          const Icon(Icons.history, size: 14, color: AppColors.textSecondary),
          const SizedBox(width: 4),
          Text(
            'รอบถัดไป ${ThaiDate.dayMonth(note.nextDueDate!)}',
            style: meta.copyWith(color: AppColors.textPrimary),
          ),
        ],
      );
    }

    if (note.isFavorite) {
      return Row(
        children: [
          const Icon(Icons.favorite_border, size: 14, color: AppColors.success),
          const SizedBox(width: 4),
          const Text(
            'สูตรโปรด',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.success,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Spacer(),
          Text(ThaiDate.ago(note.updatedAt), style: meta),
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          child: Text(
            'แก้ไขเมื่อ ${ThaiDate.ago(note.updatedAt)}',
            overflow: TextOverflow.ellipsis,
            style: meta,
          ),
        ),
        const Icon(Icons.sync, size: 14, color: AppColors.textSecondary),
      ],
    );
  }
}
