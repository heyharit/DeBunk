import 'dart:ui' as dart_ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:bunkmate/providers/attendance_provider.dart';
import 'package:bunkmate/widgets/custom_card.dart';
import 'package:bunkmate/helpers/toast_helper.dart';

class EventAttendanceCard extends StatelessWidget {
  const EventAttendanceCard({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AttendanceProvider>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final manualEvents = provider.eventAttendances;

    // Detect if text parser already picked up an event from pasted ERP text
    final textParsedEvents = provider.result.subjectStats.entries
        .where((entry) => entry.key.toLowerCase().endsWith('(event)'))
        .where((entry) => !manualEvents.any((m) =>
            entry.key.toLowerCase().startsWith(m.name.toLowerCase())))
        .toList();

    final hasAnyEvents = manualEvents.isNotEmpty || textParsedEvents.isNotEmpty;

    // Only show if user has pasted data or has added events
    if (provider.rawData.isEmpty && !hasAnyEvents) {
      return const SizedBox.shrink();
    }

    if (!hasAnyEvents) {
      // Sleek, minimal invitation banner when no event is added yet
      return CustomCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(isDark ? 0.2 : 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.festival_rounded,
                color: Colors.amber,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Event Hours?',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'e.g. College Fests',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.hintColor,
                    ),
                  ),
                ],
              ),
            ),
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text('Add'),
              onPressed: () => showEventAttendanceSheet(context),
            ),
          ],
        ),
      );
    }

    return CustomCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.amber.withOpacity(isDark ? 0.2 : 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.festival_rounded,
                  color: Colors.amber,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Fest & Event Attendance',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      'Counted in ERP aggregate attendance',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.hintColor,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.add_circle_outline_rounded),
                tooltip: 'Add another event',
                color: theme.colorScheme.primary,
                onPressed: () => showEventAttendanceSheet(context),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, thickness: 0.5),
          const SizedBox(height: 10),

          // Render Text-Parsed Events (Auto-detected from ERP copy)
          for (final autoEvent in textParsedEvents) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withOpacity(0.04)
                    : Colors.black.withOpacity(0.02),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Colors.greenAccent.withOpacity(isDark ? 0.3 : 0.5),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: Colors.green,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                autoEvent.value.name.replaceAll(' (Event)', ''),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.green.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'Auto-Detected',
                                style: TextStyle(
                                  color: Colors.green,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_formatHours(autoEvent.value.attended)} / ${_formatHours(autoEvent.value.conducted)} hrs attended (${_formatHours(autoEvent.value.absent)} hrs missed)',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.hintColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Render Manual Events
          for (final ev in manualEvents) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withOpacity(0.04)
                    : Colors.black.withOpacity(0.02),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Colors.amber.withOpacity(isDark ? 0.25 : 0.4),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ev.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_formatHours(ev.attendedHours)} / ${_formatHours(ev.totalHours)} hrs attended (${_formatHours(ev.absentHours)} hrs missed)',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.hintColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    tooltip: 'Edit Event',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => showEventAttendanceSheet(
                      context,
                      editingEvent: ev,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: Colors.redAccent,
                    ),
                    tooltip: 'Delete Event',
                    visualDensity: VisualDensity.compact,
                    onPressed: () async {
                      HapticFeedback.lightImpact();
                      await provider.deleteEventAttendance(ev.id);
                      showTopToast('🗑️ Removed ${ev.name}');
                    },
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                Icons.verified_rounded,
                size: 14,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Included in overall percentage, gauge, and safe skips.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.hintColor,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _formatHours(double val) {
    if (val % 1 == 0) return val.toInt().toString();
    return val.toStringAsFixed(1);
  }
}

/// Modal Bottom Sheet to add or edit Fest / Event hours
void showEventAttendanceSheet(
  BuildContext context, {
  EventAttendance? editingEvent,
}) {
  HapticFeedback.mediumImpact();
  final provider = context.read<AttendanceProvider>();
  final theme = Theme.of(context);
  final isDark = theme.brightness == Brightness.dark;

  final nameController = TextEditingController(
    text: editingEvent != null ? editingEvent.name : '',
  );
  final attendedController = TextEditingController(
    text: editingEvent != null ? _formatNum(editingEvent.attendedHours) : '',
  );
  final totalController = TextEditingController(
    text: editingEvent != null ? _formatNum(editingEvent.totalHours) : '',
  );

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          final attendedVal = double.tryParse(attendedController.text.trim());
          final totalVal = double.tryParse(totalController.text.trim());
          final hasInputs = attendedVal != null && totalVal != null;
          final attended = attendedVal ?? 0.0;
          final total = totalVal ?? 0.0;
          final absentVal = (total - attended).clamp(0.0, double.infinity);
          final pct = total > 0 ? (attended / total * 100) : 0.0;
          final isValid = hasInputs && total > 0 && attended <= total;

          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
              child: BackdropFilter(
                filter: dart_ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF1E1E1E).withOpacity(0.95)
                        : Colors.white.withOpacity(0.96),
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(32)),
                    border: Border(
                      top: BorderSide(
                        color: isDark
                            ? Colors.white12
                            : Colors.black.withOpacity(0.08),
                      ),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Grab Handle
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: theme.dividerColor.withOpacity(0.4),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Title
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.amber.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.festival_rounded,
                              color: Colors.amber,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  editingEvent != null
                                      ? 'Edit Fest / Event'
                                      : 'Add Fest / Event Hours',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                Text(
                                  'For fests included on your ERP dashboard',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.hintColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Event Name Field
                      TextField(
                        controller: nameController,
                        decoration: InputDecoration(
                          labelText: 'Event / Fest Name',
                          hintText: 'e.g. Techpravah 2026',
                          hintStyle: TextStyle(
                            color: theme.hintColor.withOpacity(0.38),
                            fontWeight: FontWeight.normal,
                          ),
                          prefixIcon: const Icon(Icons.bookmark_outline_rounded),
                          filled: true,
                          fillColor: isDark
                              ? Colors.white.withOpacity(0.04)
                              : Colors.black.withOpacity(0.03),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Attended & Total Hours Fields
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: attendedController,
                              keyboardType: const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              onChanged: (_) => setSheetState(() {}),
                              decoration: InputDecoration(
                                labelText: 'Attended (hrs)',
                                hintText: 'e.g. 3',
                                hintStyle: TextStyle(
                                  color: theme.hintColor.withOpacity(0.38),
                                  fontWeight: FontWeight.normal,
                                ),
                                prefixIcon: const Icon(
                                  Icons.check_circle_outline,
                                  color: Colors.green,
                                ),
                                filled: true,
                                fillColor: isDark
                                    ? Colors.white.withOpacity(0.04)
                                    : Colors.black.withOpacity(0.03),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: totalController,
                              keyboardType: const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              onChanged: (_) => setSheetState(() {}),
                              decoration: InputDecoration(
                                labelText: 'Total (hrs)',
                                hintText: 'e.g. 24',
                                hintStyle: TextStyle(
                                  color: theme.hintColor.withOpacity(0.38),
                                  fontWeight: FontWeight.normal,
                                ),
                                prefixIcon: const Icon(Icons.schedule_rounded),
                                filled: true,
                                fillColor: isDark
                                    ? Colors.white.withOpacity(0.04)
                                    : Colors.black.withOpacity(0.03),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Dynamic Live Summary Chip
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: !hasInputs
                              ? (isDark
                                  ? Colors.white.withOpacity(0.04)
                                  : Colors.black.withOpacity(0.03))
                              : (isValid
                                  ? Colors.amber.withOpacity(isDark ? 0.12 : 0.08)
                                  : Colors.red.withOpacity(0.08)),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: !hasInputs
                                ? (isDark ? Colors.white10 : Colors.black12)
                                : (isValid
                                    ? Colors.amber.withOpacity(0.3)
                                    : Colors.red.withOpacity(0.3)),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              !hasInputs
                                  ? Icons.festival_outlined
                                  : (isValid
                                      ? Icons.info_outline_rounded
                                      : Icons.warning_amber_rounded),
                              size: 16,
                              color: !hasInputs
                                  ? theme.hintColor
                                  : (isValid ? Colors.amber : Colors.red),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                !hasInputs
                                    ? 'Enter attended and total event hours above.'
                                    : (isValid
                                        ? 'Missed: ${EventAttendanceCard._formatHours(absentVal)} hrs  •  Attendance: ${pct.toStringAsFixed(1)}%'
                                        : (attended > total
                                            ? 'Attended hours cannot exceed total hours.'
                                            : 'Total hours must be greater than 0.')),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: !hasInputs
                                      ? theme.hintColor
                                      : (isValid
                                          ? (isDark ? Colors.amber.shade200 : Colors.amber.shade900)
                                          : Colors.red),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Save Button
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          onPressed: isValid
                              ? () async {
                                  HapticFeedback.mediumImpact();
                                  final nav = Navigator.of(ctx);
                                  final name = nameController.text.trim().isEmpty
                                      ? 'College Fest'
                                      : nameController.text.trim();
                                  await provider.addOrUpdateEventAttendance(
                                    id: editingEvent?.id,
                                    name: name,
                                    attendedHours: attended,
                                    totalHours: total,
                                  );
                                  nav.pop();
                                  showTopToast('🎪 $name hours saved!');
                                }
                              : null,
                          child: Text(
                            editingEvent != null ? 'Update Event' : 'Save Event',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

String _formatNum(double val) {
  if (val % 1 == 0) return val.toInt().toString();
  return val.toString();
}
