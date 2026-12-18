import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/models/payment/payment_model.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/providers/room/room_provider.dart';
import 'package:app_stayly/screens/admin/admin_booking_detail_screen.dart';
import 'package:app_stayly/screens/admin/admin_host_request_detail_screen.dart';
import 'package:app_stayly/screens/admin/admin_profile_screen.dart';
import 'package:app_stayly/screens/admin/admin_promotions_screen.dart';
import 'package:app_stayly/screens/admin/admin_room_detail_screen.dart';
import 'package:app_stayly/screens/admin/admin_rooms_screen.dart';
import 'package:app_stayly/screens/admin/admin_screen.dart';
import 'package:app_stayly/screens/admin/admin_transactions_screen.dart';
import 'package:app_stayly/screens/admin/admin_user_detail_screen.dart';
import 'package:app_stayly/screens/admin/admin_users_screen.dart';
import 'package:app_stayly/screens/auth/login_screen.dart';
import 'package:app_stayly/screens/auth/register_screen.dart';
import 'package:app_stayly/screens/booking/booking_confirmation_screen.dart';
import 'package:app_stayly/screens/booking/payment_screen.dart';
import 'package:app_stayly/screens/chat/chat_screen.dart';
import 'package:app_stayly/screens/comment/comment_screen.dart';
import 'package:app_stayly/screens/comment/write_review_screen.dart';
import 'package:app_stayly/screens/home/home_screen.dart';
import 'package:app_stayly/screens/home/notifications_screen.dart';
import 'package:app_stayly/screens/home/profile_screen.dart';
import 'package:app_stayly/screens/home/trips_screen.dart';
import 'package:app_stayly/screens/host/host_booking_detail_screen.dart';
import 'package:app_stayly/screens/host/host_bookings_screen.dart';
import 'package:app_stayly/screens/host/host_profile_screen.dart';
import 'package:app_stayly/screens/host/host_revenue_screen.dart';
import 'package:app_stayly/screens/host/host_reviews_screen.dart';
import 'package:app_stayly/screens/host/host_room_detail_screen.dart';
import 'package:app_stayly/screens/host/host_room_form_screen.dart';
import 'package:app_stayly/screens/host/host_room_images_screen.dart';
import 'package:app_stayly/screens/host/host_room_types_screen.dart';
import 'package:app_stayly/screens/host/host_rooms_screen.dart';
import 'package:app_stayly/screens/host/host_screen.dart';
import 'package:app_stayly/screens/host/host_sleeping_areas_screen.dart';
import 'package:app_stayly/screens/intro/onboarding_screen.dart';
import 'package:app_stayly/screens/location/location_search_screen.dart';
import 'package:app_stayly/screens/map/room_map_screen.dart';
import 'package:app_stayly/screens/profile/change_avatar_screen.dart';
import 'package:app_stayly/screens/profile/edit_profile_screen.dart';
import 'package:app_stayly/screens/profile/profile_detail_screen.dart';
import 'package:app_stayly/screens/room/room_detail_screen.dart';
import 'package:app_stayly/screens/search/search_results_screen.dart';
import 'package:app_stayly/screens/splash_screen.dart';
import 'package:app_stayly/screens/vip/vip_membership_screen.dart';
import 'package:app_stayly/screens/voucher/voucher_hub_screen.dart';
import 'package:app_stayly/widgets/admin_bottom_nav_shell.dart';
import 'package:app_stayly/widgets/host_bottom_nav_shell.dart';
import 'package:app_stayly/widgets/user_bottom_nav_shell.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class AppRouter {
  AppRouter(this._auth);

  final AuthProvider _auth;

  final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>(
    debugLabel: 'root',
  );

  /// `/home/room/:id/booking-confirm` chỉ mở được với [BookingDraft] dựng từ Room Detail.
  /// Thiếu bản nháp (deep link, khôi phục route) thì về trang phòng, không tự tạo bản nháp giả giá 0.
  static String? bookingConfirmRedirect(Object? extra, String? roomIdParam) {
    if (extra is BookingDraft) return null;
    final roomId = int.tryParse(roomIdParam ?? '') ?? 0;
    return roomId > 0 ? '/home/room/$roomId' : '/home';
  }

  static const _roleAreas = ['/home', '/host', '/admin'];

  static String? _roleAreaOf(String location) {
    for (final area in _roleAreas) {
      if (location == area || location.startsWith('$area/')) return area;
    }
    return null;
  }

  late final GoRouter router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: _auth,
    redirect: (context, state) {
      final location = state.matchedLocation;

      if (_auth.isInitializing) {
        return location == '/splash' ? null : '/splash';
      }

      if (location == '/splash') {
        if (_auth.hasSeenOnboarding && !_auth.isAuthenticated) {
          return _auth.pendingAuthRoute == '/register' ? '/register' : '/login';
        }
        return _auth.hasSeenOnboarding
            ? (_auth.isAuthenticated ? _auth.homeRoute : '/login')
            : '/onboarding';
      }

      if (!_auth.hasSeenOnboarding) {
        return location == '/onboarding' ? null : '/onboarding';
      }

      if (location == '/onboarding') {
        return _auth.isAuthenticated ? _auth.homeRoute : '/login';
      }

      final isAuthPage = location == '/login' || location == '/register';
      if (!_auth.isAuthenticated && !isAuthPage) {
        return '/login';
      }

      if (_auth.isAuthenticated && isAuthPage) return _auth.homeRoute;

      // Chỉ là điều hướng UI; Backend vẫn kiểm tra quyền ở từng API.
      final area = _roleAreaOf(location);
      if (_auth.isAuthenticated && area != null && area != _auth.homeRoute) {
        return _auth.homeRoute;
      }

      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return UserBottomNavShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (_, _) => const HomeScreen(),
                routes: [
                  GoRoute(
                    path: 'location-search',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) => switch (state.extra) {
                      final LocationSearchResult initial =>
                        LocationSearchScreen(initial: initial),
                      final String initialQuery => LocationSearchScreen(
                        initialQuery: initialQuery,
                      ),
                      _ => const LocationSearchScreen(),
                    },
                  ),
                  GoRoute(
                    path: 'search-results',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) => SearchResultsScreen(
                      initialQuery: switch (state.extra) {
                        final RoomSearchQuery query => query,
                        _ => const RoomSearchQuery(),
                      },
                    ),
                  ),
                  GoRoute(
                    path: 'notifications',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (_, _) => const NotificationsScreen(),
                  ),
                  GoRoute(
                    path: 'favorites',
                    redirect: (_, _) => '/home/trips?tab=saved',
                  ),
                  GoRoute(
                    path: 'vip',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (_, _) => const VipMembershipScreen(),
                  ),
                  GoRoute(
                    path: 'map',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (_, state) => RoomMapScreen(
                      query: switch (state.extra) {
                        final RoomSearchQuery query => query,
                        _ => const RoomSearchQuery(),
                      },
                    ),
                  ),
                  GoRoute(
                    path: 'room/:id',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) {
                      final roomId = _idParam(state);
                      final initialRoom = state.extra is RoomModel
                          ? state.extra as RoomModel
                          : null;
                      return RoomDetailScreen(
                        roomId: roomId,
                        initialRoom: initialRoom,
                      );
                    },
                    routes: [
                      GoRoute(
                        path: 'booking-confirm',
                        parentNavigatorKey: rootNavigatorKey,
                        redirect: (_, state) => bookingConfirmRedirect(
                          state.extra,
                          state.pathParameters['id'],
                        ),
                        builder: (context, state) => BookingConfirmationScreen(
                          draft: state.extra! as BookingDraft,
                        ),
                      ),
                      GoRoute(
                        path: 'reviews',
                        parentNavigatorKey: rootNavigatorKey,
                        builder: (context, state) {
                          final roomId = _idParam(state);
                          final roomTitle = state.extra is String
                              ? state.extra as String
                              : null;
                          return CommentScreen(
                            roomId: roomId,
                            roomTitle: roomTitle,
                          );
                        },
                      ),
                      GoRoute(
                        path: 'write-review',
                        parentNavigatorKey: rootNavigatorKey,
                        builder: (context, state) {
                          final roomId = _idParam(state);
                          String? roomTitle;
                          int? bookingId;
                          final extra = state.extra;
                          if (extra is String) {
                            roomTitle = extra;
                          } else if (extra is Map) {
                            roomTitle = extra['roomTitle']?.toString();
                            final rawBookingId = extra['bookingId'];
                            if (rawBookingId is int) {
                              bookingId = rawBookingId;
                            } else if (rawBookingId != null) {
                              bookingId = int.tryParse('$rawBookingId');
                            }
                          }
                          return WriteReviewScreen(
                            roomId: roomId,
                            roomTitle: roomTitle,
                            bookingId: bookingId,
                          );
                        },
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'bookings/:bookingId/payment',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) {
                      final bookingId = _idParam(state, 'bookingId');
                      PaymentSessionResult? initialSession;
                      BookingDraft? draft;
                      final extra = state.extra;
                      if (extra is PaymentRouteArgs) {
                        initialSession = extra.session;
                        draft = extra.draft;
                      } else if (extra is PaymentSessionResult) {
                        initialSession = extra;
                      }
                      return PaymentScreen(
                        bookingId: bookingId,
                        initialSession: initialSession,
                        draft: draft,
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home/trips',
                builder: (_, state) =>
                    TripsScreen(initialTab: state.uri.queryParameters['tab']),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home/chat',
                builder: (_, _) => const ChatScreen(embeddedInShell: true),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home/vouchers',
                builder: (_, state) => VoucherHubScreen(
                  initialTab: state.uri.queryParameters['tab'],
                  embeddedInShell: true,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home/profile',
                builder: (_, _) => const ProfileScreen(),
                routes: _profileSubRoutes(rootNavigatorKey),
              ),
            ],
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return HostBottomNavShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/host',
                builder: (_, _) => const HostScreen(),
                routes: [
                  GoRoute(
                    path: 'notifications',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (_, _) => const NotificationsScreen(),
                  ),
                  GoRoute(
                    path: 'revenue',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (_, _) => const HostRevenueScreen(),
                  ),
                  GoRoute(
                    path: 'reviews',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (_, _) => const HostReviewsScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/host/rooms',
                builder: (_, _) => const HostRoomsScreen(),
                routes: [
                  GoRoute(
                    path: 'create',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (_, _) => const HostRoomFormScreen(),
                  ),
                  GoRoute(
                    path: ':id',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (_, state) {
                      final id = _idParam(state);
                      return HostRoomDetailScreen(roomId: id);
                    },
                    routes: [
                      GoRoute(
                        path: 'edit',
                        parentNavigatorKey: rootNavigatorKey,
                        builder: (_, state) {
                          final id = _idParam(state);
                          return HostRoomFormScreen(roomId: id);
                        },
                      ),
                      GoRoute(
                        path: 'images',
                        parentNavigatorKey: rootNavigatorKey,
                        builder: (_, state) {
                          final id = _idParam(state);
                          return HostRoomImagesScreen(roomId: id);
                        },
                      ),
                      GoRoute(
                        path: 'room-types',
                        parentNavigatorKey: rootNavigatorKey,
                        builder: (_, state) {
                          final id = _idParam(state);
                          return HostRoomTypesScreen(roomId: id);
                        },
                      ),
                      GoRoute(
                        path: 'sleeping-areas',
                        parentNavigatorKey: rootNavigatorKey,
                        builder: (_, state) {
                          final id = _idParam(state);
                          return HostSleepingAreasScreen(roomId: id);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/host/bookings',
                builder: (_, state) {
                  final mode = state.uri.queryParameters['mode'];
                  final roomId = int.tryParse(
                    state.uri.queryParameters['roomId'] ?? '',
                  );
                  return HostBookingsScreen(
                    initialCalendarMode: mode == 'calendar',
                    initialRoomId: roomId,
                  );
                },
                routes: [
                  GoRoute(
                    path: ':id',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (_, state) {
                      final id = _idParam(state);
                      return HostBookingDetailScreen(bookingId: id);
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/host/profile',
                builder: (_, _) => const HostProfileScreen(),
                routes: _profileSubRoutes(rootNavigatorKey),
              ),
            ],
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AdminBottomNavShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin',
                builder: (_, _) => const AdminScreen(),
                routes: [
                  GoRoute(
                    path: 'notifications',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (_, _) => const NotificationsScreen(),
                  ),
                  GoRoute(
                    path: 'vip',
                    redirect: (_, _) => '/admin/promotions?tab=vip',
                  ),
                  GoRoute(
                    path: 'vouchers',
                    redirect: (_, _) => '/admin/promotions?tab=vouchers',
                  ),
                  GoRoute(
                    path: 'reviews',
                    redirect: (_, _) => '/admin/rooms?tab=reviews',
                  ),
                  GoRoute(
                    path: 'profile',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (_, _) => const AdminProfileScreen(),
                    routes: _profileSubRoutes(rootNavigatorKey),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/users',
                builder: (_, state) => AdminUsersScreen(
                  initialTab: state.uri.queryParameters['tab'],
                ),
                routes: [
                  GoRoute(
                    path: 'request/:id',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (_, state) => AdminHostRequestDetailScreen(
                      requestId: _idParam(state),
                    ),
                  ),
                  GoRoute(
                    path: ':id',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (_, state) =>
                        AdminUserDetailScreen(userId: _idParam(state)),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/rooms',
                builder: (_, state) => AdminRoomsScreen(
                  initialStatus: state.uri.queryParameters['status'],
                  initialTab: state.uri.queryParameters['tab'],
                ),
                routes: [
                  GoRoute(
                    path: ':id',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (_, state) =>
                        AdminRoomDetailScreen(roomId: _idParam(state)),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/transactions',
                builder: (_, _) => const AdminTransactionsScreen(),
                routes: [
                  GoRoute(
                    path: 'booking/:id',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (_, state) =>
                        AdminBookingDetailScreen(bookingId: _idParam(state)),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/promotions',
                builder: (_, state) => AdminPromotionsScreen(
                  initialTab: state.uri.queryParameters['tab'],
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

/// Id trên URL; sai định dạng thì thành 0 như trước, màn hình tự xử lý id không hợp lệ.
int _idParam(GoRouterState state, [String name = 'id']) =>
    int.tryParse(state.pathParameters[name] ?? '') ?? 0;

List<RouteBase> _profileSubRoutes(GlobalKey<NavigatorState> rootKey) => [
  GoRoute(
    path: 'detail',
    parentNavigatorKey: rootKey,
    builder: (_, _) => const ProfileDetailScreen(),
  ),
  GoRoute(
    path: 'edit',
    parentNavigatorKey: rootKey,
    builder: (_, _) => const EditProfileScreen(),
    routes: [
      GoRoute(
        path: 'change-avatar',
        parentNavigatorKey: rootKey,
        builder: (_, _) => const ChangeAvatarScreen(),
      ),
    ],
  ),
  GoRoute(
    path: 'change-avatar',
    parentNavigatorKey: rootKey,
    builder: (_, _) => const ChangeAvatarScreen(),
  ),
];
