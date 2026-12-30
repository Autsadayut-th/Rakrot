import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../data/data_service.dart';
import 'confirm_delete_dialog.dart';

class AttachmentImage extends StatelessWidget {
  const AttachmentImage(this.value, {super.key, this.thumb = false});
  final Object value;
  final bool thumb;

  @override
  Widget build(BuildContext context) {
    final fallback = thumb
        ? const Icon(Icons.broken_image_outlined)
        : const Text('เปิดรูปไม่ได้ กรุณาเลือกภาพใหม่',
            style: TextStyle(color: Colors.white));
    Widget render(ImageProvider provider) => Image(
        image: ResizeImage.resizeIfNeeded(thumb ? 160 : null, null, provider),
        fit: thumb ? BoxFit.cover : BoxFit.contain,
        errorBuilder: (_, error, stack) => fallback);
    if (value is Uint8List) return render(MemoryImage(value as Uint8List));
    final path = value.toString();
    if (!path.startsWith('photo:')) {
      final file = File(path);
      return file.isAbsolute && file.existsSync()
          ? render(FileImage(file))
          : fallback;
    }
    return FutureBuilder<Uint8List?>(
        future: DataService().photo(path),
        builder: (_, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          return snap.data == null ? fallback : render(MemoryImage(snap.data!));
        });
  }
}

class PhotoAttachment extends StatefulWidget {
  const PhotoAttachment(
      {super.key,
      required this.value,
      required this.label,
      this.onChanged,
      this.onBusy,
      this.enabled = true});
  final Object? value;
  final String label;
  final Future<void> Function(Uint8List?)? onChanged;
  final ValueChanged<bool>? onBusy;
  final bool enabled;
  @override
  State<PhotoAttachment> createState() => _PhotoAttachmentState();
}

class _PhotoAttachmentState extends State<PhotoAttachment> {
  bool busy = false;
  Future<void> change({bool remove = false}) async {
    if (busy) return;
    FocusScope.of(context).unfocus();
    widget.onBusy?.call(true);
    setState(() => busy = true);
    try {
      Uint8List? bytes;
      if (remove) {
        if (await ConfirmDeleteDialog.show(context,
                content:
                    'นำรูปออกจากรายการนี้? รูปต้นฉบับในแกลเลอรีจะยังอยู่') !=
            true) {
          return;
        }
      } else {
        final source = await showModalBottomSheet<ImageSource>(
            context: context,
            showDragHandle: true,
            builder: (ctx) => SafeArea(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                  ListTile(
                      leading: const Icon(Icons.photo_camera_outlined),
                      title: const Text('ถ่ายรูป'),
                      onTap: () => Navigator.pop(ctx, ImageSource.camera)),
                  ListTile(
                      leading: const Icon(Icons.photo_library_outlined),
                      title: const Text('เลือกจากแกลเลอรี'),
                      onTap: () => Navigator.pop(ctx, ImageSource.gallery)),
                ])));
        if (source == null || !mounted) return;
        final picked = await ImagePicker().pickImage(
            source: source,
            maxWidth: 2048,
            maxHeight: 2048,
            imageQuality: 85,
            requestFullMetadata: false);
        if (picked == null) return;
        bytes = await picked.readAsBytes();
        if (bytes.isEmpty) throw const FormatException();
        final image = await decodeImageFromList(bytes);
        image.dispose();
      }
      if (mounted) await widget.onChanged!(bytes);
    } catch (_) {
      if (mounted) {
        await showDialog<void>(
            context: context,
            builder: (ctx) => AlertDialog(
                    title: const Text('จัดการรูปไม่สำเร็จ'),
                    content: const Text(
                        'ตรวจสอบสิทธิ์กล้องหรือรูปภาพ และพื้นที่ว่าง แล้วลองอีกครั้ง'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('ตกลง'))
                    ]));
      }
    } finally {
      if (mounted) {
        widget.onBusy?.call(false);
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    if (busy) return const LinearProgressIndicator();
    if (value == null) {
      return OutlinedButton.icon(
          onPressed: widget.enabled ? () => change() : null,
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: Text('แนบรูป${widget.label}'));
    }
    return Row(children: [
      Expanded(
          child: TextButton(
              onPressed: () => showDialog<void>(
                  context: context,
                  builder: (ctx) => Dialog.fullscreen(
                      backgroundColor: Colors.black,
                      child: SafeArea(
                          child: Column(children: [
                        AppBar(
                            backgroundColor: Colors.black,
                            foregroundColor: Colors.white,
                            title: Text(widget.label),
                            leading: CloseButton(
                                onPressed: () => Navigator.pop(ctx))),
                        Expanded(
                            child: InteractiveViewer(
                                maxScale: 6,
                                child: Center(child: AttachmentImage(value)))),
                      ])))),
              child: Row(children: [
                ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox.square(
                        dimension: 44,
                        child: AttachmentImage(value, thumb: true))),
                const SizedBox(width: 8),
                Flexible(child: Text('ดู${widget.label}')),
              ]))),
      if (widget.onChanged != null) ...[
        IconButton(
            tooltip: 'เปลี่ยนรูป',
            onPressed: widget.enabled ? () => change() : null,
            icon: const Icon(Icons.swap_horiz)),
        IconButton(
            tooltip: 'นำรูปออก',
            onPressed: widget.enabled ? () => change(remove: true) : null,
            icon: const Icon(Icons.delete_outline)),
      ]
    ]);
  }
}
