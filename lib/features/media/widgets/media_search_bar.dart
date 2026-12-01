import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/thai_date.dart';
import '../bloc/media_bloc.dart';

/// ช่องค้นหาด่วน (คีย์เวิร์ด / #แท็ก) + ปุ่มเลือกช่วงวันที่
class MediaSearchBar extends StatefulWidget {
  const MediaSearchBar({super.key});

  @override
  State<MediaSearchBar> createState() => _MediaSearchBarState();
}

class _MediaSearchBarState extends State<MediaSearchBar> {
  final _controller = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String q) {
    setState(() {}); // แสดง/ซ่อนปุ่มล้าง
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 200),
      () => context.read<MediaBloc>().add(MediaQueryChanged(q)),
    );
  }

  void _clear() {
    _debounce?.cancel();
    _controller.clear();
    setState(() {});
    context.read<MediaBloc>().add(const MediaQueryChanged(''));
  }

  Future<void> _pickRange() async {
    final bloc = context.read<MediaBloc>();
    final s = bloc.state;
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(s.now.year - 5),
      lastDate: DateTime(s.now.year + 1, 12, 31),
      initialDateRange: s.from != null && s.to != null
          ? DateTimeRange(start: s.from!, end: s.to!)
          : null,
      helpText: 'เลือกช่วงวันที่',
      saveText: 'ใช้ช่วงนี้',
    );
    if (picked != null) {
      bloc.add(MediaDateRangeChanged(picked.start, picked.end));
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasRange = context.select<MediaBloc, bool>(
      (b) => b.state.hasDateRange,
    );
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F2F6),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          const SizedBox(width: 16),
          const Icon(Icons.search, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _controller,
              onChanged: _onChanged,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'ค้นหาโน้ต, ชื่อรูป, #แท็ก...',
                hintStyle: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                ),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
          if (_controller.text.isNotEmpty)
            IconButton(
              tooltip: 'ล้างคำค้นหา',
              onPressed: _clear,
              icon: const Icon(
                Icons.close,
                size: 20,
                color: AppColors.textSecondary,
              ),
              visualDensity: VisualDensity.compact,
            ),
          IconButton(
            tooltip: 'กรองช่วงวันที่',
            onPressed: _pickRange,
            icon: Icon(
              hasRange ? Icons.event_available : Icons.date_range_outlined,
              color: AppColors.primary,
              size: 22,
            ),
            visualDensity: VisualDensity.compact,
          ),
          const SizedBox(width: 6),
        ],
      ),
    );
  }
}

/// ชิปแสดงช่วงวันที่ที่กำลังกรอง (แตะ ✕ เพื่อล้าง)
class DateRangeChip extends StatelessWidget {
  const DateRangeChip({super.key, required this.from, required this.to});

  final DateTime? from;
  final DateTime? to;

  @override
  Widget build(BuildContext context) {
    final label = switch ((from, to)) {
      (final f?, final t?) =>
        '${ThaiDate.dayMonth(f)} ${f.year} – ${ThaiDate.dayMonth(t)} ${t.year}',
      (final f?, null) => 'ตั้งแต่ ${ThaiDate.dayMonth(f)} ${f.year}',
      (null, final t?) => 'ถึง ${ThaiDate.dayMonth(t)} ${t.year}',
      _ => '',
    };
    return Align(
      alignment: Alignment.centerLeft,
      child: InputChip(
        avatar: const Icon(Icons.event, size: 16, color: AppColors.primary),
        label: Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
        ),
        backgroundColor: AppColors.primarySoft,
        side: BorderSide.none,
        shape: const StadiumBorder(),
        onDeleted: () => context.read<MediaBloc>().add(
          const MediaDateRangeChanged(null, null),
        ),
        deleteButtonTooltipMessage: 'ล้างช่วงวันที่',
      ),
    );
  }
}
