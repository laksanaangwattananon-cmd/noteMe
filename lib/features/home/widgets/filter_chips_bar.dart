import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../bloc/home_bloc.dart';

class FilterChipsBar extends StatelessWidget {
  const FilterChipsBar({super.key, required this.state});

  final HomeState state;

  @override
  Widget build(BuildContext context) {
    final chips = <_ChipData>[
      _ChipData(
        label: 'ทั้งหมด',
        count: state.notes.length,
        filter: const AllNotesFilter(),
      ),
      _ChipData(
        label: 'สำคัญ/ปักหมุด',
        count: state.importantCount,
        icon: Icons.push_pin,
        filter: const ImportantNotesFilter(),
      ),
      for (final t in state.tagCounts)
        _ChipData(
          label: '#${t.key}',
          count: t.value,
          filter: TagNotesFilter(t.key),
        ),
    ];

    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: chips.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final c = chips[i];
          final selected = c.filter == state.filter;
          return _FilterPill(
            data: c,
            selected: selected,
            onTap: () =>
                context.read<HomeBloc>().add(HomeFilterChanged(c.filter)),
          );
        },
      ),
    );
  }
}

class _ChipData {
  const _ChipData({
    required this.label,
    required this.count,
    required this.filter,
    this.icon,
  });
  final String label;
  final int count;
  final NoteFilter filter;
  final IconData? icon;
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.data,
    required this.selected,
    required this.onTap,
  });

  final _ChipData data;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : AppColors.textPrimary;
    return Material(
      color: selected ? AppColors.primary : const Color(0xFFF1F2F6),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              if (data.icon != null) ...[
                Icon(
                  data.icon,
                  size: 14,
                  color: selected ? fg : AppColors.primary,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                data.label,
                style: TextStyle(
                  color: fg,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.25)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${data.count}',
                  style: TextStyle(
                    color: fg,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
