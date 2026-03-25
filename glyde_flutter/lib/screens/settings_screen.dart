import 'package:flutter/material.dart';

import '../constants/theme.dart';
import '../services/auth_service.dart';
import '../services/automation_settings_service.dart';
import '../services/profile_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.onLoggedOut});

  final VoidCallback onLoggedOut;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

/// Autonomy level labels (1=Safe, 4=Autonomous).
const _autonomyLabels = {
  1: ('Safe', 'Read-only. No writes or changes.'),
  2: ('Guided', 'Approve suggestions before any action.'),
  3: ('Assisted', 'Auto-handle low-risk items; approve for higher-risk.'),
  4: ('Autonomous', 'Fully autonomous. (Requires approval for some users.)'),
};

class _SettingsScreenState extends State<SettingsScreen> {
  List<AutomationItem> _automations = [];
  int _safeMode = 1;
  bool _loading = true;
  String? _error;
  String? _toggleError;
  String? _safeModeError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await Future.wait([_loadAutomations(), _loadProfile()]);
  }

  Future<void> _loadProfile() async {
    final accountId = AuthService.instance.accountId;
    if (accountId == null) return;
    try {
      final profile = await ProfileService.getProfile();
      if (mounted) setState(() => _safeMode = profile.safeMode);
    } catch (_) {
      // Keep default 1
    }
  }

  Future<void> _loadAutomations() async {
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
      final list = await AutomationSettingsService.getAutomations();
      if (mounted) {
        setState(() {
          _automations = list;
          _loading = false;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.toString();
        });
      }
    }
  }

  Future<void> _onSafeModeChanged(int value) async {
    setState(() => _safeModeError = null);
    final previous = _safeMode;
    setState(() => _safeMode = value);
    try {
      await ProfileService.updateSafeMode(value);
    } catch (e) {
      if (mounted) {
        setState(() {
          _safeModeError = e.toString();
          _safeMode = previous;
        });
      }
    }
  }

  Future<void> _toggle(AutomationItem item, bool enabled) async {
    setState(() => _toggleError = null);
    try {
      await AutomationSettingsService.setEnabled(item.id, enabled);
      await _loadAutomations();
    } catch (e) {
      if (mounted) setState(() => _toggleError = e.toString());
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
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        top: true,
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Settings',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w600,
                            color: text,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            await AuthService.instance.logout();
                            widget.onLoggedOut();
                          },
                          icon: Icon(Icons.logout, size: 18, color: hint),
                          label: Text(
                            'Sign out',
                            style: TextStyle(fontSize: 14, color: hint),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Manage your automations and preferences.',
                      style: TextStyle(
                        fontSize: 15,
                        color: text.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_loading)
              SliverFillRemaining(
                child: Center(
                  child: CircularProgressIndicator(color: tint),
                ),
              )
            else if (_error != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error_outline, size: 48, color: hint),
                        const SizedBox(height: 16),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: hint, fontSize: 15),
                        ),
                        const SizedBox(height: 24),
                        TextButton(
                          onPressed: _load,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    const SizedBox(height: 8),
                    // Autonomy level (safe_mode 1–4)
                    Text(
                      'Autonomy level',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: hint,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _AutonomySlider(
                      value: _safeMode,
                      onChanged: _onSafeModeChanged,
                      tintColor: tint,
                      textColor: text,
                      hintColor: hint,
                      borderColor: border,
                      cardColor: card,
                      error: _safeModeError,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Automations',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: hint,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_automations.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: card,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: border),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.auto_awesome, size: 32, color: hint),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Text(
                                'No automations available yet.',
                                style: TextStyle(color: hint, fontSize: 15),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ..._automations.map((a) => _AutomationTile(
                            item: a,
                            cardColor: card,
                            textColor: text,
                            hintColor: hint,
                            tintColor: tint,
                            borderColor: border,
                            onToggle: (enabled) => _toggle(a, enabled),
                          )),
                    if (_toggleError != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.error_outline, size: 20, color: Colors.red.shade300),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _toggleError!,
                                style: TextStyle(color: Colors.red.shade300, fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 32),
                    // User ID at bottom (for debugging / curl script)
                    if (AuthService.instance.accountId != null)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: card.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'User ID',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: hint,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 6),
                            SelectableText(
                              AuthService.instance.accountId!,
                              style: TextStyle(
                                fontSize: 12,
                                fontFamily: 'monospace',
                                color: hint,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 48),
                  ]),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AutomationTile extends StatelessWidget {
  const _AutomationTile({
    required this.item,
    required this.cardColor,
    required this.textColor,
    required this.hintColor,
    required this.tintColor,
    required this.borderColor,
    required this.onToggle,
  });

  final AutomationItem item;
  final Color cardColor;
  final Color textColor;
  final Color hintColor;
  final Color tintColor;
  final Color borderColor;
  final void Function(bool) onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Material(
        color: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: tintColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _iconForAutomation(item.id),
                      color: tintColor,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: textColor,
                          ),
                        ),
                        if (item.description.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            item.description,
                            style: TextStyle(
                              fontSize: 14,
                              color: hintColor,
                              height: 1.4,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: item.enabled,
                    onChanged: (v) => onToggle(v),
                    activeColor: tintColor,
                  ),
                ],
              ),
              if (item.connected)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Row(
                    children: [
                      Icon(Icons.link, size: 14, color: tintColor.withValues(alpha: 0.8)),
                      const SizedBox(width: 6),
                      Text(
                        'Connected',
                        style: TextStyle(
                          fontSize: 12,
                          color: tintColor.withValues(alpha: 0.9),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _iconForAutomation(String id) {
    if (id.contains('email')) return Icons.mail_outline;
    if (id.contains('contact') || id.contains('enrichment')) return Icons.person_search;
    return Icons.auto_awesome;
  }
}

class _AutonomySlider extends StatelessWidget {
  const _AutonomySlider({
    required this.value,
    required this.onChanged,
    required this.tintColor,
    required this.textColor,
    required this.hintColor,
    required this.borderColor,
    required this.cardColor,
    this.error,
  });

  final int? value;
  final void Function(int) onChanged;
  final Color tintColor;
  final Color textColor;
  final Color hintColor;
  final Color borderColor;
  final Color cardColor;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final effectiveValue = (value ?? 1).clamp(1, 4);
    final label = _autonomyLabels[effectiveValue] ?? ('Unknown', '');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.security, size: 22, color: tintColor),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label.$1,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          label.$2,
                          style: TextStyle(
                            fontSize: 13,
                            color: hintColor,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              // 4 discrete levels: each segment is a tappable chip with clear separation
              Row(
                children: [
                  for (int i = 1; i <= 4; i++) ...[
                    if (i > 1) const SizedBox(width: 8),
                    Expanded(
                      child: Material(
                        color: i == effectiveValue
                            ? tintColor.withValues(alpha: 0.25)
                            : hintColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                        child: InkWell(
                          onTap: () => onChanged(i),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: i == effectiveValue
                                    ? tintColor.withValues(alpha: 0.6)
                                    : borderColor,
                                width: i == effectiveValue ? 2 : 1,
                              ),
                            ),
                            child: Text(
                              _autonomyLabels[i]!.$1,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: i == effectiveValue
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: i == effectiveValue ? tintColor : hintColor,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.error_outline, size: 20, color: Colors.red.shade300),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    error!,
                    style: TextStyle(color: Colors.red.shade300, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
