import 'package:flutter/material.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/core/theme/ruvexi_theme.dart';
import 'login_screen.dart';
import '../../../main.dart';

class SplashScreen extends StatefulWidget {
  final RuvexiAppState appState;

  const SplashScreen({super.key, required this.appState});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late AnimationController _glowController;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    // 1. Subtle pulsing glow animation for bottom loader
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    // 2. Entrance fade animation
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeIn,
    );
    _fadeController.forward();

    // 3. Restore JWT session & sync Railway workspace while splash displays
    _initAndNavigate();
  }

  Future<void> _initAndNavigate() async {
    bool restored = false;
    try {
      final results = await Future.wait<dynamic>([
        Future.delayed(const Duration(milliseconds: 900)),
        widget.appState.restoreSession().timeout(
          const Duration(seconds: 20),
          onTimeout: () async {
            final existingToken = await widget.appState.api.getToken();
            return existingToken != null && existingToken.isNotEmpty;
          },
        ),
      ]);
      restored = results[1] == true;
    } catch (_) {
      final existingToken = await widget.appState.api.getToken();
      restored = existingToken != null && existingToken.isNotEmpty;
    }
    if (!mounted) return;
    final authenticated = restored || widget.appState.isAuthenticated;
    if (authenticated && !widget.appState.isAuthenticated) {
      widget.appState.isAuthenticated = true;
    }
    if (authenticated) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => MainShellScreen(appState: widget.appState),
          transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
          transitionDuration: const Duration(milliseconds: 300),
        ),
      );
    } else {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => LoginScreen(appState: widget.appState),
          transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
          transitionDuration: const Duration(milliseconds: 300),
        ),
      );
    }
  }

  @override
  void dispose() {
    _glowController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RuvexiTheme.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Editorial Cream & Espresso Branded Splash
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFF5ECE0),
                  Color(0xFFEFE2D1),
                  Color(0xFFE8D8C4),
                ],
              ),
            ),
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/icons/logo_cream_espresso.png',
                      width: 230,
                      height: 230,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Text(
                        "RUVEXI",
                        style: TextStyle(
                          color: RuvexiTheme.primary,
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      "SALON & SPA OPERATING SYSTEM",
                      style: TextStyle(
                        color: RuvexiTheme.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 2.2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Bottom Subtle Espresso Progress Bar
          Positioned(
            bottom: 48,
            left: 0,
            right: 0,
            child: Center(
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 54,
                      height: 2.5,
                      decoration: BoxDecoration(
                        color: RuvexiTheme.primary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(2),
                      ),
                      child: AnimatedBuilder(
                        animation: _glowController,
                        builder: (context, _) {
                          return Align(
                            alignment: Alignment(_glowController.value * 2 - 1, 0),
                            child: Container(
                              width: 22,
                              height: 2.5,
                              decoration: BoxDecoration(
                                color: RuvexiTheme.primary,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      "SOVEREIGN SALON OPERATING SYSTEM",
                      style: TextStyle(
                        color: RuvexiTheme.primary.withValues(alpha: 0.55),
                        fontSize: 9.5,
                        letterSpacing: 2.2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
