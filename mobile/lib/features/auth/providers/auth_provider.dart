import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../../amc/providers/amc_provider.dart';
import '../../billing/providers/billing_provider.dart';
import '../../customers/providers/customers_provider.dart';
import '../../jobs/providers/jobs_provider.dart';
import '../../reminders/providers/reminders_provider.dart';
import '../data/auth_repository.dart';
import '../models/user_model.dart';

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient();
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return AuthRepository(apiClient: apiClient);
});

class AuthState {
  final bool isLoading;
  final bool isAuthenticated;
  final UserModel? user;
  final String? errorMessage;

  const AuthState({
    this.isLoading = false,
    this.isAuthenticated = false,
    this.user,
    this.errorMessage,
  });

  bool get isOwner => user?.isOwner ?? false;
  bool get isTechnician => user?.isTechnician ?? false;

  AuthState copyWith({
    bool? isLoading,
    bool? isAuthenticated,
    UserModel? user,
    String? errorMessage,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      user: user ?? this.user,
      errorMessage: errorMessage,
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  late final AuthRepository _repository;

  @override
  AuthState build() {
    final client = ref.watch(apiClientProvider);
    client.onSessionExpired = () {
      handleSessionExpired();
    };
    _repository = ref.watch(authRepositoryProvider);
    restored = Future.microtask(restoreSession);
    return const AuthState();
  }

  Future<void> restored = Future.value();
  Future<void> restoreSession() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final restored = await Future.wait<dynamic>([
        StorageService.getAccessToken(),
        StorageService.getUserProfile(),
      ]);
      final token = restored[0] as String?;
      if (token == null) {
        state = const AuthState(isAuthenticated: false);
        return;
      }

      final profile = restored[1] as Map<String, String?>;
      if (profile['id'] != null && profile['email'] != null) {
        final user = UserModel(
          id: profile['id']!,
          name: profile['name'] ?? '',
          email: profile['email']!,
          role: profile['role'] ?? 'TECHNICIAN',
          businessId: profile['businessId'] ?? '',
          businessName: profile['businessName'] ?? '',
        );
        state = state.copyWith(
          isLoading: false,
          isAuthenticated: true,
          user: user,
        );
      } else {
        // Fallback to fetch current user profile
        final user = await _repository.getProfile();
        state = state.copyWith(
          isLoading: false,
          isAuthenticated: true,
          user: user,
        );
      }
    } catch (_) {
      state = const AuthState(isAuthenticated: false);
    }
  }

  Future<bool> login({required String email, required String password}) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final tokenResponse = await _repository.login(
        email: email,
        password: password,
      );
      state = state.copyWith(
        isLoading: false,
        isAuthenticated: true,
        user: tokenResponse.user,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> register({
    required String businessName,
    required String name,
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final tokenResponse = await _repository.register(
        businessName: businessName,
        name: name,
        email: email,
        password: password,
      );
      state = state.copyWith(
        isLoading: false,
        isAuthenticated: true,
        user: tokenResponse.user,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<void> updateBusinessName(String businessId, String name) async {
    final user = state.user;
    if (user == null ||
        user.businessId != businessId ||
        user.businessName == name) {
      return;
    }
    state = state.copyWith(
      user: UserModel.fromJson({...user.toJson(), 'businessName': name}),
    );
    await StorageService.updateBusinessName(businessId, name);
  }

  void _resetSessionFilters() {
    ref.invalidate(customerSearchQueryProvider);
    ref.invalidate(archivedProvider);
    ref.invalidate(jobStatusFilterProvider);
    ref.invalidate(invoiceFilterProvider);
    ref.invalidate(amcFilterProvider);
    ref.invalidate(reminderFilterStatusProvider);
  }

  Future<void> logout() async {
    state = state.copyWith(isLoading: true);
    try {
      await _repository.logout();
    } catch (_) {
      /* Local credentials were cleared in finally. */
    }
    _resetSessionFilters();
    state = const AuthState(isAuthenticated: false);
  }

  void handleSessionExpired() {
    _resetSessionFilters();
    state = const AuthState(
      isAuthenticated: false,
      errorMessage: 'Session expired. Please log in again.',
    );
  }

  void clearError() {
    state = state.copyWith(errorMessage: null);
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  () => AuthNotifier(),
);

final authNotifierProvider = authProvider;
