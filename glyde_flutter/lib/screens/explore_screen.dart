import 'package:flutter/material.dart';
import '../constants/theme.dart';
import '../services/auth_service.dart';

const _floatingTabOffset = 96.0;

class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key, required this.onLoggedOut});

  final VoidCallback onLoggedOut;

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
                      onLoggedOut();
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
              const SizedBox(height: 32),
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
