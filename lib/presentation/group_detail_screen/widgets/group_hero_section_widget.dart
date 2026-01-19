// lib/presentation/group_detail_screen/widgets/group_hero_section_widget.dart
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';

class GroupHeroSectionWidget extends StatelessWidget {
  final Map<String, dynamic> groupData;
  final VoidCallback onViewAllMembers;

  const GroupHeroSectionWidget({
    super.key,
    required this.groupData,
    required this.onViewAllMembers,
  });

  @override
  Widget build(BuildContext context) {
    // 🔽 Použijeme téma z KONTEXTU 🔽
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Čteme data z groupData
    final members = (groupData['members'] as List? ?? []);
    final displayMembers = members.take(4).toList(); // Ukážeme 4
    final memberCount = groupData['memberCount'] as int? ?? 0; // Bereme reálný počet
    final remainingCount = memberCount - displayMembers.length;

    return Container(
      height: 25.h,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
      ),
      child: Stack(
        children: [
          // Background Image
          ClipRRect(
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(20),
              bottomRight: Radius.circular(20),
            ),
            child: CustomImageWidget(
              imageUrl: groupData['image'] as String? ??
                  'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?fm=jpg&q=60&w=3000&ixlib=rb-4.0.3',
              width: double.infinity,
              height: 25.h,
              fit: BoxFit.cover,
              semanticLabel: groupData['imageSemanticLabel'] as String? ??
                  'Group activity photo',
            ),
          ),
          // Gradient Overlay
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(20),
                bottomRight: Radius.circular(20),
              ),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black.withOpacity(0.7), // Použito withOpacity
                ],
              ),
            ),
          ),
          // Content
          Positioned(
            bottom: 3.h,
            left: 4.w,
            right: 4.w,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Group Name and Member Count
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        groupData['name'] as String? ?? 'Group Name',
                        style: theme.textTheme.headlineSmall // Použito téma
                            ?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.h),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2), // Použito withOpacity
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        // 🔽 POUŽIJEME OPRAVENÝ POČET 🔽
                        '$memberCount member${memberCount != 1 ? 's' : ''}',
                        style:
                            theme.textTheme.bodySmall?.copyWith( // Použito téma
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 2.h),
                // Member Avatars and View All Button
                Row(
                  children: [
                    // --- 🔽 TADY JE OPRAVA AVATARŮ 🔽 ---
                    ...displayMembers.map((member) {
                      final memberMap = member as Map<String, dynamic>;
                      final avatarUrl = memberMap['avatar'] as String? ?? '';
                      final name = memberMap['name'] as String? ?? 'U';
                      
                      return Container(
                        margin: EdgeInsets.only(right: 1.w),
                        child: CircleAvatar(
                          radius: 2.5.h, // Větší kolečko
                          backgroundColor: colorScheme.surfaceContainerHighest,
                          backgroundImage: (avatarUrl.isNotEmpty && avatarUrl != 'https://lh3.googleusercontent.com/a/ACg8ocLdTvfCKc4K2UwniVq0rBXizmp8sMLZro91aFjH-79l_27ehw=s96-c')
                              ? NetworkImage(avatarUrl)
                              : null,
                          child: (avatarUrl.isEmpty || avatarUrl == 'https://lh3.googleusercontent.com/a/ACg8ocLdTvfCKc4K2UwniVq0rBXizmp8sMLZro91aFjH-79l_27ehw=s96-c')
                              ? Text(
                                  name[0].toUpperCase(),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                )
                              : null,
                        ),
                      );
                    }),
                    // --- 🔼 KONEC OPRAVY AVATARŮ 🔼 ---
                    
                    if (remainingCount > 0) ...[
                      SizedBox(width: 1.w),
                      CircleAvatar(
                        radius: 2.5.h,
                        backgroundColor: Colors.white.withOpacity(0.3), // Použito withOpacity
                        child: Text(
                          '+$remainingCount',
                          style:
                              theme.textTheme.bodySmall?.copyWith( // Použito téma
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                    Spacer(),
                    // View All Members Button
                    GestureDetector(
                      onTap: onViewAllMembers,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 4.w, vertical: 1.h),
                        decoration: BoxDecoration(
                          color: colorScheme.primary.withOpacity(0.9), // Použito téma
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'View All',
                              style: theme.textTheme.bodySmall // Použito téma
                                  ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(width: 1.w),
                            CustomIconWidget(
                              iconName: 'arrow_forward',
                              color: Colors.white,
                              size: 16,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}