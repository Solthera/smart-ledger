import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_tokens.dart';
import '../../data/database/app_database.dart';
import '../../providers.dart';
import '../../services/notification_bridge.dart';
import '../../shared/formatters.dart';

class RawNotificationsScreen extends ConsumerWidget {
  final NotificationBridge? bridge;

  const RawNotificationsScreen({super.key, this.bridge});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncNotifs = ref.watch(rawNotificationsStreamProvider);

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(
        backgroundColor: AppColors.paper,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Notifikasi mentah',
              style: AppTextStyles.sectionTitle,
            ),
            Text(
              'Data mentah, belum diproses',
              style: AppTextStyles.caption,
            ),
          ],
        ),
      ),
      body: asyncNotifs.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: Text('Gagal memuat notifikasi: $err', style: AppTextStyles.body),
          ),
        ),
        data: (items) {
          if (items.isEmpty) {
            return _EmptyRawNotifications(
              onOpenSettings: () async {
                try {
                  await (bridge ?? NotificationBridge())
                      .openNotificationAccessSettings();
                } catch (_) {}
              },
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.lg),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (_, index) => _RawNotifCard(item: items[index]),
          );
        },
      ),
    );
  }
}

class _RawNotifCard extends StatelessWidget {
  final RawNotification item;

  const _RawNotifCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.soft,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.packageName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.sageInk,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: AppColors.warningTint,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(color: AppColors.warningBorder),
                ),
                child: Text(
                  item.parseStatus,
                  style: AppTextStyles.navLabel.copyWith(
                    color: AppColors.warning,
                  ),
                ),
              ),
            ],
          ),
          if (item.title.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              item.title,
              style: AppTextStyles.sectionTitle.copyWith(fontSize: 14),
            ),
          ],
          if (item.body.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(item.body, style: AppTextStyles.body),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(formatDayTime(item.receivedAt), style: AppTextStyles.caption),
        ],
      ),
    );
  }
}

class _EmptyRawNotifications extends StatelessWidget {
  final VoidCallback onOpenSettings;

  const _EmptyRawNotifications({required this.onOpenSettings});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: AppColors.sageTint,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Icon(AppIcons.bell, size: 28, color: AppColors.sageInk),
            ),
            const SizedBox(height: AppSpacing.lg),
            const Text(
              'Belum ada notifikasi masuk',
              textAlign: TextAlign.center,
              style: AppTextStyles.screenTitle,
            ),
            const SizedBox(height: AppSpacing.sm),
            const Text(
              'Pastikan izin akses notifikasi sudah aktif untuk menangkap notifikasi bank dan e-wallet.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body,
            ),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.charcoal,
                  foregroundColor: AppColors.paper,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.chip),
                  ),
                ),
                onPressed: onOpenSettings,
                child: const Text('Buka Pengaturan Notifikasi'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
