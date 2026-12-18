import 'package:app_stayly/core/theme/app_theme.dart';
import 'package:app_stayly/providers/admin/admin_dashboard_provider.dart';
import 'package:app_stayly/providers/admin/admin_reviews_provider.dart';
import 'package:app_stayly/providers/admin/admin_rooms_provider.dart';
import 'package:app_stayly/providers/admin/admin_transactions_provider.dart';
import 'package:app_stayly/providers/admin/admin_users_provider.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/providers/booking/booking_provider.dart';
import 'package:app_stayly/providers/chat/chat_provider.dart';
import 'package:app_stayly/providers/comment/comment_provider.dart';
import 'package:app_stayly/providers/favorite/favorite_provider.dart';
import 'package:app_stayly/providers/host/host_booking_provider.dart';
import 'package:app_stayly/providers/host/host_dashboard_provider.dart';
import 'package:app_stayly/providers/host/host_review_provider.dart';
import 'package:app_stayly/providers/host/host_room_provider.dart';
import 'package:app_stayly/providers/location/location_provider.dart';
import 'package:app_stayly/providers/notification/notification_provider.dart';
import 'package:app_stayly/providers/payment/payment_provider.dart';
import 'package:app_stayly/providers/profile/profile_provider.dart';
import 'package:app_stayly/providers/room/room_provider.dart';
import 'package:app_stayly/providers/vip/vip_provider.dart';
import 'package:app_stayly/providers/voucher/voucher_provider.dart';
import 'package:app_stayly/routes/app_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(
            minimumSplashDuration: const Duration(milliseconds: 1500),
          ),
        ),
        ChangeNotifierProxyProvider<AuthProvider, ProfileProvider>(
          create: (_) => ProfileProvider(),
          update: (_, auth, profileProvider) {
            final provider = profileProvider ?? ProfileProvider();
            provider.syncAuthSession(auth);
            return provider;
          },
        ),
        ChangeNotifierProvider(create: (_) => RoomProvider()),
        ChangeNotifierProvider(create: (_) => CommentProvider()),
        ChangeNotifierProvider(create: (_) => LocationProvider()),
        _authSynced(BookingProvider.new, (p) => p.syncAuthSession),
        _authSynced(PaymentProvider.new, (p) => p.syncAuthSession),
        _authSynced(HostDashboardProvider.new, (p) => p.syncAuthSession),
        ChangeNotifierProxyProvider2<
          AuthProvider,
          HostDashboardProvider,
          HostRoomProvider
        >(
          create: (_) => HostRoomProvider(),
          update: (_, auth, dashboard, hostRoomProvider) {
            final provider = hostRoomProvider ?? HostRoomProvider();
            provider.onDataChanged = dashboard.refreshIfLoaded;
            provider.syncAuthSession(
              isAuthenticated: auth.isAuthenticated,
              userId: auth.user?.id,
            );
            return provider;
          },
        ),
        ChangeNotifierProxyProvider2<
          AuthProvider,
          HostDashboardProvider,
          HostBookingProvider
        >(
          create: (_) => HostBookingProvider(),
          update: (_, auth, dashboard, hostBookingProvider) {
            final provider = hostBookingProvider ?? HostBookingProvider();
            provider.onDataChanged = dashboard.refreshIfLoaded;
            provider.syncAuthSession(
              isAuthenticated: auth.isAuthenticated,
              userId: auth.user?.id,
            );
            return provider;
          },
        ),
        _authSynced(HostReviewProvider.new, (p) => p.syncAuthSession),
        _authSynced(AdminDashboardProvider.new, (p) => p.syncAuthSession),
        ChangeNotifierProxyProvider2<
          AuthProvider,
          AdminDashboardProvider,
          AdminUsersProvider
        >(
          create: (_) => AdminUsersProvider(),
          update: (_, auth, dashboard, adminUsersProvider) {
            final provider = adminUsersProvider ?? AdminUsersProvider();
            provider.onDataChanged = dashboard.refreshIfLoaded;
            provider.syncAuthSession(
              isAuthenticated: auth.isAuthenticated,
              userId: auth.user?.id,
            );
            return provider;
          },
        ),
        ChangeNotifierProxyProvider2<
          AuthProvider,
          AdminDashboardProvider,
          AdminRoomsProvider
        >(
          create: (_) => AdminRoomsProvider(),
          update: (_, auth, dashboard, adminRoomsProvider) {
            final provider = adminRoomsProvider ?? AdminRoomsProvider();
            provider.onDataChanged = dashboard.refreshIfLoaded;
            provider.syncAuthSession(
              isAuthenticated: auth.isAuthenticated,
              userId: auth.user?.id,
            );
            return provider;
          },
        ),
        ChangeNotifierProxyProvider2<
          AuthProvider,
          AdminDashboardProvider,
          AdminTransactionsProvider
        >(
          create: (_) => AdminTransactionsProvider(),
          update: (_, auth, dashboard, adminTransactionsProvider) {
            final provider =
                adminTransactionsProvider ?? AdminTransactionsProvider();
            provider.onDataChanged = dashboard.refreshIfLoaded;
            provider.syncAuthSession(
              isAuthenticated: auth.isAuthenticated,
              userId: auth.user?.id,
            );
            return provider;
          },
        ),
        _authSynced(AdminReviewsProvider.new, (p) => p.syncAuthSession),
        _authSynced(NotificationProvider.new, (p) => p.syncAuthSession),
        _authSynced(ChatProvider.new, (p) => p.syncAuthSession),
        _authSynced(VipProvider.new, (p) => p.syncAuthSession),
        _authSynced(VoucherProvider.new, (p) => p.syncAuthSession),
        ChangeNotifierProxyProvider3<
          AuthProvider,
          RoomProvider,
          LocationProvider,
          FavoriteProvider
        >(
          create: (_) => FavoriteProvider(),
          update: (_, auth, roomProvider, locationProvider, favoriteProvider) {
            final provider = favoriteProvider ?? FavoriteProvider();
            provider.syncCatalogData(
              rooms: roomProvider.rooms,
              locations: locationProvider.locations,
            );
            provider.syncAuthSession(
              isAuthenticated: auth.isAuthenticated,
              user: auth.user,
            );
            return provider;
          },
        ),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final _router = AppRouter(context.read<AuthProvider>()).router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Stayly',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('vi', 'VN'), Locale('en', 'US')],
      locale: const Locale('vi', 'VN'),
      routerConfig: _router,
    );
  }
}

typedef _AuthSessionSync =
    void Function({required bool isAuthenticated, int? userId});

ChangeNotifierProxyProvider<AuthProvider, T> _authSynced<
  T extends ChangeNotifier
>(T Function() create, _AuthSessionSync Function(T provider) syncOf) {
  return ChangeNotifierProxyProvider<AuthProvider, T>(
    create: (_) => create(),
    update: (_, auth, previous) {
      final provider = previous ?? create();
      syncOf(provider)(
        isAuthenticated: auth.isAuthenticated,
        userId: auth.user?.id,
      );
      return provider;
    },
  );
}
