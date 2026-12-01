import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/media_item.dart';
import '../../home/bloc/home_bloc.dart' show NoteViewMode;
import '../../home/widgets/home_header.dart';
import '../../home/widgets/notes_section.dart';
import '../bloc/media_bloc.dart';
import '../widgets/media_search_bar.dart';
import '../widgets/media_tile.dart';

/// หน้าค้นหาและคลังรูปภาพในโน้ต (MediaBloc ถูก provide จาก MainShell)
class MediaView extends StatelessWidget {
  const MediaView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const HomeTopBar(subtitle: 'Media'),
            Expanded(
              child: ColoredBox(
                color: AppColors.background,
                child: BlocBuilder<MediaBloc, MediaState>(
                  builder: (context, state) => switch (state.status) {
                    MediaStatus.initial || MediaStatus.loading => const Center(
                      child: CircularProgressIndicator(),
                    ),
                    MediaStatus.failure => Center(
                      child: Text(state.errorMessage ?? 'เกิดข้อผิดพลาด'),
                    ),
                    MediaStatus.success => _MediaContent(state: state),
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MediaContent extends StatelessWidget {
  const _MediaContent({required this.state});

  final MediaState state;

  @override
  Widget build(BuildContext context) {
    final isMedia = state.mode == MediaMode.media;
    final groups = isMedia ? state.groups : const <MediaGroup>[];
    final notes = isMedia ? null : state.visibleNotes;

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          sliver: SliverList.list(
            children: [
              const MediaSearchBar(),
              if (state.hasDateRange) ...[
                const SizedBox(height: 8),
                DateRangeChip(from: state.from, to: state.to),
              ],
              const SizedBox(height: 14),
            ],
          ),
        ),
        SliverToBoxAdapter(child: _CategoryChips(state: state)),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          sliver: SliverList.list(
            children: [
              _ModeToggle(mode: state.mode),
              const SizedBox(height: 14),
              if (isMedia && !state.isFiltering) ...[
                _VaultCard(count: state.allItems.length),
                const SizedBox(height: 18),
              ],
            ],
          ),
        ),
        if (isMedia) ...[
          if (groups.isEmpty)
            const SliverToBoxAdapter(child: _EmptyResult(media: true)),
          for (final g in groups) ...[
            SliverToBoxAdapter(child: _GroupHeader(group: g)),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemCount: g.items.length,
                itemBuilder: (_, i) =>
                    MediaTile(key: ValueKey(g.items[i].id), item: g.items[i]),
              ),
            ),
          ],
        ] else
          SliverToBoxAdapter(
            child: notes!.isEmpty
                ? const _EmptyResult(media: false)
                : Padding(
                    padding: const EdgeInsets.only(top: 4),
                    // ใช้ grid เดียวกับหน้าโน้ต (padding แนวนอนอยู่ใน NotesGrid แล้ว)
                    child: NotesGrid(notes: notes, viewMode: NoteViewMode.grid),
                  ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}

class _CategoryChips extends StatelessWidget {
  const _CategoryChips({required this.state});

  final MediaState state;

  @override
  Widget build(BuildContext context) {
    final searched = state.searchedItems;
    final chips = <(MediaCategory, IconData?, String, int)>[
      (
        const AllMediaCategory(),
        Icons.photo_library_outlined,
        'รูปภาพทั้งหมด',
        searched.length,
      ),
      (
        const DocumentMediaCategory(),
        Icons.receipt_long_outlined,
        'เอกสาร/ใบเสร็จ',
        searched.where((m) => m.isDocument).length,
      ),
      for (final t in state.tagCounts(searched))
        (TagMediaCategory(t.key), null, '#${t.key}', t.value),
    ];

    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: chips.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final (category, icon, label, count) = chips[i];
          final selected = category == state.category;
          final fg = selected ? Colors.white : AppColors.textPrimary;
          return Material(
            color: selected ? AppColors.primary : const Color(0xFFF1F2F6),
            shape: const StadiumBorder(),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: () =>
                  context.read<MediaBloc>().add(MediaCategoryChanged(category)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 16, color: fg),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      '$label ($count)',
                      style: TextStyle(
                        color: fg,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ModeToggle extends StatelessWidget {
  const _ModeToggle({required this.mode});

  final MediaMode mode;

  @override
  Widget build(BuildContext context) {
    Widget option(MediaMode m, IconData icon, String label) {
      final selected = m == mode;
      return Expanded(
        child: Semantics(
          selected: selected,
          button: true,
          child: GestureDetector(
            onTap: () => context.read<MediaBloc>().add(MediaModeChanged(m)),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 38,
              decoration: BoxDecoration(
                color: selected ? AppColors.surface : Colors.transparent,
                borderRadius: BorderRadius.circular(19),
                boxShadow: selected
                    ? const [
                        BoxShadow(
                          color: Color(0x14000000),
                          blurRadius: 6,
                          offset: Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 18,
                    color: selected
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? AppColors.primary
                          : AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEDEEF3),
        borderRadius: BorderRadius.circular(23),
      ),
      child: Row(
        children: [
          option(MediaMode.media, Icons.grid_view_rounded, 'คลังรูปภาพที่แนบ'),
          option(MediaMode.notes, Icons.view_agenda_outlined, 'โน้ตทั้งหมด'),
        ],
      ),
    );
  }
}

class _VaultCard extends StatelessWidget {
  const _VaultCard({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: AppColors.primarySoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.auto_awesome,
              color: AppColors.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'SMART MEDIA VAULT',
                  style: TextStyle(
                    fontSize: 11.5,
                    letterSpacing: 0.4,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'บันทึกแล้ว $count รูป • ค้นหาจากชื่อรูป แท็ก และเนื้อหาโน้ต',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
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

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.group});

  final MediaGroup group;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: group.isCurrent
                  ? AppColors.primary
                  : const Color(0xFFC7CAD6),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            group.title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              group.subtitle ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Text(
            '${group.items.length} รูป',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: group.isCurrent
                  ? AppColors.primary
                  : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyResult extends StatelessWidget {
  const _EmptyResult({required this.media});

  final bool media;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      child: Column(
        children: [
          Icon(
            media ? Icons.image_search : Icons.search_off,
            size: 48,
            color: AppColors.textSecondary,
          ),
          const SizedBox(height: 10),
          Text(
            media ? 'ไม่พบรูปที่ตรงกับการค้นหา' : 'ไม่พบโน้ตที่ตรงกับการค้นหา',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            'ลองคำอื่น พิมพ์ #แท็ก หรือล้างช่วงวันที่',
            style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
