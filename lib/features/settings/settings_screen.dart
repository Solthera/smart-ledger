import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_tokens.dart';
import '../../data/database/app_database.dart';
import '../../parser/parser_engine.dart';
import '../../providers.dart';
import '../../services/app_update_service.dart';
import '../../services/notification_bridge.dart';
import '../../shared/app_bottom_sheet.dart';
import '../../shared/app_routes.dart';
import '../../shared/sage_hero_scaffold.dart';
import '../categories/manage_categories_screen.dart';
import '../raw_notifications/raw_notifications_screen.dart';
import '../wallets/manage_wallets_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  final NotificationBridge? bridge;

  const SettingsScreen({super.key, this.bridge});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
    with WidgetsBindingObserver {
  late final NotificationBridge _bridge = widget.bridge ?? NotificationBridge();
  bool? _accessEnabled;
  Set<String> _monitoredPackages = ParserEngine.supportedApps.keys
      .where((k) => k != 'com.google.android.gm')
      .toSet();
  bool _gmailBankEnabled = true;
  String _appVersion = '1.0.0';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshStatus();
    _loadAppVersion();
  }

  Future<void> _loadAppVersion() async {
    final v = await ref.read(appUpdateServiceProvider).getCurrentVersion();
    if (mounted) setState(() => _appVersion = v);
  }

  Future<void> _openUpdateConfigSheet() async {
    final currentUrl =
        ref.read(updateSourceUrlStreamProvider).valueOrNull ?? '';
    await showAppBottomSheet<void>(
      context,
      builder: (_) => _UpdateSourceSheet(
        initialSource: currentUrl,
        appVersion: _appVersion,
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshStatus();
    }
  }

  Future<void> _refreshStatus() async {
    try {
      final enabled = await _bridge.isNotificationAccessEnabled();
      final pkgs = await _bridge.getMonitoredPackages();
      final gmail = await _bridge.isGmailBankCaptureEnabled();
      if (mounted) {
        setState(() {
          _accessEnabled = enabled;
          if (pkgs.isNotEmpty) _monitoredPackages = pkgs.toSet();
          _gmailBankEnabled = gmail;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _accessEnabled = false);
    }
  }

  Future<void> _openNotificationSettings() async {
    try {
      await _bridge.openNotificationAccessSettings();
    } catch (_) {}
  }

  Future<void> _toggleGmailBank(bool value) async {
    setState(() => _gmailBankEnabled = value);
    try {
      await _bridge.setGmailBankCaptureEnabled(value);
    } catch (_) {}
  }

  Future<void> _openMonitoredAppsSheet() async {
    final selectableEntries = ParserEngine.supportedApps.entries
        .where((e) => e.key != 'com.google.android.gm')
        .toList();
    final selected = Set<String>.from(_monitoredPackages);

    final updated = await showAppBottomSheet<Set<String>>(
      context,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.xxl,
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.line,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Aplikasi dipantau',
                        style: AppTextStyles.screenTitle,
                      ),
                    ),
                    InkWell(
                      onTap: () => Navigator.of(sheetCtx).pop(),
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: const BoxDecoration(
                          color: AppColors.soft,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          AppIcons.close,
                          size: 18,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 360),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: selectableEntries.length,
                    itemBuilder: (_, i) {
                      final entry = selectableEntries[i];
                      final isChecked = selected.contains(entry.key);
                      return CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        activeColor: AppColors.sage,
                        title: Text(
                          entry.value.$1,
                          style: AppTextStyles.sectionTitle.copyWith(
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          entry.key,
                          style: AppTextStyles.navLabel,
                        ),
                        value: isChecked,
                        onChanged: (v) {
                          setSheetState(() {
                            if (v == true) {
                              selected.add(entry.key);
                            } else {
                              selected.remove(entry.key);
                            }
                          });
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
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
                    onPressed: () => Navigator.of(sheetCtx).pop(selected),
                    child: const Text('Simpan pilihan'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (updated != null && mounted) {
      setState(() => _monitoredPackages = updated);
      try {
        await _bridge.setMonitoredPackages(updated.toList());
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    final rawNotifs = ref.watch(rawNotificationsStreamProvider).valueOrNull ?? [];
    final isEnabled = _accessEnabled ?? false;
    final monitoredCount = _monitoredPackages.length;

    return SageHeroScaffold(
      hero: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.paper,
                    minimumSize: const Size(68, 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(AppIcons.chevronLeft, size: 16),
                      SizedBox(width: 4),
                      Text('Kembali'),
                    ],
                  ),
                ),
                const Expanded(
                  child: Text(
                    'Pengaturan',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.paper,
                    ),
                  ),
                ),
                const SizedBox(width: 68),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            InkWell(
              onTap: _openNotificationSettings,
              borderRadius: BorderRadius.circular(AppRadius.heroCard),
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.paper.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppRadius.heroCard),
                  border: Border.all(
                    color: AppColors.paper.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Akses Notifikasi',
                            style: AppTextStyles.sectionTitle.copyWith(
                              color: AppColors.paper,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$monitoredCount aplikasi bank & e-wallet dipantau',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.paper.withValues(alpha: 0.9),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.paper,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Text(
                        isEnabled ? 'Aktif' : 'Belum aktif',
                        style: AppTextStyles.caption.copyWith(
                          color: isEnabled
                              ? AppColors.sageInk
                              : AppColors.warning,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      sheetBody: ListView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        children: [
          const Text('Kategori & Pencatatan', style: AppTextStyles.caption),
          const SizedBox(height: AppSpacing.sm),
          _SettingsGroup(
            children: [
              _SettingsRow(
                title: 'Kelola kategori',
                subtitle: 'Pengeluaran, Pemasukan, Tagihan',
                trailingText: 'Atur',
                trailingColor: AppColors.sageInk,
                showChevron: true,
                onTap: () => AppRoutes.pushSlide(
                  context,
                  const ManageCategoriesScreen(),
                ),
              ),
              const Divider(height: 1, color: AppColors.line),
              _SettingsRow(
                title: 'Kelola dompet',
                subtitle: 'Atur rekening, e-wallet & tunai',
                trailingText: 'Atur',
                trailingColor: AppColors.sageInk,
                showChevron: true,
                onTap: () => AppRoutes.pushSlide(
                  context,
                  const ManageWalletsScreen(),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          const Text('Notifikasi & Capture', style: AppTextStyles.caption),
          const SizedBox(height: AppSpacing.sm),
          _SettingsGroup(
            children: [
              _SettingsRow(
                title: 'Notifikasi mentah',
                subtitle: 'Log notifikasi yang tertangkap sebelum diproses',
                trailingText: '${rawNotifs.length}',
                showChevron: true,
                onTap: () => AppRoutes.pushSlide(
                  context,
                  RawNotificationsScreen(bridge: _bridge),
                ),
              ),
              const Divider(height: 1, color: AppColors.line),
              _SettingsRow(
                title: 'Aplikasi dipantau',
                subtitle: "Livin' Mandiri, wondr BNI, Bank Jago, GoPay, dll.",
                trailingText: '$monitoredCount aplikasi',
                showChevron: true,
                onTap: _openMonitoredAppsSheet,
              ),
              const Divider(height: 1, color: AppColors.line),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Email transaksi bank (Gmail)',
                            style: AppTextStyles.sectionTitle.copyWith(
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Tangkap notifikasi email dari bank secara lokal tanpa login',
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _gmailBankEnabled,
                      activeThumbColor: AppColors.paper,
                      activeTrackColor: AppColors.sage,
                      onChanged: _toggleGmailBank,
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.line),
              _SettingsRow(
                title: 'Tes notifikasi pengingat',
                subtitle: 'Kirim contoh notifikasi jatuh tempo (H-3, H-1, Hari H)',
                trailingText: 'Kirim',
                trailingColor: AppColors.sageInk,
                showChevron: true,
                onTap: () => ref
                    .read(billNotificationServiceProvider)
                    .showTestNotification(),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          const Text('Parser & AI Fallback', style: AppTextStyles.caption),
          const SizedBox(height: AppSpacing.sm),
          const _SettingsGroup(
            children: [
              // TODO(Fase 6): wire LLM fallback toggle and secure API key storage.
              _SettingsRow(
                title: 'Parser LLM (Fallback)',
                subtitle: 'Gunakan AI saat regex gagal',
                badgeText: 'Segera hadir',
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          const Text('Data & Privasi', style: AppTextStyles.caption),
          const SizedBox(height: AppSpacing.sm),
          _SettingsGroup(
            children: [
              const _SettingsRow(
                title: 'Penyimpanan lokal',
                trailingText: '100% di HP ini',
                trailingColor: AppColors.sageInk,
              ),
              const Divider(height: 1, color: AppColors.line),
              _SettingsRow(
                title: 'Pembaruan aplikasi',
                subtitle: 'Cek update online via GitHub Releases / URL JSON',
                trailingText: 'v$_appVersion',
                trailingColor: AppColors.sageInk,
                showChevron: true,
                onTap: _openUpdateConfigSheet,
              ),
              const Divider(height: 1, color: AppColors.line),
              // TODO(Fase lanjutan): implement CSV export.
              const _SettingsRow(
                title: 'Ekspor data (CSV)',
                badgeText: 'Segera hadir',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  final List<Widget> children;

  const _SettingsGroup({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.soft,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(children: children),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? trailingText;
  final Color? trailingColor;
  final String? badgeText;
  final bool showChevron;
  final VoidCallback? onTap;

  const _SettingsRow({
    required this.title,
    this.subtitle,
    this.trailingText,
    this.trailingColor,
    this.badgeText,
    this.showChevron = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 54),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.sectionTitle.copyWith(fontSize: 14),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(subtitle!, style: AppTextStyles.caption),
                    ],
                  ],
                ),
              ),
              if (badgeText != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.paper,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Text(badgeText!, style: AppTextStyles.caption),
                )
              else if (trailingText != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      trailingText!,
                      style: AppTextStyles.caption.copyWith(
                        color: trailingColor ?? AppColors.inkMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (showChevron) ...[
                      const SizedBox(width: 6),
                      const Icon(
                        AppIcons.chevronRight,
                        size: 16,
                        color: AppColors.inkMuted,
                      ),
                    ],
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UpdateSourceSheet extends ConsumerStatefulWidget {
  final String initialSource;
  final String appVersion;

  const _UpdateSourceSheet({
    required this.initialSource,
    required this.appVersion,
  });

  @override
  ConsumerState<_UpdateSourceSheet> createState() => _UpdateSourceSheetState();
}

class _UpdateSourceSheetState extends ConsumerState<_UpdateSourceSheet> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialSource,
  );
  bool _checking = false;
  String? _statusText;
  AppUpdateInfo? _foundUpdate;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _saveAndCheck() async {
    setState(() {
      _checking = true;
      _statusText = null;
      _foundUpdate = null;
    });
    final value = _controller.text.trim();
    final db = ref.read(databaseProvider);
    await db
        .into(db.settings)
        .insertOnConflictUpdate(
          SettingsCompanion(
            key: const Value('update_source_url'),
            value: Value(value),
          ),
        );
    ref.invalidate(availableUpdateProvider);

    if (value.isEmpty) {
      if (mounted) {
        setState(() {
          _checking = false;
          _statusText = 'Sumber update dikosongkan (mode offline penuh).';
        });
      }
      return;
    }

    final update = await ref
        .read(appUpdateServiceProvider)
        .checkForUpdate(value);
    if (!mounted) return;
    setState(() {
      _checking = false;
      _foundUpdate = update;
      _statusText = update != null
          ? 'Versi baru v${update.latestVersion} tersedia!'
          : 'Sudah menggunakan versi terbaru (v${widget.appVersion}) atau sumber belum tersedia.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
        AppSpacing.xl,
        MediaQuery.of(context).viewInsets.bottom + AppSpacing.xxl,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.line,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Pembaruan aplikasi',
                      style: AppTextStyles.screenTitle,
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.of(context).pop(),
                    customBorder: const CircleBorder(),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                        color: AppColors.soft,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        AppIcons.close,
                        size: 18,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Versi terpasang: v${widget.appVersion}. Isi repo GitHub (mis. username/catat-uang) atau URL version.json untuk mengaktifkan badge Update di Beranda.',
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _controller,
                decoration: const InputDecoration(
                  labelText: 'Repo GitHub / URL manifest update',
                  hintText: 'Contoh: farel/catat-uang',
                ),
              ),
              if (_statusText != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _statusText!,
                  style: AppTextStyles.caption.copyWith(
                    color: _foundUpdate != null
                        ? AppColors.sageInk
                        : AppColors.inkSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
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
                  onPressed: _checking ? null : _saveAndCheck,
                  child: _checking
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.paper,
                          ),
                        )
                      : const Text('Simpan & cek pembaruan'),
                ),
              ),
              if (_foundUpdate != null) ...[
                const SizedBox(height: AppSpacing.sm),
                SizedBox(
                  height: 48,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.sageInk,
                      side: const BorderSide(color: AppColors.sage),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.chip),
                      ),
                    ),
                    onPressed: () => ref
                        .read(appUpdateServiceProvider)
                        .downloadAndInstall(_foundUpdate!.apkUrl),
                    child: Text('Unduh & Install v${_foundUpdate!.latestVersion}'),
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
