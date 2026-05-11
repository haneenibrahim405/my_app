import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _anim;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _fadeAnim = CurvedAnimation(parent: _anim, curve: Curves.easeIn);
    _anim.forward();

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        Navigator.of(context).pushReplacementNamed('/home');
      }
    });
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: FadeTransition(
        opacity: _fadeAnim,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Athlete silhouette cluster (simulated with colored icons)
              _AthleteCluster(),
              const SizedBox(height: 24),
              const Text(
                'PhyProg',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primary,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.only(bottom: 32),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            3,
            (i) => Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i == 0 ? AppTheme.primary : AppTheme.divider,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AthleteCluster extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // Colorful sport-figure cluster using icons
    return SizedBox(
      width: 160,
      height: 130,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            top: 40,
            child: Icon(Icons.directions_run, color: Colors.yellow[700], size: 52),
          ),
          Positioned(
            left: 36,
            top: 10,
            child: Icon(Icons.sports_gymnastics, color: Colors.red[400], size: 60),
          ),
          Positioned(
            left: 78,
            top: 30,
            child: Icon(Icons.sports_martial_arts, color: AppTheme.primary, size: 56),
          ),
          Positioned(
            left: 110,
            top: 55,
            child: Icon(Icons.sports_soccer, color: Colors.blue[400], size: 44),
          ),
        ],
      ),
    );
  }
}