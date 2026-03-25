import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/auth_service.dart';
import '../config/api_config.dart';
import '../theme/app_theme.dart';
import 'auth/login_screen.dart';
import 'package:http/http.dart' as http;
import 'donor/donor_home_screen.dart';
import 'admin/admin_home_screen.dart';
import 'superadmin/superadmin_home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _logoCtrl;
  late AnimationController _textCtrl;
  late Animation<double> _logoScale;
  late Animation<double> _logoFade;
  late Animation<double> _textFade;
  late Animation<Offset> _textSlide;

  @override
  void initState() {
    super.initState();

    _logoCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900));
    _textCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));

    _logoScale = Tween<double>(begin: 0.4, end: 1.0)
        .animate(CurvedAnimation(parent: _logoCtrl, curve: Curves.elasticOut));
    _logoFade = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _logoCtrl, curve: Curves.easeIn));
    _textFade = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _textCtrl, curve: Curves.easeOut));
    _textSlide =
        Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(
            CurvedAnimation(parent: _textCtrl, curve: Curves.easeOut));

    _logoCtrl.forward();
    Future.delayed(const Duration(milliseconds: 600),
        () => _textCtrl.forward());
    
    // Lancer la vérification de session avec une gestion d'erreur sécurisée
    _initApp();
  }

  @override
  void dispose() {
    _logoCtrl.dispose();
    _textCtrl.dispose();
    super.dispose();
  }

  Future<void> _initApp() async {
    try {
      // 1. Charger la session locale (rapide)
      await context.read<AuthProvider>().loadSession();
      
      final auth = context.read<AuthProvider>();
      
      // 2. Si connecté, tenter une validation rapide du token (optionnel)
      if (auth.isLoggedIn) {
        final token = await AuthService.getToken();
        if (token != null) {
          try {
            // Timeout de 3 secondes pour ne pas bloquer l'écran noir si le serveur est down
            final response = await http.get(
              Uri.parse(ApiConfig.validerToken),
              headers: {'Authorization': 'Bearer $token'},
            ).timeout(const Duration(seconds: 3));
            
            if (response.statusCode != 200 || response.body.trim() != 'true') {
              await auth.deconnecter();
            }
          } catch (e) {
            // En cas d'erreur réseau, on garde la session locale pour permettre le mode hors-ligne
            debugPrint('Erreur validation token (serveur injoignable): $e');
          }
        }
      }
    } catch (e) {
      debugPrint('Erreur critique Splash: $e');
    }

    // 3. Attendre au moins la fin des animations
    await Future.delayed(const Duration(milliseconds: 1500));
    
    if (mounted) _navigate();
  }

  void _navigate() {
    final auth = context.read<AuthProvider>();
    Widget next;
    
    if (!auth.isLoggedIn) {
      next = const LoginScreen();
    } else if (auth.isSuperAdmin) {
      next = const SuperAdminHomeScreen();
    } else if (auth.isAdmin) {
      next = const AdminHomeScreen();
    } else {
      next = const DonorHomeScreen();
    }
    
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, anim, __) => next,
        transitionsBuilder: (_, anim, __, child) => FadeTransition(
          opacity: anim,
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFFFFFFF), Color(0xFFFFF0F0)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(flex: 2),
              FadeTransition(
                opacity: _logoFade,
                child: ScaleTransition(
                  scale: _logoScale,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      gradient: AppGradients.primary,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.3),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.bloodtype_rounded,
                        color: Colors.white, size: 60),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              FadeTransition(
                opacity: _textFade,
                child: SlideTransition(
                  position: _textSlide,
                  child: Column(
                    children: [
                      Text(
                        'LifeFlow',
                        style: GoogleFonts.poppins(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Sauver des vies, un don à la fois',
                        style: AppTextStyles.body2,
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(flex: 2),
              const CircularProgressIndicator(strokeWidth: 3),
              const SizedBox(height: 48),
            ],
          ),
        ),
      ),
    );
  }
}
