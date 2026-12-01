import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/checklist_item.dart';
import '../cubit/note_editor_cubit.dart';

/// การ์ดเช็กลิสต์: ติ๊ก / แตะแก้ข้อความ / ลากจัดลำดับ / ปัดเพื่อลบ / เพิ่มรายการ
class EditorChecklistCard extends StatefulWidget {
  const EditorChecklistCard({
    super.key,
    required this.items,
    this.focusRequest = 0,
  });

  final List<ChecklistItem> items;

  /// ค่าที่เพิ่มขึ้นทุกครั้งที่กดปุ่มเช็กลิสต์ในแถบเครื่องมือ
  /// (> 0 ตอนสร้าง หรือเปลี่ยนค่า = เปิดช่องเพิ่มรายการ + โฟกัส)
  final int focusRequest;

  @override
  State<EditorChecklistCard> createState() => _EditorChecklistCardState();
}

class _EditorChecklistCardState extends State<EditorChecklistCard> {
  final _newItem = TextEditingController();
  final _focus = FocusNode();
  bool _adding = false;

  @override
  void initState() {
    super.initState();
    if (widget.focusRequest > 0) {
      _adding = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focus.requestFocus();
      });
    }
  }

  @override
  void didUpdateWidget(EditorChecklistCard old) {
    super.didUpdateWidget(old);
    if (widget.focusRequest != old.focusRequest) _startAdding();
  }

  @override
  void dispose() {
    _newItem.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _startAdding() {
    if (!_adding) setState(() => _adding = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  void _submit(String text) {
    if (text.trim().isEmpty) {
      setState(() => _adding = false);
      return;
    }
    context.read<NoteEditorCubit>().addItem(text);
    _newItem.clear();
    _focus.requestFocus(); // พิมพ์รายการถัดไปต่อได้เลย
  }

  Future<void> _edit(int i) async {
    final controller = TextEditingController(text: widget.items[i].text);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('แก้ไขรายการ'),
        content: TextField(
          controller: controller,
          autofocus: true,
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('ยกเลิก'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('ตกลง'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null && mounted) {
      context.read<NoteEditorCubit>().editItem(i, result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<NoteEditorCubit>();
    final items = widget.items;
    final done = items.where((c) => c.isDone).length;

    return EditorCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.checklist_rtl, color: AppColors.primary),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'เช็กลิสต์',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
              if (items.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F2F6),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'เสร็จแล้ว $done จาก ${items.length}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          ReorderableListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            itemCount: items.length,
            onReorderItem: cubit.reorderItems,
            proxyDecorator: (child, _, _) => Material(
              color: Colors.transparent,
              elevation: 4,
              borderRadius: BorderRadius.circular(16),
              child: child,
            ),
            itemBuilder: (context, i) => Dismissible(
              key: ValueKey('item-$i-${items[i].text}'),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 16),
                margin: const EdgeInsets.only(bottom: 6),
                decoration: BoxDecoration(
                  color: AppColors.urgent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.delete_outline, color: Colors.white),
              ),
              onDismissed: (_) => cubit.removeItem(i),
              child: _ChecklistRow(
                index: i,
                item: items[i],
                onToggle: () => cubit.toggleItem(i),
                onEdit: () => _edit(i),
              ),
            ),
          ),
          if (_adding)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: [
                  const Icon(
                    Icons.circle_outlined,
                    color: AppColors.border,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _newItem,
                      focusNode: _focus,
                      textInputAction: TextInputAction.next,
                      onSubmitted: _submit,
                      onTapOutside: (_) {
                        if (_newItem.text.trim().isNotEmpty) {
                          _submit(_newItem.text);
                        }
                        _focus.unfocus();
                      },
                      decoration: const InputDecoration(
                        hintText: 'พิมพ์รายการแล้วกด Enter',
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          Center(
            child: TextButton.icon(
              onPressed: _startAdding,
              icon: const Icon(Icons.add_circle_outline, size: 20),
              label: const Text(
                'เพิ่มรายการเช็กลิสต์ใหม่',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChecklistRow extends StatelessWidget {
  const _ChecklistRow({
    required this.index,
    required this.item,
    required this.onToggle,
    required this.onEdit,
  });

  final int index;
  final ChecklistItem item;
  final VoidCallback onToggle;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final done = item.isDone;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.fromLTRB(10, 10, 6, 10),
      decoration: BoxDecoration(
        color: done ? const Color(0xFFF1F2F6) : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Semantics(
            checked: done,
            label: item.text,
            child: InkResponse(
              onTap: onToggle,
              radius: 20,
              child: Icon(
                done ? Icons.check_circle : Icons.circle,
                size: 24,
                color: done ? AppColors.primary : const Color(0xFFE5E7EB),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              onTap: onEdit,
              child: Text(
                item.text,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: done ? FontWeight.w400 : FontWeight.w700,
                  color: done ? AppColors.textSecondary : AppColors.textPrimary,
                  decoration: done ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          if (done)
            const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(
                Icons.verified_outlined,
                size: 18,
                color: Color(0xFF3F7D5C),
              ),
            )
          else
            ReorderableDragStartListener(
              index: index,
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(
                  Icons.drag_indicator,
                  size: 18,
                  color: Color(0xFFC7CAD6),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// การ์ดขาวมุมโค้งที่ใช้ซ้ำในหน้า Editor
class EditorCard extends StatelessWidget {
  const EditorCard({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}
