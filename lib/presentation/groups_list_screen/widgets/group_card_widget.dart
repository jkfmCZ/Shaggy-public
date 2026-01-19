// lib/presentation/groups_list_screen/widgets/group_card_widget.dart
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:intl/intl.dart'; // 👈 DŮLEŽITÝ IMPORT

import '../../../core/app_export.dart';

class GroupCardWidget extends StatelessWidget {
  final Map<String, dynamic> group;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const GroupCardWidget({
    super.key,
    required this.group,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // --- 🔽 TADY JE OPRAVA DAT 🔽 ---
    
    // 1. Čteme 'memberCount' přímo z backendu
    final memberCount = group['memberCount'] as int? ?? 0;
    final String memberCountText = '$memberCount member${memberCount != 1 ? 's' : ''}';

    // 2. Čteme a formátujeme datum z backendu
    String lastEventDate = 'No recent events';
    bool hasRecentActivity = false; // Default
    if (group['lastEventDate'] != null) {
      try {
        final DateTime parsedDate = DateTime.parse(group['lastEventDate'] as String);
        lastEventDate = DateFormat('MMM d, yyyy').format(parsedDate);
        hasRecentActivity = true; // Máme datum, je tam aktivita
      } catch (e) { /* Zůstane "No recent events" */ }
    }
    // --- 🔼 KONEC OPRAVY 🔼 ---


    return Container(
      margin: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.h),
      child: Material(
        elevation: 2,
        borderRadius: BorderRadius.circular(12),
        color: theme.cardColor,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: EdgeInsets.all(4.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            group['name'] as String? ?? 'Unnamed Group',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: 0.5.h),
                          Text(
                            group['description'] as String? ?? 'No description',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    if (hasRecentActivity)
                      Container(
                        width: 2.w,
                        height: 2.w,
                        decoration: BoxDecoration(
                          color: colorScheme.primary, 
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                SizedBox(height: 2.h),
                Row(
                  children: [
                    Expanded(
                      child: _buildMemberAvatars(context),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          memberCountText, // 👈 Použito opravené
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        SizedBox(height: 0.5.h),
                        Text(
                          lastEventDate, // 👈 Použito opravené
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMemberAvatars(BuildContext context) {
    // 'members' je seznam avatarů
    final members = (group['members'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final displayMembers = members.take(3).toList();
    
    // 'memberCount' je celkový počet
    final totalCount = group['memberCount'] as int? ?? 0;
    final remainingCount = totalCount - displayMembers.length;

    return Row(
      children: [
        ...displayMembers.map((member) => Container(
              margin: EdgeInsets.only(right: 1.w),
              child: CircleAvatar(
                radius: 3.w,
                backgroundColor:
                    Theme.of(context).colorScheme.surfaceContainerHighest,
                // Opravená logika pro zobrazení obrázku
                backgroundImage: (member['avatar'] != null && 
                                  (member['avatar'] as String).isNotEmpty && 
                                  member['avatar'] != 'https://lh3.googleusercontent.com/a/ACg8ocLdTvfCKc4K2UwniVq0rBXizmp8sMLZro91aFjH-79l_27ehw=s96-c')
                    ? NetworkImage(member['avatar'] as String)
                    : null,
                child: (member['avatar'] == null || 
                        (member['avatar'] as String).isEmpty || 
                        member['avatar'] == 'https://lh3.googleusercontent.com/a/ACg8ocLdTvfCKc4K2UwniVq0rBXizmp8sMLZro91aFjH-79l_27ehw=s96-c')
                    ? Text(
                        (member['name'] as String? ?? 'U')[0].toUpperCase(),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      )
                    : null,
              ),
            )),
        if (remainingCount > 0)
          Container(
            margin: EdgeInsets.only(right: 1.w),
            child: CircleAvatar(
              radius: 3.w,
              backgroundColor:
                  Theme.of(context).colorScheme.surfaceContainerHighest,
              child: Text(
                '+$remainingCount',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 8.sp,
                    ),
              ),
            ),
          ),
      ],
    );
  }
}