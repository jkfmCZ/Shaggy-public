import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sizer/sizer.dart';
import 'package:shared_preferences/shared_preferences.dart'; // 👈 Přidáno
import 'package:groupsync/core/auth_service.dart'; // 👈 Přidáno
import 'package:groupsync/core/app_export.dart'; // Pro AppRoutes

import '../../../widgets/custom_icon_widget.dart'; // Ujisti se, že cesta sedí

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late AnimationController _logoAnimationController;
  late AnimationController _loadingAnimationController;
  late Animation<double> _logoScaleAnimation;
  late Animation<double> _logoOpacityAnimation;
  late Animation<double> _loadingOpacityAnimation;

  bool _isInitializing = true;
  String _loadingText = "Načítám aplikaci..."; // Počeštěno

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    // _restoreSession();
    _initApp();
   
  }

  void _setupAnimations() {
    
    _logoAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _loadingAnimationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..repeat(reverse: true);

    _logoScaleAnimation = Tween<double>(
      begin: 0.5,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _logoAnimationController,
      curve: Curves.elasticOut,
    ));

    _logoOpacityAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _logoAnimationController,
      curve: const Interval(0.0, 0.6, curve: Curves.easeIn),
    ));

    _loadingOpacityAnimation = Tween<double>(
      begin: 0.3,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _loadingAnimationController,
      curve: Curves.easeInOut,
    ));

    _logoAnimationController.forward();
  }


  // Future<void> _checkSession() async {
  //   try {
  //     // 1. Dáme animaci čas (1.5s), aby to nebliklo
  //     final minWait = Future.delayed(const Duration(milliseconds: 1500));
      
  //     setState(() { _loadingText = "Ověřování přihlášení..."; });

  //     // 2. Načteme token z disku
  //     final prefs = await SharedPreferences.getInstance();
  //     final String? savedToken = prefs.getString('saved_auth_token');

  //     await minWait; // Počkáme, až doběhne animace

  //     if (savedToken != null && savedToken.isNotEmpty) {
  //       print(" Splash: Token nalezen, obnovuji session.");
  //       AuthService.instance.saveToken(savedToken); // Obnovíme do paměti

  //       setState(() { _loadingText = "Vítejte zpět!"; });
  //       await Future.delayed(const Duration(milliseconds: 300));

  //       if (mounted) Navigator.pushReplacementNamed(context, AppRoutes.groupsList);
  //     } else {
  //       print("ℹ Splash: Žádný token, jdeme na login.");
  //       if (mounted) Navigator.pushReplacementNamed(context, AppRoutes.login);
  //     }
  //   } catch (e) {
  //     print(" Chyba ve Splash: $e");
  //     if (mounted) Navigator.pushReplacementNamed(context, AppRoutes.login);
  //   }
  // }

  Future<void> _initApp() async {
    
      final minWait = Future.delayed(const Duration(milliseconds: 1500));
      
      
      final bool success = await AuthService.instance.tryRestoreSession();
      
      await minWait;

      if (success) {
        setState(() { _loadingText = "Vítejte zpět!"; });
        await Future.delayed(const Duration(milliseconds: 300));
        if (mounted) Navigator.pushReplacementNamed(context, AppRoutes.groupsList);
      } else {
      
        if (mounted) Navigator.pushReplacementNamed(context, AppRoutes.login);
      }
    }



  @override
  void dispose() {
    _logoAnimationController.dispose();
    _loadingAnimationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {

    
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.primary,
      body: SafeArea(
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Theme.of(context).colorScheme.primary,
              
                Theme.of(context).colorScheme.primary.withOpacity(0.8), 
                Theme.of(context).colorScheme.secondary.withOpacity(0.6),
              ],
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
             
              Expanded(
                flex: 3,
                child: Center(
                  child: AnimatedBuilder(
                    animation: _logoAnimationController,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: _logoScaleAnimation.value,
                        child: Opacity(
                          opacity: _logoOpacityAnimation.value,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                         
                              Container(
                                width: 25.w,
                                height: 25.w,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(6.w),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.2),
                                      blurRadius: 20,
                                      offset: const Offset(0, 10),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: CustomIconWidget(
                                    iconName: 'groups',
                                    color: Theme.of(context).colorScheme.primary,
                                    size: 12.w,
                                  ),
                                ),
                              ),
                              SizedBox(height: 4.h),
                           
                              Text(
                                'Shaggy',
                                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              SizedBox(height: 1.h),
                           
                              Text(
                                'Organize • Connect • Engage',
                                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                  color: Colors.white.withOpacity(0.9),
                                  fontWeight: FontWeight.w400,
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),

           
              Expanded(
                flex: 1,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                  
                    AnimatedBuilder(
                      animation: _loadingAnimationController,
                      builder: (context, child) {
                        return Opacity(
                          opacity: _loadingOpacityAnimation.value,
                          child: SizedBox(
                            width: 8.w,
                            height: 8.w,
                            child: CircularProgressIndicator(
                              strokeWidth: 3,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white.withOpacity(0.9),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    SizedBox(height: 3.h),

        
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: Text(
                        _loadingText,
                        key: ValueKey(_loadingText),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.white.withOpacity(0.8),
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),

     
              Padding(
                padding: EdgeInsets.only(bottom: 4.h),
                child: Text(
                  'Version 1.0.0',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.white.withOpacity(0.6),
                    fontSize: 10.sp,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}