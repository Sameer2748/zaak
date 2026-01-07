import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zaak_app/core/theme/app_theme.dart';
import 'package:zaak_app/core/network/api_client.dart';
import 'package:zaak_app/features/auth/presentation/screens/splash_screen.dart';
import 'package:zaak_app/features/auth/presentation/screens/login_screen.dart';
import 'package:zaak_app/features/auth/presentation/screens/verify_otp_screen.dart';
import 'package:zaak_app/features/onboarding/presentation/screens/preferences_screen.dart';
import 'package:zaak_app/features/main/presentation/screens/main_screen.dart';
import 'package:zaak_app/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:zaak_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:zaak_app/features/explore/data/repositories/post_repository_impl.dart';
import 'package:zaak_app/features/explore/data/repositories/restaurant_repository_impl.dart';
import 'package:zaak_app/features/explore/presentation/bloc/explore_bloc.dart';
import 'package:zaak_app/features/explore/presentation/bloc/post_detail_bloc.dart';
import 'package:zaak_app/features/explore/presentation/bloc/restaurant_detail_bloc.dart';
import 'package:zaak_app/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:zaak_app/features/map/presentation/bloc/map_bloc.dart';

import 'package:shared_preferences/shared_preferences.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  final apiClient = ApiClient();
  final authRepository = AuthRepositoryImpl(apiClient);
  final postRepository = PostRepositoryImpl(apiClient);
  final restaurantRepository = RestaurantRepositoryImpl(apiClient);

  final authBloc = AuthBloc(authRepository)..add(CheckAuthStatus());
  apiClient.onAuthFailure = () {
    authBloc.add(LogoutRequested());
  };

  // One-time forced logout to sync with new DB
  final prefs = await SharedPreferences.getInstance();
  if (!(prefs.getBool('zaak_db_reset_v3') ?? false)) {
    await authRepository.clearAuthSession();
    await prefs.setBool('zaak_db_reset_v3', true);
  }

  runApp(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider<ApiClient>.value(value: apiClient),
        RepositoryProvider<AuthRepository>.value(value: authRepository),
        RepositoryProvider<PostRepository>.value(value: postRepository),
        RepositoryProvider<RestaurantRepository>.value(value: restaurantRepository),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider.value(value: authBloc),
          BlocProvider(create: (context) => ExploreBloc(postRepository)),
          BlocProvider(create: (context) => PostDetailBloc(postRepository)),
          BlocProvider(create: (context) => RestaurantDetailBloc(restaurantRepository)),
          BlocProvider(create: (context) => ProfileBloc(authRepository)),
          BlocProvider(create: (context) => MapBloc(restaurantRepository)),
        ],
        child: const ZaakApp(),
      ),
    ),
  );
}

class ZaakApp extends StatelessWidget {
  const ZaakApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is Unauthenticated) {
          navigatorKey.currentState?.pushNamedAndRemoveUntil('/login', (route) => false);
        }
      },
      child: MaterialApp(
        title: 'ZAAK',
        navigatorKey: navigatorKey,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: BlocBuilder<AuthBloc, AuthState>(
          builder: (context, state) {
            if (state is AuthSuccess) {
              return const MainScreen();
            }
            if (state is Unauthenticated) {
              return const LoginScreen();
            }
            return const SplashScreen();
          },
        ),
        routes: {
          '/login': (context) => const LoginScreen(),
          '/verify-otp': (context) => VerifyOtpScreen(email: ''), 
          '/main': (context) => const MainScreen(),
          '/preferences': (context) => const PreferencesScreen(),
        },
      ),
    );
  }
}
