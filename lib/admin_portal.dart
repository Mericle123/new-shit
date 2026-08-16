import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_ui.dart';
import 'auth.dart';
import 'data/app_backend.dart';
import 'data/app_scope.dart';

const _adminInk = Color(0xFF19231F);
const _adminMuted = Color(0xFF6F7B75);
const _adminBorder = Color(0xFFDDE6E1);
const _adminMint = Color(0xFFE5F5EF);
const _adminRed = Color(0xFFC53030);
const _adminAmber = Color(0xFFE39A22);

class AdminPortal extends StatefulWidget {
  const AdminPortal({
    super.key,
    required this.session,
    required this.onSignOut,
  });

  final AppSession session;
  final VoidCallback onSignOut;

  @override
  State<AdminPortal> createState() => _AdminPortalState();
}

class _AdminPortalState extends State<AdminPortal> {
  int _selectedIndex = 0;

  bool get _isSuperAdmin => widget.session.role == AppRole.superAdmin;

  void _selectTab(int index) {
    if (index == _selectedIndex) {
      return;
    }
    HapticFeedback.selectionClick();
    setState(() => _selectedIndex = index);
  }

  Widget _selectedScreen() {
    if (_selectedIndex == 1) {
      return _AdminBookingsScreen(
        role: widget.session.role,
        onOpenReceipt: _openReceipt,
      );
    }
    if (_selectedIndex == 2) {
      return _AdminGroundsScreen(
        role: widget.session.role,
        onOpenGround: _openGround,
      );
    }
    if (_selectedIndex == 3) {
      if (AppScope.of(context).isProduction) {
        return const Center(
          child: _AdminEmptyState(
            icon: Icons.insights_outlined,
            title: 'No report data yet',
            message:
                'Operational reports will appear after live bookings and payments are recorded.',
          ),
        );
      }
      return _isSuperAdmin
          ? _OwnerManagementScreen(role: widget.session.role)
          : const _PerformanceReportsScreen();
    }
    if (AppScope.of(context).isProduction) {
      return _LiveAdminDashboard(
        onNavigate: _selectTab,
        onOpenReceipt: _openReceipt,
      );
    }
    return _AdminDashboard(
      session: widget.session,
      onNavigate: _selectTab,
      onOpenReceipt: _openReceipt,
      onOpenGround: _openGround,
      onOpenTool: _openTool,
    );
  }

  void _openReceipt(AdminBooking booking) {
    if (!RolePermissions.canManageBookings(widget.session.role)) {
      _openDenied('Booking receipts');
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            AdminReceiptScreen(booking: booking, role: widget.session.role),
      ),
    );
  }

  void _openGround(AdminGround ground) {
    if (!RolePermissions.canManageGrounds(widget.session.role)) {
      _openDenied('Ground management');
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            GroundEditorScreen(ground: ground, role: widget.session.role),
      ),
    );
  }

  void _openTool(SuperAdminTool tool) {
    final allowed = switch (tool) {
      SuperAdminTool.adminsAndRoles => RolePermissions.canManageAdmins(
        widget.session.role,
      ),
      SuperAdminTool.activityLogs => RolePermissions.canViewActivityLogs(
        widget.session.role,
      ),
      SuperAdminTool.systemSettings || SuperAdminTool.securityCenter =>
        RolePermissions.canChangeSystemSettings(widget.session.role),
    };
    if (!allowed) {
      _openDenied(tool.title);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            SuperAdminToolScreen(tool: tool, role: widget.session.role),
      ),
    );
  }

  void _openDenied(String feature) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AccessDeniedScreen(feature: feature),
      ),
    );
  }

  void _openNotifications() {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (context) => const _AdminNotificationsSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!RolePermissions.canOpenAdminPortal(widget.session.role)) {
      return const AccessDeniedScreen(feature: 'Admin portal');
    }

    return Scaffold(
      backgroundColor: appCanvas,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: _AdminHeader(
          session: widget.session,
          onNotifications: _openNotifications,
          onSignOut: widget.onSignOut,
        ),
      ),
      bottomNavigationBar: _AdminBottomBar(
        selectedIndex: _selectedIndex,
        superAdmin: _isSuperAdmin,
        onTap: _selectTab,
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: KeyedSubtree(
          key: ValueKey(_selectedIndex),
          child: _selectedScreen(),
        ),
      ),
    );
  }
}

class _LiveAdminDashboard extends StatefulWidget {
  const _LiveAdminDashboard({
    required this.onNavigate,
    required this.onOpenReceipt,
  });

  final ValueChanged<int> onNavigate;
  final ValueChanged<AdminBooking> onOpenReceipt;

  @override
  State<_LiveAdminDashboard> createState() => _LiveAdminDashboardState();
}

class _LiveAdminDashboardState extends State<_LiveAdminDashboard> {
  late Future<(List<BookingRecord>, List<VenueRecord>)> _snapshot;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _snapshot = _load();
  }

  Future<(List<BookingRecord>, List<VenueRecord>)> _load() async {
    final backend = AppScope.of(context);
    final results = await Future.wait<Object>([
      backend.getManagedBookings(),
      backend.getManagedVenues(),
    ]);
    return (results[0] as List<BookingRecord>, results[1] as List<VenueRecord>);
  }

  void _retry() => setState(() => _snapshot = _load());

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(List<BookingRecord>, List<VenueRecord>)>(
      future: _snapshot,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _AdminLoadError(error: snapshot.error!, onRetry: _retry);
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final bookings = snapshot.data!.$1;
        final venues = snapshot.data!.$2;
        final upcoming = bookings
            .where(
              (booking) => {
                BookingStatus.pending,
                BookingStatus.confirmed,
              }.contains(booking.status),
            )
            .toList();
        final revenue = bookings
            .where((booking) => booking.paymentStatus == 'paid')
            .fold<double>(0, (total, booking) => total + booking.amount);
        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text(
              'Live operations',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            const Text('Current data from your managed venues.'),
            const SizedBox(height: 18),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _MiniMetric(
                  label: 'Bookings',
                  value: '${bookings.length}',
                  change: 'All',
                ),
                _MiniMetric(
                  label: 'Upcoming',
                  value: '${upcoming.length}',
                  change: 'Active',
                ),
                _MiniMetric(
                  label: 'Venues',
                  value: '${venues.length}',
                  change: 'Managed',
                ),
                _MiniMetric(
                  label: 'Paid revenue',
                  value: revenue.toStringAsFixed(2),
                  change: bookings.isEmpty
                      ? 'No bookings'
                      : bookings.first.currency,
                ),
              ],
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => widget.onNavigate(1),
                    icon: const Icon(Icons.event_note_outlined),
                    label: const Text('Manage bookings'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => widget.onNavigate(2),
                    icon: const Icon(Icons.stadium_outlined),
                    label: const Text('Manage venues'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'Upcoming bookings',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            if (upcoming.isEmpty)
              const _AdminEmptyState(
                icon: Icons.event_available_outlined,
                title: 'No upcoming bookings',
                message: 'New confirmed bookings will appear here.',
              )
            else
              ...upcoming.take(5).map((booking) {
                final adminBooking = AdminBooking.fromBackend(booking);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _AdminBookingCard(
                    booking: adminBooking,
                    superAdmin: false,
                    onTap: () => widget.onOpenReceipt(adminBooking),
                  ),
                );
              }),
          ],
        );
      },
    );
  }
}

class _AdminHeader extends StatelessWidget {
  const _AdminHeader({
    required this.session,
    required this.onNotifications,
    required this.onSignOut,
  });

  final AppSession session;
  final VoidCallback onNotifications;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final superAdmin = session.role == AppRole.superAdmin;
    return Material(
      color: const Color(0xFFF8FAFB),
      child: Container(
        height: 64,
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xFFD4DDD8))),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 17),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: superAdmin ? const Color(0xFFDDF5ED) : _adminMint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                superAdmin
                    ? Icons.admin_panel_settings_outlined
                    : Icons.shield_outlined,
                color: appGreen,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    superAdmin ? 'Admin Control' : 'Athletic Commons',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: appGreen,
                      fontSize: 17,
                      height: 1.05,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.35,
                    ),
                  ),
                  Text(
                    superAdmin ? 'SUPER ADMIN' : 'PARTNER PORTAL',
                    style: const TextStyle(
                      color: Color(0xFF5D756B),
                      fontSize: 8.5,
                      height: 1.2,
                      letterSpacing: 0.8,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Notifications',
              onPressed: onNotifications,
              icon: Badge(
                smallSize: 7,
                backgroundColor: _adminRed,
                child: const Icon(Icons.notifications_none_rounded),
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Account menu',
              onSelected: (value) {
                if (value == 'logout') {
                  onSignOut();
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem<String>(
                  enabled: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        session.displayName,
                        style: const TextStyle(
                          color: _adminInk,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        session.email,
                        style: const TextStyle(
                          color: _adminMuted,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem<String>(
                  value: 'logout',
                  child: Row(
                    children: [
                      Icon(Icons.logout_rounded, color: _adminRed, size: 20),
                      SizedBox(width: 10),
                      Text('Sign out'),
                    ],
                  ),
                ),
              ],
              child: Container(
                width: 36,
                height: 36,
                margin: const EdgeInsets.only(left: 3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: superAdmin
                      ? const Color(0xFFE0F1EB)
                      : const Color(0xFFE6EAF4),
                  border: Border.all(color: appGreen, width: 1.5),
                ),
                child: Center(
                  child: Text(
                    session.displayName
                        .split(' ')
                        .take(2)
                        .map((part) => part[0])
                        .join(),
                    style: const TextStyle(
                      color: appGreen,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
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

class _AdminBottomBar extends StatelessWidget {
  const _AdminBottomBar({
    required this.selectedIndex,
    required this.superAdmin,
    required this.onTap,
  });

  final int selectedIndex;
  final bool superAdmin;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final items = [
      const (Icons.dashboard_outlined, Icons.dashboard_rounded, 'Dashboard'),
      const (Icons.calendar_today_outlined, Icons.event_rounded, 'Bookings'),
      const (Icons.stadium_outlined, Icons.stadium_rounded, 'Grounds'),
      superAdmin
          ? const (Icons.groups_outlined, Icons.groups_rounded, 'Owners')
          : const (
              Icons.bar_chart_outlined,
              Icons.bar_chart_rounded,
              'Reports',
            ),
    ];
    return SafeArea(
      top: false,
      child: Material(
        color: Colors.white,
        child: Container(
          height: 70,
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: _adminBorder)),
            boxShadow: [
              BoxShadow(
                color: Color(0x0F0B241D),
                blurRadius: 15,
                offset: Offset(0, -3),
              ),
            ],
          ),
          child: Row(
            children: List.generate(items.length, (index) {
              final selected = index == selectedIndex;
              final item = items[index];
              return Expanded(
                child: Semantics(
                  button: true,
                  selected: selected,
                  label: item.$3,
                  child: InkWell(
                    onTap: () => onTap(index),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(3, 7, 3, 5),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            width: selected ? 45 : 34,
                            height: 29,
                            decoration: BoxDecoration(
                              color: selected
                                  ? const Color(0xFF19C98B)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Icon(
                              selected ? item.$2 : item.$1,
                              color: selected
                                  ? const Color(0xFF053C2C)
                                  : const Color(0xFF76827C),
                              size: 20,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.$3,
                            maxLines: 1,
                            style: TextStyle(
                              color: selected ? appGreen : _adminMuted,
                              fontSize: 8.5,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _AdminDashboard extends StatelessWidget {
  const _AdminDashboard({
    required this.session,
    required this.onNavigate,
    required this.onOpenReceipt,
    required this.onOpenGround,
    required this.onOpenTool,
  });

  final AppSession session;
  final ValueChanged<int> onNavigate;
  final ValueChanged<AdminBooking> onOpenReceipt;
  final ValueChanged<AdminGround> onOpenGround;
  final ValueChanged<SuperAdminTool> onOpenTool;

  @override
  Widget build(BuildContext context) {
    final superAdmin = session.role == AppRole.superAdmin;
    return _AdminPageScroll(
      children: [
        if (superAdmin)
          const _SuperRevenueHero()
        else ...[
          Text(
            'Welcome back, ${session.displayName.split(' ').first}',
            style: const TextStyle(
              color: _adminInk,
              fontSize: 24,
              height: 1.1,
              letterSpacing: -0.7,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Here’s what’s happening at the Commons today.',
            style: TextStyle(color: _adminMuted, fontSize: 12.5),
          ),
        ],
        const SizedBox(height: 23),
        if (!superAdmin) ...[
          const _AdminSectionLabel('QUICK ACTIONS'),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _QuickActionCard(
                  icon: Icons.add_location_alt_outlined,
                  title: 'Add Ground',
                  primary: true,
                  onTap: () => onOpenGround(AdminGround.newGround),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _QuickActionCard(
                  icon: Icons.analytics_outlined,
                  title: 'View Reports',
                  onTap: () => onNavigate(3),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],
        _AdminSectionHeader(
          title: superAdmin ? 'Platform overview' : 'Upcoming bookings',
          action: superAdmin ? 'Live data' : 'View all',
          onAction: superAdmin ? null : () => onNavigate(1),
        ),
        const SizedBox(height: 10),
        if (superAdmin)
          const _PlatformMetricGrid()
        else
          ...AdminBooking.samples
              .take(3)
              .map(
                (booking) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _CompactBookingRow(
                    booking: booking,
                    onTap: () => onOpenReceipt(booking),
                  ),
                ),
              ),
        const SizedBox(height: 18),
        if (superAdmin) ...[
          const _AdminSectionHeader(
            title: 'Recent activity',
            action: 'View all',
          ),
          const SizedBox(height: 10),
          const _RecentActivityCard(),
          const SizedBox(height: 22),
          const _AdminSectionLabel('SYSTEM MANAGEMENT'),
          const SizedBox(height: 10),
          _SuperAdminToolsGrid(onOpen: onOpenTool),
        ] else ...[
          const _AdminSectionHeader(title: 'Performance snapshot'),
          const SizedBox(height: 10),
          const _PartnerPerformanceCard(),
          const SizedBox(height: 20),
          const _AdminSectionHeader(title: 'Grounds needing attention'),
          const SizedBox(height: 10),
          _GroundAttentionRow(
            ground: AdminGround.samples[1],
            onTap: () => onOpenGround(AdminGround.samples[1]),
          ),
        ],
        const SizedBox(height: 18),
      ],
    );
  }
}

class _AdminPageScroll extends StatelessWidget {
  const _AdminPageScroll({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scrollbar(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(17, 22, 17, 28),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}

class _SuperRevenueHero extends StatelessWidget {
  const _SuperRevenueHero();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(17, 16, 17, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _adminBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Text(
                'Total Revenue',
                style: TextStyle(color: _adminMuted, fontSize: 12),
              ),
              Spacer(),
              Icon(Icons.trending_up_rounded, color: appGreen, size: 16),
              SizedBox(width: 3),
              Text(
                '12.4%',
                style: TextStyle(
                  color: appGreen,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            '\$142,850.00',
            style: TextStyle(
              color: _adminInk,
              fontSize: 27,
              letterSpacing: -0.8,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 85,
            child: CustomPaint(
              painter: _LineChartPainter(),
              size: Size.infinite,
            ),
          ),
        ],
      ),
    );
  }
}

class _PlatformMetricGrid extends StatelessWidget {
  const _PlatformMetricGrid();

  @override
  Widget build(BuildContext context) {
    const metrics = [
      (Icons.groups_outlined, 'Total Users', '8.4k', '+8.2%'),
      (Icons.verified_user_outlined, 'Active Owners', '156', '+4.1%'),
      (Icons.stadium_outlined, 'Total Facilities', '312', '+11'),
      (Icons.calendar_month_outlined, 'Active Bookings', '1,024', '+6.4%'),
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 11,
        mainAxisSpacing: 11,
        childAspectRatio: 1.7,
      ),
      itemCount: metrics.length,
      itemBuilder: (context, index) {
        final item = metrics[index];
        return Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _adminBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(item.$1, color: appGreen, size: 19),
                  const Spacer(),
                  Text(
                    item.$4,
                    style: const TextStyle(
                      color: appGreen,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                item.$2,
                style: const TextStyle(color: _adminMuted, fontSize: 10),
              ),
              Text(
                item.$3,
                style: const TextStyle(
                  color: _adminInk,
                  fontSize: 20,
                  height: 1.15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.icon,
    required this.title,
    required this.onTap,
    this.primary = false,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: primary ? appGreen : const Color(0xFFE9ECEB),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          height: 88,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: primary ? Colors.white : _adminRed, size: 24),
              const SizedBox(height: 8),
              Text(
                title,
                style: TextStyle(
                  color: primary ? Colors.white : _adminInk,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactBookingRow extends StatelessWidget {
  const _CompactBookingRow({required this.booking, required this.onTap});

  final AdminBooking booking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: _adminBorder),
          ),
          child: Row(
            children: [
              _InitialAvatar(name: booking.customer, tint: booking.tint),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      booking.customer,
                      style: const TextStyle(
                        color: _adminInk,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${booking.time} • ${booking.facility}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _adminMuted,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Color(0xFF9AA59F)),
            ],
          ),
        ),
      ),
    );
  }
}

class _PartnerPerformanceCard extends StatelessWidget {
  const _PartnerPerformanceCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _adminBorder),
      ),
      child: const Column(
        children: [
          Row(
            children: [
              _MiniMetric(
                label: 'Revenue',
                value: '\$24,450',
                change: '+12.5%',
              ),
              SizedBox(width: 10),
              _MiniMetric(label: 'Bookings', value: '1,284', change: '+8.2%'),
              SizedBox(width: 10),
              _MiniMetric(label: 'Occupancy', value: '78.4%', change: '+2.1%'),
            ],
          ),
          SizedBox(height: 17),
          SizedBox(height: 90, child: _MiniBars()),
        ],
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({
    required this.label,
    required this.value,
    required this.change,
  });

  final String label;
  final String value;
  final String change;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            style: const TextStyle(color: _adminMuted, fontSize: 9),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                color: _adminInk,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            change,
            style: const TextStyle(
              color: appGreen,
              fontSize: 8.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniBars extends StatelessWidget {
  const _MiniBars();

  @override
  Widget build(BuildContext context) {
    const values = [0.36, 0.62, 0.53, 0.78, 0.67, 0.9, 0.57];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        for (var i = 0; i < values.length; i++)
          Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Container(
                width: 11,
                height: 66 * values[i],
                decoration: BoxDecoration(
                  color: appGreen,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][i],
                style: const TextStyle(color: _adminMuted, fontSize: 8),
              ),
            ],
          ),
      ],
    );
  }
}

class _GroundAttentionRow extends StatelessWidget {
  const _GroundAttentionRow({required this.ground, required this.onTap});

  final AdminGround ground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _adminBorder),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 64,
                  height: 58,
                  child: AdminReferenceCrop(source: ground.imageSource),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ground.name,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Opening hours need review',
                      style: TextStyle(color: _adminMuted, fontSize: 10),
                    ),
                    const SizedBox(height: 5),
                    const AdminStatusBadge(
                      label: 'ACTION NEEDED',
                      color: _adminAmber,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.edit_outlined, color: appGreen, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentActivityCard extends StatelessWidget {
  const _RecentActivityCard();

  @override
  Widget build(BuildContext context) {
    const items = [
      ('JD', 'Elite Soccer Complex', 'John Doe • 10:45 AM • \$120.00', 'PAID'),
      (
        'AS',
        'Urban Padel Court',
        'Alice Smith • 09:12 AM • \$85.00',
        'PENDING',
      ),
      (
        'MK',
        'Downtown Tennis Hub',
        'Mike Ross • Yesterday • \$60.00',
        'CANCELLED',
      ),
    ];
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _adminBorder),
      ),
      child: Column(
        children: List.generate(items.length, (index) {
          final item = items[index];
          final color = item.$4 == 'CANCELLED'
              ? _adminRed
              : item.$4 == 'PENDING'
              ? _adminAmber
              : appGreen;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    _InitialAvatar(name: item.$1, tint: color),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.$2,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            item.$3,
                            style: const TextStyle(
                              color: _adminMuted,
                              fontSize: 9.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AdminStatusBadge(label: item.$4, color: color),
                  ],
                ),
              ),
              if (index != items.length - 1)
                const Divider(height: 1, indent: 56),
            ],
          );
        }),
      ),
    );
  }
}

enum SuperAdminTool {
  adminsAndRoles(
    'Admins & roles',
    'Permissions and access',
    Icons.manage_accounts_outlined,
  ),
  activityLogs(
    'Activity logs',
    'System-wide audit trail',
    Icons.receipt_long_outlined,
  ),
  systemSettings('System settings', 'Platform preferences', Icons.tune_rounded),
  securityCenter(
    'Security center',
    'Sessions and safeguards',
    Icons.security_outlined,
  );

  const SuperAdminTool(this.title, this.subtitle, this.icon);

  final String title;
  final String subtitle;
  final IconData icon;
}

class _SuperAdminToolsGrid extends StatelessWidget {
  const _SuperAdminToolsGrid({required this.onOpen});

  final ValueChanged<SuperAdminTool> onOpen;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 11,
        mainAxisSpacing: 11,
        childAspectRatio: 1.52,
      ),
      itemCount: SuperAdminTool.values.length,
      itemBuilder: (context, index) {
        final tool = SuperAdminTool.values[index];
        return Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: () => onOpen(tool),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _adminBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 35,
                        height: 35,
                        decoration: BoxDecoration(
                          color: _adminMint,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(tool.icon, color: appGreen, size: 19),
                      ),
                      const Spacer(),
                      const Icon(
                        Icons.arrow_outward_rounded,
                        color: Color(0xFF97A29C),
                        size: 17,
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    tool.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _adminInk,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    tool.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _adminMuted, fontSize: 9),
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

class AdminBooking {
  const AdminBooking({
    required this.id,
    required this.customer,
    required this.memberType,
    required this.sport,
    required this.facility,
    required this.date,
    required this.time,
    required this.amount,
    required this.status,
    required this.tint,
    this.note = 'Customer requested standard facility access.',
    this.backendId,
  });

  final String id;
  final String customer;
  final String memberType;
  final String sport;
  final String facility;
  final String date;
  final String time;
  final double amount;
  final AdminBookingStatus status;
  final Color tint;
  final String note;
  final String? backendId;

  factory AdminBooking.fromBackend(BookingRecord booking) => AdminBooking(
    id: booking.reference,
    backendId: booking.id,
    customer: booking.customerName,
    memberType: 'Athletic Commons customer',
    sport: booking.sport,
    facility: booking.resourceName,
    date:
        '${booking.startsAt.year}-${booking.startsAt.month.toString().padLeft(2, '0')}-${booking.startsAt.day.toString().padLeft(2, '0')}',
    time:
        '${booking.startsAt.hour.toString().padLeft(2, '0')}:${booking.startsAt.minute.toString().padLeft(2, '0')} – ${booking.endsAt.hour.toString().padLeft(2, '0')}:${booking.endsAt.minute.toString().padLeft(2, '0')}',
    amount: booking.amount,
    status: switch (booking.status) {
      BookingStatus.completed => AdminBookingStatus.completed,
      BookingStatus.cancelled ||
      BookingStatus.rejected => AdminBookingStatus.cancelled,
      _ => AdminBookingStatus.upcoming,
    },
    tint: const Color(0xFF4B9F8D),
    note: booking.notes ?? 'No customer note was provided.',
  );

  static const samples = [
    AdminBooking(
      id: '#88219',
      customer: 'James Sullivan',
      memberType: 'Individual Member',
      sport: '5-a-side Football',
      facility: 'Pitch 4 (Outdoor Turf)',
      date: 'Oct 24, 2026',
      time: '18:00 – 19:00',
      amount: 45,
      status: AdminBookingStatus.upcoming,
      tint: Color(0xFF6C83B7),
      note: 'Floodlights requested. Equipment is available at reception.',
    ),
    AdminBooking(
      id: '#88224',
      customer: 'Sarah Chen',
      memberType: 'Corporate Partner',
      sport: 'Tennis (Singles)',
      facility: 'Court 2 (Indoor)',
      date: 'Oct 24, 2026',
      time: '19:30 – 21:00',
      amount: 120,
      status: AdminBookingStatus.upcoming,
      tint: Color(0xFF4B9F8D),
      note: 'Corporate guest list has been verified.',
    ),
    AdminBooking(
      id: '#88231',
      customer: 'Michael O’Connor',
      memberType: 'Guest User',
      sport: 'Basketball',
      facility: 'Main Sports Hall',
      date: 'Oct 25, 2026',
      time: '08:00 – 09:00',
      amount: 35,
      status: AdminBookingStatus.upcoming,
      tint: Color(0xFFB0736B),
    ),
    AdminBooking(
      id: '#88192',
      customer: 'Marcus Rivera',
      memberType: 'Premium Member',
      sport: 'Tennis',
      facility: 'Court 4',
      date: 'Oct 12, 2026',
      time: '10:00 – 11:30',
      amount: 45,
      status: AdminBookingStatus.completed,
      tint: Color(0xFF567C8C),
      note: 'Session completed and access pass returned.',
    ),
    AdminBooking(
      id: '#88188',
      customer: 'David Chen',
      memberType: 'Individual Member',
      sport: 'Basketball',
      facility: 'Court B',
      date: 'Oct 10, 2026',
      time: '14:00 – 15:00',
      amount: 35,
      status: AdminBookingStatus.completed,
      tint: Color(0xFFA47356),
    ),
    AdminBooking(
      id: '#88241',
      customer: 'Elena Martinez',
      memberType: 'Corporate Team',
      sport: 'Padel Tennis',
      facility: 'Court 1 (Glass Panelled)',
      date: 'Oct 25, 2026',
      time: '08:00 – 09:30',
      amount: 89,
      status: AdminBookingStatus.cancelled,
      tint: Color(0xFF7B69AF),
      note: 'Cancelled for maintenance. Refund is pending approval.',
    ),
  ];
}

enum AdminBookingStatus { upcoming, completed, cancelled }

extension AdminBookingStatusPresentation on AdminBookingStatus {
  String get label => switch (this) {
    AdminBookingStatus.upcoming => 'UPCOMING',
    AdminBookingStatus.completed => 'COMPLETED',
    AdminBookingStatus.cancelled => 'CANCELLED',
  };

  Color get color => switch (this) {
    AdminBookingStatus.upcoming => appGreen,
    AdminBookingStatus.completed => const Color(0xFF637069),
    AdminBookingStatus.cancelled => _adminRed,
  };
}

class _AdminBookingsScreen extends StatefulWidget {
  const _AdminBookingsScreen({required this.role, required this.onOpenReceipt});

  final AppRole role;
  final ValueChanged<AdminBooking> onOpenReceipt;

  @override
  State<_AdminBookingsScreen> createState() => _AdminBookingsScreenState();
}

class _AdminBookingsScreenState extends State<_AdminBookingsScreen> {
  final _searchController = TextEditingController();
  var _selectedStatus = AdminBookingStatus.upcoming;
  List<AdminBooking>? _backendBookings;
  Object? _loadError;
  var _loaded = false;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_refresh);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    if (AppScope.of(context).isProduction) _loadBookings();
  }

  Future<void> _loadBookings() async {
    try {
      final bookings = await AppScope.of(context).getManagedBookings();
      if (mounted) {
        setState(() {
          _backendBookings = bookings.map(AdminBooking.fromBackend).toList();
          _loadError = null;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _loadError = error);
    }
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _searchController
      ..removeListener(_refresh)
      ..dispose();
    super.dispose();
  }

  List<AdminBooking> get _filtered {
    final query = _searchController.text.trim().toLowerCase();
    final source = AppScope.of(context).isProduction
        ? (_backendBookings ?? const <AdminBooking>[])
        : AdminBooking.samples;
    return source.where((booking) {
      final matchesStatus = booking.status == _selectedStatus;
      final matchesQuery =
          query.isEmpty ||
          booking.customer.toLowerCase().contains(query) ||
          booking.facility.toLowerCase().contains(query) ||
          booking.id.toLowerCase().contains(query);
      return matchesStatus && matchesQuery;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (!RolePermissions.canManageBookings(widget.role)) {
      return const AccessDeniedScreen(feature: 'Booking management');
    }
    if (AppScope.of(context).isProduction && _backendBookings == null) {
      if (_loadError != null) {
        return _AdminLoadError(error: _loadError!, onRetry: _loadBookings);
      }
      return const Center(child: CircularProgressIndicator());
    }
    final superAdmin = widget.role == AppRole.superAdmin;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(17, 20, 17, 12),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    superAdmin ? 'Large Bookings' : 'Manage Bookings',
                    style: const TextStyle(
                      color: _adminInk,
                      fontSize: 24,
                      letterSpacing: -0.7,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _AdminSegmentedTabs(
                    labels: const ['Upcoming', 'Completed', 'Cancelled'],
                    selectedIndex: _selectedStatus.index,
                    onSelected: (index) => setState(
                      () => _selectedStatus = AdminBookingStatus.values[index],
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: superAdmin
                          ? 'Search customer or pitch...'
                          : 'Search player, court, or booking ID...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              tooltip: 'Clear search',
                              onPressed: _searchController.clear,
                              icon: const Icon(Icons.close_rounded),
                            )
                          : const Icon(Icons.tune_rounded),
                    ),
                  ),
                  const SizedBox(height: 11),
                  Row(
                    children: [
                      const Icon(Icons.filter_list_rounded, size: 17),
                      const SizedBox(width: 6),
                      Text(
                        '${_filtered.length} ${superAdmin ? 'high-value ' : ''}bookings',
                        style: const TextStyle(
                          color: _adminMuted,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const Spacer(),
                      const Text(
                        'Date Desc',
                        style: TextStyle(
                          color: appGreen,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: _filtered.isEmpty
              ? const _AdminEmptyState(
                  icon: Icons.event_busy_outlined,
                  title: 'No matching bookings',
                  message: 'Try another status or search term.',
                )
              : ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(17, 2, 17, 24),
                  itemCount: _filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 11),
                  itemBuilder: (context, index) {
                    final booking = _filtered[index];
                    return Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 620),
                        child: _AdminBookingCard(
                          booking: booking,
                          superAdmin: superAdmin,
                          onTap: () => widget.onOpenReceipt(booking),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _AdminBookingCard extends StatelessWidget {
  const _AdminBookingCard({
    required this.booking,
    required this.superAdmin,
    required this.onTap,
  });

  final AdminBooking booking;
  final bool superAdmin;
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
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: _adminBorder),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A0B241D),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AdminStatusBadge(
                    label: booking.status.label,
                    color: booking.status.color,
                  ),
                  const Spacer(),
                  Text(
                    booking.id,
                    style: const TextStyle(
                      color: _adminMuted,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _InitialAvatar(name: booking.customer, tint: booking.tint),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          booking.customer,
                          style: const TextStyle(
                            color: _adminInk,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          booking.memberType,
                          style: const TextStyle(
                            color: _adminMuted,
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFF9CA7A1),
                  ),
                ],
              ),
              const SizedBox(height: 13),
              const Divider(height: 1),
              const SizedBox(height: 12),
              _AdminDetailRow(
                icon: Icons.sports_soccer_outlined,
                label: 'SPORT',
                value: booking.sport,
              ),
              const SizedBox(height: 9),
              _AdminDetailRow(
                icon: Icons.stadium_outlined,
                label: 'FACILITY',
                value: booking.facility,
              ),
              const SizedBox(height: 9),
              _AdminDetailRow(
                icon: Icons.calendar_month_outlined,
                label: 'SCHEDULE',
                value: '${booking.date} • ${booking.time}',
              ),
              if (superAdmin) ...[
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 10),
                const Text(
                  'TOTAL AMOUNT',
                  style: TextStyle(
                    color: _adminMuted,
                    fontSize: 8.5,
                    letterSpacing: 0.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '\$${booking.amount.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: appGreen,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminDetailRow extends StatelessWidget {
  const _AdminDetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: appGreen, size: 18),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: _adminMuted,
                  fontSize: 8,
                  letterSpacing: 0.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  color: Color(0xFF37423D),
                  fontSize: 10.5,
                  height: 1.35,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class AdminReceiptScreen extends StatelessWidget {
  const AdminReceiptScreen({
    super.key,
    required this.booking,
    required this.role,
  });

  final AdminBooking booking;
  final AppRole role;

  @override
  Widget build(BuildContext context) {
    if (!RolePermissions.canManageBookings(role)) {
      return const AccessDeniedScreen(feature: 'Booking receipt');
    }
    final paid = booking.status != AdminBookingStatus.cancelled;
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8F7FF),
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Receipt',
          style: TextStyle(
            color: appGreen,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 17),
            child: Icon(Icons.language_rounded, color: appGreen, size: 20),
          ),
        ],
      ),
      body: _ReceiptBody(
        booking: booking,
        paid: paid,
        onAction: (message) => ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message))),
      ),
    );
  }
}

class _ReceiptBody extends StatelessWidget {
  const _ReceiptBody({
    required this.booking,
    required this.paid,
    required this.onAction,
  });

  final AdminBooking booking;
  final bool paid;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final serviceFee = booking.amount >= 100 ? 5.0 : 2.5;
    final tax = booking.amount >= 100 ? 5.0 : 2.5;
    final base = booking.amount - serviceFee - tax;
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(17, 14, 17, 28),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 23),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: _adminBorder),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 57,
                        height: 57,
                        decoration: BoxDecoration(
                          color: paid ? appGreen : _adminRed,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: (paid ? appGreen : _adminRed).withValues(
                                alpha: 0.18,
                              ),
                              blurRadius: 18,
                            ),
                          ],
                        ),
                        child: Icon(
                          paid ? Icons.check_rounded : Icons.close_rounded,
                          color: Colors.white,
                          size: 31,
                        ),
                      ),
                      const SizedBox(height: 9),
                      AdminStatusBadge(
                        label: paid ? 'PAID' : 'REFUND PENDING',
                        color: paid ? const Color(0xFF1DB879) : _adminRed,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '\$${booking.amount.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: appGreen,
                          fontSize: 27,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        paid ? 'Transaction Successful' : 'Cancellation record',
                        style: const TextStyle(
                          color: _adminMuted,
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 19),
                const _ReceiptSectionTitle(
                  icon: Icons.receipt_long_outlined,
                  title: 'Booking Summary',
                ),
                const SizedBox(height: 9),
                _ReceiptSectionCard(
                  children: [
                    _ReceiptValue(label: 'FACILITY', value: booking.facility),
                    const SizedBox(height: 5),
                    Text(
                      booking.sport,
                      style: const TextStyle(
                        color: _adminMuted,
                        fontSize: 10.5,
                      ),
                    ),
                    const SizedBox(height: 13),
                    _ReceiptValue(label: 'BOOKING ID', value: booking.id),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _ReceiptIconValue(
                            icon: Icons.calendar_month_outlined,
                            label: 'DATE',
                            value: booking.date,
                          ),
                        ),
                        Container(width: 1, height: 42, color: _adminBorder),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _ReceiptIconValue(
                            icon: Icons.schedule_rounded,
                            label: 'TIME',
                            value: booking.time,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 19),
                const _ReceiptSectionTitle(
                  icon: Icons.payments_outlined,
                  title: 'Payment Details',
                ),
                const SizedBox(height: 9),
                _ReceiptSectionCard(
                  children: [
                    _PriceLine(
                      label: 'Base Rate',
                      value: '\$${base.toStringAsFixed(2)}',
                    ),
                    const SizedBox(height: 9),
                    _PriceLine(
                      label: 'Service Fee',
                      value: '\$${serviceFee.toStringAsFixed(2)}',
                    ),
                    const SizedBox(height: 9),
                    _PriceLine(
                      label: 'Taxes & VAT',
                      value: '\$${tax.toStringAsFixed(2)}',
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(height: 1),
                    ),
                    _PriceLine(
                      label: 'Total Amount',
                      value: '\$${booking.amount.toStringAsFixed(2)}',
                      strong: true,
                    ),
                    const SizedBox(height: 13),
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF1FF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.account_balance_outlined, color: appGreen),
                          SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'PAYMENT METHOD',
                                  style: TextStyle(
                                    color: _adminMuted,
                                    fontSize: 8,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  'Bank of Bhutan',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '•••• 4492',
                            style: TextStyle(color: _adminMuted, fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 19),
                const _ReceiptSectionTitle(
                  icon: Icons.gavel_outlined,
                  title: 'Ground Rules & Policy',
                ),
                const SizedBox(height: 9),
                const _PolicyCard(),
                const SizedBox(height: 20),
                SizedBox(
                  height: 50,
                  child: FilledButton.icon(
                    onPressed: () => onAction('Receipt prepared for download.'),
                    icon: const Icon(Icons.download_rounded, size: 19),
                    label: const Text('Download PDF'),
                  ),
                ),
                const SizedBox(height: 9),
                SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: () => onAction('Receipt share options opened.'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFE2E5FF),
                      foregroundColor: _adminInk,
                    ),
                    icon: const Icon(Icons.share_outlined, size: 18),
                    label: const Text('Share Receipt'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ReceiptSectionTitle extends StatelessWidget {
  const _ReceiptSectionTitle({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: appGreen, size: 18),
        const SizedBox(width: 7),
        Text(
          title,
          style: const TextStyle(
            color: Color(0xFF14694F),
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _ReceiptSectionCard extends StatelessWidget {
  const _ReceiptSectionCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _adminBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }
}

class _ReceiptValue extends StatelessWidget {
  const _ReceiptValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: _adminMuted,
            fontSize: 8,
            letterSpacing: 0.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: _adminInk,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _ReceiptIconValue extends StatelessWidget {
  const _ReceiptIconValue({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: appGreen, size: 19),
        const SizedBox(width: 7),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: _adminMuted,
                  fontSize: 8,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                value,
                maxLines: 2,
                style: const TextStyle(
                  color: _adminInk,
                  fontSize: 10.5,
                  height: 1.35,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PriceLine extends StatelessWidget {
  const _PriceLine({
    required this.label,
    required this.value,
    this.strong = false,
  });

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: strong ? _adminInk : _adminMuted,
              fontSize: strong ? 12.5 : 10.5,
              fontWeight: strong ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: strong ? appGreen : _adminInk,
            fontSize: strong ? 17 : 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _PolicyCard extends StatelessWidget {
  const _PolicyCard();

  @override
  Widget build(BuildContext context) {
    const rules = [
      'Please arrive 10 minutes before your scheduled slot.',
      'Proper athletic footwear is mandatory for this court type.',
      'Cancellations must be made 24 hours in advance for a full refund.',
      'Water and medical kits are available at the main reception.',
    ];
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEFF3),
        borderRadius: BorderRadius.circular(11),
        border: const Border(left: BorderSide(color: _adminRed, width: 3)),
      ),
      child: Column(
        children: rules
            .map(
              (rule) => Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 5),
                      child: Icon(Icons.circle, size: 5, color: _adminRed),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        rule,
                        style: const TextStyle(
                          color: Color(0xFF6B4A51),
                          fontSize: 9.5,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class AdminGround {
  const AdminGround({
    required this.name,
    required this.sport,
    required this.location,
    required this.price,
    required this.rating,
    required this.status,
    required this.imageSource,
    required this.bookings,
    required this.revenue,
    this.id,
    this.resourceId,
    this.serviceId,
    this.description = '',
  });

  final String name;
  final String sport;
  final String location;
  final double price;
  final double rating;
  final GroundStatus status;
  final Rect imageSource;
  final String bookings;
  final String revenue;
  final String? id;
  final String? resourceId;
  final String? serviceId;
  final String description;

  factory AdminGround.fromBackend(VenueRecord venue) => AdminGround(
    id: venue.id,
    resourceId: venue.resourceId,
    serviceId: venue.serviceId,
    name: venue.name,
    sport: venue.sport,
    location: venue.location,
    price: venue.price,
    rating: venue.rating,
    status: switch (venue.status) {
      'maintenance' => GroundStatus.maintenance,
      'offline' => GroundStatus.offline,
      'draft' => GroundStatus.draft,
      _ => GroundStatus.active,
    },
    imageSource: const Rect.fromLTWH(99, 382, 260, 195),
    bookings: '—',
    revenue: '—',
    description: venue.description,
  );

  static const newGround = AdminGround(
    name: 'New Athletic Ground',
    sport: 'Football',
    location: 'Add a location',
    price: 45,
    rating: 0,
    status: GroundStatus.draft,
    imageSource: Rect.fromLTWH(99, 382, 260, 195),
    bookings: '0',
    revenue: '\$0',
  );

  static const samples = [
    AdminGround(
      name: 'The Emerald Arena',
      sport: 'Football',
      location: 'Canary Wharf, London',
      price: 120,
      rating: 4.9,
      status: GroundStatus.active,
      imageSource: Rect.fromLTWH(99, 382, 260, 195),
      bookings: '1,248',
      revenue: '\$14,250',
    ),
    AdminGround(
      name: 'Grand Slam Court',
      sport: 'Tennis',
      location: 'Olympic District',
      price: 45,
      rating: 4.8,
      status: GroundStatus.active,
      imageSource: Rect.fromLTWH(375, 382, 82, 195),
      bookings: '842',
      revenue: '\$9,120',
    ),
    AdminGround(
      name: 'Athletic Commons Elite Gym',
      sport: 'Gym',
      location: 'Central Plaza',
      price: 49,
      rating: 4.9,
      status: GroundStatus.maintenance,
      imageSource: Rect.fromLTWH(315, 739, 142, 200),
      bookings: '2,105',
      revenue: '\$22,400',
    ),
    AdminGround(
      name: 'The Sterling Hoops',
      sport: 'Basketball',
      location: 'Chelsea, London',
      price: 55,
      rating: 4.7,
      status: GroundStatus.active,
      imageSource: Rect.fromLTWH(99, 739, 200, 200),
      bookings: '731',
      revenue: '\$7,860',
    ),
    AdminGround(
      name: 'The Padel Hub',
      sport: 'Padel',
      location: 'Greenwich, London',
      price: 35,
      rating: 4.6,
      status: GroundStatus.offline,
      imageSource: Rect.fromLTWH(99, 1082, 160, 186),
      bookings: '0',
      revenue: '\$0',
    ),
  ];
}

enum GroundStatus { active, maintenance, offline, draft }

extension GroundStatusPresentation on GroundStatus {
  String get label => switch (this) {
    GroundStatus.active => 'ACTIVE',
    GroundStatus.maintenance => 'MAINTENANCE',
    GroundStatus.offline => 'OFFLINE',
    GroundStatus.draft => 'DRAFT',
  };

  Color get color => switch (this) {
    GroundStatus.active => const Color(0xFF0AAE72),
    GroundStatus.maintenance => _adminAmber,
    GroundStatus.offline => _adminRed,
    GroundStatus.draft => const Color(0xFF6D7982),
  };
}

class _AdminGroundsScreen extends StatefulWidget {
  const _AdminGroundsScreen({required this.role, required this.onOpenGround});

  final AppRole role;
  final ValueChanged<AdminGround> onOpenGround;

  @override
  State<_AdminGroundsScreen> createState() => _AdminGroundsScreenState();
}

class _AdminGroundsScreenState extends State<_AdminGroundsScreen> {
  final _searchController = TextEditingController();
  var _category = 'All';
  List<AdminGround>? _backendGrounds;
  Object? _loadError;
  var _loaded = false;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_refresh);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    if (AppScope.of(context).isProduction) _loadGrounds();
  }

  Future<void> _loadGrounds() async {
    try {
      final grounds = await AppScope.of(context).getManagedVenues();
      if (mounted) {
        setState(() {
          _backendGrounds = grounds.map(AdminGround.fromBackend).toList();
          _loadError = null;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _loadError = error);
    }
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _searchController
      ..removeListener(_refresh)
      ..dispose();
    super.dispose();
  }

  List<AdminGround> get _filtered {
    final query = _searchController.text.trim().toLowerCase();
    final source = AppScope.of(context).isProduction
        ? (_backendGrounds ?? const <AdminGround>[])
        : AdminGround.samples;
    return source.where((ground) {
      final categoryMatch = _category == 'All' || ground.sport == _category;
      final queryMatch =
          query.isEmpty ||
          ground.name.toLowerCase().contains(query) ||
          ground.sport.toLowerCase().contains(query) ||
          ground.location.toLowerCase().contains(query);
      return categoryMatch && queryMatch;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (!RolePermissions.canManageGrounds(widget.role)) {
      return const AccessDeniedScreen(feature: 'Ground management');
    }
    if (AppScope.of(context).isProduction && _backendGrounds == null) {
      if (_loadError != null) {
        return _AdminLoadError(error: _loadError!, onRetry: _loadGrounds);
      }
      return const Center(child: CircularProgressIndicator());
    }
    final superAdmin = widget.role == AppRole.superAdmin;
    const categories = ['All', 'Football', 'Tennis', 'Basketball', 'Gym'];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(17, 20, 17, 10),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    superAdmin ? 'Platform Grounds' : 'Grounds Management',
                    style: const TextStyle(
                      color: _adminInk,
                      fontSize: 24,
                      letterSpacing: -0.7,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    superAdmin
                        ? 'Review availability, ownership, and platform status.'
                        : 'Manage your existing portfolio or add new facilities.',
                    style: const TextStyle(
                      color: _adminMuted,
                      fontSize: 11.5,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search by name, sport, or location...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              tooltip: 'Clear search',
                              onPressed: _searchController.clear,
                              icon: const Icon(Icons.close_rounded),
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 11),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: categories.map((category) {
                        final selected = _category == category;
                        return Padding(
                          padding: const EdgeInsets.only(right: 7),
                          child: ChoiceChip(
                            label: Text(category),
                            selected: selected,
                            onSelected: (_) =>
                                setState(() => _category = category),
                            selectedColor: appGreen,
                            labelStyle: TextStyle(
                              color: selected ? Colors.white : _adminMuted,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                            ),
                            side: const BorderSide(color: _adminBorder),
                            showCheckmark: false,
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: _filtered.isEmpty
              ? const _AdminEmptyState(
                  icon: Icons.stadium_outlined,
                  title: 'No grounds found',
                  message: 'Adjust the sport or search phrase.',
                )
              : ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(17, 3, 17, 100),
                  itemCount: _filtered.length + (superAdmin ? 0 : 1),
                  separatorBuilder: (_, _) => const SizedBox(height: 13),
                  itemBuilder: (context, index) {
                    if (!superAdmin && index == _filtered.length) {
                      return Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 620),
                          child: _AddGroundCard(
                            onTap: () =>
                                widget.onOpenGround(AdminGround.newGround),
                          ),
                        ),
                      );
                    }
                    final ground = _filtered[index];
                    return Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 620),
                        child: _AdminGroundCard(
                          ground: ground,
                          superAdmin: superAdmin,
                          onTap: () => widget.onOpenGround(ground),
                        ),
                      ),
                    );
                  },
                ),
        ),
        if (!superAdmin)
          Align(
            alignment: Alignment.bottomRight,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(0, 0, 17, 12),
              child: FloatingActionButton.extended(
                heroTag: 'add-ground',
                backgroundColor: appGreen,
                foregroundColor: Colors.white,
                onPressed: () => widget.onOpenGround(AdminGround.newGround),
                icon: const Icon(Icons.add_location_alt_outlined),
                label: const Text('Add New'),
              ),
            ),
          ),
      ],
    );
  }
}

class _AdminGroundCard extends StatelessWidget {
  const _AdminGroundCard({
    required this.ground,
    required this.superAdmin,
    required this.onTap,
  });

  final AdminGround ground;
  final bool superAdmin;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: _adminBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 160,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AdminReferenceCrop(source: ground.imageSource),
                    Positioned(
                      top: 12,
                      left: 12,
                      child: AdminStatusBadge(
                        label: ground.status.label,
                        color: ground.status.color,
                      ),
                    ),
                    Positioned(
                      right: 12,
                      top: 12,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.edit_outlined,
                          color: appGreen,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 13, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            ground.name,
                            style: const TextStyle(
                              color: _adminInk,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.star_rounded,
                          color: Color(0xFFFFAD13),
                          size: 17,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          ground.rating.toStringAsFixed(1),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          color: _adminMuted,
                          size: 15,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            '${ground.sport} • ${ground.location}',
                            style: const TextStyle(
                              color: _adminMuted,
                              fontSize: 10.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 13),
                    if (superAdmin)
                      Row(
                        children: [
                          Expanded(
                            child: _GroundMetric(
                              label: 'TOTAL BOOKINGS',
                              value: ground.bookings,
                            ),
                          ),
                          Expanded(
                            child: _GroundMetric(
                              label: 'REVENUE (MTD)',
                              value: ground.revenue,
                              green: true,
                            ),
                          ),
                        ],
                      )
                    else
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '\$${ground.price.toStringAsFixed(0)}',
                              style: const TextStyle(
                                color: _adminInk,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const TextSpan(
                              text: ' / hour',
                              style: TextStyle(
                                color: _adminMuted,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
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

class _GroundMetric extends StatelessWidget {
  const _GroundMetric({
    required this.label,
    required this.value,
    this.green = false,
  });

  final String label;
  final String value;
  final bool green;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: _adminMuted,
            fontSize: 8,
            letterSpacing: 0.3,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: green ? appGreen : _adminInk,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _AddGroundCard extends StatelessWidget {
  const _AddGroundCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          height: 125,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
              color: const Color(0xFFB9D1C7),
              style: BorderStyle.solid,
            ),
          ),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_circle_outline_rounded, color: appGreen, size: 30),
              SizedBox(height: 7),
              Text(
                'Expand Portfolio',
                style: TextStyle(
                  color: _adminInk,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                'List a new sports facility',
                style: TextStyle(color: _adminMuted, fontSize: 10),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class GroundEditorScreen extends StatefulWidget {
  const GroundEditorScreen({
    super.key,
    required this.ground,
    required this.role,
  });

  final AdminGround ground;
  final AppRole role;

  @override
  State<GroundEditorScreen> createState() => _GroundEditorScreenState();
}

class _GroundEditorScreenState extends State<GroundEditorScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _locationController;
  late final TextEditingController _priceController;
  late var _status = widget.ground.status;
  var _floodlights = true;
  var _lockerRooms = true;
  var _parking = false;
  var _showers = false;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.ground.name);
    _descriptionController = TextEditingController(
      text: widget.ground.description.isNotEmpty
          ? widget.ground.description
          : 'A premium ${widget.ground.sport.toLowerCase()} facility with professional-grade equipment, accessible changing rooms, and a welcoming member experience.',
    );
    _locationController = TextEditingController(text: widget.ground.location);
    _priceController = TextEditingController(
      text: widget.ground.price.toStringAsFixed(0),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final backend = AppScope.of(context);
      if (backend.isProduction) {
        final price = double.tryParse(_priceController.text.trim());
        if (price == null || price < 0) {
          throw const BackendException('Enter a valid non-negative price.');
        }
        await backend.saveVenue(
          VenueRecord(
            id: widget.ground.id ?? '',
            resourceId: widget.ground.resourceId ?? '',
            serviceId: widget.ground.serviceId ?? '',
            slug: '',
            name: _nameController.text.trim(),
            sport: widget.ground.sport,
            location: _locationController.text.trim(),
            timezone: 'Asia/Thimphu',
            currency: 'BTN',
            price: price,
            rating: widget.ground.rating,
            status: _status.name,
            description: _descriptionController.text.trim(),
          ),
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ground profile saved successfully.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _dangerAction(String action) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded, color: _adminRed),
        title: Text('$action facility?'),
        content: Text(
          'This is a protected administrative action. Confirm that you want to $action this facility.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: _adminRed),
            child: Text(action),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$action request recorded for review.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!RolePermissions.canManageGrounds(widget.role)) {
      return const AccessDeniedScreen(feature: 'Ground editor');
    }
    final superAdmin = widget.role == AppRole.superAdmin;
    return Scaffold(
      backgroundColor: appCanvas,
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8FAFB),
        surfaceTintColor: Colors.transparent,
        title: Text(
          widget.ground == AdminGround.newGround
              ? 'Add Ground'
              : 'Edit Ground Profile',
          style: const TextStyle(
            color: appGreen,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 13),
            child: AdminStatusBadge(label: _status.label, color: _status.color),
          ),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(17, 12, 17, 28),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _AdminSectionHeader(
                    title: 'Gallery',
                    action: 'Add Photo',
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: SizedBox(
                      height: 190,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          AdminReferenceCrop(source: widget.ground.imageSource),
                          Positioned(
                            right: 12,
                            top: 12,
                            child: Material(
                              color: Colors.white,
                              shape: const CircleBorder(),
                              child: IconButton(
                                tooltip: 'Edit cover photo',
                                onPressed: () =>
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Photo picker opened for the cover image.',
                                        ),
                                      ),
                                    ),
                                icon: const Icon(
                                  Icons.edit_outlined,
                                  color: appGreen,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _AdminFormCard(
                    title: 'Basic Information',
                    icon: Icons.info_outline_rounded,
                    children: [
                      _AdminLabeledField(
                        label: 'Ground Name',
                        controller: _nameController,
                      ),
                      const SizedBox(height: 13),
                      _AdminLabeledField(
                        label: 'Description',
                        controller: _descriptionController,
                        maxLines: 4,
                      ),
                      const SizedBox(height: 13),
                      _AdminLabeledField(
                        label: 'Location Label',
                        controller: _locationController,
                        prefixIcon: Icons.location_on_outlined,
                      ),
                    ],
                  ),
                  const SizedBox(height: 13),
                  _AdminFormCard(
                    title: 'Pricing & Hours',
                    icon: Icons.schedule_outlined,
                    children: [
                      _AdminLabeledField(
                        label: 'Hourly Rate (\$)',
                        controller: _priceController,
                        keyboardType: TextInputType.number,
                        prefixText: '\$ ',
                      ),
                      const SizedBox(height: 13),
                      const Row(
                        children: [
                          Expanded(
                            child: _StaticFormField(
                              label: 'Start Time',
                              value: '06:00 AM',
                            ),
                          ),
                          SizedBox(width: 11),
                          Expanded(
                            child: _StaticFormField(
                              label: 'End Time',
                              value: '11:00 PM',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 13),
                  _AdminFormCard(
                    title: 'Amenities',
                    icon: Icons.check_circle_outline_rounded,
                    children: [
                      _AmenitySwitch(
                        icon: Icons.lightbulb_outline_rounded,
                        label: 'Floodlights',
                        value: _floodlights,
                        onChanged: (value) =>
                            setState(() => _floodlights = value),
                      ),
                      _AmenitySwitch(
                        icon: Icons.meeting_room_outlined,
                        label: 'Locker Rooms',
                        value: _lockerRooms,
                        onChanged: (value) =>
                            setState(() => _lockerRooms = value),
                      ),
                      _AmenitySwitch(
                        icon: Icons.local_parking_outlined,
                        label: 'Parking',
                        value: _parking,
                        onChanged: (value) => setState(() => _parking = value),
                      ),
                      _AmenitySwitch(
                        icon: Icons.shower_outlined,
                        label: 'Showers',
                        value: _showers,
                        onChanged: (value) => setState(() => _showers = value),
                      ),
                    ],
                  ),
                  if (superAdmin) ...[
                    const SizedBox(height: 13),
                    _AdminFormCard(
                      title: 'Administrative Configuration',
                      icon: Icons.admin_panel_settings_outlined,
                      children: [
                        const Text(
                          'Publication Status',
                          style: TextStyle(
                            color: _adminMuted,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 7),
                        _AdminSegmentedTabs(
                          labels: const ['Active', 'Maintenance', 'Offline'],
                          selectedIndex: switch (_status) {
                            GroundStatus.active || GroundStatus.draft => 0,
                            GroundStatus.maintenance => 1,
                            GroundStatus.offline => 2,
                          },
                          onSelected: (index) => setState(
                            () => _status = [
                              GroundStatus.active,
                              GroundStatus.maintenance,
                              GroundStatus.offline,
                            ][index],
                          ),
                        ),
                        const SizedBox(height: 17),
                        Container(
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F6F5),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Row(
                            children: [
                              _InitialAvatar(
                                name: 'Marcus Sterling',
                                tint: appGreen,
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Marcus Sterling',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      'Venue owner since 2021',
                                      style: TextStyle(
                                        color: _adminMuted,
                                        fontSize: 9,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(Icons.mail_outline_rounded, color: appGreen),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 13),
                    Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3F3),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: const Color(0xFFF2C4C4)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Danger Zone',
                            style: TextStyle(
                              color: _adminRed,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'These actions are protected and affect venue accessibility immediately.',
                            style: TextStyle(
                              color: Color(0xFF9B4A4A),
                              fontSize: 10,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 14),
                          FilledButton.icon(
                            onPressed: () => _dangerAction('Disable'),
                            style: FilledButton.styleFrom(
                              backgroundColor: _adminRed,
                            ),
                            icon: const Icon(Icons.block_rounded),
                            label: const Text('Disable Facility'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _dangerAction('Remove'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _adminRed,
                              side: const BorderSide(color: _adminRed),
                            ),
                            icon: const Icon(Icons.delete_outline_rounded),
                            label: const Text('Remove from Platform'),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 52,
                    child: FilledButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: _saving
                          ? const SizedBox(
                              width: 19,
                              height: 19,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_outlined),
                      label: Text(_saving ? 'Saving...' : 'Save Changes'),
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

class _AdminFormCard extends StatelessWidget {
  const _AdminFormCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _adminBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: appGreen, size: 19),
              const SizedBox(width: 7),
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFF2D3934),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          ...children,
        ],
      ),
    );
  }
}

class _AdminLabeledField extends StatelessWidget {
  const _AdminLabeledField({
    required this.label,
    required this.controller,
    this.maxLines = 1,
    this.prefixIcon,
    this.prefixText,
    this.keyboardType,
  });

  final String label;
  final TextEditingController controller;
  final int maxLines;
  final IconData? prefixIcon;
  final String? prefixText;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: _adminMuted,
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            prefixIcon: prefixIcon == null ? null : Icon(prefixIcon, size: 19),
            prefixText: prefixText,
          ),
        ),
      ],
    );
  }
}

class _StaticFormField extends StatelessWidget {
  const _StaticFormField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: _adminMuted,
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          height: 49,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 13),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: const Color(0xFFDDE4E0)),
          ),
          child: Text(
            value,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }
}

class _AmenitySwitch extends StatelessWidget {
  const _AmenitySwitch({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: _adminMint,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: appGreen, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 11.5))),
          Switch.adaptive(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _PerformanceReportsScreen extends StatefulWidget {
  const _PerformanceReportsScreen();

  @override
  State<_PerformanceReportsScreen> createState() =>
      _PerformanceReportsScreenState();
}

class _PerformanceReportsScreenState extends State<_PerformanceReportsScreen> {
  var _period = 0;

  @override
  Widget build(BuildContext context) {
    const periods = ['Last 7 Days', 'Monthly', 'Yearly', 'Custom'];
    return _AdminPageScroll(
      children: [
        const Text(
          'Performance Reports',
          style: TextStyle(
            color: _adminInk,
            fontSize: 24,
            letterSpacing: -0.7,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(periods.length, (index) {
              final selected = index == _period;
              return Padding(
                padding: const EdgeInsets.only(right: 7),
                child: ChoiceChip(
                  label: Text(periods[index]),
                  selected: selected,
                  onSelected: (_) => setState(() => _period = index),
                  selectedColor: appGreen,
                  showCheckmark: false,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : _adminMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                  side: const BorderSide(color: _adminBorder),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Performance report exported.')),
            ),
            icon: const Icon(Icons.download_rounded, size: 17),
            label: const Text('Export Report'),
          ),
        ),
        const SizedBox(height: 16),
        const _ReportMetricCard(
          icon: Icons.payments_outlined,
          label: 'Total Revenue',
          value: '\$24,450.00',
          comparison: 'vs. \$21,733 last period',
          change: '+12.5%',
        ),
        const SizedBox(height: 11),
        const _ReportMetricCard(
          icon: Icons.event_available_outlined,
          label: 'Total Bookings',
          value: '1,284',
          comparison: 'vs. 1,186 last period',
          change: '+8.2%',
        ),
        const SizedBox(height: 11),
        const _ReportMetricCard(
          icon: Icons.groups_outlined,
          label: 'Occupancy Rate',
          value: '78.4%',
          comparison: 'Peak hours: 5 PM – 9 PM',
          change: '+2.1%',
        ),
        const SizedBox(height: 13),
        const _ReportChartCard(),
        const SizedBox(height: 13),
        const _SportsBreakdownCard(),
        const SizedBox(height: 13),
        const _FacilityRevenueCard(),
      ],
    );
  }
}

class _ReportMetricCard extends StatelessWidget {
  const _ReportMetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.comparison,
    required this.change,
  });

  final IconData icon;
  final String label;
  final String value;
  final String comparison;
  final String change;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _adminBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFE1FFF4),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: appGreen, size: 20),
              ),
              const Spacer(),
              Text(
                change,
                style: const TextStyle(
                  color: appGreen,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(label, style: const TextStyle(color: _adminMuted, fontSize: 11)),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF0B5A40),
              fontSize: 24,
              letterSpacing: -0.6,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            comparison,
            style: const TextStyle(color: _adminMuted, fontSize: 9.5),
          ),
        ],
      ),
    );
  }
}

class _ReportChartCard extends StatelessWidget {
  const _ReportChartCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _adminBorder),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Revenue Over Time',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          Text(
            'Daily breakdown of facility earnings.',
            style: TextStyle(color: _adminMuted, fontSize: 9.5),
          ),
          SizedBox(height: 16),
          SizedBox(height: 150, child: _MiniBars()),
        ],
      ),
    );
  }
}

class _SportsBreakdownCard extends StatelessWidget {
  const _SportsBreakdownCard();

  @override
  Widget build(BuildContext context) {
    const data = [
      ('Football', Icons.sports_soccer_outlined, 0.42),
      ('Tennis', Icons.sports_tennis_outlined, 0.31),
      ('Basketball', Icons.sports_basketball_outlined, 0.18),
      ('Gym / Training', Icons.fitness_center_outlined, 0.09),
    ];
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _adminBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Top Sports',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const Text(
            'Performance by activity type',
            style: TextStyle(color: _adminMuted, fontSize: 9.5),
          ),
          const SizedBox(height: 13),
          ...data.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(item.$2, color: appGreen, size: 18),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          item.$1,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        '${(item.$3 * 100).round()}%',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: item.$3,
                      minHeight: 6,
                      color: appGreen,
                      backgroundColor: const Color(0xFFE7E9F7),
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

class _FacilityRevenueCard extends StatelessWidget {
  const _FacilityRevenueCard();

  @override
  Widget build(BuildContext context) {
    const facilities = [
      ('Pitch A (Indoor Turf)', '148 hours booked', '\$8,500', 0.86),
      ('Court 1 (Clay Tennis)', '112 hours booked', '\$6,250', 0.63),
      ('Arena Park (Basketball)', '78 hours booked', '\$4,425', 0.43),
    ];
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _adminBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Revenue by Facility',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const Text(
            'Breakdown of earnings per specific area',
            style: TextStyle(color: _adminMuted, fontSize: 9.5),
          ),
          const SizedBox(height: 16),
          ...facilities.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.$1,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              item.$2,
                              style: const TextStyle(
                                color: _adminMuted,
                                fontSize: 9,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        item.$3,
                        style: const TextStyle(
                          color: appGreen,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: item.$4,
                    minHeight: 4,
                    color: appGreen,
                    backgroundColor: const Color(0xFFE7E9F7),
                    borderRadius: BorderRadius.circular(3),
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

class AdminOwner {
  const AdminOwner({
    required this.name,
    required this.company,
    required this.status,
    required this.grounds,
    required this.revenue,
    required this.joinDate,
    required this.tint,
  });

  final String name;
  final String company;
  final OwnerStatus status;
  final int grounds;
  final String revenue;
  final String joinDate;
  final Color tint;

  static const samples = [
    AdminOwner(
      name: 'Marcus Sterling',
      company: 'Elite Turf Complexes',
      status: OwnerStatus.active,
      grounds: 12,
      revenue: '\$142k',
      joinDate: 'Oct 12, 2021',
      tint: Color(0xFF357C6B),
    ),
    AdminOwner(
      name: 'Sarah Jenkins',
      company: 'Urban Padel Hubs',
      status: OwnerStatus.pending,
      grounds: 3,
      revenue: '\$28k',
      joinDate: 'Feb 03, 2024',
      tint: Color(0xFF8A6E9F),
    ),
    AdminOwner(
      name: 'David Chen',
      company: 'Metro Arena Group',
      status: OwnerStatus.suspended,
      grounds: 22,
      revenue: '\$89k',
      joinDate: 'Jun 18, 2020',
      tint: Color(0xFFA56D55),
    ),
    AdminOwner(
      name: 'Amina Ibrahim',
      company: 'Peak Performance Centers',
      status: OwnerStatus.active,
      grounds: 7,
      revenue: '\$65k',
      joinDate: 'Sep 24, 2022',
      tint: Color(0xFF4C7294),
    ),
  ];
}

enum OwnerStatus { active, pending, suspended }

extension OwnerStatusPresentation on OwnerStatus {
  String get label => name.toUpperCase();
  Color get color => switch (this) {
    OwnerStatus.active => const Color(0xFF0AAE72),
    OwnerStatus.pending => _adminAmber,
    OwnerStatus.suspended => _adminRed,
  };
}

class _OwnerManagementScreen extends StatefulWidget {
  const _OwnerManagementScreen({required this.role});

  final AppRole role;

  @override
  State<_OwnerManagementScreen> createState() => _OwnerManagementScreenState();
}

class _OwnerManagementScreenState extends State<_OwnerManagementScreen> {
  final _searchController = TextEditingController();
  OwnerStatus? _status;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _searchController
      ..removeListener(_refresh)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!RolePermissions.canManageOwners(widget.role)) {
      return const AccessDeniedScreen(feature: 'Owner management');
    }
    final query = _searchController.text.trim().toLowerCase();
    final owners = AdminOwner.samples.where((owner) {
      return (_status == null || owner.status == _status) &&
          (query.isEmpty ||
              owner.name.toLowerCase().contains(query) ||
              owner.company.toLowerCase().contains(query));
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(17, 20, 17, 12),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Venue Owners',
                    style: TextStyle(
                      color: _adminInk,
                      fontSize: 24,
                      letterSpacing: -0.7,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 13),
                  TextField(
                    controller: _searchController,
                    decoration: const InputDecoration(
                      hintText: 'Search venue owners...',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  ),
                  const SizedBox(height: 11),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _OwnerFilterChip(
                          label: 'All',
                          count: AdminOwner.samples.length,
                          selected: _status == null,
                          onTap: () => setState(() => _status = null),
                        ),
                        ...OwnerStatus.values.map(
                          (status) => _OwnerFilterChip(
                            label:
                                status.label[0] +
                                status.label.substring(1).toLowerCase(),
                            count: AdminOwner.samples
                                .where((owner) => owner.status == status)
                                .length,
                            selected: _status == status,
                            onTap: () => setState(() => _status = status),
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
        Expanded(
          child: owners.isEmpty
              ? const _AdminEmptyState(
                  icon: Icons.group_off_outlined,
                  title: 'No owners found',
                  message: 'Try a different filter or search phrase.',
                )
              : ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(17, 2, 17, 25),
                  itemCount: owners.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final owner = owners[index];
                    return Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 620),
                        child: _OwnerCard(
                          owner: owner,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => OwnerDetailScreen(
                                owner: owner,
                                role: widget.role,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _OwnerFilterChip extends StatelessWidget {
  const _OwnerFilterChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 7),
      child: ActionChip(
        onPressed: onTap,
        backgroundColor: selected ? appGreen : Colors.white,
        side: const BorderSide(color: _adminBorder),
        label: Text('$label  $count'),
        labelStyle: TextStyle(
          color: selected ? Colors.white : _adminMuted,
          fontSize: 9.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _OwnerCard extends StatelessWidget {
  const _OwnerCard({required this.owner, required this.onTap});

  final AdminOwner owner;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _adminBorder),
          ),
          child: Row(
            children: [
              _InitialAvatar(name: owner.name, tint: owner.tint, size: 46),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            owner.name,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        AdminStatusBadge(
                          label: owner.status.label,
                          color: owner.status.color,
                        ),
                      ],
                    ),
                    Text(
                      owner.company,
                      style: const TextStyle(color: _adminMuted, fontSize: 10),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(
                          Icons.stadium_outlined,
                          color: _adminMuted,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${owner.grounds} Grounds',
                          style: const TextStyle(
                            color: _adminMuted,
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right_rounded, color: Color(0xFF9CA7A1)),
            ],
          ),
        ),
      ),
    );
  }
}

class OwnerDetailScreen extends StatelessWidget {
  const OwnerDetailScreen({super.key, required this.owner, required this.role});

  final AdminOwner owner;
  final AppRole role;

  Future<void> _confirmAction(
    BuildContext context, {
    required String title,
    required String message,
    required String action,
    bool destructive = false,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(
          destructive
              ? Icons.warning_amber_rounded
              : Icons.admin_panel_settings_outlined,
          color: destructive ? _adminRed : appGreen,
        ),
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: destructive
                ? FilledButton.styleFrom(backgroundColor: _adminRed)
                : null,
            child: Text(action),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$action request recorded successfully.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!RolePermissions.canManageOwners(role)) {
      return const AccessDeniedScreen(feature: 'Owner profile');
    }
    return Scaffold(
      backgroundColor: appCanvas,
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8FAFB),
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Admin Control',
          style: TextStyle(
            color: appGreen,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(17, 0, 17, 28),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 580),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 22, 16, 20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE9F7F2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        _InitialAvatar(
                          name: owner.name,
                          tint: owner.tint,
                          size: 76,
                        ),
                        const SizedBox(height: 11),
                        Text(
                          owner.name,
                          style: const TextStyle(
                            color: _adminInk,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          owner.company,
                          style: const TextStyle(
                            color: _adminMuted,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 8),
                        AdminStatusBadge(
                          label: owner.status.label,
                          color: owner.status.color,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 13),
                  Row(
                    children: [
                      Expanded(
                        child: _OwnerStatCard(
                          icon: Icons.stadium_outlined,
                          label: 'FACILITIES',
                          value: '${owner.grounds}',
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: _OwnerStatCard(
                          icon: Icons.payments_outlined,
                          label: 'REVENUE',
                          value: owner.revenue,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 11),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _adminBorder),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.calendar_month_outlined,
                          color: appGreen,
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'JOIN DATE',
                          style: TextStyle(
                            color: _adminMuted,
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          owner.joinDate,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const _AdminSectionHeader(
                    title: 'Top Facilities',
                    action: 'View All',
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 155,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: 2,
                      separatorBuilder: (_, _) => const SizedBox(width: 11),
                      itemBuilder: (context, index) {
                        final ground = AdminGround.samples[index];
                        return Container(
                          width: 185,
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(color: _adminBorder),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                height: 92,
                                width: double.infinity,
                                child: AdminReferenceCrop(
                                  source: ground.imageSource,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(9),
                                child: Text(
                                  ground.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 20),
                  const _AdminSectionLabel('MANAGEMENT'),
                  const SizedBox(height: 10),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _adminBorder),
                    ),
                    child: Column(
                      children: [
                        _OwnerActionRow(
                          icon: Icons.mail_outline_rounded,
                          label: 'Send System Message',
                          onTap: () => _confirmAction(
                            context,
                            title: 'Send system message?',
                            message:
                                'A secure administrative message will be delivered to ${owner.name}.',
                            action: 'Send',
                          ),
                        ),
                        const Divider(height: 1, indent: 49),
                        _OwnerActionRow(
                          icon: Icons.lock_reset_rounded,
                          label: 'Reset Password',
                          onTap: () => _confirmAction(
                            context,
                            title: 'Reset account password?',
                            message:
                                'The owner will receive a secure password reset link.',
                            action: 'Reset',
                          ),
                        ),
                        const Divider(height: 1, indent: 49),
                        _OwnerActionRow(
                          icon: Icons.pause_circle_outline_rounded,
                          label: 'Suspend Account',
                          destructive: true,
                          onTap: () => _confirmAction(
                            context,
                            title: 'Suspend this account?',
                            message:
                                'The owner will temporarily lose administrative access.',
                            action: 'Suspend',
                            destructive: true,
                          ),
                        ),
                        const Divider(height: 1, indent: 49),
                        _OwnerActionRow(
                          icon: Icons.delete_outline_rounded,
                          label: 'Delete Account',
                          destructive: true,
                          onTap: () => _confirmAction(
                            context,
                            title: 'Delete this account?',
                            message:
                                'This request is irreversible and requires security review.',
                            action: 'Delete',
                            destructive: true,
                          ),
                        ),
                      ],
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

class _OwnerStatCard extends StatelessWidget {
  const _OwnerStatCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _adminBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: appGreen, size: 21),
          const SizedBox(height: 11),
          Text(
            label,
            style: const TextStyle(
              color: _adminMuted,
              fontSize: 8.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: _adminInk,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _OwnerActionRow extends StatelessWidget {
  const _OwnerActionRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = destructive ? _adminRed : const Color(0xFF46514C);
    return ListTile(
      onTap: onTap,
      minTileHeight: 54,
      leading: Icon(icon, color: color, size: 20),
      title: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: Icon(
        destructive ? Icons.warning_amber_rounded : Icons.chevron_right_rounded,
        color: color,
        size: 19,
      ),
    );
  }
}

class SuperAdminToolScreen extends StatefulWidget {
  const SuperAdminToolScreen({
    super.key,
    required this.tool,
    required this.role,
  });

  final SuperAdminTool tool;
  final AppRole role;

  @override
  State<SuperAdminToolScreen> createState() => _SuperAdminToolScreenState();
}

class _SuperAdminToolScreenState extends State<SuperAdminToolScreen> {
  var _twoFactorRequired = true;
  var _newOwnerReview = true;
  var _maintenanceMode = false;
  var _auditExport = true;

  bool get _allowed => switch (widget.tool) {
    SuperAdminTool.adminsAndRoles => RolePermissions.canManageAdmins(
      widget.role,
    ),
    SuperAdminTool.activityLogs => RolePermissions.canViewActivityLogs(
      widget.role,
    ),
    SuperAdminTool.systemSettings || SuperAdminTool.securityCenter =>
      RolePermissions.canChangeSystemSettings(widget.role),
  };

  @override
  Widget build(BuildContext context) {
    if (!_allowed) {
      return AccessDeniedScreen(feature: widget.tool.title);
    }
    return Scaffold(
      backgroundColor: appCanvas,
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8FAFB),
        surfaceTintColor: Colors.transparent,
        title: Text(
          widget.tool.title,
          style: const TextStyle(
            color: appGreen,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(17, 15, 17, 28),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 580),
              child: switch (widget.tool) {
                SuperAdminTool.adminsAndRoles => _adminsAndRoles(context),
                SuperAdminTool.activityLogs => _activityLogs(context),
                SuperAdminTool.systemSettings => _systemSettings(context),
                SuperAdminTool.securityCenter => _securityCenter(context),
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _adminsAndRoles(BuildContext context) {
    const admins = [
      ('Maya Wong', 'Operations Admin', '8 permissions', true),
      ('Noah Williams', 'Grounds Admin', '5 permissions', true),
      ('Ava Patel', 'Support Admin', '4 permissions', false),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ToolHero(
          icon: Icons.manage_accounts_outlined,
          title: 'Role & Permission Management',
          message:
              'Control administrative access with clear, least-privilege roles.',
        ),
        const SizedBox(height: 16),
        const _AdminSectionHeader(title: 'Administrators', action: 'Add Admin'),
        const SizedBox(height: 10),
        ...admins.map(
          (admin) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _adminBorder),
              ),
              child: Row(
                children: [
                  _InitialAvatar(
                    name: admin.$1,
                    tint: admin.$4 ? appGreen : _adminAmber,
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          admin.$1,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${admin.$2} • ${admin.$3}',
                          style: const TextStyle(
                            color: _adminMuted,
                            fontSize: 9.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AdminStatusBadge(
                    label: admin.$4 ? 'ACTIVE' : 'INVITED',
                    color: admin.$4 ? appGreen : _adminAmber,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 9),
        _AdminFormCard(
          title: 'Default security',
          icon: Icons.security_outlined,
          children: [
            _AmenitySwitch(
              icon: Icons.phonelink_lock_outlined,
              label: 'Require two-factor authentication',
              value: _twoFactorRequired,
              onChanged: (value) => setState(() => _twoFactorRequired = value),
            ),
          ],
        ),
      ],
    );
  }

  Widget _activityLogs(BuildContext context) {
    const logs = [
      (
        Icons.person_add_alt_1_outlined,
        'Owner account activated',
        'Marcus Sterling • 4 minutes ago',
        'ACCESS',
      ),
      (
        Icons.edit_location_alt_outlined,
        'Ground profile updated',
        'The Emerald Arena • 18 minutes ago',
        'CONTENT',
      ),
      (
        Icons.lock_reset_rounded,
        'Password reset issued',
        'Sarah Jenkins • 1 hour ago',
        'SECURITY',
      ),
      (
        Icons.cancel_outlined,
        'Large booking cancelled',
        '#88241 • 2 hours ago',
        'BOOKING',
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ToolHero(
          icon: Icons.receipt_long_outlined,
          title: 'System-wide audit trail',
          message:
              'Every protected action is time-stamped and attributed to an account.',
        ),
        const SizedBox(height: 16),
        TextField(
          decoration: const InputDecoration(
            hintText: 'Search activity...',
            prefixIcon: Icon(Icons.search_rounded),
            suffixIcon: Icon(Icons.tune_rounded),
          ),
        ),
        const SizedBox(height: 12),
        ...logs.map(
          (log) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _adminBorder),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: _adminMint,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(log.$1, color: appGreen, size: 20),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          log.$2,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          log.$3,
                          style: const TextStyle(
                            color: _adminMuted,
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AdminStatusBadge(label: log.$4, color: appGreen),
                ],
              ),
            ),
          ),
        ),
        FilledButton.icon(
          onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Audit log export prepared.')),
          ),
          icon: const Icon(Icons.download_rounded),
          label: const Text('Export Audit Log'),
        ),
      ],
    );
  }

  Widget _systemSettings(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ToolHero(
          icon: Icons.tune_rounded,
          title: 'Application Settings',
          message:
              'Configure platform-level booking, review, and availability behavior.',
        ),
        const SizedBox(height: 16),
        _AdminFormCard(
          title: 'Platform operations',
          icon: Icons.settings_suggest_outlined,
          children: [
            _AmenitySwitch(
              icon: Icons.fact_check_outlined,
              label: 'Review new venue owners',
              value: _newOwnerReview,
              onChanged: (value) => setState(() => _newOwnerReview = value),
            ),
            _AmenitySwitch(
              icon: Icons.build_circle_outlined,
              label: 'Maintenance mode',
              value: _maintenanceMode,
              onChanged: (value) => setState(() => _maintenanceMode = value),
            ),
            _AmenitySwitch(
              icon: Icons.archive_outlined,
              label: 'Scheduled audit exports',
              value: _auditExport,
              onChanged: (value) => setState(() => _auditExport = value),
            ),
            const SizedBox(height: 8),
            const _StaticFormField(
              label: 'Default booking window',
              value: '90 days',
            ),
            const SizedBox(height: 12),
            const _StaticFormField(
              label: 'Support response target',
              value: '2 business hours',
            ),
          ],
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('System settings saved.')),
          ),
          icon: const Icon(Icons.save_outlined),
          label: const Text('Save Platform Settings'),
        ),
      ],
    );
  }

  Widget _securityCenter(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ToolHero(
          icon: Icons.security_outlined,
          title: 'Security Controls',
          message:
              'Monitor administrative sessions and enforce platform safeguards.',
        ),
        const SizedBox(height: 16),
        const Row(
          children: [
            Expanded(
              child: _SecurityMetric(
                label: 'ACTIVE SESSIONS',
                value: '18',
                icon: Icons.devices_outlined,
              ),
            ),
            SizedBox(width: 11),
            Expanded(
              child: _SecurityMetric(
                label: 'RISKS BLOCKED',
                value: '7',
                icon: Icons.gpp_good_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 13),
        _AdminFormCard(
          title: 'Authentication policy',
          icon: Icons.phonelink_lock_outlined,
          children: [
            _AmenitySwitch(
              icon: Icons.password_outlined,
              label: 'Require 2FA for every admin',
              value: _twoFactorRequired,
              onChanged: (value) => setState(() => _twoFactorRequired = value),
            ),
            const _StaticFormField(
              label: 'Session timeout',
              value: '30 minutes',
            ),
            const SizedBox(height: 12),
            const _StaticFormField(
              label: 'Password rotation',
              value: 'Every 90 days',
            ),
          ],
        ),
        const SizedBox(height: 13),
        OutlinedButton.icon(
          onPressed: () => _confirmRevoke(context),
          style: OutlinedButton.styleFrom(
            foregroundColor: _adminRed,
            side: const BorderSide(color: _adminRed),
            minimumSize: const Size.fromHeight(50),
          ),
          icon: const Icon(Icons.logout_rounded),
          label: const Text('Revoke Other Admin Sessions'),
        ),
      ],
    );
  }

  Future<void> _confirmRevoke(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.security_outlined, color: _adminRed),
        title: const Text('Revoke all other sessions?'),
        content: const Text(
          'Every administrator except you will be signed out and asked to authenticate again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: _adminRed),
            child: const Text('Revoke sessions'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Other admin sessions were revoked.')),
      );
    }
  }
}

class _ToolHero extends StatelessWidget {
  const _ToolHero({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF007B57), Color(0xFF14A276)],
        ),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(icon, color: Colors.white, size: 27),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  message,
                  style: const TextStyle(
                    color: Color(0xFFD8F2E9),
                    fontSize: 10,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SecurityMetric extends StatelessWidget {
  const _SecurityMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _adminBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: appGreen, size: 22),
          const SizedBox(height: 10),
          Text(
            label,
            style: const TextStyle(
              color: _adminMuted,
              fontSize: 8.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: _adminInk,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class AccessDeniedScreen extends StatelessWidget {
  const AccessDeniedScreen({super.key, required this.feature});

  final String feature;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appCanvas,
      appBar: AppBar(
        backgroundColor: appCanvas,
        surfaceTintColor: Colors.transparent,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFE8E8),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lock_outline_rounded,
                    color: _adminRed,
                    size: 37,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Access restricted',
                  style: TextStyle(
                    color: _adminInk,
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'Your account does not have permission to open $feature. Ask a Super Admin if your responsibilities have changed.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _adminMuted,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: () {
                    if (Navigator.of(context).canPop()) {
                      Navigator.of(context).pop();
                    }
                  },
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: const Text('Go back'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AdminStatusBadge extends StatelessWidget {
  const AdminStatusBadge({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 7.5,
          letterSpacing: 0.25,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _InitialAvatar extends StatelessWidget {
  const _InitialAvatar({
    required this.name,
    required this.tint,
    this.size = 40,
  });

  final String name;
  final Color tint;
  final double size;

  @override
  Widget build(BuildContext context) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    final initials = parts.take(2).map((part) => part[0]).join().toUpperCase();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.15),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(
          color: tint,
          fontSize: size * 0.3,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _AdminSectionLabel extends StatelessWidget {
  const _AdminSectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        color: Color(0xFF55635C),
        fontSize: 10,
        letterSpacing: 1.2,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _AdminSectionHeader extends StatelessWidget {
  const _AdminSectionHeader({required this.title, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: _adminInk,
              fontSize: 16,
              letterSpacing: -0.3,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (action != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              visualDensity: VisualDensity.compact,
            ),
            child: Text(
              action!,
              style: const TextStyle(
                color: appGreen,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}

class _AdminSegmentedTabs extends StatelessWidget {
  const _AdminSegmentedTabs({
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF1EF),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: List.generate(labels.length, (index) {
          final selected = index == selectedIndex;
          return Expanded(
            child: Material(
              color: selected ? appGreen : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
              child: InkWell(
                onTap: () => onSelected(index),
                borderRadius: BorderRadius.circular(9),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Text(
                    labels[index],
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? Colors.white : _adminMuted,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _AdminLoadError extends StatelessWidget {
  const _AdminLoadError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off_outlined, size: 44),
          const SizedBox(height: 12),
          Text(error.toString(), textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    ),
  );
}

class _AdminEmptyState extends StatelessWidget {
  const _AdminEmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: const Color(0xFFA1ABA6), size: 48),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                color: _adminInk,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _adminMuted, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminNotificationsSheet extends StatefulWidget {
  const _AdminNotificationsSheet();

  @override
  State<_AdminNotificationsSheet> createState() =>
      _AdminNotificationsSheetState();
}

class _AdminNotificationsSheetState extends State<_AdminNotificationsSheet> {
  var _markedRead = false;

  @override
  Widget build(BuildContext context) {
    const notifications = [
      (
        Icons.sports_soccer_outlined,
        'Marcus Thompson booked Pitch 3 for Friday at 6:00 PM.',
        '2m ago',
      ),
      (
        Icons.fitness_center_outlined,
        'Sarah Jenkins booked Main Gym for today at 5:30 PM.',
        '45m ago',
      ),
      (
        Icons.person_add_alt_1_outlined,
        'New venue owner application needs review.',
        '2h ago',
      ),
    ];
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.62,
      minChildSize: 0.42,
      maxChildSize: 0.9,
      builder: (context, controller) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(17, 4, 9, 9),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Notifications',
                      style: TextStyle(
                        color: _adminInk,
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _markedRead = true),
                    child: Text(_markedRead ? 'All read' : 'Mark all as read'),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.separated(
                controller: controller,
                padding: const EdgeInsets.all(17),
                itemCount: notifications.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final item = notifications[index];
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _markedRead || index == 2
                          ? const Color(0xFFF4F6F5)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: _adminBorder),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: const BoxDecoration(
                            color: _adminMint,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(item.$1, color: appGreen, size: 20),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.$2,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  height: 1.35,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                item.$3,
                                style: const TextStyle(
                                  color: _adminMuted,
                                  fontSize: 9,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!_markedRead && index < 2)
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: appGreen,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class AdminReferenceCrop extends StatelessWidget {
  const AdminReferenceCrop({super.key, required this.source});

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

class _LineChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF19C98B).withValues(alpha: 0.3),
          const Color(0xFF19C98B).withValues(alpha: 0.02),
        ],
      ).createShader(Offset.zero & size);
    final line = Paint()
      ..color = const Color(0xFF19C98B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(0, size.height * 0.75)
      ..cubicTo(
        size.width * 0.18,
        size.height * 0.48,
        size.width * 0.26,
        size.height * 0.7,
        size.width * 0.4,
        size.height * 0.55,
      )
      ..cubicTo(
        size.width * 0.55,
        size.height * 0.35,
        size.width * 0.64,
        size.height * 0.5,
        size.width * 0.76,
        size.height * 0.34,
      )
      ..cubicTo(
        size.width * 0.86,
        size.height * 0.23,
        size.width * 0.93,
        size.height * 0.13,
        size.width,
        size.height * 0.05,
      );
    final area = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas
      ..drawPath(area, fill)
      ..drawPath(path, line);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
