import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../shared/providers/notification_provider.dart';
import '../../../shared/models/notification_model.dart';
import '../../../shared/services/notification_navigation_handler.dart';
import '../../../main.dart'; // for globalNavigatorKey
import '../../../shared/widgets/common_shimmer.dart';
import '../../widgets/home/site_visit_notification_card.dart';
import '../site_visit/site_visit_scheduling_screen.dart';

class NotificationListScreen extends StatefulWidget {
  const NotificationListScreen({super.key});

  @override
  State<NotificationListScreen> createState() => _NotificationListScreenState();
}

class _NotificationListScreenState extends State<NotificationListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<NotificationProvider>().fetchNotifications();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FC), // Fixora light background
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(child: _buildNotificationList(context)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, left: 20, right: 20, bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              InkWell(
                onTap: () => Navigator.pop(context),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: const Icon(
                    Icons.arrow_back_ios_new,
                    size: 16,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ),
              Consumer<NotificationProvider>(
                builder: (context, provider, child) {
                  return TextButton(
                    onPressed:
                        provider.isMarkingAllAsRead || provider.unreadCount == 0
                        ? null
                        : () async {
                            try {
                              await provider.markAllNotificationsAsRead();
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Failed to mark all as read'),
                                  ),
                                );
                              }
                            }
                          },
                    child: provider.isMarkingAllAsRead
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF0F766E),
                            ),
                          )
                        : Text(
                            'Mark all as read',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: provider.unreadCount == 0
                                  ? const Color(0xFF94A3B8)
                                  : const Color(0xFF0F766E),
                            ),
                          ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Notifications',
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Stay updated on your requests and projects',
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: const Color(0xFF6B7280),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationList(BuildContext context) {
    final provider = context.watch<NotificationProvider>();

    if (provider.isLoading && provider.allNotifications.isEmpty) {
      return ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        itemCount: 5,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, _) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppShimmerCard(
                  width: 44,
                  height: 44,
                  radius: BorderRadius.circular(14),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppShimmer(width: 160, height: 14, radius: 4),
                      const SizedBox(height: 10),
                      AppShimmer(width: double.infinity, height: 12, radius: 4),
                      const SizedBox(height: 8),
                      AppShimmer(width: 110, height: 12, radius: 4),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      );
    }

    if (provider.errorMessage != null && provider.allNotifications.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 48, color: Colors.red.shade400),
              const SizedBox(height: 16),
              Text(
                'Something went wrong',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                provider.errorMessage!,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () =>
                    context.read<NotificationProvider>().fetchNotifications(),
                icon: const Icon(Icons.refresh, size: 16, color: Colors.white),
                label: Text(
                  'Retry',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F766E),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(100),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final notifications = provider.allNotifications;

    if (notifications.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.notifications_off_outlined,
              size: 48,
              color: Color(0xFFCBD5E1),
            ),
            const SizedBox(height: 16),
            Text(
              'No notifications yet',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "You're all caught up.",
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: const Color(0xFF64748B),
              ),
            ),
          ],
        ),
      );
    }

    final grouped = _groupNotificationsByDate(notifications);

    return RefreshIndicator(
      onRefresh: () =>
          context.read<NotificationProvider>().fetchNotifications(),
      color: const Color(0xFF0F766E),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        itemCount: grouped.length,
        itemBuilder: (context, index) {
          final group = grouped[index];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(bottom: 12, top: index == 0 ? 0 : 24),
                child: Text(
                  group.title.toUpperCase(),
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF64748B),
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              ...group.items.map((notif) {
                if (notif.type?.toUpperCase().trim() ==
                    'SITE_VISIT_REQUESTED') {
                  return _buildSiteVisitRequestCard(context, notif);
                }
                return _buildNotificationCard(context, notif);
              }),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSiteVisitRequestCard(
    BuildContext context,
    NotificationModel notif,
  ) {
    final siteVisit = notif.toSiteVisitModel();
    final timeStr = notif.createdAt != null
        ? 'Fixora • ${_formatTime(notif.createdAt!)}'
        : 'Fixora • Now';

    return SiteVisitNotificationCard(
      siteVisit: siteVisit,
      type: SiteVisitNotificationType.requested,
      margin: const EdgeInsets.only(bottom: 12),
      timeText: timeStr,
      description: notif.message,
      onSelectDateTime: () async {
        if (!notif.isRead && notif.notificationId != null) {
          try {
            await context.read<NotificationProvider>().markNotificationAsRead(
              notif.notificationId!,
            );
          } catch (e) {
            // Keep notification unread, continue navigation
          }
        }
        if (!context.mounted) return;
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SiteVisitSchedulingScreen(siteVisit: siteVisit),
          ),
        );
        if (context.mounted) {
          context.read<NotificationProvider>().fetchNotifications();
        }
      },
      onDismiss: () async {
        if (!notif.isRead && notif.notificationId != null) {
          try {
            await context.read<NotificationProvider>().markNotificationAsRead(
              notif.notificationId!,
            );
          } catch (e) {
            // Dismiss error handled gracefully
          }
        }
      },
    );
  }

  Widget _buildNotificationCard(BuildContext context, NotificationModel notif) {
    Color iconColor;
    Color iconBgColor;
    IconData iconData;
    String actionText = 'View Details';

    final normType = NotificationModel.normalizeType(notif.type);
    switch (normType) {
      case 'VISITING_SCHEDULE_REQUESTED':
      case 'VISIT_SCHEDULE_REQUESTED':
      case 'SITE_VISIT_SCHEDULING_REQUESTED':
      case 'SITE_VISIT_REQUESTED':
      case 'VISIT_REQUESTED':
      case 'SITE_VISIT':
      case 'SITE_VISIT_UPCOMING':
      case 'SITE_VISIT_COMING_UP':
      case 'SITE_VISIT_SCHEDULED':
      case 'VISIT_UPCOMING':
      case 'VISIT_SCHEDULED':
      case 'VISITING_SCHEDULED':
        iconData = Icons.calendar_today_outlined;
        iconColor = const Color(0xFF0F766E);
        iconBgColor = const Color(0xFFE2F1F0);
        actionText = 'View Details';
        break;
      case 'NEW_PROPOSAL':
      case 'RFQ_SENT':
        iconData = Icons.description;
        iconColor = const Color(0xFF0F766E);
        iconBgColor = const Color(0xFFE2F1F0);
        actionText = 'View Quote';
        break;
      case 'RFQ_UPDATE':
        iconData = Icons.pending_actions;
        iconColor = const Color(0xFF0F766E);
        iconBgColor = const Color(0xFFE2F1F0);
        actionText = 'View Request';
        break;
      case 'PROVIDER_MESSAGE':
        iconData = Icons.chat_bubble_outline;
        iconColor = const Color(0xFF0F766E);
        iconBgColor = const Color(0xFFE2F1F0);
        actionText = 'Open Message';
        break;
      case 'PROPOSAL_ACCEPTED':
        iconData = Icons.check_circle_outline;
        iconColor = const Color(0xFF059669);
        iconBgColor = const Color(0xFFD1FAE5);
        actionText = 'View Project';
        break;
      case 'SCHEDULE_UPDATE':
        iconData = Icons.calendar_today;
        iconColor = const Color(0xFF0F766E);
        iconBgColor = const Color(0xFFE2F1F0);
        actionText = 'View Schedule';
        break;
      case 'PAYMENT_REQUIRED':
      case 'PAYMENT_FAILED':
        iconData = Icons.credit_card;
        iconColor = const Color(0xFFDC2626);
        iconBgColor = const Color(0xFFFEE2E2);
        actionText = 'Review Payment';
        break;
      case 'PROJECT_COMPLETED':
        iconData = Icons.flag_outlined;
        iconColor = const Color(0xFF2563EB);
        iconBgColor = const Color(0xFFDBEAFE);
        actionText = 'Review Completion';
        break;
      case 'RFQ_CLOSED':
        iconData = Icons.lock_outline;
        iconColor = const Color(0xFF475569);
        iconBgColor = const Color(0xFFF1F5F9);
        actionText = 'View Request';
        break;
      default:
        iconData = Icons.notifications_none;
        iconColor = const Color(0xFF64748B);
        iconBgColor = const Color(0xFFF1F5F9);
    }

    return GestureDetector(
      onTap: () async {
        if (!notif.isRead && notif.notificationId != null) {
          try {
            await context.read<NotificationProvider>().markNotificationAsRead(
              notif.notificationId!,
            );
          } catch (e) {
            // Keep notification unread, continue navigation
          }
        }
        if (!context.mounted) return;
        final Map<String, dynamic> data = {
          'type': notif.type,
          'title': notif.title,
          'message': notif.message,
          'referenceId': notif.referenceId,
          'referenceType': notif.referenceType,
          'serviceName': notif.serviceName,
          'requestNumber': notif.requestNumber,
          'providerName': notif.providerName,
          'location': notif.location,
          if (notif.metadata != null) ...notif.metadata!,
        };
        await NotificationNavigationHandler.handleNotificationNavigation(
          globalNavigatorKey,
          data,
          context: context,
        );
        if (context.mounted) {
          context.read<NotificationProvider>().fetchNotifications();
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: notif.isRead ? Colors.white : const Color(0xFFF2FBFA),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: notif.isRead
                ? const Color(0xFFE2E8F0)
                : const Color(0xFFCCFBF1),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconBgColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(iconData, color: iconColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        (notif.type ?? 'NOTIFICATION')
                            .replaceAll('_', ' ')
                            .toUpperCase(),
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: iconColor,
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            notif.createdAt != null
                                ? _formatTime(notif.createdAt!)
                                : 'N/A',
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              color: const Color(0xFF94A3B8),
                            ),
                          ),
                          if (!notif.isRead)
                            Container(
                              margin: const EdgeInsets.only(left: 6),
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: Color(0xFF0F766E),
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    notif.title ?? 'N/A',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    notif.message ?? 'N/A',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () async {
                      if (!notif.isRead && notif.notificationId != null) {
                        try {
                          await context
                              .read<NotificationProvider>()
                              .markNotificationAsRead(notif.notificationId!);
                        } catch (e) {
                          // Keep notification unread, continue navigation
                        }
                      }
                      if (!context.mounted) return;
                      final Map<String, dynamic> data = {
                        'type': notif.type,
                        'title': notif.title,
                        'message': notif.message,
                        'referenceId': notif.referenceId,
                        'referenceType': notif.referenceType,
                        'serviceName': notif.serviceName,
                        'requestNumber': notif.requestNumber,
                        'providerName': notif.providerName,
                        'location': notif.location,
                        if (notif.metadata != null) ...notif.metadata!,
                      };
                      await NotificationNavigationHandler.handleNotificationNavigation(
                        globalNavigatorKey,
                        data,
                        context: context,
                      );
                      if (context.mounted) {
                        context
                            .read<NotificationProvider>()
                            .fetchNotifications();
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                        borderRadius: BorderRadius.circular(100),
                        color: Colors.white,
                      ),
                      child: Text(
                        actionText,
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF0F766E),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final localTime = time.isUtc ? time.toLocal() : time;
    final difference = now.difference(localTime);

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes} min ago';
    } else if (difference.inHours < 24 && now.day == localTime.day) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 2) {
      return DateFormat('h:mm a').format(localTime); // "4:30 PM"
    } else {
      return DateFormat('E').format(localTime); // "Mon", "Tue"
    }
  }

  List<_NotificationGroup> _groupNotificationsByDate(
    List<NotificationModel> notifications,
  ) {
    final today = <NotificationModel>[];
    final yesterday = <NotificationModel>[];
    final earlier = <NotificationModel>[];

    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);
    final yesterdayDate = todayDate.subtract(const Duration(days: 1));

    // Sort all by timestamp descending first
    final sorted = List<NotificationModel>.from(notifications)
      ..sort((a, b) {
        if (a.createdAt == null) return 1;
        if (b.createdAt == null) return -1;
        return b.createdAt!.compareTo(a.createdAt!);
      });

    for (var notif in sorted) {
      if (notif.createdAt == null) {
        earlier.add(notif);
        continue;
      }

      final date = DateTime(
        notif.createdAt!.year,
        notif.createdAt!.month,
        notif.createdAt!.day,
      );
      if (date == todayDate) {
        today.add(notif);
      } else if (date == yesterdayDate) {
        yesterday.add(notif);
      } else {
        earlier.add(notif);
      }
    }

    final groups = <_NotificationGroup>[];
    if (today.isNotEmpty) groups.add(_NotificationGroup('TODAY', today));
    if (yesterday.isNotEmpty) {
      groups.add(_NotificationGroup('YESTERDAY', yesterday));
    }
    if (earlier.isNotEmpty) {
      groups.add(_NotificationGroup('EARLIER THIS WEEK', earlier));
    }

    return groups;
  }
}

class _NotificationGroup {
  final String title;
  final List<NotificationModel> items;

  _NotificationGroup(this.title, this.items);
}
