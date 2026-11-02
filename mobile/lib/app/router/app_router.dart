import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_colors.dart';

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
import '../../features/inventory/presentation/add_item_screen.dart';
import '../../features/inventory/presentation/inventory_list_screen.dart';
import '../../features/jobs/presentation/create_job_screen.dart';
import '../../features/jobs/presentation/job_detail_screen.dart';
import '../../features/jobs/presentation/job_list_screen.dart';
import '../../features/jobs/presentation/schedule_calendar_screen.dart';
import '../../features/reminders/presentation/create_reminder_screen.dart';
import '../../features/reminders/presentation/reminders_list_screen.dart';
import '../../features/ro_units/presentation/add_edit_ro_unit_screen.dart';
import '../../features/ro_units/presentation/ro_unit_detail_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/shell/presentation/app_shell.dart';
import '../../features/shell/presentation/more_menu_screen.dart';
import '../../features/technicians/presentation/add_technician_screen.dart';
import '../../features/technicians/presentation/technician_list_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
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
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                state.error?.toString() ?? '',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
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
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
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
                routes: [
                  GoRoute(
                    path: 'create',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) {
                      final customerId = state.uri.queryParameters['customerId'];
                      final roUnitId = state.uri.queryParameters['roUnitId'];
                      return CreateJobScreen(customerId: customerId, roUnitId: roUnitId);
                    },
                  ),
                  GoRoute(
                    path: 'calendar',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const ScheduleCalendarScreen(),
                  ),
                  GoRoute(
                    path: ':id',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) {
                      final jobId = state.pathParameters['id'] ?? '';
                      return JobDetailScreen(jobId: jobId);
                    },
                  ),
                ],
              ),
            ],
          ),

          // Branch 2: Customers
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/customers',
                builder: (context, state) => const CustomerListScreen(),
                routes: [
                  GoRoute(
                    path: 'create',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const AddEditCustomerScreen(),
                  ),
                  GoRoute(
                    path: ':id',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) {
                      final customerId = state.pathParameters['id'] ?? '';
                      return CustomerDetailScreen(customerId: customerId);
                    },
                    routes: [
                      GoRoute(
                        path: 'edit',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) {
                          final customerId = state.pathParameters['id'];
                          return AddEditCustomerScreen(customerId: customerId);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),

          // Branch 3: Inventory
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/inventory',
                builder: (context, state) => const InventoryListScreen(),
                routes: [
                  GoRoute(
                    path: 'create',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const AddItemScreen(),
                  ),
                ],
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


      // RO Units
      GoRoute(
        path: '/ro-units/create',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final customerId = state.uri.queryParameters['customerId'] ?? '';
          return AddEditROUnitScreen(customerId: customerId);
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
        path: '/invoices',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const InvoiceListScreen(),
      ),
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

