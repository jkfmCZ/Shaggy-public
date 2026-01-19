import 'package:flutter/material.dart';
import 'package:groupsync/core/user_invite.dart';
import 'package:sizer/sizer.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:groupsync/core/auth_service.dart';
import 'package:groupsync/core/app_export.dart';
import 'package:groupsync/core/api_config.dart';
import 'package:share_plus/share_plus.dart';

class MembersScreen extends StatefulWidget {
  const MembersScreen({super.key});

  @override
  State<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends State<MembersScreen> {
  late Future<List<dynamic>> _membersFuture;
  late int _groupId;
  

  bool _isInitialized = false;
  int? _currentUserId; 
  int? _groupOwnerId;  

  bool get _amIOwner {
    if (_currentUserId == null || _groupOwnerId == null) return false;
    return _currentUserId == _groupOwnerId;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitialData();
    });
  }

  Future<void> _loadInitialData() async {
    if (_isInitialized) return;
    
    final groupId = ModalRoute.of(context)!.settings.arguments as int?;
    if (groupId == null) {
      Navigator.pop(context);
      return;
    }
    
    setState(() {
      _groupId = groupId;
      _membersFuture = _fetchMembers(groupId);
    });

    await _fetchGroupMetadata(groupId);

    setState(() {
      _isInitialized = true;
    });
  }


 Future<void> _fetchGroupMetadata(int groupId) async {
    final token = AuthService.instance.token;
    if (token == null) return;

    try {
      print(" FETCHING METADATA START");


      final userResponse = await http.get(
        Uri.parse('${ApiConfig.apiUrl}/api/auth/session'),
        headers: {'Authorization': 'Bearer $token'},
      );
      
      if (userResponse.statusCode == 200) {
        print("USER JSON RAW: ${userResponse.body}");
        final userData = jsonDecode(userResponse.body);
        
     
        dynamic rawId;
        
     
        if (userData is Map<String, dynamic>) {
           rawId = userData['id'] ?? userData['ID'] ?? userData['Id'];
           
        
           if (rawId == null && userData['user'] != null) {
             final u = userData['user'];
             rawId = u['id'] ?? u['ID'] ?? u['Id'];
           }
        }

        if (rawId != null) {
          _currentUserId = int.tryParse(rawId.toString());
          print("Moje ID nastaveno na: $_currentUserId");
        } else {
          print(" Nepodařilo se najít ID v user JSONu.");
        }
      }


      final groupsResponse = await http.get(
        Uri.parse('${ApiConfig.apiUrl}/api/groups'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (groupsResponse.statusCode == 200) {
  
        final List<dynamic> groups = jsonDecode(groupsResponse.body);
        
        final currentGroup = groups.firstWhere(
          (g) => g['id'] == groupId || g['ID'] == groupId, 
          orElse: () => null
        );
        
        if (currentGroup != null) {
          print(" Nalezena skupina: $currentGroup");
          
          
          dynamic rawOwnerId = 
              currentGroup['created_by_user_id'] ?? 
              currentGroup['CreatedByUserID'] ?? 
              currentGroup['created_by'] ??
              currentGroup['OwnerID'];

          if (rawOwnerId != null) {
            _groupOwnerId = int.tryParse(rawOwnerId.toString());
            print("Owner ID nastaveno na: $_groupOwnerId");
          } else {
            print("Owner ID (created_by_user_id) v JSONu chybí!");
          }
        } else {
          print(" Skupina s ID $groupId nebyla nalezena.");
        }
      }
      
      print(" KONTROLA: Me=$_currentUserId, Owner=$_groupOwnerId, JsemOwner=${_currentUserId == _groupOwnerId}");

    } catch (e) {
      print(" CRITICAL ERROR fetch metadata: $e");
    }
  }

  Future<List<dynamic>> _fetchMembers(int groupId) async {
    final token = AuthService.instance.token;
    if (token == null) {
      if (mounted) Navigator.pushReplacementNamed(context, AppRoutes.login);
      throw Exception("User not logged in");
    }

    final response = await http.get(
      Uri.parse('${ApiConfig.apiUrl}/api/groups/$groupId/members'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load members: ${response.body}');
    }
  }

  // --- API  ---

  Future<void> _changeRole(int memberId, String action) async {

    final token = AuthService.instance.token;
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.apiUrl}/api/groups/$_groupId/members/$memberId/$action'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('User ${action}d successfully'),
            backgroundColor: Colors.green,
          ),
        );
        setState(() {
          _membersFuture = _fetchMembers(_groupId); 
        });
      } else {
        final errorBody = jsonDecode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorBody['error'] ?? 'Failed to change role'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _kickMember(int memberId, String memberName) async {
    final token = AuthService.instance.token;
    try {
      final response = await http.delete(
        Uri.parse('${ApiConfig.apiUrl}/api/groups/$_groupId/members/$memberId'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$memberName was removed from the group')),
        );
        setState(() {
          _membersFuture = _fetchMembers(_groupId);
        });
      } else {
        final errorBody = jsonDecode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorBody['error'] ?? 'Failed to kick user'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  // --- UI  ---

  void _showActionDialog(int memberId, String name, String currentRole, bool amIAdminInList) {
    print("--- MENU CLICK ---");
    print("Me: $_currentUserId, Owner: $_groupOwnerId, TargetRole: $currentRole");
    
    
    bool canPromote = _amIOwner && currentRole != 'admin';
    bool canDemote = _amIOwner && currentRole == 'admin';
    bool canKick = _amIOwner || (amIAdminInList && currentRole != 'admin');
    
    print("CanPromote: $canPromote, CanDemote: $canDemote, CanKick: $canKick");

   
    if (!canPromote && !canDemote && !canKick) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Action unavailable. Owner: $_amIOwner, MyID: $_currentUserId, OwnerID: $_groupOwnerId"),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 4),
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: EdgeInsets.all(16),
                child: Text("Manage $name", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              ),
              Divider(),
              if (canPromote)
                ListTile(
                  leading: Icon(Icons.verified_user, color: Colors.green),
                  title: Text('Promote to Admin'),
                  onTap: () {
                    Navigator.pop(context);
                    _changeRole(memberId, 'promote');
                  },
                ),
              if (canDemote)
                ListTile(
                  leading: Icon(Icons.remove_moderator, color: Colors.orange),
                  title: Text('Demote to Member'),
                  onTap: () {
                    Navigator.pop(context);
                    _changeRole(memberId, 'demote');
                  },
                ),
              if (canKick)
                ListTile(
                  leading: Icon(Icons.person_remove, color: Colors.red),
                  title: Text('Remove from Group'),
                  onTap: () {
                    Navigator.pop(context);
                    _confirmKick(memberId, name);
                  },
                ),
              SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  void _confirmKick(int memberId, String memberName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Remove Member?'),
        content: Text('Are you sure you want to remove $memberName from this group?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context); 
              _kickMember(memberId, memberName);
            },
            child: Text('Remove', style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        ],
      ),
    );
  }

  void _inviteMember() {
    InviteHelper.inviteToGroup(_groupId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Group Members'),
        leading: IconButton(
          icon: CustomIconWidget(iconName: 'arrow_back'),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: !_isInitialized
          ? Center(child: CircularProgressIndicator())
          : FutureBuilder<List<dynamic>>(
              future: _membersFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text("Error: ${snapshot.error}"));
                }
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return Center(child: Text("No members found."));
                }

                final members = snapshot.data!;

             
                bool amIAdminInList = false;
                if (_currentUserId != null) {
                   final me = members.firstWhere((m) => m['id'] == _currentUserId, orElse: () => null);
                   if (me != null && (me['role'] == 'admin')) {
                     amIAdminInList = true;
                   }
                }

                return ListView.builder(
                  padding: EdgeInsets.all(4.w),
                  itemCount: members.length,
                  itemBuilder: (context, index) {
                    final member = members[index];
                    final int memberId = member['id'];
                    final String name = member['name'] ?? 'Unnamed';
                    final String avatarUrl = member['avatar'] ?? '';
                    final String role = member['role'] ?? 'member';
                    
                    bool isMe = _currentUserId == memberId;
                    bool isMemberOwner = memberId == _groupOwnerId;

                    return Card(
                      margin: EdgeInsets.only(bottom: 2.h),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundImage: (avatarUrl.isNotEmpty && !avatarUrl.contains('googleusercontent.com/profile/picture/0')) 
                            ? NetworkImage(avatarUrl)
                            : null,
                          child: (avatarUrl.isEmpty || avatarUrl.contains('googleusercontent.com/profile/picture/0'))
                            ? Text(name.substring(0, 1).toUpperCase())
                            : null,
                        ),
                        title: Text(name),
                        subtitle: Text(
                          isMemberOwner ? 'Owner' : role, 
                          style: TextStyle(
                            color: isMemberOwner ? Colors.purple : (role == 'admin' ? Colors.blue : Colors.grey),
                            fontWeight: (isMemberOwner || role == 'admin') ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                        
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Ikona štítu pro Admina/Ownera
                            if (role == 'admin' || isMemberOwner)
                              Padding(
                                padding: EdgeInsets.only(right: 2.w),
                                child: CustomIconWidget(
                                  iconName: 'shield',
                                  color: isMemberOwner ? Colors.purple : Theme.of(context).colorScheme.primary,
                                  size: 20,
                                ),
                              ),

                         
                            if (!isMe)
                              IconButton(
                                
                                icon: Icon(Icons.more_vert, color: Colors.grey),
                                onPressed: () => _showActionDialog(memberId, name, role, amIAdminInList),
                              ),
                          ],
                        ),
                      ),
                    );
                 },
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _inviteMember,
        icon: CustomIconWidget(iconName: 'person_add', color: Colors.white),
        label: Text('Add Members'),
      ),
    );
  }
}