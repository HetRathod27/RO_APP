import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_colors.dart';

import '../../features/auth/providers/auth_provider.dart';
import '../../features/amc/presentation/amc_detail_screen.dart';
import '../../features/amc/presentation/amc_list_screen.dart';
import '../../features/amc/presentation/create_amc_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/billing/presentation/create_invoice_screen.dart';
import '../../features/billing/presentation/invoice_detail_screen.dart';
import '../../features/billing/presentation/invoice_list_screen.dart';
import '../../features/customers/presentation/add_edit_customer_screen.dart';
import '../../features/customers/presentation/customer_detail_screen.dart';
import '../../features/customers/presentation/customer_list_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/jobs/presentation/create_job_screen.dart';
import '../../features/jobs/presentation/job_detail_screen.dart';
import '../../features/jobs/presentation/job_list_screen.dart';
import '../../features/jobs/presentation/schedule_calendar_screen.dart';
import '../../features/reminders/presentation/create_reminder_screen.dart';
import '../../features/reminders/presentation/reminders_list_screen.dart';
import '../../features/ro_units/presentation/add_edit_ro_unit_screen.dart';
import '../../features/ro_units/presentation/product_photos.dart';
import '../../features/ro_units/presentation/ro_unit_detail_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/shell/presentation/app_shell.dart';
import '../../features/shell/presentation/more_menu_screen.dart';
import '../../features/technicians/presentation/add_technician_screen.dart';
import '../../features/technicians/presentation/technician_list_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  GoRouter.optionURLReflectsImperativeAPIs = true;
  final authNotifier = ValueNotifier<int>(0);
  ref.onDispose(authNotifier.dispose);
  ref.listen<(bool, String?)>(
    authProvider.select((s) => (s.isAuthenticated, s.user?.role)),
    (_, _) => authNotifier.value++,
  );

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: authNotifier,
    redirect: (context, state) {
      final location = state.matchedLocation;
      if (location == '/splash' ||
          location == '/login' ||
          location == '/register') {
        return null;
      }
      final auth = ref.read(authProvider);
      if (!auth.isLoading && !auth.isAuthenticated) {
        return '/login';
      }
      if (auth.isAuthenticated && auth.isTechnician) {
        final allowed =
            location == '/dashboard' ||
            location == '/jobs' ||
            location == '/customers' ||
            location == '/settings' ||
            (location.startsWith('/jobs/') &&
                location != '/jobs/create' &&
                location != '/jobs/calendar') ||
            (location.startsWith('/customers/') &&
                location != '/customers/create' &&
                !location.endsWith('/edit')) ||
            (location.startsWith('/ro-units/') &&
                location != '/ro-units/create' &&
                !location.endsWith('/edit'));
        if (!allowed) {
          return '/dashboard';
        }
      }
      return null;
    },
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Navigation Error')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: AppColors.error),
              const SizedBox(height: 16),
              Text(
                'Page not found: ${state.uri}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                state.error?.toString() ?? '',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => context.go('/dashboard'),
                child: const Text('Back to Dashboard'),
              ),
            ],
          ),
        ),
      ),
    ),
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),

      // Stateful Shell with 5 bottom navigation tabs
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          // Branch 0: Dashboard
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/dashboard',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),

          // Branch 1: Jobs
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/jobs',
                builder: (context, state) => const JobListScreen(),
              ),
            ],
          ),

          // Branch 2: Customers
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/customers',
                builder: (context, state) => const CustomerListScreen(),
              ),
            ],
          ),

          // Branch 3: Billing
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/invoices',
                builder: (context, state) => const InvoiceListScreen(),
              ),
            ],
          ),

          // Branch 4: More Menu
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/more',
                builder: (context, state) => const MoreMenuScreen(),
              ),
            ],
          ),
        ],
      ),

      // Jobs Sub-routes
      GoRoute(
        path: '/jobs/create',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final customerId = state.uri.queryParameters['customerId'];
          final roUnitId = state.uri.queryParameters['roUnitId'];
          return CreateJobScreen(
            customerId: customerId,
            roUnitId: roUnitId,
            contractId: state.uri.queryParameters["amcContractId"],
          );
        },
      ),
      GoRoute(
        path: '/jobs/calendar',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            ScheduleCalendarScreen(filter: state.uri.queryParameters['filter']),
      ),
      GoRoute(
        path: '/jobs/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final jobId = state.pathParameters['id'] ?? '';
          return JobDetailScreen(jobId: jobId);
        },
      ),

      // Customers Sub-routes
      GoRoute(
        path: '/customers/create',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const AddEditCustomerScreen(),
      ),
      GoRoute(
        path: '/customers/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final customerId = state.pathParameters['id'] ?? '';
          return CustomerDetailScreen(customerId: customerId);
        },
      ),
      GoRoute(
        path: '/customers/:id/edit',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final customerId = state.pathParameters['id'];
          return AddEditCustomerScreen(customerId: customerId);
        },
      ),

      // RO Units
      GoRoute(
        path: '/ro-units/create',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final customerId = state.uri.queryParameters['customerId'] ?? '';
          final replacesId = state.uri.queryParameters['replacesId'];
          return AddEditROUnitScreen(
            customerId: customerId,
            replacesId: replacesId,
          );
        },
      ),
      GoRoute(
        path: '/ro-units/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final unitId = state.pathParameters['id'] ?? '';
          return ROUnitDetailScreen(unitId: unitId);
        },
      ),
      GoRoute(
        path: '/ro-units/:id/photos',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final unitId = state.pathParameters['id'] ?? '';
          return ProductPhotos(product: unitId);
        },
      ),
      GoRoute(
        path: '/ro-units/:id/edit',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final customerId = state.uri.queryParameters['customerId'] ?? '';
          final unitId = state.pathParameters['id'];
          return AddEditROUnitScreen(customerId: customerId, unitId: unitId);
        },
      ),

      // Technicians
      GoRoute(
        path: '/technicians',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const TechnicianListScreen(),
      ),
      GoRoute(
        path: '/technicians/create',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const AddTechnicianScreen(),
      ),

      // AMC
      GoRoute(
        path: '/amc',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const AMCListScreen(),
      ),
      GoRoute(
        path: '/amc/create',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final customerId = state.uri.queryParameters['customerId'];
          return CreateAMCScreen(customerId: customerId);
        },
      ),
      GoRoute(
        path: '/amc/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return AMCDetailScreen(contractId: id);
        },
      ),

      // Invoices & Billing
      GoRoute(
        path: '/invoices/create',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final customerId = state.uri.queryParameters['customerId'];
          final serviceJobId = state.uri.queryParameters['serviceJobId'];
          return CreateInvoiceScreen(
            initialCustomerId: customerId,
            initialServiceJobId: serviceJobId,
          );
        },
      ),
      GoRoute(
        path: '/invoices/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return InvoiceDetailScreen(invoiceId: id);
        },
      ),

      // Reminders
      GoRoute(
        path: '/reminders',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const RemindersListScreen(),
      ),
      GoRoute(
        path: '/reminders/new',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final customerId = state.uri.queryParameters['customerId'];
          final serviceJobId = state.uri.queryParameters['serviceJobId'];
          return CreateReminderScreen(
            initialCustomerId: customerId,
            initialServiceJobId: serviceJobId,
          );
        },
      ),
      GoRoute(
        path: '/reminders/create',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final customerId = state.uri.queryParameters['customerId'];
          final serviceJobId = state.uri.queryParameters['serviceJobId'];
          return CreateReminderScreen(
            initialCustomerId: customerId,
            initialServiceJobId: serviceJobId,
          );
        },
      ),

      // Settings
      GoRoute(
        path: '/settings',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
});
