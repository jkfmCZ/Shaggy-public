// lib/presentation/event_detail_screen/widgets/event_voting_widget.dart
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';

// 🔽 ZMĚNA: Přepnuto na StatelessWidget 🔽
class EventVotingWidget extends StatelessWidget {
  final String currentUserVote;
  final Function(String) onVoteChanged;
  final bool isVoting; // 👈 PŘIDÁNO: Abychom mohli zakázat tlačítka

  const EventVotingWidget({
    super.key,
    required this.currentUserVote,
    required this.onVoteChanged,
    this.isVoting = false, // 👈 PŘIDÁNO
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(4.w),
      margin: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
      decoration: BoxDecoration(
        color: AppTheme.darkTheme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05), // Opraveno
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Will you attend?',
            style: AppTheme.darkTheme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: AppTheme.darkTheme.colorScheme.onSurface,
            ),
          ),
          SizedBox(height: 2.h),
          Row(
            children: [
              Expanded(
                child: _buildVoteButton(
                  'Yes',
                  AppTheme.darkTheme.colorScheme.tertiary,
                  'check_circle',
                ),
              ),
              SizedBox(width: 3.w),
              Expanded(
                child: _buildVoteButton(
                  'Maybe',
                  AppTheme.darkTheme.colorScheme.secondary,
                  'help_outline',
                ),
              ),
              SizedBox(width: 3.w),
              Expanded(
                child: _buildVoteButton(
                  'No',
                  AppTheme.darkTheme.colorScheme.error,
                  'cancel',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildVoteButton(String vote, Color color, String iconName) {
    // 🔽 Logika 'isSelected' se teď spoléhá přímo na 'currentUserVote' 🔽
    final bool isSelected = currentUserVote == vote;

    return GestureDetector(
      // 🔽 Přidána kontrola 'isVoting' 🔽
      onTap: isVoting ? null : () => onVoteChanged(vote),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(vertical: 2.h, horizontal: 2.w),
        decoration: BoxDecoration(
          // 🔽 Opacity (průhlednost) se použije, pokud NENÍ vybráno 🔽
          color: isSelected ? color : color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : color.withOpacity(0.3),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Opacity( // 👈 Zabaleno Opacity pro 'isVoting'
          opacity: isVoting && !isSelected ? 0.5 : 1.0,
          child: Column(
            children: [
              CustomIconWidget(
                iconName: iconName,
                color: isSelected ? Colors.white : color,
                size: 24,
              ),
              SizedBox(height: 1.h),
              Text(
                vote,
                style: AppTheme.darkTheme.textTheme.labelMedium?.copyWith(
                  color: isSelected ? Colors.white : color,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}