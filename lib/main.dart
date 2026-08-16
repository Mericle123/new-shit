import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'admin_portal.dart';
import 'app_ui.dart';
import 'auth.dart';
import 'core/app_config.dart';
import 'data/app_backend.dart';
import 'data/app_scope.dart';
import 'data/preview_backend.dart';
import 'data/cloudflare_api_client.dart';
import 'data/cloudflare_backend.dart';
import 'data/firebase_auth_service.dart';
import 'explore_screen.dart';
import 'notification_center_screen.dart';
import 'profile_screen.dart';
import 'public_account_screen.dart';
import 'search_screen.dart';

Future<void> main() => runCustomerApplication();

void configureSystemUi() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
      systemNavigationBarDividerColor: Color(0xFFE0E5E2),
    ),
  );
}

Future<void> runCustomerApplication() => runConfiguredApplication();

Future<void> runConfiguredApplication({bool adminOnly = false}) async {
  configureSystemUi();
  final config = AppConfig.fromEnvironment();
  if (!config.isConfigured) {
    runApp(BackendSetupApp(adminOnly: adminOnly));
    return;
  }
  await Firebase.initializeApp(options: config.firebaseOptions);
  final auth = FirebaseAuth.instance;
  final api = CloudflareApiClient(baseUrl: config.apiBaseUrl, auth: auth);
  runApp(
    BookingApp(
      requireAuthentication: adminOnly,
      adminOnly: adminOnly,
      backend: CloudflareAppBackend(api),
      authService: FirebaseAuthService(auth, api, adminOnly: adminOnly),
    ),
  );
}

class BookingApp extends StatefulWidget {
  const BookingApp({
    super.key,
    this.requireAuthentication = false,
    this.adminOnly = false,
    this.initialSession,
    this.backend,
    this.authService,
  });

  final bool requireAuthentication;
  final bool adminOnly;
  final AppSession? initialSession;
  final AppBackend? backend;
  final AuthService? authService;

  @override
  State<BookingApp> createState() => _BookingAppState();
}

class _BookingAppState extends State<BookingApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final AppBackend _backend;
  late final AuthService _authService;
  AppSession? _session;
  var _restoringSession = false;
  StreamSubscription<void>? _recoverySubscription;

  @override
  void initState() {
    super.initState();
    _backend = widget.backend ?? PreviewBackend();
    _authService =
        widget.authService ??
        (widget.adminOnly ? const AdminAuthService() : const DemoAuthService());
    _session =
        widget.initialSession ??
        (widget.requireAuthentication ? null : const AppSession.guest());
    if (widget.authService != null) {
      _restoringSession = true;
      _restoreSession();
    }
    _recoverySubscription = _authService.passwordRecoveryEvents.listen((_) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final navigator = _navigatorKey.currentState;
        if (navigator == null) return;
        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => UpdatePasswordScreen(authService: _authService),
          ),
        );
      });
    });
  }

  @override
  void dispose() {
    _recoverySubscription?.cancel();
    super.dispose();
  }

  Future<void> _restoreSession() async {
    final restored = await _authService.restoreSession();
    if (!mounted) return;
    setState(() {
      _session =
          restored ??
          (widget.requireAuthentication ? null : const AppSession.guest());
      _restoringSession = false;
    });
  }

  void _authenticate(AppSession session) {
    setState(() => _session = session);
  }

  Future<void> _signOut() async {
    await _authService.signOut();
    if (!mounted) return;
    _navigatorKey.currentState?.popUntil((route) => route.isFirst);
    setState(
      () => _session = widget.requireAuthentication
          ? null
          : const AppSession.guest(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      backend: _backend,
      child: MaterialApp(
        navigatorKey: _navigatorKey,
        debugShowCheckedModeBanner: false,
        title: widget.adminOnly ? 'Athletic Commons Admin' : 'Athletic Commons',
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: appCanvas,
          colorScheme: ColorScheme.fromSeed(
            seedColor: appGreen,
            brightness: Brightness.light,
            surface: Colors.white,
          ),
          fontFamily: 'Poppins',
          visualDensity: VisualDensity.standard,
          splashFactory: InkSparkle.splashFactory,
          dividerColor: const Color(0xFFE2E8E5),
          pageTransitionsTheme: const PageTransitionsTheme(
            builders: {
              TargetPlatform.android: SmoothPageTransitionsBuilder(),
              TargetPlatform.iOS: SmoothPageTransitionsBuilder(),
              TargetPlatform.macOS: SmoothPageTransitionsBuilder(),
              TargetPlatform.windows: SmoothPageTransitionsBuilder(),
              TargetPlatform.linux: SmoothPageTransitionsBuilder(),
            },
          ),
          cardTheme: CardThemeData(
            elevation: 0,
            color: Colors.white,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: Color(0xFFE4EAE7)),
            ),
          ),
          bottomSheetTheme: const BottomSheetThemeData(
            backgroundColor: Colors.white,
            modalBackgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            showDragHandle: true,
            dragHandleColor: Color(0xFFC6CFCA),
            dragHandleSize: Size(42, 4),
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              backgroundColor: appGreen,
              foregroundColor: Colors.white,
              elevation: 0,
              textStyle: const TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w600,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 15,
            ),
            hintStyle: const TextStyle(color: Color(0xFF9AA49F)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(color: Color(0xFFDDE4E0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(color: appGreen, width: 1.5),
            ),
          ),
        ),
        builder: (context, child) {
          return ColoredBox(
            color: const Color(0xFFF6F8FA),
            child: SafeArea(
              top: true,
              bottom: false,
              left: false,
              right: false,
              child: child ?? const SizedBox.shrink(),
            ),
          );
        },
        home: AnimatedSwitcher(
          duration: const Duration(milliseconds: 340),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: _restoringSession
              ? const _SessionLoadingScreen(key: ValueKey('session-loading'))
              : _session == null
              ? LoginScreen(
                  key: const ValueKey('login'),
                  onAuthenticated: _authenticate,
                  authService: _authService,
                  adminPortal: widget.adminOnly,
                )
              : _session!.role == AppRole.user
              ? HomeScreen(
                  key: const ValueKey('member-home'),
                  session: _session!,
                  onLogout: _signOut,
                  authService: _authService,
                  onAuthenticated: _authenticate,
                )
              : AdminPortal(
                  key: ValueKey('admin-${_session!.role.name}'),
                  session: _session!,
                  onSignOut: _signOut,
                ),
        ),
      ),
    );
  }
}

class _SessionLoadingScreen extends StatelessWidget {
  const _SessionLoadingScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

class BackendSetupApp extends StatelessWidget {
  const BackendSetupApp({super.key, this.adminOnly = false});

  final bool adminOnly;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: adminOnly ? 'Athletic Commons Admin' : 'Athletic Commons',
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: appGreen),
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: const Padding(
                padding: EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AthleticCommonsLogo(size: 88),
                    SizedBox(height: 24),
                    Text(
                      'Backend setup required',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Add the Cloudflare API URL and Firebase configuration described in the README, then restart the app.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.session,
    required this.authService,
    required this.onAuthenticated,
    this.onLogout,
  });

  final AppSession session;
  final AuthService authService;
  final ValueChanged<AppSession> onAuthenticated;
  final VoidCallback? onLogout;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  int _previousIndex = 0;

  void _selectTab(int index) {
    if (index == _selectedIndex) {
      return;
    }
    setState(() {
      _previousIndex = _selectedIndex;
      _selectedIndex = index;
    });
  }

  void _openHomeSport(int categoryIndex) {
    _selectTab(1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (routeContext) => buildExploreCategoryScreen(
            routeContext,
            categoryIndex,
            _selectTab,
          ),
        ),
      );
    });
  }

  void _openSearch() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VenueSearchScreen(onNavigate: _selectTab),
      ),
    );
  }

  void _openDeals() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VenueCollectionScreen(
          kind: VenueCollectionKind.deals,
          onNavigate: _selectTab,
        ),
      ),
    );
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(
          onNavigate: _selectTab,
          onLogout: widget.onLogout,
          session: widget.session,
        ),
      ),
    );
  }

  void _openSignIn() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (routeContext) => LoginScreen(
          authService: widget.authService,
          onAuthenticated: (session) {
            Navigator.of(routeContext).pop();
            widget.onAuthenticated(session);
          },
        ),
      ),
    );
  }

  void _openSignUp() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (routeContext) => SignUpScreen(
          authService: widget.authService,
          onAuthenticated: (session) {
            Navigator.of(routeContext).pop();
            widget.onAuthenticated(session);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final goingForward = _selectedIndex >= _previousIndex;

    return AnimatedSwitcher(
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 300),
      reverseDuration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 240),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (currentChild, previousChildren) {
        return Stack(
          fit: StackFit.expand,
          children: [...previousChildren, ?currentChild],
        );
      },
      transitionBuilder: (child, animation) {
        final childIndex = (child.key as ValueKey<int>).value;
        final incoming = childIndex == _selectedIndex;
        final direction = incoming
            ? (goingForward ? 1.0 : -1.0)
            : (goingForward ? -1.0 : 1.0);
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );

        return FadeTransition(
          opacity: Tween<double>(begin: 0.72, end: 1).animate(curved),
          child: SlideTransition(
            position: Tween<Offset>(
              begin: Offset(0.028 * direction, 0),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
      child: KeyedSubtree(
        key: ValueKey<int>(_selectedIndex),
        child: _buildSelectedTab(),
      ),
    );
  }

  Widget _buildSelectedTab() {
    if (_selectedIndex == 1) {
      return ExploreScreen(onNavigate: _selectTab);
    }
    if (_selectedIndex == 2) {
      return NotificationCenterScreen(onNavigate: _selectTab);
    }
    if (_selectedIndex == 3) {
      if (widget.session.isGuest) {
        return PublicAccountScreen(
          onNavigate: _selectTab,
          onSignIn: _openSignIn,
          onSignUp: _openSignUp,
        );
      }
      return ProfileScreen(
        onNavigate: _selectTab,
        onLogout: widget.onLogout,
        session: widget.session,
      );
    }

    return Scaffold(
      bottomNavigationBar: AppBottomNavigation(
        selectedIndex: _selectedIndex,
        onTap: _selectTab,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          const designWidth = 390.0;
          final scale = constraints.maxWidth / designWidth;
          final designHeight = constraints.maxHeight / scale;
          return Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: designWidth * scale,
              height: constraints.maxHeight,
              child: Transform.scale(
                scale: scale,
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: designWidth,
                  height: designHeight,
                  child: _HomeCanvas(
                    isGuest: widget.session.isGuest,
                    onSportSelected: _openHomeSport,
                    onSearch: _openSearch,
                    onSeeDeals: _openDeals,
                    onNotifications: () => _selectTab(2),
                    onSettings: _openSettings,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HomeCanvas extends StatelessWidget {
  const _HomeCanvas({
    required this.isGuest,
    required this.onSportSelected,
    required this.onSearch,
    required this.onSeeDeals,
    required this.onNotifications,
    required this.onSettings,
  });

  final bool isGuest;
  final ValueChanged<int> onSportSelected;
  final VoidCallback onSearch;
  final VoidCallback onSeeDeals;
  final VoidCallback onNotifications;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: Stack(
        children: [
          const Positioned.fill(child: ColoredBox(color: Color(0xFFF6F8FA))),
          const Positioned(
            left: 0,
            top: 0,
            right: 0,
            height: 162,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF007B57), Color(0xFF118B68)],
                ),
              ),
            ),
          ),
          Positioned(
            left: 24,
            top: 57,
            child: Container(
              width: 58,
              height: 58,
              padding: const EdgeInsets.all(1.4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.2),
              ),
              child: ClipOval(
                child: isGuest
                    ? const ColoredBox(
                        color: Color(0xFF10A878),
                        child: Padding(
                          padding: EdgeInsets.all(6),
                          child: AthleticCommonsLogo(size: 44),
                        ),
                      )
                    : const _ReferenceCrop(
                        source: Rect.fromLTWH(130, 180, 56, 58),
                      ),
              ),
            ),
          ),
          Positioned(
            left: 94,
            top: 48,
            child: Text(
              isGuest ? 'Welcome!' : 'Good Morning Alex!',
              style: const TextStyle(
                color: Color(0xFFD4EDE6),
                fontSize: 14,
                height: 1.2,
                letterSpacing: 0.2,
              ),
            ),
          ),
          const Positioned(
            left: 94,
            top: 70,
            child: Text(
              'Athletic\nCommons',
              style: TextStyle(
                color: Colors.white,
                fontSize: 23,
                height: 1.18,
                letterSpacing: -0.25,
              ),
            ),
          ),
          Positioned(
            left: 277,
            top: 65,
            child: _HeaderButton(
              icon: Icons.notifications_none_rounded,
              onTap: onNotifications,
            ),
          ),
          Positioned(
            left: 326,
            top: 65,
            child: _HeaderButton(
              icon: Icons.settings_outlined,
              onTap: onSettings,
            ),
          ),
          Positioned(
            left: 24,
            top: 155,
            child: Container(
              width: 342,
              height: 65,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFE1E5E3)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x18000000),
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: TextField(
                readOnly: true,
                onTap: onSearch,
                cursorColor: const Color(0xFF007B57),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  prefixIcon: Padding(
                    padding: EdgeInsets.only(left: 10, right: 11),
                    child: Icon(
                      Icons.search_rounded,
                      size: 25,
                      color: Color(0xFFA5AEAA),
                    ),
                  ),
                  prefixIconConstraints: BoxConstraints(
                    minWidth: 56,
                    minHeight: 65,
                  ),
                  hintText: 'Find a pitch or arena...',
                  hintStyle: TextStyle(color: Color(0xFFB5BCB9), fontSize: 17),
                  contentPadding: EdgeInsets.only(top: 21, bottom: 20),
                ),
              ),
            ),
          ),
          const Positioned(
            left: 24,
            top: 262,
            child: Text(
              'Explore Sports',
              style: TextStyle(
                color: Color(0xFF252B29),
                fontSize: 21,
                height: 1.2,
                letterSpacing: -0.45,
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: 314,
            right: 0,
            height: 94,
            child: _SportsRow(onSelected: onSportSelected),
          ),
          const Positioned(
            left: 24,
            top: 468,
            child: Text(
              'FEATURED DEALS',
              style: TextStyle(
                color: Color(0xFF747A78),
                fontSize: 16,
                height: 1.2,
                letterSpacing: 1.25,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Positioned(
            right: 24,
            top: 464,
            child: TextButton(
              onPressed: onSeeDeals,
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF007B57),
                backgroundColor: Colors.white,
                padding: const EdgeInsets.only(left: 12, right: 7),
                minimumSize: const Size(0, 34),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(17),
                  side: const BorderSide(color: Color(0xFFDDE5E1)),
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'See All',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  SizedBox(width: 2),
                  Icon(Icons.arrow_forward_rounded, size: 15),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: 504,
            right: 0,
            height: 187,
            child: _DealsRow(onSeeDeals: onSeeDeals),
          ),
        ],
      ),
    );
  }
}

class _HeaderButton extends StatelessWidget {
  const _HeaderButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0x1FFFFFFF),
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: SizedBox(
          width: 41,
          height: 41,
          child: Icon(icon, color: Colors.white, size: 22),
        ),
      ),
    );
  }
}

class _SportsRow extends StatelessWidget {
  const _SportsRow({required this.onSelected});

  final ValueChanged<int> onSelected;

  static const sports = [
    _SportData('Football', Rect.fromLTWH(129, 437, 66, 65), true),
    _SportData('Basketball', Rect.fromLTWH(219, 437, 63, 64), false),
    _SportData('Tennis', Rect.fromLTWH(307, 437, 62, 64), false),
    _SportData('Badminton', Rect.fromLTWH(396, 437, 63, 64), false),
    _SportData(
      'Gym',
      Rect.fromLTWH(1881, 162, 390, 187),
      false,
      assetPath: 'assets/reference/booking_reference.png',
      assetSize: Size(4077, 2651),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(left: 23, right: 22),
      itemCount: sports.length,
      separatorBuilder: (_, _) => const SizedBox(width: 12),
      itemBuilder: (context, index) {
        final sport = sports[index];
        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => onSelected(index),
            borderRadius: BorderRadius.circular(17),
            child: SizedBox(
              width: 76,
              child: Column(
                children: [
                  Container(
                    width: 65,
                    height: 65,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(17),
                      color: const Color(0xFFE9EFEC),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x2E000000),
                          blurRadius: 4,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(17),
                      child: _ReferenceCrop(
                        source: sport.source,
                        assetPath: sport.assetPath,
                        assetSize: sport.assetSize,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    sport.name,
                    maxLines: 1,
                    overflow: TextOverflow.visible,
                    style: TextStyle(
                      color: sport.selected
                          ? const Color(0xFF007B57)
                          : const Color(0xFF555A58),
                      fontSize: 12.5,
                      height: 1,
                      fontWeight: sport.selected
                          ? FontWeight.w700
                          : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SportData {
  const _SportData(
    this.name,
    this.source,
    this.selected, {
    this.assetPath = 'assets/reference/home_reference.png',
    this.assetSize = const Size(643, 1112),
  });

  final String name;
  final Rect source;
  final bool selected;
  final String assetPath;
  final Size assetSize;
}

class _DealsRow extends StatelessWidget {
  const _DealsRow({required this.onSeeDeals});

  final VoidCallback onSeeDeals;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(left: 24, right: 24),
      child: Row(
        children: [
          _PrimaryDealCard(onBook: onSeeDeals),
          const SizedBox(width: 16),
          const _SecondaryDealCard(),
        ],
      ),
    );
  }
}

class _PrimaryDealCard extends StatelessWidget {
  const _PrimaryDealCard({required this.onBook});

  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 320,
      height: 187,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFF13BF88),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -8,
            bottom: -25,
            child: Transform.rotate(
              angle: 0.22,
              child: Icon(
                Icons.confirmation_number_outlined,
                size: 90,
                color: const Color(0xFF02A875).withValues(alpha: 0.58),
              ),
            ),
          ),
          Positioned(
            left: 24,
            top: 29,
            child: Container(
              height: 19,
              padding: const EdgeInsets.symmetric(horizontal: 9),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFF42D49F),
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text(
                'FLASH SALE',
                style: TextStyle(
                  color: Color(0xFF075642),
                  fontSize: 10,
                  letterSpacing: 0.7,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const Positioned(
            left: 24,
            top: 63,
            child: Text(
              'Unlock 20% Off\nWeekend Slots',
              style: TextStyle(
                color: Color(0xFF003F34),
                fontSize: 21,
                height: 1.18,
                letterSpacing: -0.3,
              ),
            ),
          ),
          Positioned(
            left: 24,
            bottom: 24,
            child: FilledButton(
              onPressed: onBook,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF00664F),
                foregroundColor: const Color(0xFF23D6A0),
                minimumSize: const Size(107, 37),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Book Now',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SecondaryDealCard extends StatelessWidget {
  const _SecondaryDealCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 300,
      height: 187,
      decoration: BoxDecoration(
        color: const Color(0xFFB83A3F),
        borderRadius: BorderRadius.circular(24),
      ),
      child: const Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'PLAY MORE\nPAY LESS',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            height: 1.25,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _ReferenceCrop extends StatelessWidget {
  const _ReferenceCrop({
    required this.source,
    this.assetPath = 'assets/reference/home_reference.png',
    this.assetSize = const Size(643, 1112),
  });

  final Rect source;
  final String assetPath;
  final Size assetSize;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scaleX = constraints.maxWidth / source.width;
        final scaleY = constraints.maxHeight / source.height;
        return ClipRect(
          child: OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: assetSize.width * scaleX,
            maxWidth: assetSize.width * scaleX,
            minHeight: assetSize.height * scaleY,
            maxHeight: assetSize.height * scaleY,
            child: Transform.translate(
              offset: Offset(-source.left * scaleX, -source.top * scaleY),
              child: Image.asset(
                assetPath,
                width: assetSize.width * scaleX,
                height: assetSize.height * scaleY,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.high,
                gaplessPlayback: true,
              ),
            ),
          ),
        );
      },
    );
  }
}
