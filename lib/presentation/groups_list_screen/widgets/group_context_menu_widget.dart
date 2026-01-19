import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';
import '../../../widgets/custom_icon_widget.dart';

class GroupContextMenuWidget extends StatelessWidget {
  final Map<String, dynamic> group;
  final VoidCallback onLeaveGroup;
  final VoidCallback onMuteNotifications;
  final VoidCallback onGroupSettings;

  const GroupContextMenuWidget({
    super.key,
    required this.group,
    required this.onLeaveGroup,
    required this.onMuteNotifications,
    required this.onGroupSettings,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildMenuItem(
            context,
            icon: 'settings',
            title: 'Group Settings',
            onTap: onGroupSettings,
          ),
          Divider(height: 1, color: Theme.of(context).dividerColor),
          _buildMenuItem(
            context,
            icon: group['isMuted'] == true ? 'volume_up' : 'volume_off',
            title: group['isMuted'] == true
                ? 'Unmute Notifications'
                : 'Mute Notifications',
            onTap: onMuteNotifications,
          ),
          Divider(height: 1, color: Theme.of(context).dividerColor),
          _buildMenuItem(
            context,
            icon: 'exit_to_app',
            title: 'Leave Group',
            onTap: onLeaveGroup,
            isDestructive: true,
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem(
    BuildContext context, {
    required String icon,
    required String title,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
        child: Row(
          children: [
            CustomIconWidget(
              iconName: icon,
              color: isDestructive
                  ? Theme.of(context).colorScheme.error
                  : Theme.of(context).colorScheme.onSurface,
              size: 5.w,
            ),
            SizedBox(width: 3.w),
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: isDestructive
                          ? Theme.of(context).colorScheme.error
                          : Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
