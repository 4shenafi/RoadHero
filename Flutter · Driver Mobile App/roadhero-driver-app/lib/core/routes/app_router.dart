import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/screens/auth_entry_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/home/presentation/screens/ai_diagnostic_screen.dart';
import '../../features/home/presentation/screens/tracking_screen.dart';
import '../../features/home/presentation/screens/request_details_screen.dart';
import '../../features/home/presentation/screens/garage_profile_screen.dart';
import '../../features/home/presentation/screens/vehicle_management_screen.dart';
import '../../features/home/presentation/screens/favorites_screen.dart';
import '../../features/home/presentation/screens/settings_screen.dart';
import '../../features/home/presentation/screens/edit_profile_screen.dart';
import '../../features/home/presentation/screens/notifications_screen.dart';
import '../../features/home/presentation/screens/appointment_booking_screen.dart';
import '../../features/home/presentation/screens/appointment_tracking_screen.dart';
import '../../features/home/presentation/screens/confirm_request_screen.dart';
import '../../features/home/presentation/screens/request_history_detail_screen.dart';
import '../../features/home/presentation/screens/chapa_payment_screen.dart';
import '../../features/home/presentation/screens/payment_success_screen.dart';
import '../../features/support/presentation/screens/support_list_screen.dart';
import '../../features/support/presentation/screens/support_thread_screen.dart';
import '../../features/support/presentation/screens/create_support_screen.dart';
import '../../features/auth/presentation/screens/language_selection_screen.dart';
import '../../features/auth/presentation/screens/signup_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/home/data/models/provider_model.dart';
import '../../features/home/data/models/service_request_model.dart';
import '../../features/auth/data/models/user_model.dart';
import 'router_refresh_stream.dart';

class AppRoutes {
  static const splash = 'splash';
  static const language = 'language';
  static const register = 'register';
  static const login = 'login';
  static const auth = 'auth';
  static const home = 'home';
  static const aiDiagnostic = 'aiDiagnostic';
  static const tracking = 'tracking';
  static const requestDetails = 'requestDetails';
  static const garageProfile = 'garageProfile';
  static const vehicleMgmt = 'vehicleMgmt';
  static const favorites = 'favorites';
  static const settings = 'settings';
  static const editProfile = 'editProfile';
  static const notifications = 'notifications';
  static const requestHistoryDetail = 'requestHistoryDetail';
  static const appointmentBooking = 'appointmentBooking';
  static const confirmRequest = 'confirmRequest';
  static const chapaPayment = 'chapaPayment';
  static const paymentSuccess = 'paymentSuccess';
  static const paymentVerify = 'paymentVerify';
  static const quoteReview = 'quoteReview';
  static const supportList = 'supportList';
  static const createSupport = 'createSupport';
  static const supportThread = 'supportThread';
  static const reschedule = 'reschedule';
  static const appointmentTracking = 'appointmentTracking';
}

class AppRouter {
  static GoRouter buildRouter(AuthBloc authBloc) {
    return GoRouter(
      initialLocation: '/',
      refreshListenable: GoRouterRefreshStream(authBloc.stream),
      redirect: (BuildContext context, GoRouterState state) {
        final authState = authBloc.state;
        final isAuthRoute = state.uri.path == '/auth';
        final isSplashRoute = state.uri.path == '/';

        if (authState is AuthInitial) {
          return '/';
        }

        if (authState is Unauthenticated || authState is AuthError) {
          // If we are already somewhere within the /auth flow, allow it! (e.g. /auth/login)
          if (state.uri.path.startsWith('/auth')) {
            return null;
          }
          return '/auth';
        }

        if (authState is Authenticated || authState is OtpVerified) {
          if (isSplashRoute || isAuthRoute) return '/home';
        }

        return null; // Let the route proceed normally
      },
      routes: [
        GoRoute(
          path: '/',
          name: AppRoutes.splash,
          builder: (context, state) => const SplashScreen(),
        ),
        GoRoute(
          path: '/language',
          name: AppRoutes.language,
          builder: (context, state) => const LanguageSelectionScreen(),
        ),
        GoRoute(
          path: '/auth',
          name: AppRoutes.auth,
          builder: (context, state) => const AuthEntryScreen(),
          routes: [
            GoRoute(
              path: 'register',
              name: AppRoutes.register,
              builder: (context, state) {
                return SignupScreen(
                  onLogin: () {
                    context.pushReplacementNamed(AppRoutes.login);
                  },
                  onRegistered: (phone) {
                    context.pushReplacementNamed(AppRoutes.login);
                  },
                );
              },
            ),
            GoRoute(
              path: 'login',
              name: AppRoutes.login,
              builder: (context, state) {
                return LoginScreen(
                  onSignup: () {
                    context.pushReplacementNamed(AppRoutes.register);
                  },
                  onForgotPassword: () {},
                );
              },
            ),
          ],
        ),
        GoRoute(
          path: '/home',
          name: AppRoutes.home,
          builder: (context, state) => const HomeScreen(),
          routes: [
            GoRoute(
              path: 'ai',
              name: AppRoutes.aiDiagnostic,
              builder: (context, state) => const AiDiagnosticScreen(),
            ),
            GoRoute(
              path: 'tracking/:id',
              name: AppRoutes.tracking,
              builder: (context, state) {
                final id = int.parse(state.pathParameters['id']!);
                final garageName = state.uri.queryParameters['garageName'] ?? 'Provider';
                return TrackingScreen(requestId: id, garageName: garageName);
              },
            ),
            GoRoute(
              path: 'appointment-tracking/:id',
              name: AppRoutes.appointmentTracking,
              builder: (context, state) {
                final id = int.parse(state.pathParameters['id']!);
                final garageName = state.uri.queryParameters['garageName'] ?? 'Garage';
                return AppointmentTrackingScreen(requestId: id, garageName: garageName);
              },
            ),
            GoRoute(
              path: 'request',
              name: AppRoutes.requestDetails,
              builder: (context, state) {
                final provider = state.extra as ProviderModel;
                return RequestDetailsScreen(provider: provider);
              },
            ),
            GoRoute(
              path: 'history/:id',
              name: AppRoutes.requestHistoryDetail,
              builder: (context, state) {
                final id = int.parse(state.pathParameters['id']!);
                final paid = state.uri.queryParameters['paid'] == 'true';
                return RequestHistoryDetailScreen(requestId: id, paidOnArrival: paid);
              },
            ),
            GoRoute(
              path: 'garage',
              name: AppRoutes.garageProfile,
              builder: (context, state) {
                final provider = state.extra as ProviderModel;
                return GarageProfileScreen(provider: provider);
              },
            ),
            GoRoute(
              path: 'appointment',
              name: AppRoutes.appointmentBooking,
              builder: (context, state) {
                final provider = state.extra as ProviderModel;
                return AppointmentBookingScreen(provider: provider);
              },
            ),
            GoRoute(
              path: 'confirm',
              name: AppRoutes.confirmRequest,
              builder: (context, state) {
                final extra = state.extra as Map<String, dynamic>;
                return ConfirmRequestScreen(
                  provider: extra['provider'],
                  description: extra['description'],
                  vehicleId: extra['vehicleId'],
                  serviceTypeId: extra['serviceTypeId'],
                  photoUrl: extra['photoUrl'],
                  location: extra['location'],
                );
              },
            ),
            GoRoute(
              path: 'vehicles',
              name: AppRoutes.vehicleMgmt,
              builder: (context, state) => const VehicleManagementScreen(),
            ),
            GoRoute(
              path: 'favorites',
              name: AppRoutes.favorites,
              builder: (context, state) => const FavoritesScreen(),
            ),
            GoRoute(
              path: 'settings',
              name: AppRoutes.settings,
              builder: (context, state) => const SettingsScreen(),
            ),
            GoRoute(
              path: 'editProfile',
              name: AppRoutes.editProfile,
              builder: (context, state) {
                final user = state.extra as UserModel;
                return EditProfileScreen(user: user);
              },
            ),
            GoRoute(
              path: 'notifications',
              name: AppRoutes.notifications,
              builder: (context, state) => const NotificationsScreen(),
            ),
            GoRoute(
              path: 'pay/:id',
              name: AppRoutes.chapaPayment,
              builder: (context, state) {
                final id = int.parse(state.pathParameters['id']!);
                final amount = double.parse(state.uri.queryParameters['amount'] ?? '0');
                final garageName = state.uri.queryParameters['garageName'];
                return ChapaPaymentScreen(
                  requestId: id,
                  amount: amount,
                  garageName: garageName,
                );
              },
            ),
            GoRoute(
              path: 'payment-success/:id',
              name: AppRoutes.paymentSuccess,
              builder: (context, state) {
                final id = int.parse(state.pathParameters['id']!);
                final amount = state.uri.queryParameters['amount'] ?? '0';
                final txRef = state.uri.queryParameters['txRef'] ?? '';
                final garageName = state.uri.queryParameters['garageName'] ?? 'Garage';
                return PaymentSuccessScreen(
                  requestId: id,
                  amount: amount,
                  txRef: txRef,
                  garageName: garageName,
                );
              },
            ),
            GoRoute(
              path: 'support',
              name: AppRoutes.supportList,
              builder: (context, state) => const SupportListScreen(),
            ),
            GoRoute(
              path: 'support/new',
              name: AppRoutes.createSupport,
              builder: (context, state) => const CreateSupportScreen(),
            ),
            GoRoute(
              path: 'support/:id',
              name: AppRoutes.supportThread,
              builder: (context, state) {
                final id = int.parse(state.pathParameters['id']!);
                final subject = state.extra as String?;
                return SupportThreadScreen(threadId: id, subject: subject);
              },
            ),
          ],
        ),
      ],
    );
  }
}
