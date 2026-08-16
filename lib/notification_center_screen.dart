import 'package:flutter/material.dart';

import 'app_ui.dart';
import 'data/app_backend.dart';
import 'data/app_scope.dart';

String _relativeTime(DateTime value) {
  final difference = DateTime.now().difference(value);
  if (difference.inMinutes < 1) return 'Just now';
  if (difference.inHours < 1) return '${difference.inMinutes} min ago';
  if (difference.inDays < 1) return '${difference.inHours} hours ago';
  if (difference.inDays == 1) return 'Yesterday';
  return '${difference.inDays} days ago';
}

class NotificationCenterScreen extends StatefulWidget {
  const NotificationCenterScreen({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  State<NotificationCenterScreen> createState() =>
      _NotificationCenterScreenState();
}

class _NotificationCenterScreenState extends State<NotificationCenterScreen> {
  int _selectedFilter = 0;
  bool _allRead = false;
  List<AppNotification>? _notifications;
  Object? _error;
  var _loaded = false;

  static const _filters = ['All', 'Bookings', 'Offers'];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    if (AppScope.of(context).isProduction) _load();
  }

  Future<void> _load() async {
    try {
      final items = await AppScope.of(context).getNotifications();
      if (mounted) setState(() => _notifications = items);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  Future<void> _markAllRead() async {
    final backend = AppScope.of(context);
    try {
      if (backend.isProduction) await backend.markAllNotificationsRead();
      if (!mounted) return;
      setState(() {
        _allRead = true;
        _notifications = _notifications
            ?.map(
              (item) => AppNotification(
                id: item.id,
                title: item.title,
                body: item.body,
                createdAt: item.createdAt,
                readAt: DateTime.now(),
                bookingId: item.bookingId,
              ),
            )
            .toList();
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final production = AppScope.of(context).isProduction;
    final unreadCount = production
        ? (_notifications?.where((item) => item.readAt == null).length ?? 0)
        : (_allRead ? 0 : 3);
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FA),
      bottomNavigationBar: _NotificationBottomBar(
        onNavigate: widget.onNavigate,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          const designWidth = 390.0;
          final scale = constraints.maxWidth < designWidth
              ? constraints.maxWidth / designWidth
              : 1.0;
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
                  child: Column(
                    children: [
                      _NotificationHeader(
                        unreadCount: unreadCount,
                        onMarkAllRead: _markAllRead,
                      ),
                      _FilterBar(
                        filters: _filters,
                        selectedIndex: _selectedFilter,
                        onSelected: (index) {
                          setState(() => _selectedFilter = index);
                        },
                      ),
                      Expanded(
                        child: _NotificationList(
                          filter: _selectedFilter,
                          allRead: _allRead,
                          useBackend: production,
                          backendItems: _notifications,
                          error: _error,
                          onRetry: _load,
                        ),
                      ),
                    ],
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

class _NotificationHeader extends StatelessWidget {
  const _NotificationHeader({
    required this.unreadCount,
    required this.onMarkAllRead,
  });

  final int unreadCount;
  final VoidCallback onMarkAllRead;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 104,
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.all(Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: Color(0x0D0B241D),
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFDDF7EF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Center(
                  child: Icon(
                    Icons.notifications_none_rounded,
                    color: Color(0xFF007B57),
                    size: 27,
                  ),
                ),
                if (unreadCount > 0)
                  Positioned(
                    right: -4,
                    top: -5,
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF4444),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$unreadCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Notifications',
                    style: TextStyle(
                      color: Color(0xFF202422),
                      fontSize: 20,
                      height: 1.1,
                      letterSpacing: -0.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Stay updated on your activity',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Color(0xFF68736D), fontSize: 10),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: unreadCount == 0 ? null : onMarkAllRead,
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF007B57),
              disabledForegroundColor: const Color(0xFFACB5B1),
              backgroundColor: const Color(0xFFE3F4EE),
              disabledBackgroundColor: const Color(0xFFF0F3F1),
              minimumSize: const Size(96, 38),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'Mark all read',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.filters,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> filters;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
      color: const Color(0xFFF6F8FA),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFFE9EEEB),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Row(
          children: List.generate(filters.length, (index) {
            final selected = index == selectedIndex;
            return Expanded(
              child: InkWell(
                onTap: () => onSelected(index),
                borderRadius: BorderRadius.circular(10),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: selected
                        ? const [
                            BoxShadow(
                              color: Color(0x16000000),
                              blurRadius: 5,
                              offset: Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    filters[index],
                    style: TextStyle(
                      color: selected
                          ? const Color(0xFF007B57)
                          : const Color(0xFF68736D),
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _NotificationList extends StatelessWidget {
  const _NotificationList({
    required this.filter,
    required this.allRead,
    required this.useBackend,
    required this.backendItems,
    required this.error,
    required this.onRetry,
  });

  final int filter;
  final bool allRead;
  final bool useBackend;
  final List<AppNotification>? backendItems;
  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (useBackend && error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(error.toString(), textAlign: TextAlign.center),
            TextButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      );
    }
    if (useBackend && backendItems == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final previewItems = [
      _NotificationData(
        icon: Icons.check_circle_outline_rounded,
        iconColor: const Color(0xFF008B63),
        iconBackground: const Color(0xFFDDF7EF),
        title: 'Booking confirmed',
        message:
            'Your booking at Silverstone Arena is confirmed for Friday at 11:00 AM.',
        time: '2 min ago',
        category: 1,
        unread: !allRead,
        action: 'View booking',
      ),
      _NotificationData(
        icon: Icons.alarm_rounded,
        iconColor: const Color(0xFF2563EB),
        iconBackground: const Color(0xFFDFE9FF),
        title: 'Your game starts tomorrow',
        message:
            'Grand Slam Indoor Court is ready for you. Arrive 10 minutes early.',
        time: '1 hour ago',
        category: 1,
        unread: !allRead,
        action: 'Get directions',
      ),
      _NotificationData(
        icon: Icons.local_offer_outlined,
        iconColor: const Color(0xFFB45309),
        iconBackground: const Color(0xFFFFEDD5),
        title: '20% off weekend slots',
        message:
            'Book selected football pitches this weekend and save on your session.',
        time: '3 hours ago',
        category: 2,
        unread: !allRead,
        action: 'Explore offer',
      ),
      const _NotificationData(
        icon: Icons.receipt_long_outlined,
        iconColor: Color(0xFF6D5BA8),
        iconBackground: Color(0xFFEDE9FE),
        title: 'Payment receipt available',
        message:
            'Your \$50.00 payment was successful. Receipt #AC-98234 is ready.',
        time: 'Yesterday',
        category: 1,
        action: 'View receipt',
      ),
      const _NotificationData(
        icon: Icons.sports_soccer_rounded,
        iconColor: Color(0xFF007B57),
        iconBackground: Color(0xFFDDF7EF),
        title: 'New ground near you',
        message:
            'Parkview Community has opened new evening football slots this week.',
        time: 'Yesterday',
        category: 2,
        action: 'View ground',
      ),
      const _NotificationData(
        icon: Icons.person_outline_rounded,
        iconColor: Color(0xFF4F5D75),
        iconBackground: Color(0xFFE8EDF2),
        title: 'Profile updated',
        message: 'Your contact details were updated successfully.',
        time: '3 days ago',
        category: 0,
      ),
    ];

    final allItems = useBackend
        ? backendItems!
              .map(
                (item) => _NotificationData(
                  icon: item.bookingId == null
                      ? Icons.notifications_none_rounded
                      : Icons.event_available_outlined,
                  iconColor: const Color(0xFF008B63),
                  iconBackground: const Color(0xFFDDF7EF),
                  title: item.title,
                  message: item.body,
                  time: _relativeTime(item.createdAt),
                  category: item.bookingId == null ? 0 : 1,
                  unread: item.readAt == null && !allRead,
                  action: item.bookingId == null ? null : 'View booking',
                ),
              )
              .toList()
        : previewItems;

    final visible = filter == 0
        ? allItems
        : allItems.where((item) => item.category == filter).toList();

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 30),
      children: [
        const _DateLabel('TODAY'),
        const SizedBox(height: 9),
        for (final item in visible.where(
          (item) => item.time != 'Yesterday' && !item.time.contains('days'),
        )) ...[_NotificationTile(data: item), const SizedBox(height: 10)],
        if (visible.any(
          (item) => item.time == 'Yesterday' || item.time.contains('days'),
        )) ...[
          const SizedBox(height: 15),
          const _DateLabel('EARLIER'),
          const SizedBox(height: 9),
          for (final item in visible.where(
            (item) => item.time == 'Yesterday' || item.time.contains('days'),
          )) ...[_NotificationTile(data: item), const SizedBox(height: 10)],
        ],
      ],
    );
  }
}

class _DateLabel extends StatelessWidget {
  const _DateLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 3),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFF69746E),
          fontSize: 11,
          letterSpacing: 1.2,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _NotificationData {
  const _NotificationData({
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.title,
    required this.message,
    required this.time,
    required this.category,
    this.unread = false,
    this.action,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String title;
  final String message;
  final String time;
  final int category;
  final bool unread;
  final String? action;
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.data});

  final _NotificationData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 15),
      decoration: BoxDecoration(
        color: data.unread ? const Color(0xFFF0FBF7) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: data.unread
              ? const Color(0xFFB7E7D8)
              : const Color(0xFFE3E8E5),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x09000000),
            blurRadius: 7,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: data.iconBackground,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(data.icon, color: data.iconColor, size: 23),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        data.title,
                        style: const TextStyle(
                          color: Color(0xFF222725),
                          fontSize: 14.5,
                          height: 1.2,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (data.unread)
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.only(top: 4, left: 8),
                        decoration: const BoxDecoration(
                          color: Color(0xFF00A875),
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  data.message,
                  style: const TextStyle(
                    color: Color(0xFF59645F),
                    fontSize: 11.5,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      data.time,
                      style: const TextStyle(
                        color: Color(0xFF98A19D),
                        fontSize: 10,
                      ),
                    ),
                    if (data.action != null) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(9, 5, 6, 5),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE3F4EE),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    data.action!,
                                    style: const TextStyle(
                                      color: Color(0xFF007B57),
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(width: 1),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    color: Color(0xFF007B57),
                                    size: 15,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationBottomBar extends StatelessWidget {
  const _NotificationBottomBar({required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    return AppBottomNavigation(selectedIndex: 2, onTap: onNavigate);
  }
}
