import 'package:flutter/material.dart';
import 'package:groupsync/core/user_invite.dart';
import 'package:sizer/sizer.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:groupsync/core/auth_service.dart';
import 'package:intl/intl.dart';
import 'package:groupsync/core/api_config.dart';
import '../../core/app_export.dart';
import './widgets/event_description_widget.dart';
import './widgets/event_hero_widget.dart'; 



import './widgets/event_type_voting_display_widget.dart';
import './widgets/event_voting_widget.dart';
import './widgets/participant_list_widget.dart';

class EventDetailScreen extends StatefulWidget {
  const EventDetailScreen({super.key});

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  Future<Map<String, dynamic>>? _eventDetailFuture;
  Map<String, dynamic>? _eventFromArgs;
  Map<String, dynamic> _eventData = {}; 
  Map<String, List<Map<String, dynamic>>> _participantsByVote = {};
  String _currentUserVote = 'None';
  bool _isVoting = false;

  List<Map<String, dynamic>> _eventTypeVotingOptions = [];
  int? _currentEventTypeVoteId; 

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_eventFromArgs == null) {
      _eventFromArgs = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
      _eventData = _parseEventDataFromArgs(_eventFromArgs!); 
      _eventDetailFuture = _fetchEventDetails(_eventData['id']);
    }
  }

  
  double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  Map<String, dynamic> _parseEventDataFromArgs(Map<String, dynamic> rawData) {
    String? formattedDate;
    String? formattedTime;
    final dateString = rawData['date_iso'] ?? rawData['date']; 

    if (dateString != null) {
      try {
        final DateTime parsedDate = DateTime.parse(dateString);
        formattedDate = DateFormat('MMMM d, yyyy').format(parsedDate); 
        formattedTime = DateFormat('h:mm a').format(parsedDate); 
      } catch (e) {}
    }

    return {
      'id': rawData['id'], 
      'title': rawData['title'],
      'description': rawData['description'],
      'date': formattedDate, 
      'time': formattedTime,
      'date_iso': dateString, 
      'location': rawData['location'],
      
      //      'latitude': _parseDouble(rawData['latitude']),
      'longitude': _parseDouble(rawData['longitude']),

      'image': rawData['image'], 
      'imageSemanticLabel': 'Image for ${rawData['title']}',
      'createdBy': 'N/A', 
      'groupId': rawData['groupId'],
      'enableAttendanceVoting': true, 
      'enableEventTypeVoting': false,
    };
  }


  Map<String, dynamic> _parseEventDataFromBackend(Map<String, dynamic> rawData) {
    String? formattedDate;
    String? formattedTime;
    final dateString = rawData['Date']; 

    if (dateString != null) {
      try {
        final DateTime parsedDate = DateTime.parse(dateString);
        formattedDate = DateFormat('MMMM d, yyyy').format(parsedDate); 
        formattedTime = DateFormat('h:mm a').format(parsedDate); 
      } catch (e) {}
    }
    
    bool enableAttendance = rawData['EnableAttendanceVoting'] ?? false;
    bool enableEventType = rawData['EnableEventTypeVoting'] ?? false;
    
    return {
      'id': rawData['ID'], 
      'title': rawData['Title'],
      'description': rawData['Description'],
      'date': formattedDate, 
      'time': formattedTime,
      'date_iso': dateString, 
      'location': rawData['Location'],
      
      // Bezpečně parsujeme souřadnice
      'latitude': _parseDouble(rawData['Latitude']),
      'longitude': _parseDouble(rawData['Longitude']),

      'image': rawData['ImageURL'], 
      'imageSemanticLabel': 'Image for ${rawData['Title']}',
      'createdBy': 'N/A', 
      'groupId': rawData['GroupID'],
      'enableAttendanceVoting': enableAttendance,
      'enableEventTypeVoting': enableEventType,
    };
  }

  Future<Map<String, dynamic>> _fetchEventDetails(int eventId) async {
    final token = AuthService.instance.token;
    if (token == null) {
      if(mounted) Navigator.pushReplacementNamed(context, AppRoutes.login);
      throw Exception("User not logged in");
    }

    final response = await http.get(
      Uri.parse('${ApiConfig.apiUrl}/api/events/$eventId'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      
      if (mounted) {
        setState(() {
          _eventData = _parseEventDataFromBackend(data['event']); 
          
          if(_eventData['enableEventTypeVoting']) {
            _eventTypeVotingOptions = _parseEventTypeOptions(data['eventTypeOptions'] ?? []); 
            _currentEventTypeVoteId = null;
            for (var option in _eventTypeVotingOptions) {
              if (option['hasVoted'] == true) {
                _currentEventTypeVoteId = option['id'] as int?; 
                break;
              }
            }
          } else if (_eventData['enableAttendanceVoting']) {
            _currentUserVote = data['currentUserVote'] ?? 'None';
            _participantsByVote = _parseParticipants(data['participantsByVote'] ?? {}); 
          }
        });
      }
      return data;
    } else {
      throw Exception('Failed to load event details: ${response.body}');
    }
  }

  Map<String, List<Map<String, dynamic>>> _parseParticipants(Map<String, dynamic> rawParticipants) {
    Map<String, List<Map<String, dynamic>>> participantsMap = {
      "Yes": [], "Maybe": [], "No": [], "None": [],
    };
    if (rawParticipants == null) return participantsMap;
    
    rawParticipants.forEach((voteStatus, list) {
      if (participantsMap.containsKey(voteStatus)) {
        participantsMap[voteStatus] = (list as List).map((p) => {
          'id': p['id'], 'name': p['name'], 'avatar': p['avatar'], 'role': p['role'],
          'semanticLabel': 'Profile picture of ${p['name']}',
        }).toList();
      }
    });
    return participantsMap;
  }
  
  List<Map<String, dynamic>> _parseEventTypeOptions(List<dynamic> rawOptions) {
    if (rawOptions == null) return []; 
    return rawOptions.map((opt) => opt as Map<String, dynamic>).toList();
  }

  void _handleAttendanceVoteChanged(String vote) async {
    final String oldVote = _currentUserVote;

    setState(() {
      _currentUserVote = vote;
      _isVoting = true; 
    });
    
    try {
      final token = AuthService.instance.token;
      if (token == null) {
        if (mounted) Navigator.pushReplacementNamed(context, AppRoutes.login);
        return;
      }

      final response = await http.post(
        Uri.parse('${ApiConfig.apiUrl}/api/events/${_eventData['id']}/vote'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'vote': vote}),
      );

      if (response.statusCode != 200) {
        throw Exception(jsonDecode(response.body)['error'] ?? 'Failed to cast vote');
      }

      if (mounted) {
        setState(() {
          _eventDetailFuture = _fetchEventDetails(_eventData['id']);
        });
      }

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Theme.of(context).colorScheme.error),
        );
        setState(() {
          _currentUserVote = oldVote;
          _isVoting = false;
        });
      }
    }
  }

  void _handleEventTypeVoteChanged(int optionId) async {
    if (_isVoting) return; 

    final token = AuthService.instance.token;
    if (token == null) {
      if(mounted) Navigator.pushReplacementNamed(context, AppRoutes.login);
      return;
    }

    setState(() {
      _isVoting = true;
      _currentEventTypeVoteId = optionId;
    });

    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.apiUrl}/api/events/${_eventData['id']}/type-vote'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'option_id': optionId,
        }),
      );

      if (response.statusCode == 200) {
        if (mounted) {
          setState(() {
            _eventDetailFuture = _fetchEventDetails(_eventData['id']);
          });
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to cast vote: ${response.body}')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() { _isVoting = false; });
    }
  }
  
  void _shareEvent() { 
    InviteHelper.inviteToGroup(_eventData['groupId']);
  }

  void _editEvent() {
    Navigator.pushNamed(
      context,
      AppRoutes.createEvent,
      arguments: {
        'groupId': _eventData['groupId'],
        'eventToEdit': _eventData,
        'eventTypeOptions': _eventTypeVotingOptions,
      },
    ).then((value) {
      if (value == true && mounted) { 
        _eventDetailFuture = _fetchEventDetails(_eventData['id']);
      }
    });
  }

  void _showDeleteEventDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Event'),
        content: Text('Are you sure you want to delete "${_eventData['title']}"? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: _deleteEvent, 
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _deleteEvent() async {
    Navigator.pop(context); 
    
    try {
      final token = AuthService.instance.token;
      final response = await http.delete(
        Uri.parse('${ApiConfig.apiUrl}/api/events/${_eventData['id']}'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Event deleted successfully')),
        );
        Navigator.pop(context, true); 
      } else {
        throw Exception(jsonDecode(response.body)['error']);
      }
    } catch (e) {
      if (mounted) {
         ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(content: Text('Failed to delete event: $e'), backgroundColor: Theme.of(context).colorScheme.error),
         );
      }
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: FutureBuilder<Map<String, dynamic>>(
        future: _eventDetailFuture,
        initialData: _eventData, 
        builder: (context, snapshot) {
          if (_eventFromArgs == null) return Center(child: CircularProgressIndicator());
          
          final displayData = _eventData;
            
          if (snapshot.hasError && snapshot.connectionState != ConnectionState.waiting && displayData.isEmpty) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }
          
          final bool showAttendanceVoting = displayData['enableAttendanceVoting'] ?? false; 
          final bool showEventTypeVoting = displayData['enableEventTypeVoting'] ?? false;
          
          return CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 30.h,
                floating: false,
                pinned: true,
                backgroundColor: Theme.of(context).colorScheme.surface,
                foregroundColor: Theme.of(context).colorScheme.onSurface,
                elevation: 0,
                automaticallyImplyLeading: false,
                leading: 
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.black.withOpacity(0.3), shape: BoxShape.circle),
                    child: CustomIconWidget(iconName: 'arrow_back', color: Colors.white, size: 20),
                  ),
                ),
                actions: [
                  IconButton(
                    onPressed: _shareEvent,
                    icon: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: Colors.black.withOpacity(0.3), shape: BoxShape.circle),
                      child: CustomIconWidget(iconName: 'share', color: Colors.white, size: 20),
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') _editEvent();
                      if (value == 'delete') _showDeleteEventDialog();
                    },
                    icon: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: Colors.black.withOpacity(0.3), shape: BoxShape.circle),
                      child: CustomIconWidget(iconName: 'more_vert', color: Colors.white, size: 20),
                    ),
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Row(children: [ Icon(Icons.edit_outlined), SizedBox(width: 8), Text('Edit Event') ]),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [ 
                            Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error), 
                            SizedBox(width: 8), 
                            Text('Delete Event', style: TextStyle(color: Theme.of(context).colorScheme.error)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  // 🔽 TEĎ UŽ POUŽÍVÁME JEN EventHeroWidget, KTERÝ SI TO ROZHODNE SÁM 🔽
                  background: EventHeroWidget(event: displayData),
                ),
                title: Text(
                  displayData['title'] ?? 'Loading...',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                ),
              ),

              SliverToBoxAdapter(
                child: Column(
                  children: [
                    SizedBox(height: 2.h),
                    EventDescriptionWidget(
                      description: displayData['description'] ?? '',
                    ),

                    if (showEventTypeVoting) ...[
                      EventTypeVotingDisplayWidget(
                        votingOptions: _eventTypeVotingOptions, 
                        currentUserVoteId: _currentEventTypeVoteId, 
                        onVoteChanged: _handleEventTypeVoteChanged, 
                        votingClosed: false,
                      ),
                    ] else if (showAttendanceVoting) ...[
                      EventVotingWidget(
                        currentUserVote: _currentUserVote,
                        onVoteChanged: _handleAttendanceVoteChanged,
                        isVoting: _isVoting, 
                      ),
                      ParticipantListWidget(
                        participantsByVote: _participantsByVote,
                      ),
                    ],
                    SizedBox(height: 4.h),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}