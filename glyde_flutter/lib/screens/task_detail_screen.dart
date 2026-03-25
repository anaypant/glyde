import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:google_fonts/google_fonts.dart';

import '../config/nexus_config.dart';
import '../constants/theme.dart';
import '../models/task.dart';

/// Parses markdown into sections by ## headers for card-based layout.
List<({String title, String content})> _parseSections(String markdown) {
  final sections = <({String title, String content})>[];
  final parts = markdown.split(RegExp(r'\n## '));

  if (parts.isEmpty) return sections;

  // First part may be intro text without a header
  final first = parts[0].trim();
  if (first.isNotEmpty) {
    if (first.startsWith('##')) {
      final lines = first.split('\n');
      final title = lines[0].replaceFirst('##', '').trim();
      final content = lines.length > 1 ? lines.sublist(1).join('\n').trim() : '';
      sections.add((title: title, content: content));
    } else {
      sections.add((title: '', content: first));
    }
  }

  for (var i = 1; i < parts.length; i++) {
    final block = parts[i].trim();
    if (block.isEmpty) continue;
    final lines = block.split('\n');
    final title = lines[0].trim();
    final content = lines.length > 1 ? lines.sublist(1).join('\n').trim() : '';
    sections.add((title: title, content: content));
  }

  return sections;
}

/// Shows task detail as a modal bottom sheet.
///
/// Responsive: drag handle, constrained width on wide screens,
/// section cards for visual hierarchy. Aligns with Glyde's
/// simplicity, automation, and minimalism.
void showTaskDetailModal(BuildContext context, Task task) {
  final size = MediaQuery.sizeOf(context);
  final isNarrow = size.width < 600;
  final maxContentWidth = 560.0;

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _TaskDetailModal(
      task: task,
      maxHeight: size.height * 0.92,
      maxContentWidth: maxContentWidth,
      isNarrow: isNarrow,
    ),
  );
}

class _TaskDetailModal extends StatelessWidget {
  const _TaskDetailModal({
    required this.task,
    required this.maxHeight,
    required this.maxContentWidth,
    required this.isNarrow,
  });

  final Task task;
  final double maxHeight;
  final double maxContentWidth;
  final bool isNarrow;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkBackground : AppColors.lightBackground;
    final text = isDark ? AppColors.darkText : AppColors.lightText;
    final hint = isDark ? AppColors.darkTabIconDefault : AppColors.lightTabIconDefault;
    final tint = isDark ? AppColors.darkTint : AppColors.lightTint;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    final horizontalPadding = isNarrow ? 20.0 : 28.0;
    final baseTextStyle = GoogleFonts.roboto(fontSize: isNarrow ? 14 : 15, height: 1.55);

    final sections = _parseSections(task.description);

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border.all(color: border.withValues(alpha: 0.5)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 4),
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: hint.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(horizontalPadding, 8, horizontalPadding, isNarrow ? 24 : 32),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxContentWidth),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title
                      Text(
                        task.title,
                        style: GoogleFonts.roboto(
                          fontSize: isNarrow ? 20 : 22,
                          fontWeight: FontWeight.w600,
                          color: text,
                          height: 1.3,
                        ),
                      ),
                      if (task.reason != null) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(Icons.schedule_outlined, size: 14, color: hint),
                            const SizedBox(width: 6),
                            Text(
                              task.reason!,
                              style: TextStyle(
                                fontSize: 13,
                                color: hint,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 24),

                      // Section cards
                      if (sections.isEmpty)
                        _buildMarkdownBlock(task.description, baseTextStyle, text, tint)
                      else
                        ...sections.map((s) => _SectionCard(
                              title: s.title,
                              content: s.content,
                              baseTextStyle: baseTextStyle,
                              textColor: text,
                              hintColor: hint,
                              tintColor: tint,
                              borderColor: border,
                            )),

                      // Property images carousel (when available)
                      if (task.propertyImages.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Property Photos',
                          style: GoogleFonts.roboto(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: hint,
                            letterSpacing: 0.4,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _PropertyImageCarousel(
                          urls: task.propertyImages,
                          tintColor: tint,
                          borderColor: border,
                        ),
                        const SizedBox(height: 8),
                      ],

                      const SizedBox(height: 16),

                      // Done button
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: FilledButton.styleFrom(
                            backgroundColor: tint.withValues(alpha: 0.15),
                            foregroundColor: tint,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                          child: Text(
                            'Got it',
                            style: GoogleFonts.roboto(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMarkdownBlock(String content, TextStyle baseTextStyle, Color text, Color tint) {
    return MarkdownBody(
      data: content,
      styleSheet: _markdownStyleSheet(baseTextStyle, text, tint),
      shrinkWrap: true,
      fitContent: true,
    );
  }

  MarkdownStyleSheet _markdownStyleSheet(TextStyle baseTextStyle, Color text, Color tint) {
    return MarkdownStyleSheet(
      p: baseTextStyle.copyWith(color: text),
      listBullet: baseTextStyle.copyWith(color: text),
      listIndent: 24.0,
      h1: baseTextStyle.copyWith(
        color: text,
        fontWeight: FontWeight.bold,
        fontSize: 18,
      ),
      h2: baseTextStyle.copyWith(
        color: text,
        fontWeight: FontWeight.bold,
        fontSize: 16,
      ),
      h3: baseTextStyle.copyWith(
        color: text,
        fontWeight: FontWeight.bold,
        fontSize: 15,
      ),
      strong: baseTextStyle.copyWith(color: text, fontWeight: FontWeight.bold),
      em: baseTextStyle.copyWith(color: text, fontStyle: FontStyle.italic),
      blockquote: baseTextStyle.copyWith(color: text.withValues(alpha: 0.9)),
      blockquoteDecoration: BoxDecoration(
        border: Border(
          left: BorderSide(color: tint.withValues(alpha: 0.5), width: 4),
        ),
      ),
      code: baseTextStyle.copyWith(
        color: text,
        fontFamily: 'monospace',
        backgroundColor: text.withValues(alpha: 0.1),
      ),
      codeblockDecoration: BoxDecoration(
        color: text.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(6),
      ),
    );
  }
}

/// Horizontal carousel of property images (hero/og:image from listing pages).
class _PropertyImageCarousel extends StatelessWidget {
  const _PropertyImageCarousel({
    required this.urls,
    required this.tintColor,
    required this.borderColor,
  });

  final List<String> urls;
  final Color tintColor;
  final Color borderColor;

  /// Route external CDN image URLs through our backend proxy so Flutter Web
  /// can load them without being blocked by CORS (Redfin CDN has no
  /// Access-Control-Allow-Origin header).
  static String _proxiedUrl(String url) {
    final encoded = Uri.encodeComponent(url);
    return '${NexusConfig.nexusApiBaseUrl}/nexus/images/proxy?url=$encoded';
  }

  @override
  Widget build(BuildContext context) {
    if (urls.isEmpty) return const SizedBox.shrink();

    const itemHeight = 180.0;
    const itemWidth = 260.0;
    const spacing = 12.0;

    return SizedBox(
      height: itemHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: urls.length,
        separatorBuilder: (_, __) => const SizedBox(width: spacing),
        itemBuilder: (context, i) {
          final url = _proxiedUrl(urls[i]);
          return ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: itemWidth,
              child: Image.network(
                url,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Container(
                    color: tintColor.withValues(alpha: 0.06),
                    alignment: Alignment.center,
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: tintColor.withValues(alpha: 0.6),
                        value: loadingProgress.expectedTotalBytes != null
                            ? loadingProgress.cumulativeBytesLoaded /
                                (loadingProgress.expectedTotalBytes ?? 1)
                            : null,
                      ),
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) => Container(
                  color: tintColor.withValues(alpha: 0.06),
                  alignment: Alignment.center,
                  child: Icon(Icons.image_not_supported_outlined, color: tintColor.withValues(alpha: 0.4)),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.content,
    required this.baseTextStyle,
    required this.textColor,
    required this.hintColor,
    required this.tintColor,
    required this.borderColor,
  });

  final String title;
  final String content;
  final TextStyle baseTextStyle;
  final Color textColor;
  final Color hintColor;
  final Color tintColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: tintColor.withValues(alpha: 0.04),
        border: Border.all(color: borderColor.withValues(alpha: 0.6)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title.isNotEmpty) ...[
            Row(
              children: [
                Container(
                  width: 4,
                  height: 18,
                  decoration: BoxDecoration(
                    color: tintColor.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: baseTextStyle.copyWith(
                    color: textColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          MarkdownBody(
            data: content,
            styleSheet: MarkdownStyleSheet(
              p: baseTextStyle.copyWith(color: textColor),
              listBullet: baseTextStyle.copyWith(color: textColor),
              listIndent: 22.0,
              h1: baseTextStyle.copyWith(
                color: textColor,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
              h2: baseTextStyle.copyWith(
                color: textColor,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
              h3: baseTextStyle.copyWith(
                color: textColor,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
              strong: baseTextStyle.copyWith(color: textColor, fontWeight: FontWeight.bold),
              em: baseTextStyle.copyWith(color: textColor, fontStyle: FontStyle.italic),
              a: baseTextStyle.copyWith(
                color: tintColor,
                decoration: TextDecoration.underline,
                decorationColor: tintColor,
              ),
              blockquote: baseTextStyle.copyWith(color: textColor.withValues(alpha: 0.9)),
              blockquoteDecoration: BoxDecoration(
                border: Border(
                  left: BorderSide(color: tintColor.withValues(alpha: 0.5), width: 4),
                ),
              ),
              code: baseTextStyle.copyWith(
                color: textColor,
                fontFamily: 'monospace',
                backgroundColor: textColor.withValues(alpha: 0.1),
              ),
              codeblockDecoration: BoxDecoration(
                color: textColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            shrinkWrap: true,
            fitContent: true,
          ),
        ],
      ),
    );
  }
}

/// Full-screen fallback (e.g. when opened from deep link).
/// Uses same content layout as modal.
class TaskDetailScreen extends StatelessWidget {
  const TaskDetailScreen({super.key, required this.task});

  final Task task;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isNarrow = size.width < 600;
    final maxContentWidth = 560.0;
    final horizontalPadding = isNarrow ? 20.0 : 28.0;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkBackground : AppColors.lightBackground;
    final text = isDark ? AppColors.darkText : AppColors.lightText;
    final hint = isDark ? AppColors.darkTabIconDefault : AppColors.lightTabIconDefault;
    final tint = isDark ? AppColors.darkTint : AppColors.lightTint;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    final baseTextStyle = GoogleFonts.roboto(fontSize: isNarrow ? 14 : 15, height: 1.55);
    final sections = _parseSections(task.description);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        foregroundColor: text,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          task.actionLabel,
          style: GoogleFonts.roboto(fontSize: 16, fontWeight: FontWeight.w600, color: text),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 16),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxContentWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    style: GoogleFonts.roboto(
                      fontSize: isNarrow ? 20 : 22,
                      fontWeight: FontWeight.w600,
                      color: text,
                      height: 1.3,
                    ),
                  ),
                  if (task.reason != null) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.schedule_outlined, size: 14, color: hint),
                        const SizedBox(width: 6),
                        Text(
                          task.reason!,
                          style: TextStyle(fontSize: 13, color: hint, fontStyle: FontStyle.italic),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 24),
                  if (sections.isEmpty)
                    MarkdownBody(
                      data: task.description,
                      styleSheet: MarkdownStyleSheet(
                        p: baseTextStyle.copyWith(color: text),
                        listBullet: baseTextStyle.copyWith(color: text),
                        listIndent: 24.0,
                        h2: baseTextStyle.copyWith(
                          color: text,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                        strong: baseTextStyle.copyWith(color: text, fontWeight: FontWeight.bold),
                        a: baseTextStyle.copyWith(color: tint),
                      ),
                      shrinkWrap: true,
                      fitContent: true,
                    )
                  else
                    ...sections.map((s) => _SectionCard(
                          title: s.title,
                          content: s.content,
                          baseTextStyle: baseTextStyle,
                          textColor: text,
                          hintColor: hint,
                          tintColor: tint,
                          borderColor: border,
                        )),
                  if (task.propertyImages.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Property Photos',
                      style: GoogleFonts.roboto(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: hint,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _PropertyImageCarousel(
                      urls: task.propertyImages,
                      tintColor: tint,
                      borderColor: border,
                    ),
                    const SizedBox(height: 16),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
