// lib/presentation/groups_list_screen/groups_list_screen.dart
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:http/http.dart' as http; // 👈 Přidáno
import 'dart:convert'; // 👈 Přidáno
import 'package:groupsync/core/auth_service.dart'; // 👈 Přidáno
import 'package:intl/intl.dart'; // 👈 Přidáno
import 'package:groupsync/core/api_config.dart';

import '../../core/app_export.dart';
import '../../widgets/custom_icon_widget.dart';
import 'widgets/empty_state_widget.dart';
import 'widgets/group_card_widget.dart';
import 'widgets/group_context_menu_widget.dart';
import 'widgets/search_bar_widget.dart';

class GroupsListScreen extends StatefulWidget {
  const GroupsListScreen({super.key});

  @override
  State<GroupsListScreen> createState() => _GroupsListScreenState();
}

class _GroupsListScreenState extends State<GroupsListScreen>
    with TickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final GlobalKey<RefreshIndicatorState> _refreshIndicatorKey =
      GlobalKey<RefreshIndicatorState>();

  // 🔽 Změnili jsme _allGroups na Future 🔽
  late Future<List<Map<String, dynamic>>> _groupsFuture;
  List<Map<String, dynamic>> _filteredGroups = [];
  bool _isSearching = false;
  Map<String, dynamic>? _selectedGroupForMenu;
  OverlayEntry? _overlayEntry;

  // 🔽 SMAZALI JSME _mockGroups 🔽

  @override
  void initState() {
    super.initState();
    // 🔽 Místo _loadGroups voláme _loadInitialData 🔽
    _loadInitialData();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _removeOverlay();
    super.dispose();
  }

  // 🔽 NOVÁ FUNKCE 🔽
  void _loadInitialData() {
    _groupsFuture = _fetchGroups();
  }

  // 🔽 TOTO JE NOVÁ FUNKCE _fetchGroups 🔽
  Future<List<Map<String, dynamic>>> _fetchGroups() async {
    
    final token = AuthService.instance.token;
    final urlString = '${ApiConfig.apiUrl}/api/groups';
    print("🌐 [URL] Volám adresu: $urlString");
    
    if (token == null) {
      if (mounted) Navigator.pushReplacementNamed(context, AppRoutes.login);
      throw Exception("User is not logged in");
    }

    final response = await http.get(
      Uri.parse('${ApiConfig.apiUrl}/api/groups'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);

      // Backend posílá všechna data se správnými klíči (name, description, atd.)
      // Jen je musíme převést na správný typ.
      final groups = List<Map<String, dynamic>>.from(data);
      
      // Nastavíme _filteredGroups pro vyhledávání
      setState(() {
        _filteredGroups = groups;
      });
      return groups;

    } else {
      throw Exception('Failed to load groups: ${response.body}');
    }
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _isSearching = query.isNotEmpty;
      // Musíme filtrovat až poté, co se 'Future' dokončí
      _groupsFuture.then((allGroups) {
        if (query.isEmpty) {
          _filteredGroups = List.from(allGroups);
        } else {
          _filteredGroups = allGroups.where((group) {
            final name = (group['name'] as String? ?? '').toLowerCase();
            final description =
                (group['description'] as String? ?? '').toLowerCase();
            return name.contains(query) || description.contains(query);
          }).toList();
        }
      });
    });
  }

  Future<void> _onRefresh() async {
    // Znovu načteme data
    setState(() {
      _groupsFuture = _fetchGroups();
    });
  }

  void _onGroupTap(Map<String, dynamic> group) {
    Navigator.pushNamed(
      context,
      AppRoutes.groupDetail, // Používáme AppRoutes
      arguments: group, // Posíláme reálná data
    );
  }
  
  // ... (zbytek tvého souboru _onGroupLongPress, _showContextMenu, atd. zůstává stejný) ...

  void _onGroupLongPress(Map<String, dynamic> group, BuildContext context) {
    _selectedGroupForMenu = group;
    _showContextMenu(context);
  }

  void _showContextMenu(BuildContext context) {
    final RenderBox renderBox = context.findRenderObject() as RenderBox;
    final position = renderBox.localToGlobal(Offset.zero);

    _overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        top: position.dy + renderBox.size.height - 20.h,
        left: position.dx + 4.w,
        right: 4.w,
        child: Material(
          color: Colors.transparent,
          child: GestureDetector(
            onTap: _removeOverlay,
            child: Container(
              color: Colors.transparent,
              child: Align(
                alignment: Alignment.topLeft,
                child: GroupContextMenuWidget(
                  group: _selectedGroupForMenu!,
                  onLeaveGroup: () {
                    _removeOverlay();
                    _showLeaveGroupDialog();
                  },
                  onMuteNotifications: () {
                    _removeOverlay();
                    _toggleNotifications();
                  },
                  onGroupSettings: () {
                    _removeOverlay();
                    _showGroupSettings();
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  void _showLeaveGroupDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Leave Group'),
        content: Text(
            'Are you sure you want to leave "${_selectedGroupForMenu?['name']}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _leaveGroup();
            },
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text('Leave'),
          ),
        ],
      ),
    );
  }

  void _leaveGroup() {
    if (_selectedGroupForMenu != null) {
      // TODO: Tady musíš zavolat backend, aby smazal člena
      setState(() {
        _filteredGroups.removeWhere(
            (group) => group['id'] == _selectedGroupForMenu!['id']);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Left "${_selectedGroupForMenu!['name']}" (simulated)'),
        ),
      );
    }
  }

  void _toggleNotifications() {
      // TODO: Tady musíš volat backend
  }

  void _showGroupSettings() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Group settings for "${_selectedGroupForMenu!['name']}"'),
      ),
    );
  }

  void _onCreateGroup() {
    Navigator.pushNamed(context, AppRoutes.createGroup); // Používáme AppRoutes
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Groups',
          style: Theme.of(context).appBarTheme.titleTextStyle,
        ),
        elevation: 0,
        scrolledUnderElevation: 2,
        actions: [
          IconButton(
            onPressed: () {
              // Navigate to profile or settings
            },
            icon: CustomIconWidget(
              iconName: 'account_circle',
              color: Theme.of(context).colorScheme.onSurface,
              size: 32,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            SearchBarWidget(
              controller: _searchController,
              onChanged: (value) {}, // Handled by listener
              onClear: () {
                setState(() {
                  _isSearching = false;
                });
              },
            ),
            // 🔽 CELÝ TENTO BLOK JE NOVÝ (POUŽÍVÁME FUTUREBUILDER) 🔽
            Expanded(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: _groupsFuture,
                builder: (context, snapshot) {
                  // 1. Načítáme
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(
                      child: CircularProgressIndicator(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    );
                  }
                  
                  // 2. Chyba
                  if (snapshot.hasError) {
                    return Center(child: Text("Error: ${snapshot.error}"));
                  }

                  // 3. Prázdno
                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                     return EmptyStateWidget(onCreateGroup: _onCreateGroup);
                  }

                  // 4. Máme data (použijeme _filteredGroups pro vyhledávání)
                  // Pokud nevyhledáváme, _filteredGroups se rovná snapshot.data
                  if (_isSearching && _filteredGroups.isEmpty) {
                    return _buildNoSearchResults();
                  }

                  return RefreshIndicator(
                    key: _refreshIndicatorKey,
                    onRefresh: _onRefresh,
                    color: Theme.of(context).colorScheme.primary,
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: _filteredGroups.length,
                      itemBuilder: (context, index) {
                        final group = _filteredGroups[index];
                        return GroupCardWidget(
                          group: group,
                          onTap: () => _onGroupTap(group),
                          onLongPress: () =>
                              _onGroupLongPress(group, context),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _onCreateGroup,
        child: CustomIconWidget(
          iconName: 'add',
          color: Colors.white,
          size: 28,
        ),
      ),
    );
  }

  Widget _buildNoSearchResults() {
    // ... (tato funkce zůstává stejná) ...
    return Center(
      child: Padding(
        padding: EdgeInsets.all(8.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CustomIconWidget(
              iconName: 'search_off',
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              size: 15.w,
            ),
            SizedBox(height: 2.h),
            Text(
              'No groups found',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            SizedBox(height: 1.h),
            Text(
              'Try searching with different keywords',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}