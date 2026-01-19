// lib/presentation/group_detail_screen/group_detail_screen.dart

import 'package:flutter/material.dart';
import 'package:groupsync/core/user_invite.dart';
import 'package:sizer/sizer.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:groupsync/core/auth_service.dart';
import 'package:groupsync/core/api_config.dart';
import 'package:intl/intl.dart';
import '../../core/app_export.dart';
import './widgets/events_tab_widget.dart';
import './widgets/leaderboard_tab_widget.dart';
import './widgets/group_hero_section_widget.dart';

class GroupDetailScreen extends StatefulWidget {
  const GroupDetailScreen({super.key});

  @override
  State<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends State<GroupDetailScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;

  late Map<String, dynamic> _groupData;
  late Future<List<dynamic>> _eventsFuture;
  late Future<List<dynamic>> _leaderboardFuture;
  bool _isInitialized = false;
  
  void _shareEvent(){
    InviteHelper.inviteToGroup(_groupData['id']);
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {});
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitialData();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _loadInitialData() {
    if (_isInitialized) return;

    final args = ModalRoute.of(context)!.settings.arguments;
    if (args == null) {
      if (mounted) Navigator.pop(context);
      return;
    }

    // final groupFromArgs = args as Map<String, dynamic>;
    final groupFromArgs = Map<String, dynamic>.from(args as Map<String, dynamic>);

    String? imageUrl = groupFromArgs['image_url'];

    // 1. Pokud je adresa prázdná (""), nastavíme ji na null
    // Tím se widgetu řekne "nemám obrázek, ukaž ten základní"
    if (imageUrl != null && imageUrl.trim().isEmpty) {
      imageUrl = null;
    }



    // 3. Uložíme výsledek (buď opravenou URL, nebo null) do klíče 'image'
    groupFromArgs['image'] = imageUrl;

    setState(() {
      _groupData = groupFromArgs;
      _isInitialized = true;
    });

    _eventsFuture = _fetchEvents(_groupData['id']);
    _leaderboardFuture = _fetchLeaderboard(_groupData['id']);
  }

Future<List<dynamic>> _fetchEvents(int groupId) async {
    final token = AuthService.instance.token;
    if (token == null) {
      if (mounted) Navigator.pushReplacementNamed(context, AppRoutes.login);
      throw Exception("User not logged in");
    }

    final response = await http.get(
      Uri.parse('${ApiConfig.apiUrl}/api/groups/$groupId/events'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      final dynamic decodedBody = jsonDecode(response.body);

      // Pokud je body null nebo to není seznam (např. prázdný objekt), vrátíme prázdný list []
      if (decodedBody == null || decodedBody is! List) {
        return [];
      }

      final List<dynamic> eventsResponse = decodedBody;

      return eventsResponse.map((responseData) {
        final eventMap = Map<String, dynamic>.from(responseData['event']);
        final int attendeeCount = responseData['attendeeCount'] as int? ?? 0;
        final String userVoteStatus =
            responseData['userVoteStatus'] as String? ?? 'none';

        String? formattedTime;
        if (eventMap['Date'] != null) {
          try {
            final DateTime parsedDate = DateTime.parse(eventMap['Date']);
            formattedTime = DateFormat('h:mm a').format(parsedDate);
          } catch (e) {}
        }

        return {
          'id': eventMap['ID'],
          'title': eventMap['Title'],
          'description': eventMap['Description'],
          'date': eventMap['Date'],
          'date_iso': eventMap['Date'], // Důležité pro Edit
          'location': eventMap['Location'],
          'latitude': eventMap['Latitude'],
          'longitude': eventMap['Longitude'],
          'time': formattedTime ?? 'N/A',
          'userVoteStatus': userVoteStatus.toLowerCase(),
          'attendeeCount': attendeeCount,
          'createdBy': 'N/A',
          'groupId': eventMap['GroupID'],
          'enableAttendanceVoting': eventMap['EnableAttendanceVoting'],
          'enableEventTypeVoting': eventMap['EnableEventTypeVoting'],
        };
      }).toList();
    } else {
      throw Exception('Failed to load events: ${response.body}');
    }
  }

  Future<List<dynamic>> _fetchLeaderboard(int groupId) async {
    final token = AuthService.instance.token;
    if (token == null) {
      if (mounted) Navigator.pushReplacementNamed(context, AppRoutes.login);
      throw Exception("User not logged in");
    }

    final response = await http.get(
      Uri.parse('${ApiConfig.apiUrl}/api/groups/$groupId/leaderboard'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as List<dynamic>;
    } else {
      throw Exception('Failed to load leaderboard: ${response.body}');
    }
  }

  // 🔽 TADY BYLA CHYBA - CHYBĚL 'await' 🔽
  Future<void> _refreshEvents() async {
    setState(() {
      _eventsFuture = _fetchEvents(_groupData['id']);
    });
    // Musíme vrátit Future<void> pro RefreshIndicator
    await _eventsFuture;
  }

  Future<void> _refreshLeaderboard() async {
    setState(() {
      _leaderboardFuture = _fetchLeaderboard(_groupData['id']);
    });
    await _leaderboardFuture;
  }

  void _testBackendPing() { /* ... */ }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return Scaffold(
        body: Center(
          child: CircularProgressIndicator(
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            SliverAppBar(
              expandedHeight: 25.h,
              floating: false,
              pinned: true,
              backgroundColor: Theme.of(context).colorScheme.surface,
              elevation: 0,
              leading: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: Container(
                   padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.3),
                      shape: BoxShape.circle),
                  child: CustomIconWidget(
                      iconName: 'arrow_back', color: Colors.white, size: 20),
                ),
              ),
              actions: [
                  IconButton(
                    onPressed: _shareEvent,
                    icon: Container(
                       padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: Colors.black.withOpacity(0.3), shape: BoxShape.circle),
                      child: CustomIconWidget(iconName: 'share', color: Colors.white, size: 20),
                    ),),


                
                IconButton(
                  onPressed: _showGroupOptions, // 👈 Propojeno
                  icon: Container(
                     padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.3),
                        shape: BoxShape.circle),
                    child: CustomIconWidget(
                        iconName: 'more_vert', color: Colors.white, size: 20),
                  ),
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: GroupHeroSectionWidget(
                  groupData: _groupData,
                  onViewAllMembers: _navigateToMembersList,
                ),
              ),
            ),
            SliverPersistentHeader(
              delegate: _SliverTabBarDelegate(
                TabBar(
                  controller: _tabController,
                  tabs: [
                    Tab(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CustomIconWidget(
                            iconName: 'event',
                            color: _tabController.index == 0
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text('Events'),
                        ],
                      ),
                    ),
                    Tab(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CustomIconWidget(
                            iconName: 'emoji_events',
                            color: _tabController.index == 1
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                            size: 18,
                          ),
                          SizedBox(width: 2.w),
                          Text('Leaderboard'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              pinned: true,
            ),
          ];
        },
        body: TabBarView(
          controller: _tabController,
          children: [
            // --- TAB 1: UDÁLOSTI ---
            FutureBuilder<List<dynamic>>(
              future: _eventsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: EdgeInsets.all(8.w),
                      child: Text(
                          "Error loading events: ${snapshot.error}",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.error)),
                    ),
                  );
                }

                final events =
                    List<Map<String, dynamic>>.from(snapshot.data ?? []);

                return EventsTabWidget(
                  events: events,
                  onRefresh: _refreshEvents,
                  onEventTap: _navigateToEventDetail,
                  onEventLongPress: _showEventOptions,
                  onCreateEvent: _showCreateEventBottomSheet,
                );
              },
            ),
            // --- TAB 2: LEADERBOARD ---
            FutureBuilder<List<dynamic>>(
              future: _leaderboardFuture, // 👈 NOVÁ FUTURE
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: EdgeInsets.all(8.w),
                      child: Text(
                          "Error loading leaderboard: ${snapshot.error}",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.error)),
                    ),
                  );
                }

                final entries =
                    List<Map<String, dynamic>>.from(snapshot.data ?? []);

                return LeaderboardTabWidget(
                  entries: entries,
                  onRefresh: _refreshLeaderboard, // 👈 PROPOJENO
                );
              },
            ),
          ],
        ),
      ),
      floatingActionButton: _tabController.index == 0
          ? FloatingActionButton.extended(
              onPressed: _showCreateEventBottomSheet,
              icon:
                  CustomIconWidget(iconName: 'add', color: Colors.white, size: 24),
              label: Text('Create Event'),
            )
          : null,
    );
  }

  // --- Ostatní funkce ---

  void _navigateToMembersList() {
    Navigator.pushNamed(
      context,
      AppRoutes.membersList,
      arguments: _groupData['id'],
    );
  }

  void _navigateToEventDetail(Map<String, dynamic> event) {
    Navigator.pushNamed(
      context,
      AppRoutes.eventDetail,
      arguments: event,
    ).then((value) {
      if (value == true && mounted) {
        _refreshEvents();
        _refreshLeaderboard(); // 👈 Taky refreshneme leaderboard
      }
    });
  }

  // 🔽 TATO FUNKCE BYLA SMAZÁNA (byla pro galerii) 🔽
  // void _navigateToPhotoGallery() { ... }

  void _showGroupOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: EdgeInsets.all(4.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                width: 12.w,
                height: 0.5.h,
                decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.outline,
                    borderRadius: BorderRadius.circular(2))),
            SizedBox(height: 3.h),
            Text('Group Options',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w600)),
            SizedBox(height: 3.h),
            ListTile(
              leading: CustomIconWidget(
                  iconName: 'edit',
                  color: Theme.of(context).colorScheme.primary,
                  size: 24),
              title: Text('Edit Group'),
              onTap: () {
                // 👈 Propojeno
                Navigator.pop(context);
                Navigator.pushNamed(context, AppRoutes.createGroup,
                        arguments: _groupData // Předáme data skupiny
                    )
                    .then((value) {
                  // Po návratu z úprav (pokud vrátí true)
                  if (value == true && mounted) {
                    // TODO: Znovu načíst data skupiny
                    // (Zatím jen obnovíme události)
                    _refreshEvents();
                  }
                });
              },
            ),
            ListTile(
              leading: CustomIconWidget(
                  iconName: 'person_add',
                  color: Theme.of(context).colorScheme.secondary,
                  size: 24),
              title: Text('Invite Members'),
              onTap: () {
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: CustomIconWidget(
                  iconName: 'share',
                  color: Theme.of(context).colorScheme.tertiary,
                  size: 24),
              title: Text('Share Group'),
              onTap: () {
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: CustomIconWidget(
                  iconName: 'exit_to_app',
                  color: Theme.of(context).colorScheme.error,
                  size: 24),
              title: Text('Leave Group'),
              onTap: () {
                // 👈 Propojeno
                Navigator.pop(context);
                _showLeaveGroupDialog();
              },
            ),
            SizedBox(height: 2.h),
          ],
        ),
      ),
    );
  }

  void _showEventOptions(Map<String, dynamic> event) {
    // ... (tato funkce je už opravená z minula) ...
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: EdgeInsets.all(4.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                width: 12.w,
                height: 0.5.h,
                decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.outline,
                    borderRadius: BorderRadius.circular(2))),
            SizedBox(height: 3.h),
            Text(event['title'] as String,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w600),
                maxLines: 2,
                overflow: TextOverflow.ellipsis),
            SizedBox(height: 3.h),
            ListTile(
              leading: CustomIconWidget(
                  iconName: 'edit',
                  color: Theme.of(context).colorScheme.primary,
                  size: 24),
              title: Text('Edit Event'),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(
                  context,
                  AppRoutes.createEvent,
                  arguments: {
                    'groupId': _groupData['id'],
                    'eventToEdit': event,
                  },
                ).then((value) {
                  if (value == true && mounted) {
                    _refreshEvents();
                  }
                });
              },
            ),
            ListTile(
              leading: CustomIconWidget(
                  iconName: 'share',
                  color: Theme.of(context).colorScheme.secondary,
                  size: 24),
              title: Text('Share Event'),
              onTap: () {
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: CustomIconWidget(
                  iconName: 'delete',
                  color: Theme.of(context).colorScheme.error,
                  size: 24),
              title: Text('Delete Event'),
              onTap: () {
                Navigator.pop(context);
                _showDeleteEventDialog(event);
              },
            ),
            SizedBox(height: 2.h),
          ],
        ),
      ),
    );
  }

  void _showCreateEventBottomSheet() {
    // ... (tato funkce je už opravená z minula) ...
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      isScrollControlled: true,
      builder: (context) => Container(
        padding: EdgeInsets.all(4.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                width: 12.w,
                height: 0.5.h,
                decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.outline,
                    borderRadius: BorderRadius.circular(2))),
            SizedBox(height: 3.h),
            Text('Create New Event',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w600)),
            SizedBox(height: 3.h),
            Text(
              'Ready to plan your next group adventure? Create an event and let everyone vote on their participation!',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 4.h),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pushNamed(
                    context,
                    AppRoutes.createEvent,
                    arguments: {
                      'groupId': _groupData['id'],
                      'eventToEdit': null,
                    }
                  ).then((value) {
                    if (value == true && mounted) {
                      _refreshEvents();
                    }
                  });
                },
                icon: CustomIconWidget(
                    iconName: 'add', color: Colors.white, size: 20),
                label: Text('Create Event'),
                style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.symmetric(vertical: 1.5.h)),
              ),
            ),
            SizedBox(height: 2.h),
          ],
        ),
      ),
    );
  }

  void _showLeaveGroupDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Leave Group'),
        content: Text(
            'Are you sure you want to leave this group? You won\'t be able to see events or photos anymore.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              // 👈 Přidáno async
              try {
                final token = AuthService.instance.token;
                final response = await http.delete(
                  Uri.parse(
                      '${ApiConfig.apiUrl}/api/groups/${_groupData['id']}/leave'),
                  headers: {'Authorization': 'Bearer $token'},
                );

                if (response.statusCode == 200) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text('Left group successfully'),
                        backgroundColor:
                            Theme.of(context).colorScheme.tertiary),
                  );
                  // Zavřeme dialog A obrazovku detailu
                  Navigator.pop(context); // Zavře dialog
                  Navigator.pop(context); // Vrátí se na groups list
                } else {
                  throw Exception(jsonDecode(response.body)['error']);
                }
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content: Text('Failed to leave group: $e'),
                      backgroundColor: Theme.of(context).colorScheme.error),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text('Leave'),
          ),
        ],
      ),
    );
  }

  void _showDeleteEventDialog(Map<String, dynamic> event) {
    // ... (tato funkce je už opravená z minula) ...
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Event'),
        content: Text(
            'Are you sure you want to delete "${event['title']}"? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);

              try {
                final token = AuthService.instance.token;
                final response = await http.delete(
                  Uri.parse('${ApiConfig.apiUrl}/api/events/${event['id']}'),
                  headers: {'Authorization': 'Bearer $token'},
                );

                if (response.statusCode == 200) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Event deleted successfully')),
                  );
                  _refreshEvents(); // Znovu načteme události
                  _refreshLeaderboard(); // 👈 Taky refreshneme leaderboard
                } else {
                  throw Exception(jsonDecode(response.body)['error']);
                }
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content: Text('Failed to delete event: $e'),
                      backgroundColor: Theme.of(context).colorScheme.error),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text('Delete'),
          ),
        ],
      ),
    );
  }
}

// --- _SliverTabBarDelegate (zůstává stejný) ---
class _SliverTabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar _tabBar;
  _SliverTabBarDelegate(this._tabBar);
  @override
  double get minExtent => _tabBar.preferredSize.height;
  @override
  double get maxExtent => _tabBar.preferredSize.height;
  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Theme.of(context).colorScheme.surface,
      child: _tabBar,
    );
  }

  @override
  bool shouldRebuild(_SliverTabBarDelegate oldDelegate) {
    return false;
  }
}