// lib/presentation/group_detail_screen/widgets/event_card_widget.dart

import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:intl/intl.dart'; // 👈 PŘIDÁN IMPORT

import '../../../core/app_export.dart';

class EventCardWidget extends StatelessWidget {
  final Map<String, dynamic> eventData;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const EventCardWidget({
    super.key,
    required this.eventData,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // --- 🔽 ZDE JSOU OPRAVY 🔽 ---
    final voteStatus = eventData['userVoteStatus'] as String? ?? 'none';
    
    // 1. Čteme 'attendeeCount' přímo z dat
    final attendeeCount = eventData['attendeeCount'] as int? ?? 0;
    
    final eventDate =
        DateTime.tryParse(eventData['date'] as String? ?? '') ?? DateTime.now();
    final isUpcoming = eventDate.isAfter(DateTime.now());
    
    // 2. Čteme 'time' přímo z dat
    final eventTime = eventData['time'] as String? ?? 'N/A'; 
    // --- 🔼 KONEC OPRAV 🔼 ---


    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.h),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Event Header with Date and Status
            Container(
              padding: EdgeInsets.all(4.w),
              child: Row(
                children: [
                  // Date Container
                  Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.h),
                    decoration: BoxDecoration(
                      color: isUpcoming
                          ? colorScheme.primary.withOpacity(0.1)
                          : colorScheme.outline.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Text(
                          _formatDay(eventDate),
                          style: theme.textTheme.headlineSmall
                              ?.copyWith(
                            color: isUpcoming
                                ? colorScheme.primary
                                : colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          _formatMonth(eventDate),
                          style:
                              theme.textTheme.bodySmall?.copyWith(
                            color: isUpcoming
                                ? colorScheme.primary
                                : colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 3.w),
                  // Event Details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          eventData['title'] as String? ?? 'Event Title',
                          style: theme.textTheme.titleMedium
                              ?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 0.5.h),
                        Row(
                          children: [
                            CustomIconWidget(
                              iconName: 'location_on',
                              color: colorScheme.onSurfaceVariant,
                              size: 16,
                            ),
                            SizedBox(width: 1.w),
                            Expanded(
                              child: Text(
                                eventData['location'] as String? ??
                                    'Location TBD',
                                style: theme.textTheme.bodySmall
                                    ?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 0.5.h),
                        Row(
                          children: [
                            CustomIconWidget(
                              iconName: 'schedule',
                              color: colorScheme.onSurfaceVariant,
                              size: 16,
                            ),
                            SizedBox(width: 1.w),
                            Text(
                              eventTime, // Použito opravené
                              style: theme.textTheme.bodySmall
                                  ?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Vote Status Badge
                  _buildVoteStatusBadge(context, voteStatus), // Předáme context
                ],
              ),
            ),
            // Divider
            Container(
              height: 1,
              margin: EdgeInsets.symmetric(horizontal: 4.w),
              color: colorScheme.outline.withOpacity(0.2),
            ),
            // Footer with Attendees and Actions
            Container(
              padding: EdgeInsets.all(4.w),
              child: Row(
                children: [
                  // Attendee Count
                  Row(
                    children: [
                      CustomIconWidget(
                        iconName: 'people',
                        color: colorScheme.onSurfaceVariant,
                        size: 18,
                      ),
                      SizedBox(width: 1.w),
                      Text(
                        '$attendeeCount attending', // Použito opravené
                        style:
                            theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  Spacer(),
                  // Quick Action Button
                  if (isUpcoming)
                    Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 3.w, vertical: 0.8.h),
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Vote Now',
                            style: theme.textTheme.bodySmall
                                ?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(width: 1.w),
                          CustomIconWidget(
                            iconName: 'how_to_vote',
                            color: colorScheme.primary,
                            size: 14,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVoteStatusBadge(BuildContext context, String status) {
    // Teď máme 'context' a můžeme použít Theme.of(context)
    final colorScheme = Theme.of(context).colorScheme;

    Color badgeColor;
    Color textColor;
    String statusText;
    String iconName;

    switch (status.toLowerCase()) {
      case 'yes':
        badgeColor = colorScheme.tertiary;
        textColor = Colors.white; // Předpokládáme, že na terciární barvě je bílá
        statusText = 'Going';
        iconName = 'check_circle';
        break;
      case 'no':
        badgeColor = colorScheme.error;
        textColor = Colors.white; // Předpokládáme, že na chybové barvě je bílá
        statusText = 'Not Going';
        iconName = 'cancel';
        break;
      case 'maybe':
        badgeColor = colorScheme.secondary;
        textColor = Colors.white; // Předpokládáme, že na sekundární barvě je bílá
        statusText = 'Maybe';
        iconName = 'help';
        break;
      default:
        badgeColor = colorScheme.outline;
        textColor = colorScheme.onSurfaceVariant;
        statusText = 'No Vote';
        iconName = 'radio_button_unchecked';
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 0.8.h),
      decoration: BoxDecoration(
        color: badgeColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomIconWidget(
            iconName: iconName,
            color: textColor,
            size: 14,
          ),
          SizedBox(width: 1.w),
          Text(
            statusText,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: textColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDay(DateTime date) {
    return date.day.toString();
  }

  String _formatMonth(DateTime date) {
    // Použijeme 'intl' pro správné zkratky měsíců
    return DateFormat('MMM').format(date).toUpperCase();
  }
}