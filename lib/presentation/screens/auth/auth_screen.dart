import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import 'login_tab.dart';
import 'register_tab.dart';

class AuthScreen extends StatelessWidget {
  const AuthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 40),
              // ── Logo / title
              const Text('🏁', style: TextStyle(fontSize: 64)),
              const SizedBox(height: 12),
              Text(
                'RALLY\nWORLD TOUR',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.displayMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'Drive. Answer. Conquer.',
                style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                      color: AppColors.onSurface.withAlpha(160),
                    ),
              ),
              const SizedBox(height: 32),
              // ── Tab bar
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 40),
                decoration: BoxDecoration(
                  color: AppColors.surfaceCard,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TabBar(
                  tabs: const [
                    Tab(text: 'LOGIN'),
                    Tab(text: 'REGISTER'),
                  ],
                  indicator: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.white54,
                  dividerColor: Colors.transparent,
                ),
              ),
              // ── Tab views
              Expanded(
                child: TabBarView(
                  children: [
                    SingleChildScrollView(child: const LoginTab()),
                    SingleChildScrollView(child: const RegisterTab()),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
