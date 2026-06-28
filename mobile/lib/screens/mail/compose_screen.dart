import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../config/app_colors.dart';
import '../../config/spacing.dart';
import '../../services/api_client.dart';
import '../../services/auth_service.dart';
import '../../services/cache_service.dart';
import '../../services/mail_service.dart';
import '../../services/outbox_service.dart';

const int _maxAttachmentBytes = 18 * 1024 * 1024;
const int _maxTotalAttachmentBytes = 18 * 1024 * 1024;

class ComposeScreen extends StatefulWidget {
  const ComposeScreen({super.key});

  @override
  State<ComposeScreen> createState() => _ComposeScreenState();
}

class _ComposeScreenState extends State<ComposeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _to = TextEditingController();
  final _cc = TextEditingController();
  final _bcc = TextEditingController();
  final _subject = TextEditingController();
  final _body = TextEditingController();
  final _toFocus = FocusNode();
  final _ccFocus = FocusNode();
  final _bccFocus = FocusNode();
  bool _loading = false;
  bool _showCc = false;
  bool _showBcc = false;
  final List<_PickedAttachment> _attachments = [];
  List<ContactSuggestion> _contacts = [];
  String? _inReplyTo;
  Timer? _autosaveTimer;
  bool _routeLoaded = false;
  bool _restoringDraft = false;

  String get _draftKey {
    final email = AuthService.instance.user?.email ?? 'default';
    final contextKey = _inReplyTo?.isNotEmpty == true
        ? 'reply:${_inReplyTo!}'
        : 'new';
    return '$email:$contextKey';
  }

  @override
  void initState() {
    super.initState();
    for (final controller in [_to, _cc, _bcc, _subject, _body]) {
      controller.addListener(_scheduleAutosave);
    }
    for (final focus in [_toFocus, _ccFocus, _bccFocus]) {
      focus.addListener(() => setState(() {}));
    }
    unawaited(_loadContacts());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routeLoaded) return;
    final extra = GoRouterState.of(context).extra;
    if (extra is Map) {
      _to.text = extra['to']?.toString() ?? '';
      _subject.text = extra['subject']?.toString() ?? '';
      final quote = extra['quote']?.toString();
      if (quote != null && quote.isNotEmpty) {
        _body.text =
            '\n\n${_signatureText()}\n\n----- Original message -----\n$quote';
        _body.selection = const TextSelection.collapsed(offset: 0);
      }
      _inReplyTo = extra['inReplyTo']?.toString();
    }
    _seedSignatureIfNeeded();
    _routeLoaded = true;
    unawaited(_restoreLocalDraft());
  }

  @override
  void dispose() {
    _autosaveTimer?.cancel();
    for (final controller in [_to, _cc, _bcc, _subject, _body]) {
      controller.removeListener(_scheduleAutosave);
    }
    _to.dispose();
    _cc.dispose();
    _bcc.dispose();
    _subject.dispose();
    _body.dispose();
    _toFocus.dispose();
    _ccFocus.dispose();
    _bccFocus.dispose();
    super.dispose();
  }

  List<String> _split(String raw) =>
      raw.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();

  Future<void> _loadContacts() async {
    final contacts = await MailService.instance.listContacts().catchError(
      (_) => <ContactSuggestion>[],
    );
    if (mounted) setState(() => _contacts = contacts);
  }

  String _signatureText() {
    final user = AuthService.instance.user;
    final name = user?.displayName?.trim().isNotEmpty == true
        ? user!.displayName!.trim()
        : user?.email.split('@').first ?? 'Merishaw School';
    final email = user?.email ?? '';
    return [
      '-- ',
      name,
      'Merishaw School',
      if (email.isNotEmpty) email,
      'https://merishawschools.sc.ke',
    ].join('\n');
  }

  void _seedSignatureIfNeeded() {
    if (_body.text.trim().isNotEmpty) return;
    final signature = '\n\n${_signatureText()}';
    _body.text = signature;
    _body.selection = const TextSelection.collapsed(offset: 0);
  }

  bool get _hasDraftContent =>
      _to.text.trim().isNotEmpty ||
      _cc.text.trim().isNotEmpty ||
      _bcc.text.trim().isNotEmpty ||
      _subject.text.trim().isNotEmpty ||
      _body.text.trim().isNotEmpty ||
      _attachments.isNotEmpty;

  void _scheduleAutosave() {
    if (!_routeLoaded || _restoringDraft) return;
    _autosaveTimer?.cancel();
    _autosaveTimer = Timer(const Duration(milliseconds: 700), () {
      unawaited(_saveLocalDraft());
    });
  }

  Future<void> _saveLocalDraft() async {
    if (!_hasDraftContent) {
      await CacheService.instance.deleteLocalDraft(_draftKey);
      return;
    }
    await CacheService.instance.saveLocalDraft(_draftKey, {
      'to': _split(_to.text),
      'cc': _split(_cc.text),
      'bcc': _split(_bcc.text),
      'subject': _subject.text,
      'text': _body.text,
      'inReplyTo': _inReplyTo,
      'attachments': _attachments
          .map(
            (a) => {
              'filename': a.name,
              'contentType': a.contentType,
              'content': a.base64Content,
            },
          )
          .toList(),
    });
  }

  Future<void> _restoreLocalDraft() async {
    final draft = await CacheService.instance.getLocalDraft(_draftKey);
    if (draft == null || !mounted) return;
    _restoringDraft = true;
    _to.text = ((draft['to'] as List?) ?? []).join(', ');
    _cc.text = ((draft['cc'] as List?) ?? []).join(', ');
    _bcc.text = ((draft['bcc'] as List?) ?? []).join(', ');
    _subject.text = draft['subject']?.toString() ?? '';
    _body.text = draft['text']?.toString() ?? '';
    final attachments = ((draft['attachments'] as List?) ?? [])
        .whereType<Map>()
        .map(
          (a) => _PickedAttachment(
            name: a['filename']?.toString() ?? 'attachment',
            contentType:
                a['contentType']?.toString() ?? 'application/octet-stream',
            base64Content: a['content']?.toString() ?? '',
            sizeBytes: _decodedBase64Bytes(a['content']?.toString() ?? ''),
          ),
        )
        .where((a) => a.base64Content.isNotEmpty)
        .toList();
    _attachments
      ..clear()
      ..addAll(attachments);
    _showCc = _cc.text.trim().isNotEmpty;
    _showBcc = _bcc.text.trim().isNotEmpty;
    _inReplyTo ??= draft['inReplyTo']?.toString();
    _restoringDraft = false;
    if (mounted) {
      setState(() {});
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Autosaved draft restored')));
    }
  }

  List<ContactSuggestion> _recipientSuggestions(
    TextEditingController controller,
    FocusNode focusNode,
  ) {
    if (!focusNode.hasFocus || _contacts.isEmpty) return [];
    final text = controller.text;
    final token = text
        .substring(text.lastIndexOf(',') + 1)
        .trim()
        .toLowerCase();
    if (token.isEmpty) return [];
    final selected = _split(text).map((email) => email.toLowerCase()).toSet();
    return _contacts
        .where(
          (contact) =>
              !selected.contains(contact.email.toLowerCase()) &&
              (contact.email.toLowerCase().contains(token) ||
                  (contact.displayName ?? '').toLowerCase().contains(token)),
        )
        .take(6)
        .toList();
  }

  void _insertRecipient(
    TextEditingController controller,
    FocusNode focusNode,
    ContactSuggestion contact,
  ) {
    final text = controller.text;
    final comma = text.lastIndexOf(',');
    final prefix = comma >= 0
        ? '${text.substring(0, comma + 1).trimRight()} '
        : '';
    controller.text = '$prefix${contact.email}, ';
    controller.selection = TextSelection.collapsed(
      offset: controller.text.length,
    );
    focusNode.requestFocus();
    _scheduleAutosave();
    setState(() {});
  }

  Future<void> _close() async {
    _autosaveTimer?.cancel();
    await _saveLocalDraft();
    if (mounted) context.pop();
  }

  Future<void> _pickAttachment() async {
    final result = await FilePicker.platform.pickFiles(allowMultiple: true);
    if (result == null) return;
    var totalBytes = _attachments.fold<int>(
      0,
      (sum, attachment) => sum + attachment.sizeBytes,
    );
    final skipped = <String>[];
    for (final file in result.files) {
      final bytes =
          file.bytes ??
          (file.path != null ? await File(file.path!).readAsBytes() : null);
      if (bytes == null) continue;
      if (bytes.length > _maxAttachmentBytes) {
        skipped.add(
          '${file.name} is larger than ${_formatBytes(_maxAttachmentBytes)}',
        );
        continue;
      }
      if (totalBytes + bytes.length > _maxTotalAttachmentBytes) {
        skipped.add(
          'Total attachments cannot exceed ${_formatBytes(_maxTotalAttachmentBytes)}',
        );
        continue;
      }
      totalBytes += bytes.length;
      _attachments.add(
        _PickedAttachment(
          name: file.name,
          contentType: _mimeForName(file.name),
          base64Content: base64Encode(bytes),
          sizeBytes: bytes.length,
        ),
      );
    }
    if (mounted) setState(() {});
    if (mounted && skipped.isNotEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(skipped.first)));
    }
    _scheduleAutosave();
  }

  static int _decodedBase64Bytes(String value) {
    final clean = value.replaceAll(RegExp(r'\s'), '');
    if (clean.isEmpty) return 0;
    final padding = clean.endsWith('==')
        ? 2
        : clean.endsWith('=')
        ? 1
        : 0;
    return ((clean.length * 3) ~/ 4) - padding;
  }

  String _formatBytes(int bytes) => '${(bytes / 1024 / 1024).floor()} MB';

  String _mimeForName(String name) {
    final ext = name.split('.').last.toLowerCase();
    const map = {
      'pdf': 'application/pdf',
      'png': 'image/png',
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'gif': 'image/gif',
      'txt': 'text/plain',
      'doc': 'application/msword',
      'docx':
          'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'ppt': 'application/vnd.ms-powerpoint',
      'pptx':
          'application/vnd.openxmlformats-officedocument.presentationml.presentation',
      'xls': 'application/vnd.ms-excel',
      'xlsx':
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      'zip': 'application/zip',
    };
    return map[ext] ?? 'application/octet-stream';
  }

  Future<void> _saveDraft() async {
    try {
      await MailService.instance.saveDraft(
        to: _split(_to.text),
        cc: _split(_cc.text),
        bcc: _split(_bcc.text),
        subject: _subject.text.trim(),
        text: _body.text,
      );
      await CacheService.instance.deleteLocalDraft(_draftKey);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Draft saved')));
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        final s = e.toString();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(s.startsWith('Exception: ') ? s.substring(11) : s),
          ),
        );
      }
    }
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    final to = _split(_to.text);
    if (to.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one recipient')),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      final result = await MailService.instance.sendMessage(
        to: to,
        cc: _split(_cc.text),
        bcc: _split(_bcc.text),
        subject: _subject.text.trim(),
        text: _body.text,
        inReplyTo: _inReplyTo,
        attachments: _attachments
            .map(
              (a) => AttachmentInput(
                filename: a.name,
                contentType: a.contentType,
                base64Content: a.base64Content,
              ),
            )
            .toList(),
      );
      await CacheService.instance.deleteLocalDraft(_draftKey);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_sendSuccessMessage(result))));
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        final s = e.toString();
        final message = s.startsWith('Exception: ') ? s.substring(11) : s;
        if (e is ApiException && e.statusCode >= 400 && e.statusCode < 500) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(message)));
          return;
        }
        await OutboxService.instance.enqueue(
          to: to,
          cc: _split(_cc.text),
          bcc: _split(_bcc.text),
          subject: _subject.text.trim(),
          text: _body.text,
          attachments: _attachments
              .map(
                (a) => AttachmentInput(
                  filename: a.name,
                  contentType: a.contentType,
                  base64Content: a.base64Content,
                ),
              )
              .toList(),
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Message not sent. Saved to Outbox: $message'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _sendSuccessMessage(SendResult result) {
    if (result.rejected.isNotEmpty) {
      return 'Sent to ${result.accepted.length}; rejected: ${result.rejected.join(', ')}';
    }
    if (result.accepted.isNotEmpty) {
      return 'Mail server accepted: ${result.accepted.join(', ')}';
    }
    return 'Message sent';
  }

  Widget _recipientField({
    required TextEditingController controller,
    required FocusNode focusNode,
    required String labelText,
    required String hintText,
    bool required = false,
    Widget? suffixIcon,
  }) {
    final suggestions = _recipientSuggestions(controller, focusNode);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: controller,
          focusNode: focusNode,
          decoration: InputDecoration(
            labelText: labelText,
            hintText: hintText,
            suffixIcon: suffixIcon,
          ),
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          validator: required
              ? (v) => (v == null || v.trim().isEmpty) ? 'Required' : null
              : null,
          onChanged: (_) => setState(() {}),
        ),
        if (suggestions.isNotEmpty) ...[
          const SizedBox(height: Spacing.xs),
          Container(
            decoration: BoxDecoration(
              color: context.appSurfaceRaised,
              border: Border.all(color: context.appLine),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: suggestions
                  .map(
                    (contact) => ListTile(
                      dense: true,
                      leading: Icon(
                        Icons.person_outline,
                        size: 20,
                        color: context.appPrimary,
                      ),
                      title: Text(
                        contact.displayName?.isNotEmpty == true
                            ? contact.displayName!
                            : contact.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: contact.displayName?.isNotEmpty == true
                          ? Text(
                              contact.email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            )
                          : null,
                      onTap: () =>
                          _insertRecipient(controller, focusNode, contact),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.user;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.close), onPressed: _close),
        title: const Text('New message'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save_outlined),
            tooltip: 'Save draft',
            onPressed: _saveDraft,
          ),
          IconButton(
            icon: const Icon(Icons.attach_file),
            tooltip: 'Attach file',
            onPressed: _pickAttachment,
          ),
          Padding(
            padding: const EdgeInsets.only(right: Spacing.sm),
            child: FilledButton(
              onPressed: _loading ? null : _send,
              style: FilledButton.styleFrom(
                minimumSize: Size.zero,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
              ),
              child: _loading
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Send'),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(Spacing.lg),
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: Spacing.md,
                vertical: Spacing.md,
              ),
              decoration: BoxDecoration(
                color: context.appSurfaceAlt.withValues(
                  alpha: context.isDarkMode ? 1 : 0.6,
                ),
                border: Border.all(color: context.appLine),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Text(
                    'From',
                    style: TextStyle(
                      fontSize: 13,
                      color: context.appMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: Spacing.md),
                  Expanded(
                    child: Text(
                      user?.email ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: context.appTextSoft,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Spacing.md),
            _recipientField(
              controller: _to,
              focusNode: _toFocus,
              labelText: 'To',
              hintText: 'recipient@example.com',
              required: true,
              suffixIcon: IconButton(
                icon: const Icon(Icons.more_horiz, size: 20),
                tooltip: 'Cc/Bcc',
                onPressed: () => setState(() {
                  _showCc = !_showCc;
                  _showBcc = _showCc;
                }),
              ),
            ),
            if (_showCc) ...[
              const SizedBox(height: Spacing.md),
              _recipientField(
                controller: _cc,
                focusNode: _ccFocus,
                labelText: 'Cc',
                hintText: 'cc@example.com',
              ),
            ],
            if (_showBcc) ...[
              const SizedBox(height: Spacing.md),
              _recipientField(
                controller: _bcc,
                focusNode: _bccFocus,
                labelText: 'Bcc',
                hintText: 'bcc@example.com',
              ),
            ],
            const SizedBox(height: Spacing.md),
            TextFormField(
              controller: _subject,
              decoration: const InputDecoration(
                labelText: 'Subject',
                hintText: 'Subject of your email',
              ),
              textInputAction: TextInputAction.next,
              validator: (value) {
                if ((value ?? '').trim().isEmpty) return 'Add a subject';
                return null;
              },
            ),
            if (_attachments.isNotEmpty) ...[
              const SizedBox(height: Spacing.md),
              Wrap(
                spacing: Spacing.sm,
                runSpacing: Spacing.sm,
                children: _attachments.asMap().entries.map((e) {
                  final a = e.value;
                  return Chip(
                    label: Text(
                      a.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    deleteIcon: const Icon(Icons.close, size: 16),
                    onDeleted: () {
                      setState(() => _attachments.removeAt(e.key));
                      _scheduleAutosave();
                    },
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: Spacing.md),
            TextFormField(
              controller: _body,
              decoration: const InputDecoration(
                labelText: 'Message',
                hintText: 'Write your message...',
                alignLabelWithHint: true,
              ),
              maxLines: 14,
              minLines: 8,
            ),
          ],
        ),
      ),
    );
  }
}

class _PickedAttachment {
  final String name;
  final String contentType;
  final String base64Content;
  final int sizeBytes;
  _PickedAttachment({
    required this.name,
    required this.contentType,
    required this.base64Content,
    required this.sizeBytes,
  });
}
