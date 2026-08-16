import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import 'app_ui.dart';
import 'data/app_backend.dart';
import 'data/app_scope.dart';
import 'booking_screen.dart';
import 'gym_screen.dart';

const _searchGreen = Color(0xFF007B57);
const _searchBackground = Color(0xFFF6F8FA);
const _searchText = Color(0xFF202522);

enum VenueCollectionKind { trending, featuredFootball, deals }

class VenueFilter {
  const VenueFilter({
    this.sport,
    this.maxDistance = 10,
    this.priceRange = const RangeValues(10, 100),
    this.minRating = 0,
    this.instantOnly = false,
  });

  final String? sport;
  final double maxDistance;
  final RangeValues priceRange;
  final double minRating;
  final bool instantOnly;
}

Future<VenueFilter?> showVenueFilterSheet(
  BuildContext context, {
  VenueFilter initial = const VenueFilter(),
}) {
  return showModalBottomSheet<VenueFilter>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.9,
      child: _VenueFilterSheet(initial: initial),
    ),
  );
}

Future<void> openVenueFilterFlow(
  BuildContext context, {
  required ValueChanged<int> onNavigate,
  String? initialSport,
}) async {
  final filters = await showVenueFilterSheet(
    context,
    initial: VenueFilter(sport: initialSport),
  );
  if (filters == null || !context.mounted) {
    return;
  }
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          VenueSearchScreen(onNavigate: onNavigate, initialFilters: filters),
    ),
  );
}

class NearbyGroundsScreen extends StatelessWidget {
  const NearbyGroundsScreen({
    super.key,
    required this.userLatitude,
    required this.userLongitude,
    required this.onNavigate,
    this.radiusKm = 20,
  });

  final double userLatitude;
  final double userLongitude;
  final double radiusKm;
  final ValueChanged<int> onNavigate;

  List<_NearbyGroundResult> get _nearbyGrounds {
    final venues = <_VenueSearchItem>[
      ..._VenueSearchScreenState._venues,
      ..._VenueCollectionScreenState._featuredFootball,
    ];
    const offsets = <(double, double)>[
      (0.003, 0.004),
      (-0.007, 0.006),
      (0.012, -0.009),
      (-0.020, -0.014),
      (0.035, 0.015),
      (-0.055, 0.028),
      (0.075, -0.050),
      (-0.100, 0.080),
      (0.120, -0.100),
    ];

    final results = <_NearbyGroundResult>[];
    for (var index = 0; index < offsets.length; index++) {
      final latitude = userLatitude + offsets[index].$1;
      final longitude = userLongitude + offsets[index].$2;
      final distanceKm =
          Geolocator.distanceBetween(
            userLatitude,
            userLongitude,
            latitude,
            longitude,
          ) /
          1000;
      if (distanceKm <= radiusKm) {
        results.add(
          _NearbyGroundResult(
            venue: venues[index % venues.length],
            latitude: latitude,
            longitude: longitude,
            distanceKm: distanceKm,
          ),
        );
      }
    }
    results.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return results;
  }

  void _navigateToTab(BuildContext context, int index) {
    Navigator.of(context).popUntil((route) => route.isFirst);
    onNavigate(index);
  }

  void _openVenue(BuildContext context, _VenueSearchItem venue) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => venue.sport == 'Gym'
            ? GymScreen(onNavigate: (index) => _navigateToTab(context, index))
            : BookingScreen(
                onNavigate: (index) => _navigateToTab(context, index),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final grounds = _nearbyGrounds;
    return Scaffold(
      backgroundColor: _searchBackground,
      bottomNavigationBar: _SearchBottomBar(
        onNavigate: (index) => _navigateToTab(context, index),
      ),
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        titleSpacing: 2,
        title: Text(
          'Grounds within ${radiusKm.round()} km',
          style: const TextStyle(
            color: _searchText,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF007B57), Color(0xFF12A276)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(21),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x26007B57),
                    blurRadius: 18,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.17),
                      borderRadius: BorderRadius.circular(17),
                    ),
                    child: const Icon(
                      Icons.my_location_rounded,
                      color: Colors.white,
                      size: 29,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${grounds.length} grounds nearby',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Live GPS · ${radiusKm.round()} km radius · nearest first',
                          style: const TextStyle(
                            color: Color(0xFFD8F0E8),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Text(
                      '${radiusKm.round()} km',
                      style: const TextStyle(
                        color: _searchGreen,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
            child: Row(
              children: [
                const Icon(
                  Icons.near_me_rounded,
                  color: _searchGreen,
                  size: 19,
                ),
                const SizedBox(width: 7),
                const Expanded(
                  child: Text(
                    'Sorted by distance from your current location',
                    style: TextStyle(color: Color(0xFF59645F), fontSize: 11),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => VenueSearchScreen(onNavigate: onNavigate),
                    ),
                  ),
                  icon: const Icon(Icons.tune_rounded, size: 17),
                  label: const Text('Refine'),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
              itemCount: grounds.length,
              separatorBuilder: (_, _) => const SizedBox(height: 13),
              itemBuilder: (context, index) {
                final ground = grounds[index];
                return _NearbyRadiusCard(
                  result: ground,
                  onTap: () => _openVenue(context, ground.venue),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _NearbyGroundResult {
  const _NearbyGroundResult({
    required this.venue,
    required this.latitude,
    required this.longitude,
    required this.distanceKm,
  });

  final _VenueSearchItem venue;
  final double latitude;
  final double longitude;
  final double distanceKm;
}

class _NearbyRadiusCard extends StatelessWidget {
  const _NearbyRadiusCard({required this.result, required this.onTap});

  final _NearbyGroundResult result;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final venue = result.venue;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          height: 145,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: const Color(0xFFE0E7E3)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0C0B241D),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 122,
                  height: 125,
                  child: _SearchReferenceCrop(image: venue.image),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE3F4EE),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            venue.sport.toUpperCase(),
                            style: const TextStyle(
                              color: _searchGreen,
                              fontSize: 8,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const Spacer(),
                        const Icon(
                          Icons.near_me_rounded,
                          color: _searchGreen,
                          size: 15,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '${result.distanceKm.toStringAsFixed(1)} km',
                          style: const TextStyle(
                            color: _searchGreen,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      venue.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _searchText,
                        fontSize: 15,
                        height: 1.2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      venue.location,
                      style: const TextStyle(
                        color: Color(0xFF6A756F),
                        fontSize: 10,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          color: Color(0xFFFFA51F),
                          size: 18,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '${venue.rating}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '\$${venue.price.toStringAsFixed(0)}',
                          style: const TextStyle(
                            color: _searchGreen,
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          venue.sport == 'Gym' ? '/mo' : '/hr',
                          style: const TextStyle(
                            color: Color(0xFF69736E),
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class VenueCollectionScreen extends StatefulWidget {
  const VenueCollectionScreen({
    super.key,
    required this.kind,
    required this.onNavigate,
  });

  final VenueCollectionKind kind;
  final ValueChanged<int> onNavigate;

  @override
  State<VenueCollectionScreen> createState() => _VenueCollectionScreenState();
}

class _VenueCollectionScreenState extends State<VenueCollectionScreen> {
  int _sortIndex = 0;

  static const _featuredFootball = [
    _VenueSearchItem(
      name: 'The Roof Pitch',
      sport: 'Football',
      location: 'City Center',
      distance: 0.5,
      rating: 5.0,
      price: 60,
      instant: true,
      image: _SearchImage.explore(Rect.fromLTWH(529, 1372, 358, 223)),
    ),
    _VenueSearchItem(
      name: 'Silverstone Arena',
      sport: 'Football',
      location: 'Downtown',
      distance: 0.8,
      rating: 4.8,
      price: 40,
      instant: true,
      image: _SearchImage.explore(Rect.fromLTWH(529, 329, 358, 223)),
    ),
    _VenueSearchItem(
      name: 'Emerald Turf Complex',
      sport: 'Football',
      location: 'North District',
      distance: 1.2,
      rating: 4.9,
      price: 55,
      instant: false,
      image: _SearchImage.explore(Rect.fromLTWH(529, 677, 358, 223)),
    ),
    _VenueSearchItem(
      name: 'Parkview Community',
      sport: 'Football',
      location: 'Riverside',
      distance: 2.5,
      rating: 4.5,
      price: 25,
      instant: false,
      image: _SearchImage.explore(Rect.fromLTWH(529, 1026, 358, 223)),
    ),
  ];

  String get _title => switch (widget.kind) {
    VenueCollectionKind.trending => 'Trending Near You',
    VenueCollectionKind.featuredFootball => 'Featured Football',
    VenueCollectionKind.deals => 'Featured Deals',
  };

  String get _subtitle => switch (widget.kind) {
    VenueCollectionKind.trending =>
      'Popular venues players are booking around you',
    VenueCollectionKind.featuredFootball =>
      'Top-rated football pitches ready to book',
    VenueCollectionKind.deals => 'Great venues with excellent rates this week',
  };

  IconData get _heroIcon => switch (widget.kind) {
    VenueCollectionKind.trending => Icons.trending_up_rounded,
    VenueCollectionKind.featuredFootball => Icons.sports_soccer_rounded,
    VenueCollectionKind.deals => Icons.local_offer_outlined,
  };

  List<_VenueSearchItem> get _items {
    final items = switch (widget.kind) {
      VenueCollectionKind.trending =>
        _VenueSearchScreenState._venues
            .where((venue) => venue.sport != 'Swimming')
            .toList(),
      VenueCollectionKind.featuredFootball => _featuredFootball.toList(),
      VenueCollectionKind.deals => [
        ..._VenueSearchScreenState._venues,
        ..._featuredFootball,
      ].where((venue) => venue.price <= 40).toList(),
    };

    if (_sortIndex == 1) {
      items.sort((a, b) => a.distance.compareTo(b.distance));
    } else if (_sortIndex == 2) {
      items.sort((a, b) => b.rating.compareTo(a.rating));
    }
    return items;
  }

  void _navigateToTab(int index) {
    Navigator.of(context).popUntil((route) => route.isFirst);
    widget.onNavigate(index);
  }

  void _openVenue(_VenueSearchItem venue) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => venue.sport == 'Gym'
            ? GymScreen(onNavigate: _navigateToTab)
            : BookingScreen(onNavigate: _navigateToTab),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return Scaffold(
      backgroundColor: _searchBackground,
      bottomNavigationBar: _SearchBottomBar(onNavigate: _navigateToTab),
      body: Column(
        children: [
          Container(
            height: 72,
            padding: const EdgeInsets.fromLTRB(8, 8, 18, 8),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: Color(0xFFE2E8E5))),
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back_rounded),
                  color: _searchText,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    _title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _searchText,
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton.filledTonal(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            VenueSearchScreen(onNavigate: widget.onNavigate),
                      ),
                    );
                  },
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFFE3F4EE),
                    foregroundColor: _searchGreen,
                  ),
                  icon: const Icon(Icons.search_rounded),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF007B57), Color(0xFF12A276)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x26007B57),
                    blurRadius: 18,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(_heroIcon, color: Colors.white, size: 27),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${items.length} places',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _subtitle,
                          style: const TextStyle(
                            color: Color(0xFFD8F0E8),
                            fontSize: 11,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            height: 47,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: 3,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                const labels = ['Recommended', 'Nearest', 'Top rated'];
                const icons = [
                  Icons.auto_awesome_outlined,
                  Icons.near_me_outlined,
                  Icons.star_outline_rounded,
                ];
                final selected = index == _sortIndex;
                return ChoiceChip(
                  selected: selected,
                  showCheckmark: false,
                  avatar: Icon(
                    icons[index],
                    size: 17,
                    color: selected ? Colors.white : _searchGreen,
                  ),
                  label: Text(labels[index]),
                  onSelected: (_) => setState(() => _sortIndex = index),
                  selectedColor: _searchGreen,
                  backgroundColor: Colors.white,
                  side: BorderSide(
                    color: selected ? _searchGreen : const Color(0xFFDDE5E1),
                  ),
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : const Color(0xFF53605A),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListView.separated(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 14),
              itemBuilder: (context, index) {
                final venue = items[index];
                return _SearchVenueCard(
                  venue: venue,
                  onTap: () => _openVenue(venue),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class VenueSearchScreen extends StatefulWidget {
  const VenueSearchScreen({
    super.key,
    required this.onNavigate,
    this.initialFilters = const VenueFilter(),
    this.initialQuery = '',
    this.userLatitude,
    this.userLongitude,
    this.radiusKm,
  });

  final ValueChanged<int> onNavigate;
  final VenueFilter initialFilters;
  final String initialQuery;
  final double? userLatitude;
  final double? userLongitude;
  final double? radiusKm;

  @override
  State<VenueSearchScreen> createState() => _VenueSearchScreenState();
}

class _VenueSearchScreenState extends State<VenueSearchScreen> {
  late final TextEditingController _searchController;
  late VenueFilter _filters;
  String _query = '';
  List<_VenueSearchItem>? _backendVenues;
  Object? _loadError;
  Timer? _debounce;
  var _loaded = false;

  static const _venues = [
    _VenueSearchItem(
      name: 'Silverstone Arena',
      sport: 'Football',
      location: 'Downtown',
      distance: 0.8,
      rating: 4.8,
      price: 40,
      instant: true,
      image: _SearchImage.explore(Rect.fromLTWH(529, 329, 358, 223)),
    ),
    _VenueSearchItem(
      name: 'Athletic Commons Elite Gym',
      sport: 'Gym',
      location: 'Central District',
      distance: 0.7,
      rating: 4.9,
      price: 49,
      instant: true,
      image: _SearchImage.booking(Rect.fromLTWH(1881, 162, 390, 187)),
    ),
    _VenueSearchItem(
      name: 'The Loft Courts',
      sport: 'Basketball',
      location: 'City Center',
      distance: 1.1,
      rating: 4.9,
      price: 55,
      instant: false,
      image: _SearchImage.explore(Rect.fromLTWH(529, 677, 358, 223)),
    ),
    _VenueSearchItem(
      name: 'Garden Tennis Club',
      sport: 'Tennis',
      location: 'Riverside',
      distance: 0.9,
      rating: 4.8,
      price: 35,
      instant: true,
      image: _SearchImage.explore(Rect.fromLTWH(529, 1026, 358, 223)),
    ),
    _VenueSearchItem(
      name: 'Shuttle House',
      sport: 'Badminton',
      location: 'Downtown',
      distance: 1.3,
      rating: 4.7,
      price: 28,
      instant: false,
      image: _SearchImage.explore(Rect.fromLTWH(529, 1372, 358, 223)),
    ),
    _VenueSearchItem(
      name: 'Bluewater Aquatic Center',
      sport: 'Swimming',
      location: 'North District',
      distance: 2.4,
      rating: 4.6,
      price: 22,
      instant: false,
      image: _SearchImage.explore(Rect.fromLTWH(529, 329, 358, 223)),
    ),
    _VenueSearchItem(
      name: 'Ironworks Fitness Lab',
      sport: 'Gym',
      location: 'Downtown',
      distance: 1.4,
      rating: 4.8,
      price: 39,
      instant: false,
      image: _SearchImage.booking(Rect.fromLTWH(2315, 149, 390, 175)),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery;
    _filters = widget.initialFilters;
    _searchController = TextEditingController(text: widget.initialQuery);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    if (AppScope.of(context).isProduction) _loadVenues();
  }

  Future<void> _loadVenues() async {
    try {
      final venues = await AppScope.of(context).findVenues(
        query: _query,
        sport: _filters.sport,
        latitude: widget.userLatitude,
        longitude: widget.userLongitude,
        radiusKm: widget.radiusKm,
      );
      if (mounted) {
        setState(() {
          _backendVenues = venues.map(_VenueSearchItem.fromBackend).toList();
          _loadError = null;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _loadError = error);
    }
  }

  void _queryChanged(String value) {
    setState(() => _query = value);
    if (!AppScope.of(context).isProduction) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _loadVenues);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  List<_VenueSearchItem> get _results {
    final normalizedQuery = _query.trim().toLowerCase();
    final production = AppScope.of(context).isProduction;
    final source = production
        ? (_backendVenues ?? const <_VenueSearchItem>[])
        : _venues;
    return source.where((venue) {
      final matchesQuery =
          normalizedQuery.isEmpty ||
          venue.name.toLowerCase().contains(normalizedQuery) ||
          venue.sport.toLowerCase().contains(normalizedQuery) ||
          venue.location.toLowerCase().contains(normalizedQuery);
      final matchesSport =
          _filters.sport == null || venue.sport == _filters.sport;
      final matchesDistance = venue.distance <= _filters.maxDistance;
      final matchesPrice =
          venue.price >= _filters.priceRange.start &&
          venue.price <= _filters.priceRange.end;
      final matchesRating = venue.rating >= _filters.minRating;
      final matchesInstant = !_filters.instantOnly || venue.instant;
      if (production) return matchesQuery && matchesSport;
      return matchesQuery &&
          matchesSport &&
          matchesDistance &&
          matchesPrice &&
          matchesRating &&
          matchesInstant;
    }).toList();
  }

  Future<void> _openFilters() async {
    final updated = await showVenueFilterSheet(context, initial: _filters);
    if (updated != null && mounted) {
      setState(() => _filters = updated);
      if (AppScope.of(context).isProduction) await _loadVenues();
    }
  }

  void _openVenue(_VenueSearchItem venue) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) {
          if (!AppScope.of(context).isProduction && venue.sport == 'Gym') {
            return GymScreen(onNavigate: _navigateToTab);
          }
          return BookingScreen(
            onNavigate: _navigateToTab,
            venueSlug: venue.slug,
          );
        },
      ),
    );
  }

  void _navigateToTab(int index) {
    Navigator.of(context).popUntil((route) => route.isFirst);
    widget.onNavigate(index);
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;
    if (AppScope.of(context).isProduction && _backendVenues == null) {
      return Scaffold(
        body: Center(
          child: _loadError == null
              ? const CircularProgressIndicator()
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_loadError.toString(), textAlign: TextAlign.center),
                    TextButton(
                      onPressed: _loadVenues,
                      child: const Text('Try again'),
                    ),
                  ],
                ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: _searchBackground,
      bottomNavigationBar: _SearchBottomBar(onNavigate: _navigateToTab),
      body: Column(
        children: [
          Container(
            height: 78,
            padding: const EdgeInsets.fromLTRB(6, 12, 12, 10),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAF9),
              border: Border(bottom: BorderSide(color: Color(0xFFE0E5E2))),
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: _searchGreen,
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    autofocus: true,
                    onChanged: _queryChanged,
                    textInputAction: TextInputAction.search,
                    cursorColor: _searchGreen,
                    decoration: InputDecoration(
                      hintText: 'Search grounds, gyms or sports',
                      hintStyle: const TextStyle(
                        color: Color(0xFF9AA49F),
                        fontSize: 13,
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: _searchGreen,
                      ),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                _searchController.clear();
                                _queryChanged('');
                              },
                              icon: const Icon(Icons.close_rounded, size: 19),
                            ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(26),
                        borderSide: const BorderSide(color: Color(0xFFD8E0DC)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(26),
                        borderSide: const BorderSide(
                          color: _searchGreen,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  onPressed: _openFilters,
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFFE2F3ED),
                    foregroundColor: _searchGreen,
                  ),
                  icon: const Icon(Icons.tune_rounded),
                ),
              ],
            ),
          ),
          _ActiveFilterBar(
            filters: _filters,
            onClear: () => setState(() => _filters = const VenueFilter()),
          ),
          Expanded(
            child: results.isEmpty
                ? _EmptySearch(query: _query)
                : ListView.separated(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 30),
                    itemCount: results.length + 1,
                    separatorBuilder: (_, index) =>
                        SizedBox(height: index == 0 ? 14 : 16),
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${results.length} ${results.length == 1 ? 'place' : 'places'} found',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _searchText,
                                  fontSize: 21,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            TextButton.icon(
                              onPressed: _openFilters,
                              icon: const Icon(Icons.sort_rounded, size: 18),
                              label: const Text('Refine'),
                            ),
                          ],
                        );
                      }
                      final venue = results[index - 1];
                      return _SearchVenueCard(
                        venue: venue,
                        onTap: () => _openVenue(venue),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _ActiveFilterBar extends StatelessWidget {
  const _ActiveFilterBar({required this.filters, required this.onClear});

  final VenueFilter filters;
  final VoidCallback onClear;

  bool get _hasFilters =>
      filters.sport != null ||
      filters.maxDistance < 10 ||
      filters.priceRange != const RangeValues(10, 100) ||
      filters.minRating > 0 ||
      filters.instantOnly;

  @override
  Widget build(BuildContext context) {
    if (!_hasFilters) {
      return const SizedBox.shrink();
    }
    final labels = <String>[
      if (filters.sport != null) filters.sport!,
      if (filters.maxDistance < 10) 'Within ${filters.maxDistance.round()} mi',
      if (filters.priceRange != const RangeValues(10, 100))
        '\$${filters.priceRange.start.round()}–\$${filters.priceRange.end.round()}',
      if (filters.minRating > 0) '${filters.minRating}+ ★',
      if (filters.instantOnly) 'Instant',
    ];
    return Container(
      height: 52,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE5E9E7))),
      ),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        children: [
          ...labels.map(
            (label) => Container(
              margin: const EdgeInsets.only(right: 7),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFE4F4EE),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                label,
                style: const TextStyle(
                  color: _searchGreen,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          TextButton(onPressed: onClear, child: const Text('Clear all')),
        ],
      ),
    );
  }
}

class _SearchVenueCard extends StatelessWidget {
  const _SearchVenueCard({required this.venue, required this.onTap});

  final _VenueSearchItem venue;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          height: 154,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: const Color(0xFFE1E7E4)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0D000000),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: SizedBox(
                  width: 126,
                  height: 132,
                  child: _SearchReferenceCrop(image: venue.image),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE3F3ED),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            venue.sport.toUpperCase(),
                            style: const TextStyle(
                              color: _searchGreen,
                              fontSize: 8,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (venue.instant) ...[
                          const Spacer(),
                          const Icon(
                            Icons.bolt_rounded,
                            color: _searchGreen,
                            size: 16,
                          ),
                          const Text(
                            'Instant',
                            style: TextStyle(
                              color: _searchGreen,
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 9),
                    Text(
                      venue.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _searchText,
                        fontSize: 16,
                        height: 1.2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${venue.distance} mi • ${venue.location}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF65706A),
                        fontSize: 11,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          color: Color(0xFFFFA726),
                          size: 17,
                        ),
                        Text(
                          venue.rating.toStringAsFixed(1),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '\$${venue.price.round()}',
                          style: const TextStyle(
                            color: _searchGreen,
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          venue.sport == 'Gym' ? '/mo' : '/hr',
                          style: const TextStyle(
                            color: Color(0xFF65706A),
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptySearch extends StatelessWidget {
  const _EmptySearch({required this.query});

  final String query;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(35),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 78,
              height: 78,
              decoration: const BoxDecoration(
                color: Color(0xFFE3F3ED),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.search_off_rounded,
                color: _searchGreen,
                size: 38,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'No places match your search',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _searchText,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              query.isEmpty
                  ? 'Try widening your filters.'
                  : 'Try another venue, sport, or area.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF68736D), fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

class _VenueFilterSheet extends StatefulWidget {
  const _VenueFilterSheet({required this.initial});

  final VenueFilter initial;

  @override
  State<_VenueFilterSheet> createState() => _VenueFilterSheetState();
}

class _VenueFilterSheetState extends State<_VenueFilterSheet> {
  late String? _sport;
  late double _distance;
  late RangeValues _price;
  late double _rating;
  late bool _instant;

  static const _sports = [
    'Football',
    'Basketball',
    'Tennis',
    'Badminton',
    'Gym',
    'Swimming',
  ];

  @override
  void initState() {
    super.initState();
    _sport = widget.initial.sport;
    _distance = widget.initial.maxDistance;
    _price = widget.initial.priceRange;
    _rating = widget.initial.minRating;
    _instant = widget.initial.instantOnly;
  }

  VenueFilter get _current => VenueFilter(
    sport: _sport,
    maxDistance: _distance,
    priceRange: _price,
    minRating: _rating,
    instantOnly: _instant,
  );

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _searchBackground,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            height: 72,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: Color(0xFFE2E7E4))),
            ),
            child: Row(
              children: [
                const Text(
                  'Filters',
                  style: TextStyle(
                    color: _searchText,
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _FilterTitle(
                    title: 'Sport',
                    subtitle: 'Choose the activity you want to book',
                  ),
                  const SizedBox(height: 13),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Any sport'),
                        selected: _sport == null,
                        onSelected: (_) => setState(() => _sport = null),
                      ),
                      ..._sports.map(
                        (sport) => ChoiceChip(
                          label: Text(sport),
                          selected: _sport == sport,
                          onSelected: (_) => setState(() => _sport = sport),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 29),
                  _FilterTitle(
                    title: 'Distance',
                    subtitle: 'Within ${_distance.round()} miles',
                  ),
                  Slider(
                    value: _distance,
                    min: 1,
                    max: 15,
                    divisions: 14,
                    activeColor: _searchGreen,
                    label: '${_distance.round()} mi',
                    onChanged: (value) => setState(() => _distance = value),
                  ),
                  const SizedBox(height: 18),
                  _FilterTitle(
                    title: 'Price range',
                    subtitle:
                        '\$${_price.start.round()} – \$${_price.end.round()}',
                  ),
                  RangeSlider(
                    values: _price,
                    min: 10,
                    max: 100,
                    divisions: 18,
                    activeColor: _searchGreen,
                    labels: RangeLabels(
                      '\$${_price.start.round()}',
                      '\$${_price.end.round()}',
                    ),
                    onChanged: (value) => setState(() => _price = value),
                  ),
                  const SizedBox(height: 18),
                  const _FilterTitle(
                    title: 'Minimum rating',
                    subtitle: 'Show places guests recommend',
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final rating in [0.0, 4.0, 4.5])
                        ChoiceChip(
                          label: Text(
                            rating == 0 ? 'Any rating' : '$rating+ ★',
                          ),
                          selected: _rating == rating,
                          onSelected: (_) => setState(() => _rating = rating),
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(13),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: const Color(0xFFE0E6E3)),
                      ),
                      child: SwitchListTile(
                        value: _instant,
                        activeThumbColor: _searchGreen,
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Instant booking only',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: const Text(
                          'Places you can reserve immediately',
                          style: TextStyle(fontSize: 11),
                        ),
                        onChanged: (value) => setState(() => _instant = value),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(18, 13, 18, 13),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFE0E6E3))),
              ),
              child: Row(
                children: [
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _sport = null;
                        _distance = 10;
                        _price = const RangeValues(10, 100);
                        _rating = 0;
                        _instant = false;
                      });
                    },
                    child: const Text('Reset all'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => Navigator.of(context).pop(_current),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 54),
                        backgroundColor: _searchGreen,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(27),
                        ),
                      ),
                      icon: const Icon(Icons.search_rounded, size: 20),
                      label: const Text(
                        'Show results',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterTitle extends StatelessWidget {
  const _FilterTitle({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: _searchText,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const Spacer(),
        Flexible(
          child: Text(
            subtitle,
            textAlign: TextAlign.right,
            style: const TextStyle(color: Color(0xFF68736D), fontSize: 11),
          ),
        ),
      ],
    );
  }
}

class _SearchBottomBar extends StatelessWidget {
  const _SearchBottomBar({required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    return AppBottomNavigation(selectedIndex: 1, onTap: onNavigate);
  }
}

class _VenueSearchItem {
  const _VenueSearchItem({
    required this.name,
    required this.sport,
    required this.location,
    required this.distance,
    required this.rating,
    required this.price,
    required this.instant,
    required this.image,
    this.slug = 'grand-slam-indoor-court',
  });

  final String name;
  final String sport;
  final String location;
  final double distance;
  final double rating;
  final double price;
  final bool instant;
  final _SearchImage image;
  final String slug;

  factory _VenueSearchItem.fromBackend(VenueRecord venue) => _VenueSearchItem(
    name: venue.name,
    sport: venue.sport,
    location: venue.location,
    distance: venue.distanceKm ?? 0,
    rating: venue.rating,
    price: venue.price,
    instant: true,
    slug: venue.slug,
    image: const _SearchImage.explore(Rect.fromLTWH(529, 329, 358, 223)),
  );
}

class _SearchImage {
  const _SearchImage.explore(this.source) : bookingAsset = false;
  const _SearchImage.booking(this.source) : bookingAsset = true;

  final Rect source;
  final bool bookingAsset;
}

class _SearchReferenceCrop extends StatelessWidget {
  const _SearchReferenceCrop({required this.image});

  final _SearchImage image;

  @override
  Widget build(BuildContext context) {
    final imageWidth = image.bookingAsset ? 4077.0 : 986.0;
    final imageHeight = image.bookingAsset ? 2651.0 : 1911.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final scaleX = constraints.maxWidth / image.source.width;
        final scaleY = constraints.maxHeight / image.source.height;
        return ClipRect(
          child: OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: imageWidth * scaleX,
            maxWidth: imageWidth * scaleX,
            minHeight: imageHeight * scaleY,
            maxHeight: imageHeight * scaleY,
            child: Transform.translate(
              offset: Offset(
                -image.source.left * scaleX,
                -image.source.top * scaleY,
              ),
              child: Image.asset(
                image.bookingAsset
                    ? 'assets/reference/booking_reference.png'
                    : 'assets/reference/explore_reference.png',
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
