import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';

class ParticipantListWidget extends StatefulWidget {
  final Map<String, List<Map<String, dynamic>>> participantsByVote;

  const ParticipantListWidget({
    super.key,
    required this.participantsByVote,
  });

  @override
  State<ParticipantListWidget> createState() => _ParticipantListWidgetState();
}

class _ParticipantListWidgetState extends State<ParticipantListWidget> {
  final Map<String, bool> _expandedSections = {
    'Yes': true,
    'Maybe': false,
    'No': false,
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
      decoration: BoxDecoration(
        color: AppTheme.darkTheme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.all(4.w),
            child: Text(
              'Participants',
              style: AppTheme.darkTheme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppTheme.darkTheme.colorScheme.onSurface,
              ),
            ),
          ),
          ...widget.participantsByVote.entries.map((entry) {
            return _buildParticipantSection(entry.key, entry.value);
          }),
        ],
      ),
    );
  }

  Widget _buildParticipantSection(
      String voteType, List<Map<String, dynamic>> participants) {
    final bool isExpanded = _expandedSections[voteType] ?? false;
    final Color sectionColor = _getVoteColor(voteType);

    return Column(
      children: [
        InkWell(
          onTap: () {
            setState(() {
              _expandedSections[voteType] = !isExpanded;
            });
          },
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
            child: Row(
              children: [
                Container(
                  width: 4.w,
                  height: 4.w,
                  decoration: BoxDecoration(
                    color: sectionColor,
                    shape: BoxShape.circle,
                  ),
                ),
                SizedBox(width: 3.w),
                Expanded(
                  child: Text(
                    '$voteType (${participants.length})',
                    style: AppTheme.darkTheme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: AppTheme.darkTheme.colorScheme.onSurface,
                    ),
                  ),
                ),
                CustomIconWidget(
                  iconName: isExpanded ? 'expand_less' : 'expand_more',
                  color: AppTheme.darkTheme.colorScheme.onSurfaceVariant,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
        if (isExpanded) ...[
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 4.w),
            child: participants.isEmpty
                ? Container(
                    padding: EdgeInsets.symmetric(vertical: 2.h),
                    child: Text(
                      'No participants yet',
                      style: AppTheme.darkTheme.textTheme.bodySmall?.copyWith(
                        color: AppTheme.darkTheme.colorScheme.onSurfaceVariant,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  )
                : Wrap(
                    spacing: 2.w,
                    runSpacing: 1.h,
                    children: participants.map((participant) {
                      return _buildParticipantAvatar(participant);
                    }).toList(),
                  ),
          ),
          SizedBox(height: 2.h),
        ],
        if (widget.participantsByVote.entries.last.key != voteType)
          Divider(
            height: 1,
            color:
                AppTheme.darkTheme.colorScheme.outline.withValues(alpha: 0.2),
          ),
      ],
    );
  }

  Widget _buildParticipantAvatar(Map<String, dynamic> participant) {
    return GestureDetector(
      onLongPress: () => _showParticipantDetails(participant),
      child: Column(
        children: [
          Container(
            width: 12.w,
            height: 12.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppTheme.darkTheme.colorScheme.outline
                    .withValues(alpha: 0.2),
                width: 1,
              ),
            ),
            child: ClipOval(
              child: CustomImageWidget(
                imageUrl: participant['avatar'] as String,
                width: 12.w,
                height: 12.w,
                fit: BoxFit.cover,
                semanticLabel: participant['semanticLabel'] as String,
              ),
            ),
          ),
          SizedBox(height: 0.5.h),
          SizedBox(
            width: 12.w,
            child: Text(
              (participant['name'] as String).split(' ').first,
              style: AppTheme.darkTheme.textTheme.labelSmall?.copyWith(
                color: AppTheme.darkTheme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Color _getVoteColor(String voteType) {
    switch (voteType) {
      case 'Yes':
        return AppTheme.darkTheme.colorScheme.tertiary;
      case 'Maybe':
        return AppTheme.darkTheme.colorScheme.secondary;
      case 'No':
        return AppTheme.darkTheme.colorScheme.error;
      default:
        return AppTheme.darkTheme.colorScheme.primary;
    }
  }

  void _showParticipantDetails(Map<String, dynamic> participant) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: EdgeInsets.all(4.w),
        decoration: BoxDecoration(
          color: AppTheme.darkTheme.colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 12.w,
              height: 0.5.h,
              decoration: BoxDecoration(
                color: AppTheme.darkTheme.colorScheme.outline
                    .withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            SizedBox(height: 3.h),
            Container(
              width: 20.w,
              height: 20.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppTheme.darkTheme.colorScheme.outline
                      .withValues(alpha: 0.2),
                  width: 2,
                ),
              ),
              child: ClipOval(
                child: CustomImageWidget(
                  imageUrl: participant['avatar'] as String,
                  width: 20.w,
                  height: 20.w,
                  fit: BoxFit.cover,
                  semanticLabel: participant['semanticLabel'] as String,
                ),
              ),
            ),
            SizedBox(height: 2.h),
            Text(
              participant['name'] as String,
              style: AppTheme.darkTheme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppTheme.darkTheme.colorScheme.onSurface,
              ),
            ),
            if (participant['role'] != null) ...[
              SizedBox(height: 1.h),
              Text(
                participant['role'] as String,
                style: AppTheme.darkTheme.textTheme.bodySmall?.copyWith(
                  color: AppTheme.darkTheme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            SizedBox(height: 3.h),
          ],
        ),
      ),
    );
  }
}
