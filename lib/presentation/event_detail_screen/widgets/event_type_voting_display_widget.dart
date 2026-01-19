// lib/presentation/event_detail_screen/widgets/event_type_voting_display_widget.dart
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';

class EventTypeVotingDisplayWidget extends StatelessWidget {
  final List<Map<String, dynamic>> votingOptions;
  final int? currentUserVoteId;
  final Function(int optionId) onVoteChanged;
  final bool votingClosed;

  const EventTypeVotingDisplayWidget({
    super.key,
    required this.votingOptions,
    required this.currentUserVoteId,
    required this.onVoteChanged,
    this.votingClosed = false,
  });

  int _getTotalVotes() {
      // 🔽 OPRAVA: Musí to být 'voteCount'
      return votingOptions.fold<int>(0, (sum, option) => sum + (option['voteCount'] as int? ?? 0));
  }

  double _getVotePercentage(int votes, int totalVotes) {
    if (totalVotes == 0) return 0.0;
    return (votes / totalVotes) * 100;
  }

  @override
  Widget build(BuildContext context) {
    final totalVotes = _getTotalVotes();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(4.w),
      margin: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(2.w),
                decoration: BoxDecoration(
                  color: colorScheme.secondary.withAlpha(26),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: CustomIconWidget(
                  iconName: 'poll',
                  color: colorScheme.secondary,
                  size: 20,
                ),
              ),
              SizedBox(width: 3.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Event Type Voting',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      '$totalVotes vote${totalVotes != 1 ? 's' : ''}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (votingClosed)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 1.h),
                  decoration: BoxDecoration(
                    color: colorScheme.error.withAlpha(26),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'CLOSED',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 3.h),

          // --- 🔽 TOTO JE PŘEPSANÁ ČÁST 🔽 ---
          ...votingOptions.map((optionData) {
            // Rozbalíme data z backendu
            final optionMap = optionData['option'] as Map<String, dynamic>?;
            if (optionMap == null) {
              return const SizedBox.shrink(); // Přeskočit neplatnou možnost
            }
            final option = Map<String, dynamic>.from(optionMap);
            
            // 🔽 OPRAVA 2: Správné parsování 'ID' s pojistkou
            final int? optionId = option['ID'] as int?;
            if (optionId == null) {
              return const SizedBox.shrink(); // Přeskočit neplatnou možnost
            }

            final String title = option['Title'] ?? 'No Title';
            final String description = option['Description'] ?? '';
            final String pictureUrl = option['PictureURL'] ?? '';
            
            // 🔽 OPRAVA 3: Backend posílá 'voteCount', ne 'votes'
            final int votes = optionData['voteCount'] as int? ?? 0;
            
            // Zjistíme, jestli je vybraná
            final bool isSelected = currentUserVoteId == optionId;
            final double percentage = _getVotePercentage(votes, totalVotes);

            return Container(
              margin: EdgeInsets.only(bottom: 2.h),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => onVoteChanged(optionId),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: EdgeInsets.all(3.w),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? colorScheme.secondary.withAlpha(26)
                          : colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? colorScheme.secondary
                            : colorScheme.outline,
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            // Zobrazíme obrázek, pokud je
                            if (pictureUrl.isNotEmpty)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: CustomImageWidget(
                                  imageUrl: pictureUrl,
                                  width: 12.w,
                                  height: 12.w,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            if (pictureUrl.isNotEmpty)
                              SizedBox(width: 3.w),
                              
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: isSelected
                                          ? colorScheme.secondary
                                          : colorScheme.onSurface,
                                    ),
                                  ),
                                  if (description.isNotEmpty) ...[
                                    SizedBox(height: 0.5.h),
                                    Text(
                                      description,
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            SizedBox(width: 2.w),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                if (isSelected)
                                  CustomIconWidget(
                                    iconName: 'check_circle',
                                    color: colorScheme.secondary,
                                    size: 20,
                                  ),
                                SizedBox(height: 0.5.h),
                                Text(
                                  '$votes',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: isSelected
                                        ? colorScheme.secondary
                                        : colorScheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        SizedBox(height: 2.h),

                        // Vote percentage bar
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${percentage.toStringAsFixed(1)}%',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: isSelected
                                        ? colorScheme.secondary
                                        : colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                if (votes > 0)
                                  Text(
                                    '$votes vote${votes != 1 ? 's' : ''}',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                            SizedBox(height: 1.h),
                            Container(
                              width: double.infinity,
                              height: 6,
                              decoration: BoxDecoration(
                                color: colorScheme.outline.withAlpha(77),
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: percentage / 100,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? colorScheme.secondary
                                        : colorScheme.primary,
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
          // --- 🔼 KONEC PŘEPSANÉ ČÁSTI 🔼 ---

          if (!votingClosed && currentUserVoteId != null) ...[
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(3.w),
              decoration: BoxDecoration(
                color: colorScheme.tertiary.withAlpha(26),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  CustomIconWidget(
                    iconName: 'info',
                    color: colorScheme.tertiary,
                    size: 16,
                  ),
                  SizedBox(width: 2.w),
                  Expanded(
                    child: Text(
                      'Tap your selection again to unvote (TODO: backend logic)', // Unvote zatím neumíme
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.tertiary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}