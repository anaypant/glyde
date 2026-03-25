import 'package:flutter/material.dart';

import '../constants/theme.dart';
import '../services/auth_service.dart';
import '../services/email_draft_service.dart';

class EmailApprovalScreen extends StatefulWidget {
  const EmailApprovalScreen({super.key, this.draftId});

  /// Optional: open a specific draft (e.g. from deep link).
  final String? draftId;

  @override
  State<EmailApprovalScreen> createState() => _EmailApprovalScreenState();
}

class _EmailApprovalScreenState extends State<EmailApprovalScreen> {
  List<EmailDraft> _drafts = [];
  bool _loading = true;
  String? _error;
  String? _actionError;

  @override
  void initState() {
    super.initState();
    _loadDrafts();
  }

  Future<void> _loadDrafts() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final accountId = AuthService.instance.accountId;
    if (accountId == null) {
      setState(() {
        _loading = false;
        _error = 'Not logged in';
      });
      return;
    }
    try {
      final drafts = await EmailDraftService.getPendingDrafts(accountId);
      setState(() {
        _drafts = drafts;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _approve(EmailDraft draft) async {
    final accountId = AuthService.instance.accountId;
    if (accountId == null) return;
    setState(() => _actionError = null);
    try {
      await EmailDraftService.approve(accountId, draft.id);
      await _loadDrafts();
    } catch (e) {
      setState(() => _actionError = e.toString());
    }
  }

  Future<void> _deny(EmailDraft draft) async {
    final accountId = AuthService.instance.accountId;
    if (accountId == null) return;
    setState(() => _actionError = null);
    try {
      await EmailDraftService.deny(accountId, draft.id);
      await _loadDrafts();
    } catch (e) {
      setState(() => _actionError = e.toString());
    }
  }

  Future<void> _editAndSend(EmailDraft draft, String editedBody, String editedSubject) async {
    final accountId = AuthService.instance.accountId;
    if (accountId == null) return;
    setState(() => _actionError = null);
    try {
      await EmailDraftService.editAndSend(
        accountId,
        draft.id,
        editedBody: editedBody.isNotEmpty ? editedBody : null,
        editedSubject: editedSubject.isNotEmpty ? editedSubject : null,
      );
      await _loadDrafts();
    } catch (e) {
      setState(() => _actionError = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkBackground : AppColors.lightBackground;
    final card = isDark ? AppColors.darkCard : AppColors.lightCard;
    final text = isDark ? AppColors.darkText : AppColors.lightText;
    final hint = isDark ? AppColors.darkTabIconDefault : AppColors.lightTabIconDefault;
    final tint = isDark ? AppColors.darkTint : AppColors.lightTint;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
          color: text,
        ),
        title: Text(
          'Email approvals',
          style: TextStyle(color: text, fontSize: 20, fontWeight: FontWeight.w600),
        ),
      ),
      body: SafeArea(
        child: _loading
            ? Center(
                child: CircularProgressIndicator(color: tint),
              )
            : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.error_outline, size: 48, color: hint),
                          const SizedBox(height: 16),
                          Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: hint)),
                          const SizedBox(height: 24),
                          TextButton(
                            onPressed: _loadDrafts,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  )
                : _drafts.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.inbox_outlined, size: 64, color: hint),
                            const SizedBox(height: 16),
                            Text(
                              'No pending approvals',
                              style: TextStyle(fontSize: 18, color: hint),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _drafts.length,
                        itemBuilder: (context, i) {
                          final d = _drafts[i];
                          return _DraftCard(
                            draft: d,
                            isDark: isDark,
                            cardColor: card,
                            textColor: text,
                            hintColor: hint,
                            tintColor: tint,
                            actionError: _actionError,
                            onApprove: () => _approve(d),
                            onDeny: () => _deny(d),
                            onEditAndSend: (body, subject) => _editAndSend(d, body, subject),
                          );
                        },
                      ),
      ),
    );
  }
}

class _DraftCard extends StatefulWidget {
  const _DraftCard({
    required this.draft,
    required this.isDark,
    required this.cardColor,
    required this.textColor,
    required this.hintColor,
    required this.tintColor,
    required this.actionError,
    required this.onApprove,
    required this.onDeny,
    required this.onEditAndSend,
  });

  final EmailDraft draft;
  final bool isDark;
  final Color cardColor;
  final Color textColor;
  final Color hintColor;
  final Color tintColor;
  final String? actionError;
  final VoidCallback onApprove;
  final VoidCallback onDeny;
  final void Function(String body, String subject) onEditAndSend;

  @override
  State<_DraftCard> createState() => _DraftCardState();
}

class _DraftCardState extends State<_DraftCard> {
  bool _showEdit = false;
  late TextEditingController _bodyController;
  late TextEditingController _subjectController;

  @override
  void initState() {
    super.initState();
    _bodyController = TextEditingController(text: widget.draft.draftBody);
    _subjectController = TextEditingController(text: widget.draft.draftSubject);
  }

  @override
  void dispose() {
    _bodyController.dispose();
    _subjectController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.draft;
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      color: widget.cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('From: ${d.originalFrom}', style: TextStyle(fontSize: 13, color: widget.hintColor)),
            const SizedBox(height: 4),
            Text('Subject: ${d.originalSubject}', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: widget.textColor)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: widget.isDark ? Colors.black26 : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(d.originalBody, style: TextStyle(fontSize: 14, color: widget.textColor), maxLines: 4, overflow: TextOverflow.ellipsis),
            ),
            const SizedBox(height: 16),
            Text('Draft response:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: widget.hintColor)),
            const SizedBox(height: 6),
            if (_showEdit) ...[
              TextField(
                controller: _subjectController,
                decoration: const InputDecoration(labelText: 'Subject'),
                style: TextStyle(color: widget.textColor),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _bodyController,
                decoration: const InputDecoration(labelText: 'Body'),
                maxLines: 6,
                style: TextStyle(color: widget.textColor),
              ),
            ] else
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: widget.isDark ? Colors.black26 : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(d.draftBody, style: TextStyle(fontSize: 14, color: widget.textColor), maxLines: 6, overflow: TextOverflow.ellipsis),
              ),
            if (widget.actionError != null) ...[
              const SizedBox(height: 8),
              Text(widget.actionError!, style: const TextStyle(color: Colors.red, fontSize: 13)),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                TextButton.icon(
                  onPressed: widget.onApprove,
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text('Approve'),
                  style: TextButton.styleFrom(foregroundColor: Colors.green),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: widget.onDeny,
                  icon: const Icon(Icons.close, size: 18),
                  label: const Text('Deny'),
                  style: TextButton.styleFrom(foregroundColor: Colors.red),
                ),
                const Spacer(),
                if (_showEdit)
                  TextButton.icon(
                    onPressed: () => widget.onEditAndSend(_bodyController.text, _subjectController.text),
                    icon: const Icon(Icons.send, size: 18),
                    label: const Text('Send'),
                    style: TextButton.styleFrom(foregroundColor: widget.tintColor),
                  )
                else
                  TextButton.icon(
                    onPressed: () => setState(() => _showEdit = true),
                    icon: const Icon(Icons.edit, size: 18),
                    label: const Text('Edit & Send'),
                    style: TextButton.styleFrom(foregroundColor: widget.tintColor),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
