import 'dart:io';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../config/app_colors.dart';
import '../config/spacing.dart';
import '../models/message.dart';
import '../services/mail_service.dart';

/// Lists attachments for a message and supports download + share.
class AttachmentList extends StatefulWidget {
  final int messageUid;
  final String folder;
  final List<AttachmentInfo> attachments;
  const AttachmentList({
    super.key,
    required this.messageUid,
    required this.folder,
    required this.attachments,
  });

  @override
  State<AttachmentList> createState() => _AttachmentListState();
}

class _AttachmentListState extends State<AttachmentList> {
  final Set<String> _downloading = {};
  final Map<String, String> _savedPaths = {};

  Future<File> _saveAttachment(AttachmentInfo att) async {
    final existing = _savedPaths[att.partId];
    if (existing != null && File(existing).existsSync()) return File(existing);

    setState(() => _downloading.add(att.partId));
    try {
      final bytes = await MailService.instance.downloadAttachment(
        widget.messageUid,
        widget.folder,
        att.partId,
      );
      final dir = await _downloadDirectory();
      final safeName =
          att.filename?.replaceAll(RegExp(r'[^\w.\-]'), '_') ??
          'attachment_${att.partId}';
      final file = File('${dir.path}/$safeName');
      await file.writeAsBytes(bytes);
      setState(() => _savedPaths[att.partId] = file.path);
      return file;
    } finally {
      if (mounted) setState(() => _downloading.remove(att.partId));
    }
  }

  Future<Directory> _downloadDirectory() async {
    try {
      final downloads = await getDownloadsDirectory();
      if (downloads != null) return downloads;
    } catch (_) {}
    return getApplicationDocumentsDirectory();
  }

  Future<void> _download(AttachmentInfo att) async {
    try {
      final file = await _saveAttachment(att);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Saved to ${file.path}'),
            action: SnackBarAction(
              label: 'Open',
              onPressed: () => OpenFilex.open(file.path),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Download failed: $e')));
      }
    }
  }

  Future<void> _previewOrOpen(AttachmentInfo att) async {
    try {
      final file = await _saveAttachment(att);
      if (att.contentType.startsWith('image/') && mounted) {
        await showDialog<void>(
          context: context,
          builder: (context) => Dialog(
            insetPadding: const EdgeInsets.all(Spacing.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                Flexible(
                  child: InteractiveViewer(
                    child: Image.file(file, fit: BoxFit.contain),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(Spacing.md),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          att.filename ?? 'attachment',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.share_outlined),
                        tooltip: 'Share',
                        onPressed: () => Share.shareXFiles([XFile(file.path)]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
        return;
      }

      final result = await OpenFilex.open(file.path);
      if (mounted && result.type != ResultType.done) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.message),
            action: SnackBarAction(
              label: 'Share',
              onPressed: () => Share.shareXFiles([XFile(file.path)]),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Open failed: $e')));
      }
    }
  }

  Future<void> _share(AttachmentInfo att) async {
    try {
      final file = await _saveAttachment(att);
      await Share.shareXFiles([XFile(file.path)]);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Share failed: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = widget.attachments.where((a) => !a.inline).toList();
    if (visible.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: Spacing.sm),
          child: Text(
            'Attachments',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: context.appMuted,
              letterSpacing: 0.5,
            ),
          ),
        ),
        Wrap(
          spacing: Spacing.sm,
          runSpacing: Spacing.sm,
          children: visible
              .map(
                (a) => _AttachmentChip(
                  attachment: a,
                  downloading: _downloading.contains(a.partId),
                  saved: _savedPaths.containsKey(a.partId),
                  onTap: () => _previewOrOpen(a),
                  onDownload: () => _download(a),
                  onShare: () => _share(a),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}

class _AttachmentChip extends StatelessWidget {
  final AttachmentInfo attachment;
  final bool downloading;
  final bool saved;
  final VoidCallback onTap;
  final VoidCallback onDownload;
  final VoidCallback onShare;
  const _AttachmentChip({
    required this.attachment,
    required this.downloading,
    required this.saved,
    required this.onTap,
    required this.onDownload,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.appSurfaceAlt,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: downloading ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Spacing.md,
            vertical: Spacing.sm,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _iconForType(attachment.contentType),
                size: 18,
                color: context.appPrimary,
              ),
              const SizedBox(width: Spacing.sm),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      attachment.filename ?? 'attachment',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: context.appText,
                      ),
                    ),
                    if (attachment.displaySize.isNotEmpty)
                      Text(
                        attachment.displaySize,
                        style: TextStyle(fontSize: 11, color: context.appMuted),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: Spacing.sm),
              if (downloading)
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: context.appPrimary,
                  ),
                )
              else ...[
                IconButton(
                  icon: Icon(
                    saved ? Icons.visibility_outlined : Icons.open_in_new,
                    size: 16,
                    color: context.appMuted,
                  ),
                  tooltip: 'Preview or open',
                  onPressed: onTap,
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 28,
                  ),
                  padding: EdgeInsets.zero,
                ),
                IconButton(
                  icon: Icon(
                    Icons.download_outlined,
                    size: 16,
                    color: context.appMuted,
                  ),
                  tooltip: 'Save',
                  onPressed: onDownload,
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 28,
                  ),
                  padding: EdgeInsets.zero,
                ),
                IconButton(
                  icon: Icon(
                    Icons.share_outlined,
                    size: 16,
                    color: context.appMuted,
                  ),
                  tooltip: 'Share',
                  onPressed: onShare,
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 28,
                  ),
                  padding: EdgeInsets.zero,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  IconData _iconForType(String contentType) {
    if (contentType.startsWith('image/')) return Icons.image_outlined;
    if (contentType == 'application/pdf') return Icons.picture_as_pdf_outlined;
    if (contentType.contains('zip') || contentType.contains('compressed')) {
      return Icons.folder_zip_outlined;
    }
    if (contentType.startsWith('audio/')) return Icons.audio_file_outlined;
    if (contentType.startsWith('video/')) return Icons.video_file_outlined;
    return Icons.insert_drive_file_outlined;
  }
}
