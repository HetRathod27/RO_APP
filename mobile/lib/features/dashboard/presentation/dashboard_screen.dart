import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_provider.dart';
import 'owner_dashboard_screen.dart';
import 'technician_dashboard_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);
    final role = authState.user?.role;

    if (role == 'TECHNICIAN') {
      return const TechnicianDashboardScreen();
    }
    return const OwnerDashboardScreen();
  }
}

