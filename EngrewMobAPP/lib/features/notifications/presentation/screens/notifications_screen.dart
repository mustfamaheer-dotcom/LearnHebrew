import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/israel_time.dart';
import '../../data/notifications_repository.dart';

/// App-bar Notification Bell showing live unread badge count.
class NotificationBellButton extends ConsumerWidget {
  const NotificationBellButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread =
        ref.watch(notificationsInboxProvider).value?.unreadCount ?? 0;

    return IconButton(
      tooltip: 'Notifications',
      onPressed: () => context.push(AppRoutes.notifications),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text(unread > 99 ? '99+' : '$unread'),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}

/// Real-time Notification Center Inbox (`S50`) with swipe-to-delete and
/// `Mark All Read`.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final localeCode = ref.watch(localeProvider).languageCode;
    final inboxAsync = ref.watch(notificationsInboxProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          TextButton(
            onPressed: () async {
              try {
                await ref.read(notificationsRepositoryProvider).markAllRead();
                ref.invalidate(notificationsInboxProvider);
              } on AppFailure catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(e.message)));
                }
              }
            },
            child: const Text('Read All'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(notificationsInboxProvider);
          await ref.read(notificationsInboxProvider.future);
        },
        child: inboxAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text(err.toString())),
          data: (inbox) {
            if (inbox.items.isEmpty) {
              return ListView(
                padding: const EdgeInsets.all(EngrewSpacing.xxl),
                children: const [Center(child: Text('No notifications yet.'))],
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(EngrewSpacing.lg),
              itemCount: inbox.items.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: EngrewSpacing.sm),
              itemBuilder: (ctx, i) {
                final item = inbox.items[i];
                return Dismissible(
                  key: ValueKey(item.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: AlignmentDirectional.centerEnd,
                    padding: const EdgeInsets.symmetric(
                      horizontal: EngrewSpacing.xl,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.error.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(EngrewRadii.lg),
                    ),
                    child: Icon(
                      Icons.delete_outline_rounded,
                      color: theme.colorScheme.error,
                    ),
                  ),
                  onDismissed: (_) async {
                    await ref
                        .read(notificationsRepositoryProvider)
                        .deleteNotification(item.id);
                    ref.invalidate(notificationsInboxProvider);
                  },
                  child: Card(
                    color: item.isRead
                        ? null
                        : theme.colorScheme.primaryContainer.withValues(
                            alpha: 0.35,
                          ),
                    child: ListTile(
                      leading: Icon(
                        Icons.notifications_rounded,
                        color: item.isRead
                            ? EngrewColors.slate400
                            : EngrewColors.teal600,
                      ),
                      title: Text(
                        item.localizedTitle(localeCode),
                        style: theme.textTheme.titleMedium,
                      ),
                      subtitle: Text(
                        '${item.localizedBody(localeCode)}\n'
                        '${IsraelTime.formatDateShort(item.createdAt)} · '
                        '${IsraelTime.format12h(item.createdAt)}',
                        style: theme.textTheme.bodyMedium,
                      ),
                      isThreeLine: true,
                      onTap: item.isRead
                          ? null
                          : () async {
                              await ref
                                  .read(notificationsRepositoryProvider)
                                  .markRead(item.id);
                              ref.invalidate(notificationsInboxProvider);
                            },
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
