// lib/presentation/group_detail_screen/widgets/events_tab_widget.dart

import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';
import './event_card_widget.dart';

class EventsTabWidget extends StatefulWidget {
  final List<Map<String, dynamic>> events;
  final VoidCallback onRefresh;
  final Function(Map<String, dynamic>) onEventTap;
  final Function(Map<String, dynamic>)? onEventLongPress;
  final VoidCallback onCreateEvent; // 👈 NOVÁ PROMĚNNÁ

  const EventsTabWidget({
    super.key,
    required this.events,
    required this.onRefresh,
    required this.onEventTap,
    this.onEventLongPress,
    required this.onCreateEvent, // 👈 PŘIDÁNO DO KONSTRUKTORU
  });

  @override
  State<EventsTabWidget> createState() => _EventsTabWidgetState();
}

class _EventsTabWidgetState extends State<EventsTabWidget> {
  bool _isRefreshing = false;

  Future<void> _handleRefresh() async {
    setState(() {
      _isRefreshing = true;
    });

    // Simulate refresh delay
    await Future.delayed(Duration(milliseconds: 800));
    widget.onRefresh();

    setState(() {
      _isRefreshing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.events.isEmpty) {
      return _buildEmptyState(context); // Musíme poslat 'context'
    }

    return RefreshIndicator(
      onRefresh: _handleRefresh,
      color: Theme.of(context).colorScheme.primary, // Použito téma
      child: ListView.builder(
        physics: AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(top: 2.h, bottom: 10.h),
        itemCount: widget.events.length,
        itemBuilder: (context, index) {
          final event = widget.events[index];
          return EventCardWidget(
            eventData: event,
            onTap: () => widget.onEventTap(event),
            onLongPress: widget.onEventLongPress != null
                ? () => widget.onEventLongPress!(event)
                : null,
          );
        },
      ),
    );
  }

  // 🔽 Funkce teď přijímá 'context' 🔽
  Widget _buildEmptyState(BuildContext context) {
    // Nahradil jsem AppTheme.darkTheme za Theme.of(context)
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
                color: Theme.of(context).colorScheme.primary.withOpacity(0.1), // Opraveno
                shape: BoxShape.circle,
              ),
              child: CustomIconWidget(
                iconName: 'event',
                color: Theme.of(context).colorScheme.primary,
                size: 8.w,
              ),
            ),
            SizedBox(height: 3.h),
            Text(
              'No Events Yet',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith( // Opraveno
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 1.h),
            Text(
              'Create your first group event to get started with planning activities together.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith( // Opraveno
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 4.h),
            ElevatedButton.icon(
              // 🔽 TADY JE TA OPRAVA 🔽
              onPressed: widget.onCreateEvent, // Volá funkci z group_detail_screen
              icon: CustomIconWidget(
                iconName: 'add',
                color: Colors.white,
                size: 20,
              ),
              label: Text('Create Event'),
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 1.5.h),
              ),
            ),
          ],
        ),
      ),
    );
  }
}