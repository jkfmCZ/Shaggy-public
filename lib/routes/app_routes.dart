import 'package:flutter/material.dart';
import 'package:groupsync/presentation/groups_list_screen/groups_list_screen.dart';
import '../presentation/splash_screen/splash_screen.dart';
import '../presentation/event_detail_screen/event_detail_screen.dart';
import '../presentation/groups_list_screen/groups_list_screen.dart';
import '../presentation/photo_gallery_screen/photo_gallery_screen.dart';
import '../presentation/create_group_screen/create_group_screen.dart';
import '../presentation/group_detail_screen/group_detail_screen.dart';
import '../presentation/create_event_screen/create_event_screen.dart';
import '../presentation/login_screen/login_screen.dart';
import 'package:groupsync/presentation/members_screen/members_screen.dart';

class AppRoutes {
  // TODO: Add your routes here
  static const String initial = '/';
  static const String login = '/login-screen';
  static const String splash = '/splash-screen';
  static const String eventDetail = '/event-detail-screen';
  static const String groupsList = '/groups-list-screen';
  static const String photoGallery = '/photo-gallery-screen';
  static const String createGroup = '/create-group-screen';
  static const String groupDetail = '/group-detail-screen';
  static const String createEvent = '/create-event-screen';
  static const String membersList = '/members-list-screen';

  static Map<String, WidgetBuilder> routes = {
    initial: (context) => const SplashScreen(),
    splash: (context) => const SplashScreen(),
    eventDetail: (context) => const EventDetailScreen(),
    groupsList: (context) => const GroupsListScreen(),
    photoGallery: (context) => const PhotoGalleryScreen(),
    createGroup: (context) => const CreateGroupScreen(),
    groupDetail: (context) => const GroupDetailScreen(),
    createEvent: (context) => const CreateEventScreen(),
    membersList: (context) => const MembersScreen(),
    login: (context) => const LoginScreen(),
    // TODO: Add your other routes here
  };
}
