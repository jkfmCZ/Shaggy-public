// lib/presentation/group_detail_screen/widgets/leaderboard_tab_widget.dart
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import '../../../core/app_export.dart';

class LeaderboardTabWidget extends StatefulWidget {
  final List<Map<String, dynamic>> entries;
  final Future<void> Function() onRefresh; // Upraveno pro async

  const LeaderboardTabWidget({
    super.key,
    required this.entries,
    required this.onRefresh,
  });

  @override
  State<LeaderboardTabWidget> createState() => _LeaderboardTabWidgetState();
}

class _LeaderboardTabWidgetState extends State<LeaderboardTabWidget> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (widget.entries.isEmpty) {
      return _buildEmptyState(context);
    }

    return RefreshIndicator(
      onRefresh: widget.onRefresh, // Přímo použijeme funkci
      color: theme.colorScheme.primary,
      child: ListView.builder(
        padding: EdgeInsets.all(4.w),
        itemCount: widget.entries.length,
        itemBuilder: (context, index) {
          final entry = widget.entries[index];
          final userMap = entry['user'] as Map<String, dynamic>? ?? {};
            
            // Čteme data z Go backendu
            final userAvatar = userMap['pictureURL'] as String? ?? ''; // 👈 OPRAVA
            final userName = "${userMap['firstName'] ?? ''} ${userMap['lastName'] ?? ''}".trim(); // 👈 OPRAVA
            final userScore = entry['score'] as int? ?? 0;

          return _buildLeaderboardCard(
            context,
            index: index,
            avatarUrl: userAvatar,
            name: userName.isEmpty ? 'Unknown User' : userName,
            score: userScore,
          );
        },
      ),
    );
  }

  Widget _buildLeaderboardCard(BuildContext context, {
    required int index,
    required String avatarUrl,
    required String name,
    required int score,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    Color? tileColor;
    Color? trophyColor;
    Color? rankColor = colorScheme.onSurfaceVariant;

    // Speciální styl pro top 3
    if (index == 0) {
      tileColor = Colors.amber.withOpacity(0.1);
      trophyColor = Colors.amber[600];
      rankColor = trophyColor;
    } else if (index == 1) {
      tileColor = Colors.grey.withOpacity(0.2);
      trophyColor = Colors.grey[500];
      rankColor = trophyColor;
    } else if (index == 2) {
      tileColor = Color(0xFFC38B5A).withOpacity(0.15); // Bronze
      trophyColor = Color(0xFFC38B5A);
      rankColor = trophyColor;
    }

    return Card(
      elevation: 0,
      color: tileColor ?? theme.colorScheme.surface,
      margin: EdgeInsets.only(bottom: 2.h),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: trophyColor ?? theme.colorScheme.outline.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: ListTile(
        contentPadding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.h),
        leading: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Pořadí
            Container(
              width: 9.w,
              alignment: Alignment.center,
              child: (trophyColor != null)
                  ? CustomIconWidget(iconName: 'emoji_events', color: trophyColor, size: 28)
                  : Text(
                      '${index + 1}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: rankColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
            SizedBox(width: 2.w),
            // Avatar
            CircleAvatar(
              radius: 20,
              backgroundColor: colorScheme.surfaceContainerHighest,
              backgroundImage: (avatarUrl.isNotEmpty) ? NetworkImage(avatarUrl) : null,
              child: (avatarUrl.isEmpty)
                  ? Text(name.isNotEmpty ? name[0].toUpperCase() : 'U')
                  : null,
            ),
          ],
        ),
        title: Text(
          name,
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '$score',
              style: theme.textTheme.titleMedium?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              'points',
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: EdgeInsets.all(8.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 20.w,
              height: 20.w,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: CustomIconWidget(
                iconName: 'emoji_events',
                color: theme.colorScheme.primary,
                size: 8.w,
              ),
            ),
            SizedBox(height: 3.h),
            Text(
              'Leaderboard is Empty',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 1.h),
            Text(
              'Attend events by voting "Yes" to start earning points and climb the ranks!',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}