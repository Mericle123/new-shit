import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import 'app_ui.dart';
import 'booking_screen.dart';
import 'data/app_scope.dart';
import 'gym_screen.dart';
import 'search_screen.dart';

Widget buildExploreCategoryScreen(
  BuildContext navigationContext,
  int categoryIndex,
  ValueChanged<int> onNavigate,
) {
  if (AppScope.of(navigationContext).isProduction) {
    const sports = [
      'Football',
      'Basketball',
      'Tennis',
      'Badminton',
      'Gym',
      'Swimming',
    ];
    final sport = sports[categoryIndex.clamp(0, sports.length - 1)];
    return VenueSearchScreen(
      onNavigate: onNavigate,
      initialFilters: VenueFilter(sport: sport),
    );
  }
  return switch (categoryIndex) {
    0 => FootballResultsScreen(onNavigate: onNavigate),
    1 => CategoryResultsScreen(
      category: 'Basketball',
      venueCount: 8,
      onNavigate: onNavigate,
    ),
    2 => CategoryResultsScreen(
      category: 'Tennis',
      venueCount: 6,
      onNavigate: onNavigate,
    ),
    3 => CategoryResultsScreen(
      category: 'Badminton',
      venueCount: 5,
      onNavigate: onNavigate,
    ),
    4 => GymResultsScreen(
      onNavigate: onNavigate,
      header: _ResultsHeader(
        category: 'Gym',
        selectedIndex: 4,
        onBack: () => Navigator.of(navigationContext).pop(),
        onFilter: () => openVenueFilterFlow(
          navigationContext,
          onNavigate: onNavigate,
          initialSport: 'Gym',
        ),
        onCategorySelected: (index) {
          Navigator.of(navigationContext).pushReplacement(
            MaterialPageRoute<void>(
              builder: (routeContext) =>
                  buildExploreCategoryScreen(routeContext, index, onNavigate),
            ),
          );
        },
      ),
    ),
    _ => CategoryResultsScreen(
      category: 'Swimming',
      venueCount: 4,
      onNavigate: onNavigate,
    ),
  };
}

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  bool _isLocating = false;
  bool _locationActive = false;

  void _openResults(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (routeContext) =>
            buildExploreCategoryScreen(routeContext, 0, widget.onNavigate),
      ),
    );
  }

  void _openBooking(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BookingScreen(
          onNavigate: (index) {
            Navigator.of(context).popUntil((route) => route.isFirst);
            widget.onNavigate(index);
          },
        ),
      ),
    );
  }

  void _openSearch(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VenueSearchScreen(onNavigate: widget.onNavigate),
      ),
    );
  }

  void _openFilters(BuildContext context) {
    openVenueFilterFlow(context, onNavigate: widget.onNavigate);
  }

  void _openCategory(BuildContext context, int index) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (routeContext) =>
            buildExploreCategoryScreen(routeContext, index, widget.onNavigate),
      ),
    );
  }

  void _openCollection(BuildContext context, VenueCollectionKind kind) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AppScope.of(context).isProduction
            ? VenueSearchScreen(onNavigate: widget.onNavigate)
            : VenueCollectionScreen(kind: kind, onNavigate: widget.onNavigate),
      ),
    );
  }

  Future<void> _locateMe() async {
    if (_isLocating) {
      return;
    }
    setState(() => _isLocating = true);

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) {
          return;
        }
        await _showLocationStatus(
          icon: Icons.location_off_outlined,
          title: 'Turn on location',
          message:
              'Enable your phone’s location service so we can show the closest grounds first.',
          actionLabel: 'Open location settings',
          onAction: Geolocator.openLocationSettings,
        );
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever) {
        if (!mounted) {
          return;
        }
        await _showLocationStatus(
          icon: Icons.location_disabled_outlined,
          title: 'Location permission needed',
          message:
              'Location access is blocked for Athletic Commons. Allow it in your phone settings to find nearby venues.',
          actionLabel: 'Open app settings',
          onAction: Geolocator.openAppSettings,
        );
        return;
      }

      if (permission == LocationPermission.denied) {
        if (!mounted) {
          return;
        }
        await _showLocationStatus(
          icon: Icons.shield_outlined,
          title: 'Location not enabled',
          message:
              'No problem—you can keep exploring manually or tap Locate Me whenever you are ready.',
        );
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _locationActive = true;
        _isLocating = false;
      });
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AppScope.of(context).isProduction
              ? VenueSearchScreen(
                  userLatitude: position.latitude,
                  userLongitude: position.longitude,
                  radiusKm: 20,
                  initialFilters: const VenueFilter(maxDistance: 20),
                  onNavigate: widget.onNavigate,
                )
              : NearbyGroundsScreen(
                  userLatitude: position.latitude,
                  userLongitude: position.longitude,
                  radiusKm: 20,
                  onNavigate: widget.onNavigate,
                ),
        ),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      await _showLocationStatus(
        icon: Icons.location_searching_rounded,
        title: 'Couldn’t get your location',
        message:
            'Check your GPS signal and try again. You can still browse every ground normally.',
        actionLabel: 'Try again',
        onAction: () async {
          if (mounted) {
            setState(() => _isLocating = false);
          }
          await _locateMe();
        },
      );
    } finally {
      if (mounted) {
        setState(() => _isLocating = false);
      }
    }
  }

  Future<void> _showLocationStatus({
    required IconData icon,
    required String title,
    required String message,
    String? actionLabel,
    Future<dynamic> Function()? onAction,
    bool success = false,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _LocationStatusSheet(
        icon: icon,
        title: title,
        message: message,
        success: success,
        actionLabel: actionLabel,
        onAction: onAction == null
            ? null
            : () async {
                Navigator.of(sheetContext).pop();
                await onAction();
              },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FA),
      bottomNavigationBar: _ExploreBottomBar(onNavigate: widget.onNavigate),
      body: _ScaledExploreBody(
        builder: (height) => Stack(
          children: [
            Positioned.fill(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 82),
                child: SizedBox(
                  width: 390,
                  height: 1440,
                  child: _ExploreContent(
                    onOpenBooking: () => _openBooking(context),
                    onSearch: () => _openSearch(context),
                    onFilter: () => _openFilters(context),
                    onCategorySelected: (index) =>
                        _openCategory(context, index),
                    onLocate: _locateMe,
                    isLocating: _isLocating,
                    locationActive: _locationActive,
                    onSeeTrending: () =>
                        _openCollection(context, VenueCollectionKind.trending),
                    onSeeFeatured: () => _openCollection(
                      context,
                      VenueCollectionKind.featuredFootball,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 120,
              bottom: 14,
              child: _MapButton(
                label: 'Show map',
                onTap: () => _openResults(context),
                dark: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FootballResultsScreen extends StatelessWidget {
  const FootballResultsScreen({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  void _openBooking(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BookingScreen(
          onNavigate: (index) {
            Navigator.of(context).popUntil((route) => route.isFirst);
            onNavigate(index);
          },
        ),
      ),
    );
  }

  void _selectCategory(BuildContext context, int index) {
    if (index == 0) {
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (routeContext) =>
            buildExploreCategoryScreen(routeContext, index, onNavigate),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FA),
      bottomNavigationBar: _ExploreBottomBar(
        onNavigate: (index) {
          if (index != 1) {
            Navigator.of(context).pop();
            onNavigate(index);
          }
        },
      ),
      body: _ScaledExploreBody(
        builder: (height) => Stack(
          children: [
            Column(
              children: [
                _ResultsHeader(
                  category: 'Football',
                  selectedIndex: 0,
                  onBack: () => Navigator.of(context).pop(),
                  onFilter: () => openVenueFilterFlow(
                    context,
                    onNavigate: onNavigate,
                    initialSport: 'Football',
                  ),
                  onCategorySelected: (index) =>
                      _selectCategory(context, index),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 84),
                    child: SizedBox(
                      width: 390,
                      height: 1510,
                      child: _ResultsContent(
                        onOpenBooking: () => _openBooking(context),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Positioned(
              right: 128,
              bottom: 14,
              child: _MapButton(label: 'Map', onTap: () {}),
            ),
          ],
        ),
      ),
    );
  }
}

class CategoryResultsScreen extends StatelessWidget {
  const CategoryResultsScreen({
    super.key,
    required this.category,
    required this.venueCount,
    required this.onNavigate,
  });

  final String category;
  final int venueCount;
  final ValueChanged<int> onNavigate;

  int get _selectedIndex => switch (category) {
    'Basketball' => 1,
    'Tennis' => 2,
    'Badminton' => 3,
    'Swimming' => 5,
    _ => -1,
  };

  List<_CategoryVenue> get _venues => switch (category) {
    'Basketball' => const [
      _CategoryVenue(
        'The Loft Courts',
        '4.9',
        '1.1 miles away • Downtown',
        ['INDOOR', 'LOCKER ROOMS'],
        '\$55',
        Rect.fromLTWH(529, 677, 358, 223),
      ),
      _CategoryVenue(
        'Metro Hoops Center',
        '4.8',
        '2.0 miles away • City Center',
        ['FULL COURT', 'SHOWERS'],
        '\$48',
        Rect.fromLTWH(529, 1372, 358, 223),
      ),
      _CategoryVenue(
        'Riverside Basketball Club',
        '4.7',
        '2.8 miles away • Riverside',
        ['INDOOR', 'PUBLIC ACCESS'],
        '\$38',
        Rect.fromLTWH(529, 1026, 358, 223),
      ),
    ],
    'Tennis' => const [
      _CategoryVenue(
        'Garden Tennis Club',
        '4.9',
        '0.9 miles away • Riverside',
        ['HARD COURT', 'COACHING'],
        '\$35',
        Rect.fromLTWH(529, 1026, 358, 223),
      ),
      _CategoryVenue(
        'Grand Slam Courts',
        '4.8',
        '1.6 miles away • North District',
        ['INDOOR', 'EQUIPMENT'],
        '\$42',
        Rect.fromLTWH(529, 677, 358, 223),
      ),
      _CategoryVenue(
        'Parkside Tennis',
        '4.6',
        '2.4 miles away • Green Park',
        ['OUTDOOR', 'FLOODLIGHTS'],
        '\$30',
        Rect.fromLTWH(529, 329, 358, 223),
      ),
    ],
    'Badminton' => const [
      _CategoryVenue(
        'Shuttle House',
        '4.9',
        '1.3 miles away • Downtown',
        ['INDOOR', 'EQUIPMENT'],
        '\$28',
        Rect.fromLTWH(529, 677, 358, 223),
      ),
      _CategoryVenue(
        'Northside Badminton',
        '4.8',
        '2.1 miles away • North District',
        ['6 COURTS', 'SHOWERS'],
        '\$32',
        Rect.fromLTWH(529, 1026, 358, 223),
      ),
      _CategoryVenue(
        'Community Shuttle Club',
        '4.6',
        '3.0 miles away • Riverside',
        ['PUBLIC ACCESS'],
        '\$24',
        Rect.fromLTWH(529, 1372, 358, 223),
      ),
    ],
    _ => const [
      _CategoryVenue(
        'Bluewater Aquatic Center',
        '4.9',
        '1.0 miles away • City Center',
        ['25M POOL', 'LIFEGUARD'],
        '\$22',
        Rect.fromLTWH(529, 329, 358, 223),
      ),
      _CategoryVenue(
        'Riverside Swim Club',
        '4.8',
        '1.8 miles away • Riverside',
        ['INDOOR', 'SHOWERS'],
        '\$28',
        Rect.fromLTWH(529, 1026, 358, 223),
      ),
      _CategoryVenue(
        'Northside Aquatics',
        '4.6',
        '2.7 miles away • North District',
        ['HEATED POOL', 'COACHING'],
        '\$25',
        Rect.fromLTWH(529, 677, 358, 223),
      ),
    ],
  };

  void _openBooking(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BookingScreen(
          onNavigate: (index) {
            Navigator.of(context).popUntil((route) => route.isFirst);
            onNavigate(index);
          },
        ),
      ),
    );
  }

  void _selectCategory(BuildContext context, int index) {
    if (index == _selectedIndex) {
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (routeContext) =>
            buildExploreCategoryScreen(routeContext, index, onNavigate),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FA),
      bottomNavigationBar: _ExploreBottomBar(
        onNavigate: (index) {
          if (index != 1) {
            Navigator.of(context).popUntil((route) => route.isFirst);
            onNavigate(index);
          }
        },
      ),
      body: _ScaledExploreBody(
        builder: (height) => Column(
          children: [
            _ResultsHeader(
              category: category,
              selectedIndex: _selectedIndex,
              onBack: () => Navigator.of(context).pop(),
              onFilter: () => openVenueFilterFlow(
                context,
                onNavigate: onNavigate,
                initialSport: category,
              ),
              onCategorySelected: (index) => _selectCategory(context, index),
            ),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 24),
                child: SizedBox(
                  width: 390,
                  height: 1135,
                  child: Stack(
                    children: [
                      const Positioned.fill(
                        child: ColoredBox(color: Color(0xFFF6F8FA)),
                      ),
                      Positioned(
                        left: 16,
                        top: 27,
                        child: Text(
                          '$venueCount $category venues found',
                          style: const TextStyle(
                            color: Color(0xFF202422),
                            fontSize: 23,
                            letterSpacing: -0.6,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const Positioned(
                        right: 16,
                        top: 28,
                        child: Row(
                          children: [
                            Icon(
                              Icons.map_outlined,
                              color: Color(0xFF007B57),
                              size: 19,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Show Map',
                              style: TextStyle(
                                color: Color(0xFF007B57),
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      for (var index = 0; index < _venues.length; index++)
                        Positioned(
                          left: 16,
                          top: 80 + (index * 348),
                          child: _ResultGroundCard(
                            image: _venues[index].image,
                            name: _venues[index].name,
                            rating: _venues[index].rating,
                            location: _venues[index].location,
                            tags: _venues[index].tags,
                            price: _venues[index].price,
                            instant: index == 0,
                            onTap: () => _openBooking(context),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryVenue {
  const _CategoryVenue(
    this.name,
    this.rating,
    this.location,
    this.tags,
    this.price,
    this.image,
  );

  final String name;
  final String rating;
  final String location;
  final List<String> tags;
  final String price;
  final Rect image;
}

class _ScaledExploreBody extends StatelessWidget {
  const _ScaledExploreBody({required this.builder});

  final Widget Function(double height) builder;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const designWidth = 390.0;
        final scale = constraints.maxWidth / designWidth;
        final designHeight = constraints.maxHeight / scale;
        return SizedBox(
          width: constraints.maxWidth,
          height: constraints.maxHeight,
          child: Transform.scale(
            scale: scale,
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: designWidth,
              height: designHeight,
              child: builder(designHeight),
            ),
          ),
        );
      },
    );
  }
}

class _ExploreContent extends StatelessWidget {
  const _ExploreContent({
    required this.onOpenBooking,
    required this.onSearch,
    required this.onFilter,
    required this.onCategorySelected,
    required this.onLocate,
    required this.isLocating,
    required this.locationActive,
    required this.onSeeTrending,
    required this.onSeeFeatured,
  });

  final VoidCallback onOpenBooking;
  final VoidCallback onSearch;
  final VoidCallback onFilter;
  final ValueChanged<int> onCategorySelected;
  final VoidCallback onLocate;
  final bool isLocating;
  final bool locationActive;
  final VoidCallback onSeeTrending;
  final VoidCallback onSeeFeatured;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: Color(0xFFF6F8FA))),
        Positioned(
          left: 16,
          top: 16,
          child: _ExploreSearch(onSearchTap: onSearch, onFilterTap: onFilter),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 101,
          height: 90,
          child: _SportPicker(selectedIndex: 0, onSelected: onCategorySelected),
        ),
        const Positioned(
          left: 0,
          right: 0,
          top: 188,
          child: Divider(height: 1, color: Color(0xFFDDE3E0)),
        ),
        const Positioned(
          left: 16,
          top: 222,
          child: Text(
            'Grounds Near Me',
            style: TextStyle(
              color: Color(0xFF272C2A),
              fontSize: 19,
              letterSpacing: -0.35,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
        Positioned(
          right: 16,
          top: 216,
          child: _LocateButton(
            onTap: onLocate,
            loading: isLocating,
            active: locationActive,
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 258,
          height: 264,
          child: _NearbyGrounds(onTap: onOpenBooking),
        ),
        const Positioned(
          left: 16,
          top: 579,
          child: Text(
            'Trending Near You',
            style: TextStyle(
              color: Color(0xFF292E2C),
              fontSize: 19,
              letterSpacing: -0.35,
            ),
          ),
        ),
        Positioned(
          right: 16,
          top: 570,
          child: _ExploreSeeAllButton(onTap: onSeeTrending),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 616,
          height: 248,
          child: _TrendingGrounds(onTap: onOpenBooking),
        ),
        const Positioned(
          left: 16,
          top: 921,
          child: Text(
            'New This Week',
            style: TextStyle(
              color: Color(0xFF292E2C),
              fontSize: 19,
              letterSpacing: -0.35,
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 960,
          height: 133,
          child: _NewThisWeek(onTap: onOpenBooking),
        ),
        const Positioned(
          left: 16,
          top: 1145,
          child: Text(
            'Featured Football Pitches',
            style: TextStyle(
              color: Color(0xFF292E2C),
              fontSize: 19,
              letterSpacing: -0.35,
            ),
          ),
        ),
        Positioned(
          right: 16,
          top: 1136,
          child: _ExploreSeeAllButton(onTap: onSeeFeatured),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 1184,
          height: 216,
          child: _FeaturedPitches(onTap: onOpenBooking),
        ),
      ],
    );
  }
}

class _LocateButton extends StatelessWidget {
  const _LocateButton({
    required this.onTap,
    required this.loading,
    required this.active,
  });

  final VoidCallback onTap;
  final bool loading;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? const Color(0xFF007B57) : const Color(0xFFE3F4EE),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: loading ? null : onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: active ? const Color(0xFF007B57) : const Color(0xFFC7E5DA),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (loading)
                const SizedBox(
                  width: 17,
                  height: 17,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Color(0xFF007B57),
                  ),
                )
              else
                Icon(
                  active ? Icons.my_location_rounded : Icons.near_me_outlined,
                  size: 18,
                  color: active ? Colors.white : const Color(0xFF007B57),
                ),
              const SizedBox(width: 7),
              Text(
                loading
                    ? 'Locating...'
                    : active
                    ? 'Located'
                    : 'Locate Me',
                style: TextStyle(
                  color: active ? Colors.white : const Color(0xFF007B57),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExploreSeeAllButton extends StatelessWidget {
  const _ExploreSeeAllButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: 36,
          padding: const EdgeInsets.only(left: 13, right: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFDDE5E1)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0B0B241D),
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'See all',
                style: TextStyle(
                  color: Color(0xFF007B57),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(width: 3),
              Icon(
                Icons.arrow_forward_rounded,
                color: Color(0xFF007B57),
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LocationStatusSheet extends StatelessWidget {
  const _LocationStatusSheet({
    required this.icon,
    required this.title,
    required this.message,
    required this.success,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final bool success;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 10, 22, 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFD6DEDA),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 24),
          Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              color: success
                  ? const Color(0xFFDDF7EF)
                  : const Color(0xFFFFF3DD),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 31,
              color: success
                  ? const Color(0xFF007B57)
                  : const Color(0xFFA45E08),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF202522),
              fontSize: 21,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF65706A),
              fontSize: 13,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 22),
          if (onAction != null)
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            )
          else
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Done'),
              ),
            ),
        ],
      ),
    );
  }
}

class _ExploreSearch extends StatelessWidget {
  const _ExploreSearch({required this.onSearchTap, required this.onFilterTap});

  final VoidCallback onSearchTap;
  final VoidCallback onFilterTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(29),
      elevation: 2,
      shadowColor: const Color(0x22000000),
      child: Container(
        width: 358,
        height: 57,
        padding: const EdgeInsets.only(left: 9, right: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(29),
          border: Border.all(color: const Color(0xFFD7DEDA)),
        ),
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: onSearchTap,
                borderRadius: BorderRadius.circular(24),
                child: const Padding(
                  padding: EdgeInsets.only(left: 11),
                  child: Row(
                    children: [
                      Icon(
                        Icons.search_rounded,
                        color: Color(0xFF007B57),
                        size: 25,
                      ),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Where to play?',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Color(0xFF202422),
                                fontSize: 14,
                                height: 1.2,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Any date • Sport • Players',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Color(0xFF59635E),
                                fontSize: 12,
                                height: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            InkWell(
              onTap: onFilterTap,
              customBorder: const CircleBorder(),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFD7DEDA)),
                ),
                child: const Icon(
                  Icons.tune_rounded,
                  color: Color(0xFF222725),
                  size: 23,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SportPicker extends StatefulWidget {
  const _SportPicker({
    required this.selectedIndex,
    required this.onSelected,
    this.compact = false,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool compact;

  static const sports = [
    ('Football', Rect.fromLTWH(107, 222, 47, 47)),
    ('Basketball', Rect.fromLTWH(193, 222, 47, 47)),
    ('Tennis', Rect.fromLTWH(279, 222, 47, 47)),
    ('Badminton', Rect.fromLTWH(365, 222, 47, 47)),
    ('Gym', Rect.fromLTWH(451, 222, 38, 47)),
  ];

  @override
  State<_SportPicker> createState() => _SportPickerState();
}

class _SportPickerState extends State<_SportPicker> {
  late final ScrollController _scrollController;

  double get _selectedOffset {
    if (!widget.compact || widget.selectedIndex < 4) {
      return 0;
    }
    return 88;
  }

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController(initialScrollOffset: _selectedOffset);
  }

  @override
  void didUpdateWidget(covariant _SportPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scrollController.hasClients) {
          _scrollController.animateTo(
            _selectedOffset,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      controller: _scrollController,
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.only(left: widget.compact ? 14 : 16, right: 14),
      itemCount: _SportPicker.sports.length,
      separatorBuilder: (_, _) => SizedBox(width: widget.compact ? 10 : 7),
      itemBuilder: (context, index) {
        final selected = index == widget.selectedIndex;
        return InkWell(
          onTap: () => widget.onSelected(index),
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: widget.compact ? 80 : 66,
            child: Column(
              children: [
                SizedBox(
                  width: widget.compact ? 27 : 47,
                  height: widget.compact ? 27 : 47,
                  child: ClipOval(
                    child: index == 4
                        ? const _BookingReferenceCrop(
                            source: Rect.fromLTWH(1881, 162, 390, 187),
                          )
                        : _ExploreReferenceCrop(
                            source: _SportPicker.sports[index].$2,
                          ),
                  ),
                ),
                SizedBox(height: widget.compact ? 7 : 10),
                Text(
                  _SportPicker.sports[index].$1,
                  maxLines: 1,
                  style: TextStyle(
                    color: selected
                        ? const Color(0xFF007B57)
                        : const Color(0xFF737B77),
                    fontSize: widget.compact
                        ? 14
                        : _SportPicker.sports[index].$1.length > 7
                        ? 10.5
                        : 12,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
                if (!widget.compact && selected) ...[
                  const Spacer(),
                  Container(
                    width: 47,
                    height: 2,
                    color: const Color(0xFF252A28),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NearbyGrounds extends StatelessWidget {
  const _NearbyGrounds({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(left: 16, right: 16),
      children: [
        _NearbyCard(
          image: const Rect.fromLTWH(99, 382, 260, 195),
          name: 'Silverstone Arena',
          detail: 'Football • Downtown',
          price: '\$40 /hr',
          rating: '4.8',
          distance: '0.8 miles away',
          onTap: onTap,
        ),
        const SizedBox(width: 16),
        _NearbyCard(
          image: const Rect.fromLTWH(375, 382, 82, 195),
          name: 'Garden Tennis',
          detail: 'Tennis • Riverside',
          price: '\$35 /hr',
          rating: '4.7',
          distance: '1.1 miles away',
          onTap: onTap,
        ),
      ],
    );
  }
}

class _NearbyCard extends StatelessWidget {
  const _NearbyCard({
    required this.image,
    required this.name,
    required this.detail,
    required this.price,
    required this.rating,
    required this.distance,
    required this.onTap,
  });

  final Rect image;
  final String name;
  final String detail;
  final String price;
  final String rating;
  final String distance;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: SizedBox(
        width: 260,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 260,
              height: 195,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(11),
                      child: _ExploreReferenceCrop(source: image),
                    ),
                  ),
                  Positioned(
                    right: 9,
                    top: 8,
                    child: Container(
                      height: 24,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF8FA8C3).withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        distance,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 9),
            Row(
              children: [
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF323735),
                      fontSize: 14,
                    ),
                  ),
                ),
                const Icon(
                  Icons.star_rounded,
                  color: Color(0xFF1D2522),
                  size: 19,
                ),
                const SizedBox(width: 3),
                Text(rating, style: const TextStyle(fontSize: 12)),
              ],
            ),
            Text(
              detail,
              maxLines: 1,
              style: const TextStyle(color: Color(0xFF4B5550), fontSize: 12),
            ),
            const SizedBox(height: 3),
            Text(
              price,
              style: const TextStyle(color: Color(0xFF343A37), fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrendingGrounds extends StatelessWidget {
  const _TrendingGrounds({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(left: 16, right: 16),
      children: [
        _TrendingCard(
          image: const Rect.fromLTWH(99, 738, 200, 200),
          name: 'Metro Padel Hub',
          price: '\$45 /hr',
          rating: '4.9',
          onTap: onTap,
        ),
        const SizedBox(width: 16),
        _TrendingCard(
          image: const Rect.fromLTWH(315, 738, 142, 200),
          name: 'The Loft Courts',
          price: '\$55 /hr',
          rating: '4.8',
          onTap: onTap,
        ),
      ],
    );
  }
}

class _TrendingCard extends StatelessWidget {
  const _TrendingCard({
    required this.image,
    required this.name,
    required this.price,
    required this.rating,
    required this.onTap,
  });

  final Rect image;
  final String name;
  final String price;
  final String rating;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 200,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 200,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: _ExploreReferenceCrop(source: image),
                    ),
                  ),
                  const Positioned(
                    top: 8,
                    right: 8,
                    child: Icon(
                      Icons.favorite_border_rounded,
                      color: Colors.white,
                      size: 23,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              name,
              maxLines: 1,
              style: const TextStyle(color: Color(0xFF353A38), fontSize: 13),
            ),
            Row(
              children: [
                Text(
                  price,
                  style: const TextStyle(
                    color: Color(0xFF343A37),
                    fontSize: 13,
                  ),
                ),
                const Spacer(),
                const Icon(
                  Icons.star_rounded,
                  color: Color(0xFF202724),
                  size: 18,
                ),
                const SizedBox(width: 2),
                Text(rating, style: const TextStyle(fontSize: 11)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NewThisWeek extends StatelessWidget {
  const _NewThisWeek({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(left: 16, right: 16),
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(15),
          child: Container(
            width: 280,
            height: 132,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFE0F5F1),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: const Color(0xFFA8E0D4)),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(7),
                  child: const SizedBox(
                    width: 80,
                    height: 80,
                    child: _ExploreReferenceCrop(
                      source: Rect.fromLTWH(115, 1100, 80, 80),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: SizedBox(
                      width: 150,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'NEWLY ADDED',
                            style: TextStyle(
                              color: Color(0xFF007B57),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'The Loft Courts',
                            style: TextStyle(
                              color: Color(0xFF2D3330),
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            'Indoor Basketball • 4.1 miles',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Color(0xFF4F5A55),
                              fontSize: 11,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            '\$55/hr',
                            style: TextStyle(
                              color: Color(0xFF2B312E),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),
        Container(
          width: 160,
          decoration: BoxDecoration(
            color: const Color(0xFFF1F3F4),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: const Color(0xFFE0E5E2)),
          ),
        ),
      ],
    );
  }
}

class _FeaturedPitches extends StatelessWidget {
  const _FeaturedPitches({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(left: 16, right: 16),
      children: [
        _FeaturedImageCard(
          source: const Rect.fromLTWH(99, 1306, 160, 214),
          name: 'Silverstone Arena',
          price: '\$40/hr',
          onTap: onTap,
        ),
        const SizedBox(width: 16),
        _FeaturedImageCard(
          source: const Rect.fromLTWH(275, 1306, 160, 214),
          name: 'Park Side 5s',
          price: '\$35/hr',
          onTap: onTap,
        ),
      ],
    );
  }
}

class _FeaturedImageCard extends StatelessWidget {
  const _FeaturedImageCard({
    required this.source,
    required this.name,
    required this.price,
    required this.onTap,
  });

  final Rect source;
  final String name;
  final String price;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 160,
        height: 214,
        child: Stack(
          children: [
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: _ExploreReferenceCrop(source: source),
              ),
            ),
            Positioned(
              left: 10,
              right: 8,
              bottom: 10,
              child: Text(
                '$name\n$price',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  height: 1.25,
                  shadows: [Shadow(color: Colors.black, blurRadius: 8)],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultsHeader extends StatelessWidget {
  const _ResultsHeader({
    required this.category,
    required this.selectedIndex,
    required this.onBack,
    required this.onFilter,
    required this.onCategorySelected,
  });

  final String category;
  final int selectedIndex;
  final VoidCallback onBack;
  final VoidCallback onFilter;
  final ValueChanged<int> onCategorySelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 156,
      decoration: const BoxDecoration(
        color: Color(0xFFF7F9FB),
        border: Border(bottom: BorderSide(color: Color(0xFFE0E5E2))),
      ),
      child: Stack(
        children: [
          Positioned(
            left: 9,
            top: 16,
            child: IconButton(
              onPressed: onBack,
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: Color(0xFF007B57),
                size: 25,
              ),
            ),
          ),
          Positioned(
            left: 62,
            top: 16,
            child: Container(
              width: 258,
              height: 49,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: const Color(0xFFE3E7E5)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x11000000),
                    blurRadius: 5,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.search_rounded,
                    color: Color(0xFF007B57),
                    size: 22,
                  ),
                  const SizedBox(width: 12),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category,
                        style: const TextStyle(
                          color: Color(0xFF252A28),
                          fontSize: 14,
                          height: 1.1,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Text(
                        'Nearby • Any time',
                        style: TextStyle(
                          color: Color(0xFF626B67),
                          fontSize: 10,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            right: 16,
            top: 20,
            child: Material(
              color: Colors.white,
              shape: const CircleBorder(),
              child: IconButton(
                onPressed: onFilter,
                icon: const Icon(
                  Icons.tune_rounded,
                  color: Color(0xFF34403A),
                  size: 23,
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 88,
            height: 64,
            child: _SportPicker(
              selectedIndex: selectedIndex,
              onSelected: onCategorySelected,
              compact: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultsContent extends StatelessWidget {
  const _ResultsContent({required this.onOpenBooking});

  final VoidCallback onOpenBooking;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: Color(0xFFF6F8FA))),
        const Positioned(
          left: 16,
          top: 27,
          child: Text(
            '12 grounds found',
            style: TextStyle(
              color: Color(0xFF202422),
              fontSize: 24,
              letterSpacing: -0.6,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const Positioned(
          right: 16,
          top: 26,
          child: Row(
            children: [
              Icon(Icons.map_outlined, color: Color(0xFF007B57), size: 19),
              SizedBox(width: 6),
              Text(
                'Show Map',
                style: TextStyle(
                  color: Color(0xFF007B57),
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        Positioned(
          left: 16,
          top: 80,
          child: _ResultGroundCard(
            image: const Rect.fromLTWH(529, 329, 358, 223),
            name: 'Silverstone Arena',
            rating: '4.8',
            location: '0.8 miles away • Downtown',
            tags: ['FLOODLIGHTS', 'SHOWERS'],
            price: '\$40',
            instant: true,
            onTap: onOpenBooking,
          ),
        ),
        Positioned(
          left: 16,
          top: 428,
          child: _ResultGroundCard(
            image: const Rect.fromLTWH(529, 677, 358, 223),
            name: 'Emerald Turf Complex',
            rating: '4.9',
            location: '1.2 miles away • North District',
            tags: ['INDOOR', 'LOCKER ROOMS'],
            price: '\$55',
            onTap: onOpenBooking,
          ),
        ),
        Positioned(
          left: 16,
          top: 776,
          child: _ResultGroundCard(
            image: const Rect.fromLTWH(529, 1026, 358, 223),
            name: 'Parkview Community',
            rating: '4.5',
            location: '2.5 miles away • Riverside',
            tags: ['PUBLIC ACCESS'],
            price: '\$25',
            onTap: onOpenBooking,
          ),
        ),
        Positioned(
          left: 16,
          top: 1124,
          child: _ResultGroundCard(
            image: const Rect.fromLTWH(529, 1372, 358, 223),
            name: 'The Roof Pitch',
            rating: '5.0',
            location: '0.5 miles away • City Center',
            tags: ['ROOFTOP', 'CAFE'],
            price: '\$60',
            instant: true,
            onTap: onOpenBooking,
          ),
        ),
      ],
    );
  }
}

class _ResultGroundCard extends StatelessWidget {
  const _ResultGroundCard({
    required this.image,
    required this.name,
    required this.rating,
    required this.location,
    required this.tags,
    required this.price,
    required this.onTap,
    this.instant = false,
  });

  final Rect image;
  final String name;
  final String rating;
  final String location;
  final List<String> tags;
  final String price;
  final bool instant;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 358,
        height: 348,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFEDF0EE)),
        ),
        child: Column(
          children: [
            SizedBox(
              height: 223,
              child: Stack(
                children: [
                  Positioned.fill(child: _ExploreReferenceCrop(source: image)),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: const BoxDecoration(
                        color: Color(0x8F65716C),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.favorite_border_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                  if (instant)
                    Positioned(
                      left: 12,
                      bottom: 12,
                      child: Container(
                        height: 25,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF008760),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.bolt_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                            Text(
                              'INSTANT',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF222624),
                              fontSize: 18,
                              height: 1.1,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.star_rounded,
                          color: Color(0xFF007B57),
                          size: 17,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          rating,
                          style: const TextStyle(
                            color: Color(0xFF252A28),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.near_me_outlined,
                          color: Color(0xFF4C5953),
                          size: 17,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF4D5752),
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: tags
                                  .map(
                                    (tag) => Container(
                                      height: 20,
                                      margin: const EdgeInsets.only(right: 5),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFECEFED),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        tag,
                                        style: const TextStyle(
                                          color: Color(0xFF4F5954),
                                          fontSize: 9,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          price,
                          style: const TextStyle(
                            color: Color(0xFF007B57),
                            fontSize: 21,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Text(
                          ' /hr',
                          style: TextStyle(
                            color: Color(0xFF4A554F),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapButton extends StatelessWidget {
  const _MapButton({
    required this.label,
    required this.onTap,
    this.dark = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        backgroundColor: dark
            ? const Color(0xFF242523)
            : const Color(0xFF007B57),
        foregroundColor: Colors.white,
        minimumSize: Size(dark ? 144 : 108, 49),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
        elevation: 4,
      ),
      icon: const Icon(Icons.map_outlined, size: 22),
      label: Text(
        label,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _ExploreBottomBar extends StatelessWidget {
  const _ExploreBottomBar({required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    return AppBottomNavigation(selectedIndex: 1, onTap: onNavigate);
  }
}

class _ExploreReferenceCrop extends StatelessWidget {
  const _ExploreReferenceCrop({required this.source});

  static const imageWidth = 986.0;
  static const imageHeight = 1911.0;
  final Rect source;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scaleX = constraints.maxWidth / source.width;
        final scaleY = constraints.maxHeight / source.height;
        return ClipRect(
          child: OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: imageWidth * scaleX,
            maxWidth: imageWidth * scaleX,
            minHeight: imageHeight * scaleY,
            maxHeight: imageHeight * scaleY,
            child: Transform.translate(
              offset: Offset(-source.left * scaleX, -source.top * scaleY),
              child: Image.asset(
                'assets/reference/explore_reference.png',
                width: imageWidth * scaleX,
                height: imageHeight * scaleY,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.high,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BookingReferenceCrop extends StatelessWidget {
  const _BookingReferenceCrop({required this.source});

  static const imageWidth = 4077.0;
  static const imageHeight = 2651.0;
  final Rect source;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scaleX = constraints.maxWidth / source.width;
        final scaleY = constraints.maxHeight / source.height;
        return ClipRect(
          child: OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: imageWidth * scaleX,
            maxWidth: imageWidth * scaleX,
            minHeight: imageHeight * scaleY,
            maxHeight: imageHeight * scaleY,
            child: Transform.translate(
              offset: Offset(-source.left * scaleX, -source.top * scaleY),
              child: Image.asset(
                'assets/reference/booking_reference.png',
                width: imageWidth * scaleX,
                height: imageHeight * scaleY,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.high,
              ),
            ),
          ),
        );
      },
    );
  }
}
