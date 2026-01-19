import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:groupsync/core/auth_service.dart';
import 'package:sizer/sizer.dart';
import 'package:groupsync/core/app_export.dart';
import 'package:groupsync/widgets/custom_error_widget.dart';
import 'package:groupsync/presentation/join_group/join_screen.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");


  bool hasShownError = false;


  ErrorWidget.builder = (FlutterErrorDetails details) {
    if (!hasShownError) {
      hasShownError = true;

 
      Future.delayed(Duration(seconds: 5), () {
        hasShownError = false;
      });

      return CustomErrorWidget(
        errorDetails: details,
      );
    }
    return SizedBox.shrink();
  };


  Future.wait([
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp])
  ]).then((value) {
    runApp(MyApp());
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Sizer(builder: (context, orientation, screenType) {
      return MaterialApp(
        title: 'Shaggy',
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.dark,
        builder: (context, child) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(1.0),
            ),
            child: child!,
          );
        },
       
        debugShowCheckedModeBanner: false,
        routes: AppRoutes.routes,
        initialRoute: AppRoutes.splash,
        onGenerateRoute: (settings) {
            
            if (settings.name != null) {
              final uri = Uri.parse(settings.name!);

              
              if (uri.pathSegments.length == 2 && uri.pathSegments[0] == 'invite') {
                final groupId = uri.pathSegments[1]; 

                
                return MaterialPageRoute(
                  builder: (context) => JoinScreen(groupId: groupId),
                  settings: settings,
                );
              }
            }
         
            return null;
          },
      );
    });
  }
}
