import 'package:flutter/material.dart';
import '../constants/theme.dart';
import '../services/auth_service.dart';
import '../services/email_draft_service.dart';
import 'email_approval_screen.dart';

const _floatingTabOffset = 96.0;

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key, required this.onLoggedOut});

  final VoidCallback onLoggedOut;

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  int _pendingCount = 0;

  @override
  void initState() {
    super.initState();
    _refreshPendingCount();
  }

  Future<void> _refreshPendingCount() async {
    final accountId = AuthService.instance.accountId;
    if (accountId == null) return;
    try {
      final drafts = await EmailDraftService.getPendingDrafts(accountId);
      if (mounted) setState(() => _pendingCount = drafts.length);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final theme = isDark ? AppColors.darkCard : AppColors.lightCard;
    final tintColor = isDark ? AppColors.darkTint : AppColors.lightTint;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final hintColor = isDark
        ? AppColors.darkTabIconDefault
        : AppColors.lightTabIconDefault;

    final insets = MediaQuery.of(context).padding;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      body: SafeArea(
        top: true,
        bottom: false,
        child: Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 28,
            bottom: insets.bottom + _floatingTabOffset,
          ),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: () async {
                      await AuthService.instance.logout();
                      widget.onLoggedOut();
                    },
                    icon: Icon(Icons.logout, size: 18, color: hintColor),
                    label: Text(
                      'Sign out',
                      style: TextStyle(fontSize: 14, color: hintColor),
                    ),
                  ),
                ],
              ),
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: theme,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(
                  Icons.auto_awesome,
                  size: 40,
                  color: tintColor,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Explore',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w600,
                  color: isDark ? AppColors.darkText : AppColors.lightText,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Discover prompts, threads, and more. Coming soon.',
                style: TextStyle(
                  fontSize: 16,
                  height: 1.4,
                  color: (isDark ? AppColors.darkText : AppColors.lightText)
                      .withValues(alpha: 0.8),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              if (_pendingCount > 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (ctx) => const EmailApprovalScreen(),
                          ),
                        );
                        _refreshPendingCount();
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          border: Border.all(color: borderColor),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.mail_outline, color: tintColor, size: 24),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                '$_pendingCount email draft${_pendingCount == 1 ? '' : 's'} pending approval',
                                style: TextStyle(fontSize: 15, color: isDark ? AppColors.darkText : AppColors.lightText),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: tintColor.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text('Review', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: tintColor)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: borderColor),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.auto_awesome,
                          size: 32,
                          color: hintColor,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Explore content will go here',
                          style: TextStyle(
                            fontSize: 15,
                            color: hintColor.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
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
