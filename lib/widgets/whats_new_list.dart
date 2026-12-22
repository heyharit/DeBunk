import 'package:flutter/material.dart';

class WhatsNewList extends StatelessWidget {
  final List<Map<String, dynamic>> items;

  const WhatsNewList({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: items.map((item) {
        IconData icon;
        Color color;
        String label;

        final rawType = (item['type'] ?? '').toString().toLowerCase().trim();

        switch (rawType) {
          case 'fix':
          case 'bug':
            icon = Icons.bug_report_rounded;
            color = isDark ? Colors.redAccent.shade200 : Colors.red.shade700;
            label = "BUG FIX";
            break;
          case 'feature':
          case 'new':
            icon = Icons.auto_awesome_rounded;
            color = isDark
                ? Colors.purpleAccent.shade200
                : Colors.purple.shade700;
            label = "NEW FEATURE";
            break;
          case 'data':
          case 'college':
          case 'timetable':
            icon = Icons.school_rounded;
            color = isDark ? Colors.blueAccent.shade200 : Colors.blue.shade700;
            label = "DATA";
            break;
          case 'perf':
          case 'improvement':
            icon = Icons.bolt_rounded;
            color = isDark ? Colors.amberAccent.shade200 : Colors.amber.shade800;
            label = "IMPROVEMENT";
            break;
          case 'info':
          case 'notice':
          case 'announcement':
          default:
            icon = Icons.info_outline_rounded;
            color = isDark ? Colors.tealAccent.shade200 : Colors.teal.shade700;
            label = "INFO";
        }

        final title = (item['title'] ?? '').toString().trim();
        final text = (item['text'] ?? item['desc'] ?? item['description'] ?? '').toString().trim();

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: isDark ? 0.12 : 0.06),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: 0.25)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 18, color: color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                        color: color,
                      ),
                    ),
                    if (title.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          height: 1.3,
                        ),
                      ),
                    ],
                    if (text.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        text,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
