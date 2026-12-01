import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/media_item.dart';
import '../../media/widgets/media_image.dart';

const _tileWidth = 150.0;
const _tileHeight = 172.0;
const _gap = 12.0;

/// ส่วน "รูปภาพที่แนบ": การ์ดเพิ่มรูป + รูปเรียงแนวนอน
class EditorPhotoStrip extends StatefulWidget {
  const EditorPhotoStrip({
    super.key,
    required this.paths,
    required this.title,
    required this.tag,
    required this.onAdd,
    required this.onRemove,
    required this.onRename,
    this.captions = const [],
    this.initialIndex,
  });

  final List<String> paths;

  /// ชื่อที่ผู้ใช้ตั้งเอง (ตำแหน่งตรงกับ [paths], '' = ใช้ชื่อเริ่มต้น)
  final List<String> captions;

  /// ใช้เลือกไอคอน placeholder ให้ตรงประเภทโน้ต
  final String title;
  final String? tag;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  /// ตั้งชื่อรูป (ข้อความว่าง = กลับไปใช้ชื่อเริ่มต้น)
  final void Function(int index, String name) onRename;

  /// เลื่อนไปที่รูปนี้ตอนเปิด (มาจากการแตะรูปในคลังรูปภาพ)
  final int? initialIndex;

  @override
  State<EditorPhotoStrip> createState() => _EditorPhotoStripState();
}

class _EditorPhotoStripState extends State<EditorPhotoStrip> {
  late final _scroll = ScrollController(
    initialScrollOffset: widget.initialIndex == null
        ? 0
        : (widget.initialIndex! + 1) * (_tileWidth + _gap),
  );

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  String _defaultCaption(int i) =>
      MediaLibrary.captionOf(widget.paths[i], fallback: 'รูปที่ ${i + 1}');

  String? _customCaption(int i) {
    if (i >= widget.captions.length) return null;
    final c = widget.captions[i].trim();
    return c.isEmpty ? null : c;
  }

  String _caption(int i) => _customCaption(i) ?? _defaultCaption(i);

  Future<void> _rename(int i) async {
    final controller = TextEditingController(text: _caption(i));
    controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: controller.text.length,
    );
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('แก้ชื่อรูป'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 60,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            hintText: _defaultCaption(i),
            helperText: 'เว้นว่างไว้เพื่อใช้ชื่อเดิม',
          ),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('ยกเลิก'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('บันทึก'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null || !mounted) return;
    final name = result.trim();
    // ไม่ได้แก้ (ยังเป็นชื่อเริ่มต้นอยู่) → ไม่ต้องบันทึกเป็นชื่อที่ตั้งเอง
    if (_customCaption(i) == null && name == _defaultCaption(i)) return;
    widget.onRename(i, name == _defaultCaption(i) ? '' : name);
  }

  MediaKind _kind(int i) => MediaLibrary.kindFor(
    caption: _caption(i),
    title: widget.title,
    tag: widget.tag,
  );

  void _openViewer(int index) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => PhotoViewerPage(
          paths: widget.paths,
          captions: [for (var i = 0; i < widget.paths.length; i++) _caption(i)],
          kinds: [for (var i = 0; i < widget.paths.length; i++) _kind(i)],
          initialIndex: index,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.paths.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              const Icon(Icons.photo_library_outlined, size: 20),
              const SizedBox(width: 8),
              const Text(
                'รูปภาพที่แนบ',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(width: 8),
              if (count > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F2F6),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$count',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              const Spacer(),
              if (count > 0)
                TextButton(
                  onPressed: () => _openViewer(0),
                  child: const Text(
                    'ดูทั้งหมด  ›',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: _tileHeight,
          child: ListView.separated(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: count + 1,
            separatorBuilder: (_, _) => const SizedBox(width: _gap),
            itemBuilder: (context, i) {
              if (i == 0) return _AddPhotoCard(onTap: widget.onAdd);
              final idx = i - 1;
              return _PhotoTile(
                key: ValueKey('${widget.paths[idx]}#$idx'),
                path: widget.paths[idx],
                caption: _caption(idx),
                kind: _kind(idx),
                onOpen: () => _openViewer(idx),
                onRemove: () => widget.onRemove(idx),
                onRename: () => _rename(idx),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _AddPhotoCard extends StatelessWidget {
  const _AddPhotoCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF1F2F6),
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: onTap,
        child: SizedBox(
          width: _tileWidth,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    color: AppColors.primarySoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.add_a_photo_outlined,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'เพิ่มรูปภาพ',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'ถ่ายภาพ หรือเลือกจากคลัง',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    super.key,
    required this.path,
    required this.caption,
    required this.kind,
    required this.onOpen,
    required this.onRemove,
    required this.onRename,
  });

  final String path;
  final String caption;
  final MediaKind kind;
  final VoidCallback onOpen;
  final VoidCallback onRemove;
  final VoidCallback onRename;

  @override
  Widget build(BuildContext context) {
    Widget roundButton(
      IconData icon,
      String tip,
      VoidCallback onTap, {
      Color? color,
    }) => Tooltip(
      message: tip,
      child: Material(
        color: const Color(0xE6FFFFFF),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(icon, size: 16, color: color ?? AppColors.textPrimary),
          ),
        ),
      ),
    );

    return SizedBox(
      width: _tileWidth,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              onTap: onOpen,
              child: MediaImage(path: path, kind: kind, iconSize: 40),
            ),
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment(0, 0.3),
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xB3000000)],
                  ),
                ),
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: Row(
                children: [
                  roundButton(Icons.edit_outlined, 'แก้ชื่อรูป', onRename),
                  const SizedBox(width: 6),
                  roundButton(Icons.fullscreen, 'ดูรูปเต็มจอ', onOpen),
                  const SizedBox(width: 6),
                  roundButton(
                    Icons.close,
                    'นำรูปออก',
                    onRemove,
                    color: AppColors.urgent,
                  ),
                ],
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 10,
              child: Semantics(
                button: true,
                label: 'แก้ชื่อรูป $caption',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onRename,
                  child: Text(
                    caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ดูรูปเต็มจอ ปัดซ้าย/ขวาได้ + ซูมด้วยนิ้ว
class PhotoViewerPage extends StatefulWidget {
  const PhotoViewerPage({
    super.key,
    required this.paths,
    required this.captions,
    required this.kinds,
    this.initialIndex = 0,
  });

  final List<String> paths;
  final List<String> captions;
  final List<MediaKind> kinds;
  final int initialIndex;

  @override
  State<PhotoViewerPage> createState() => _PhotoViewerPageState();
}

class _PhotoViewerPageState extends State<PhotoViewerPage> {
  late final _controller = PageController(initialPage: widget.initialIndex);
  late int _page = widget.initialIndex;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          '${widget.captions[_page]}  (${_page + 1}/${widget.paths.length})',
          style: const TextStyle(fontSize: 15),
        ),
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: widget.paths.length,
        onPageChanged: (p) => setState(() => _page = p),
        itemBuilder: (_, i) => InteractiveViewer(
          maxScale: 4,
          child: Center(
            child: AspectRatio(
              aspectRatio: 3 / 4,
              child: MediaImage(
                path: widget.paths[i],
                kind: widget.kinds[i],
                iconSize: 72,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
