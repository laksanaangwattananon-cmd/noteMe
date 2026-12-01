import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/note.dart';
import '../bloc/home_bloc.dart';
import 'note_card.dart';

/// หัวข้อ "บันทึกทั้งหมด" + ปุ่มสลับ grid/list
class NotesHeader extends StatelessWidget {
  const NotesHeader({super.key, required this.count, required this.viewMode});

  final int count;
  final NoteViewMode viewMode;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Row(
        children: [
          const Text(
            'บันทึกทั้งหมด',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F2F6),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$count รายการ',
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F2F6),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                _ToggleButton(
                  icon: Icons.grid_view_rounded,
                  selected: viewMode == NoteViewMode.grid,
                  onTap: () => context.read<HomeBloc>().add(
                    const HomeViewModeChanged(NoteViewMode.grid),
                  ),
                ),
                _ToggleButton(
                  icon: Icons.view_agenda_outlined,
                  selected: viewMode == NoteViewMode.list,
                  onTap: () => context.read<HomeBloc>().add(
                    const HomeViewModeChanged(NoteViewMode.list),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ToggleButton extends StatelessWidget {
  const _ToggleButton({
    required this.icon,
    required this.selected,
    required this.onTap,
  });
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: 18,
          color: selected ? AppColors.primary : AppColors.textSecondary,
        ),
      ),
    );
  }
}

/// Masonry grid 2 คอลัมน์ (แบ่งการ์ดสลับซ้าย/ขวา) หรือ list 1 คอลัมน์
class NotesGrid extends StatelessWidget {
  const NotesGrid({super.key, required this.notes, required this.viewMode});

  final List<Note> notes;
  final NoteViewMode viewMode;

  @override
  Widget build(BuildContext context) {
    if (notes.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: Text(
            'ไม่พบโน้ต',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
      );
    }

    if (viewMode == NoteViewMode.list) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          children: [
            for (final n in notes) ...[
              NoteCard(key: ValueKey(n.id), note: n),
              const SizedBox(height: 12),
            ],
          ],
        ),
      );
    }

    final left = <Note>[];
    final right = <Note>[];
    for (var i = 0; i < notes.length; i++) {
      (i.isEven ? left : right).add(notes[i]);
    }

    Widget column(List<Note> items) => Expanded(
      child: Column(
        children: [
          for (final n in items) ...[
            NoteCard(key: ValueKey(n.id), note: n),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [column(left), const SizedBox(width: 12), column(right)],
      ),
    );
  }
}
