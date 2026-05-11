import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/primary_button.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 60),
              const Text(
                'Choose your Direction',
                textAlign: TextAlign.center,
                style: AppTheme.heading1,
              ),
              const SizedBox(height: 56),
              OutlineNavButton(
                label: 'Upload',
                onPressed: () => Navigator.of(context).pushNamed('/upload'),
              ),
              const SizedBox(height: 16),
              OutlineNavButton(
                label: 'Record',
                onPressed: () => Navigator.of(context).pushNamed('/record'),
              ),
              const SizedBox(height: 16),
              OutlineNavButton(
                label: 'Library',
                onPressed: () => Navigator.of(context).pushNamed('/library'),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: 0,
        onTap: (i) => _onNavTap(context, i),
      ),
    );
  }

  void _onNavTap(BuildContext context, int index) {
    switch (index) {
      case 1:
        Navigator.of(context).pushNamed('/upload');
        break;
      case 2:
        Navigator.of(context).pushNamed('/record');
        break;
      case 3:
        Navigator.of(context).pushNamed('/library');
        break;
    }
  }
}