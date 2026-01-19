// lib/presentation/create_event_screen/widgets/voting_configuration_widget.dart
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';
import './event_type_voting_widget.dart';

class VotingConfigurationWidget extends StatefulWidget {
  final bool enableAttendanceVoting;
  final bool enableEventTypeVoting;
  final List<Map<String, String>> eventTypeOptions;
  final ValueChanged<bool> onAttendanceVotingChanged;
  final ValueChanged<bool> onEventTypeVotingChanged;
  final ValueChanged<List<Map<String, String>>> onEventTypeOptionsChanged;

  const VotingConfigurationWidget({
    super.key,
    required this.enableAttendanceVoting,
    required this.enableEventTypeVoting,
    required this.eventTypeOptions,
    required this.onAttendanceVotingChanged,
    required this.onEventTypeVotingChanged,
    required this.onEventTypeOptionsChanged,
  });

  @override
  State<VotingConfigurationWidget> createState() =>
      _VotingConfigurationWidgetState();
}

class _VotingConfigurationWidgetState extends State<VotingConfigurationWidget> {
  
  // --- 🔽 NOVÁ LOGIKA PRO PŘEPÍNÁNÍ 🔽 ---
  void _handleAttendanceVotingChange(bool value) {
    widget.onAttendanceVotingChanged(value);
    // Pokud zapneme Attendance, musíme vypnout Event Type
    if (value && widget.enableEventTypeVoting) {
      widget.onEventTypeVotingChanged(false);
    }
  }

  void _handleEventTypeVotingChange(bool value) {
    widget.onEventTypeVotingChanged(value);
    // Pokud zapneme Event Type, musíme vypnout Attendance
    if (value && widget.enableAttendanceVoting) {
      widget.onAttendanceVotingChanged(false);
    }
  }
  // --- 🔼 KONEC NOVÉ LOGIKY 🔼 ---


  @override
  Widget build(BuildContext context) {
    // Změnil jsem AppTheme.darkTheme na Theme.of(context)
    return SingleChildScrollView(
      padding: EdgeInsets.all(4.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Voting Configuration',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 1.h),
          Text(
            'Configure voting options for your event. You can enable either attendance voting OR event type voting.', // Upravený text
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          SizedBox(height: 4.h),

          // Attendance Voting Section
          Container(
            padding: EdgeInsets.all(4.w),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Theme.of(context).colorScheme.outline,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(2.w),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.tertiary.withAlpha(26),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: CustomIconWidget(
                        iconName: 'how_to_vote',
                        color: Theme.of(context).colorScheme.tertiary,
                        size: 20,
                      ),
                    ),
                    SizedBox(width: 3.w),
                    Expanded(
                      child: Text(
                        'Attendance Voting',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Switch(
                      value: widget.enableAttendanceVoting,
                      onChanged: _handleAttendanceVotingChange, // 👈 POUŽITÁ NOVÁ FUNKCE
                    ),
                  ],
                ),
                SizedBox(height: 2.h),
                Text(
                  'Allow participants to vote on their attendance with Yes, Maybe, or No options. This helps you gauge expected turnout.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                if (widget.enableAttendanceVoting) ...[
                  SizedBox(height: 2.h),
                  Container(
                    padding: EdgeInsets.all(3.w),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.tertiary.withAlpha(13),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildVotePreview(
                            'Yes',
                            Theme.of(context).colorScheme.tertiary,
                            'check_circle'),
                        _buildVotePreview(
                            'Maybe',
                            Theme.of(context).colorScheme.secondary,
                            'help_outline'),
                        _buildVotePreview('No',
                            Theme.of(context).colorScheme.error, 'cancel'),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(height: 3.h),

          // Event Type Voting Section
          Container(
            padding: EdgeInsets.all(4.w),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Theme.of(context).colorScheme.outline,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(2.w),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.secondary.withAlpha(26),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: CustomIconWidget(
                        iconName: 'poll',
                        color: Theme.of(context).colorScheme.secondary,
                        size: 20,
                      ),
                    ),
                    SizedBox(width: 3.w),
                    Expanded(
                      child: Text(
                        'Event Type Voting',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Switch(
                      value: widget.enableEventTypeVoting,
                      onChanged: _handleEventTypeVotingChange, // 👈 POUŽITÁ NOVÁ FUNKCE
                    ),
                  ],
                ),
                SizedBox(height: 2.h),
                Text(
                  'Let participants vote on different activity options for the event. Perfect for group decisions like "Where should we meet?"', // Zkráceno
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                if (widget.enableEventTypeVoting) ...[
                  SizedBox(height: 3.h),
                  EventTypeVotingWidget(
                    eventTypeOptions: widget.eventTypeOptions,
                    onOptionsChanged: widget.onEventTypeOptionsChanged,
                  ),
                ],
              ],
            ),
          ),
          SizedBox(height: 4.h),

          // Summary Section
          if (widget.enableAttendanceVoting ||
              widget.enableEventTypeVoting) ...[
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(4.w),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withAlpha(13),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Theme.of(context).colorScheme.primary.withAlpha(77),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CustomIconWidget(
                        iconName: 'info',
                        color: Theme.of(context).colorScheme.primary,
                        size: 20,
                      ),
                      SizedBox(width: 2.w),
                      Text(
                        'Voting Summary',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 2.h),
                  if (widget.enableAttendanceVoting) ...[
                    Row(
                      children: [
                        CustomIconWidget(
                          iconName: 'check',
                          color: Theme.of(context).colorScheme.tertiary,
                          size: 16,
                        ),
                        SizedBox(width: 2.w),
                        Text(
                          'Attendance voting enabled (Yes/Maybe/No)',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                    SizedBox(height: 1.h),
                  ],
                  if (widget.enableEventTypeVoting) ...[
                    Row(
                      children: [
                        CustomIconWidget(
                          iconName: 'check',
                          color: Theme.of(context).colorScheme.tertiary,
                          size: 16,
                        ),
                        SizedBox(width: 2.w),
                        Text(
                          'Event type voting enabled (${widget.eventTypeOptions.length} options)',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(height: 2.h),
          ],
        ],
      ),
    );
  }

  Widget _buildVotePreview(String label, Color color, String iconName) {
    return Column(
      children: [
        Container(
          padding: EdgeInsets.all(2.w),
          decoration: BoxDecoration(
            color: color.withAlpha(26),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withAlpha(77)),
          ),
          child: CustomIconWidget(
            iconName: iconName,
            color: color,
            size: 16,
          ),
        ),
        SizedBox(height: 1.h),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: color,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}