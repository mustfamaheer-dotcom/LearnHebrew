import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/israel_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/widgets/engrew_button.dart';
import '../../data/student_extras_repository.dart';
import '../../domain/entities/student_models.dart';
import '../providers/student_core_providers.dart';

/// Full-parity **Liquid Glass** Session Wallet, Active Quotas, Transaction Ledger,
/// Official Receipt Viewer, Package Catalog, Promo Coupon Validator & Level Exams entry.
class StudentWalletScreen extends ConsumerStatefulWidget {
  const StudentWalletScreen({super.key});

  @override
  ConsumerState<StudentWalletScreen> createState() =>
      _StudentWalletScreenState();
}

class _StudentWalletScreenState extends ConsumerState<StudentWalletScreen> {
  String _filter = 'ALL';
  String _search = '';

  void _openBuyPackageSheet() {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _BuyPackageSheet(),
    );
  }

  void _openReceiptSheet(WalletTransactionItem tx) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ReceiptSheet(tx: tx),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final localeCode = ref.watch(localeProvider).languageCode;
    final walletAsync = ref.watch(studentWalletProvider);
    final dashboard = ref.watch(studentDashboardProvider).value;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Wallet & Receipts'),
        actions: [
          IconButton(
            tooltip: 'Level Exams',
            icon: const Icon(Icons.quiz_outlined),
            onPressed: () => context.push(AppRoutes.studentExams),
          ),
          const SizedBox(width: EngrewSpacing.xs),
        ],
      ),
      body: EngrewAmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(studentWalletProvider);
              ref.invalidate(studentDashboardProvider);
              await ref.read(studentWalletProvider.future);
            },
            child: walletAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text(err.toString())),
              data: (wallet) {
                final filtered = wallet.transactions
                    .where((tx) {
                      final type = tx.type.toUpperCase();
                      if (_filter == 'BOOKINGS' && !type.contains('BOOKING')) {
                        return false;
                      }
                      if (_filter == 'DEPOSITS' &&
                          !type.contains('PACKAGE') &&
                          !(type.contains('ADJUST') && tx.isCredit)) {
                        return false;
                      }
                      if (_filter == 'REFUNDS' && !type.contains('REFUND')) {
                        return false;
                      }
                      if (_search.trim().isNotEmpty) {
                        final q = _search.toLowerCase();
                        return tx.title.toLowerCase().contains(q) ||
                            tx.type.toLowerCase().contains(q) ||
                            tx.deltaLabel.toLowerCase().contains(q);
                      }
                      return true;
                    })
                    .toList(growable: false);

                return ListView(
                  padding: const EdgeInsets.fromLTRB(
                    EngrewSpacing.lg,
                    EngrewSpacing.sm,
                    EngrewSpacing.lg,
                    64,
                  ),
                  children: [
                    // Active Session Quotas Card
                    if (dashboard != null &&
                        dashboard.sessionBalances.isNotEmpty) ...[
                      LiquidGlassSurface(
                        forceGlass: true,
                        borderRadius: 22,
                        padding: const EdgeInsets.all(EngrewSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.sessionBalancesTitle,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: EngrewSpacing.sm),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final sb in dashboard.sessionBalances)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(14),
                                      color: EngrewColors.teal600.withValues(
                                        alpha: 0.14,
                                      ),
                                      border: Border.all(
                                        color: const Color(0xFFD4AF37)
                                            .withValues(alpha: 0.4),
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          '${sb.labelForLocale(localeCode)} · ${sb.balance} left',
                                          style: theme.textTheme.labelMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w800,
                                              ),
                                        ),
                                        if (sb.expiresAt != null)
                                          Text(
                                            'Exp: ${IsraelTime.formatDateShort(sb.expiresAt!)}',
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                                  color: EngrewColors.goldText(
                                                    theme.brightness,
                                                  ),
                                                ),
                                          ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: EngrewSpacing.md),
                    ],

                    Row(
                      children: [
                        Expanded(
                          child: _SummaryStat(
                            icon: Icons.south_west_rounded,
                            label: l10n.walletSummaryDeposited,
                            value: '${wallet.deposited}',
                            color: EngrewColors.liveLight,
                          ),
                        ),
                        const SizedBox(width: EngrewSpacing.sm),
                        Expanded(
                          child: _SummaryStat(
                            icon: Icons.north_east_rounded,
                            label: l10n.walletSummarySpent,
                            value: '${wallet.spent}',
                            color: EngrewColors.teal400,
                          ),
                        ),
                        const SizedBox(width: EngrewSpacing.sm),
                        Expanded(
                          child: _SummaryStat(
                            icon: Icons.replay_rounded,
                            label: l10n.walletSummaryRefunded,
                            value: '${wallet.refunded}',
                            color: EngrewColors.goldText(theme.brightness),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: EngrewSpacing.md),

                    // Primary Quick Actions Row
                    Row(
                      children: [
                        Expanded(
                          child: EngrewButton(
                            label: 'Packages & Coupons',
                            icon: Icons.add_card_rounded,
                            variant: EngrewButtonVariant.accent,
                            onPressed: _openBuyPackageSheet,
                          ),
                        ),
                        const SizedBox(width: EngrewSpacing.sm),
                        Expanded(
                          child: SizedBox(
                            height: 50,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                side: BorderSide(
                                  color: isDark
                                      ? Colors.white.withValues(alpha: 0.2)
                                      : EngrewColors.teal900.withValues(
                                          alpha: 0.2,
                                        ),
                                ),
                              ),
                              onPressed: () =>
                                  context.push(AppRoutes.studentExams),
                              icon: Icon(
                                Icons.quiz_outlined,
                                size: 18,
                                color: EngrewColors.goldText(theme.brightness),
                              ),
                              label: const Text(
                                'Level Exams',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: EngrewSpacing.lg),

                    // Search Bar
                    TextField(
                      onChanged: (v) => setState(() => _search = v),
                      onTapOutside: (_) =>
                          FocusManager.instance.primaryFocus?.unfocus(),
                      decoration: InputDecoration(
                        hintText: 'Search transactions...',
                        prefixIcon: const Icon(Icons.search_rounded),
                        filled: true,
                        fillColor: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : Colors.white.withValues(alpha: 0.72),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(EngrewRadii.pill),
                          borderSide: BorderSide(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.12)
                                : EngrewColors.teal900.withValues(alpha: 0.14),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(EngrewRadii.pill),
                          borderSide: BorderSide(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.12)
                                : EngrewColors.teal900.withValues(alpha: 0.14),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(EngrewRadii.pill),
                          borderSide: const BorderSide(
                            color: Color(0xFFD4AF37),
                            width: 1.3,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.sm),

                    // Balanced 4-Column Frosted Segmented Filter
                    LiquidGlassSurface(
                      forceGlass: true,
                      borderRadius: EngrewRadii.pill,
                      padding: const EdgeInsets.all(4),
                      child: Row(
                        children: [
                          for (final f in const [
                            ('ALL', 'All'),
                            ('BOOKINGS', 'Bookings'),
                            ('DEPOSITS', 'Deposits'),
                            ('REFUNDS', 'Refunds'),
                          ])
                            Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => setState(() => _filter = f.$1),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 9,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(
                                      EngrewRadii.pill,
                                    ),
                                    color: _filter == f.$1
                                        ? EngrewColors.olive500
                                        : Colors.transparent,
                                  ),
                                  child: Text(
                                    f.$2,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          fontSize: 12,
                                          fontWeight: _filter == f.$1
                                              ? FontWeight.w800
                                              : FontWeight.w600,
                                          color: _filter == f.$1
                                              ? Colors.white
                                              : null,
                                        ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.lg),

                    if (filtered.isEmpty)
                      LiquidGlassSurface(
                        forceGlass: true,
                        borderRadius: 26,
                        padding: const EdgeInsets.all(EngrewSpacing.xxl),
                        child: Column(
                          children: [
                            Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: EngrewColors.teal500.withValues(
                                  alpha: 0.16,
                                ),
                                border: Border.all(
                                  color: EngrewColors.teal400.withValues(
                                    alpha: 0.35,
                                  ),
                                ),
                              ),
                              child: const Icon(
                                Icons.receipt_long_outlined,
                                color: EngrewColors.teal400,
                                size: 28,
                              ),
                            ),
                            const SizedBox(height: EngrewSpacing.md),
                            Text(
                              l10n.transactionsEmpty,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Purchase a lesson package or book a 1-on-1 session to track receipts and refunds here.',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: EngrewColors.mutedText(theme.brightness),
                                height: 1.35,
                              ),
                            ),
                            const SizedBox(height: EngrewSpacing.lg),
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: EngrewColors.teal600,
                                foregroundColor: Colors.white,
                                shape: const StadiumBorder(),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 12,
                                ),
                              ),
                              onPressed: _openBuyPackageSheet,
                              icon: const Icon(
                                Icons.add_card_rounded,
                                size: 18,
                              ),
                              label: const Text('Browse Packages'),
                            ),
                          ],
                        ),
                      )
                    else
                      for (final tx in filtered)
                        Padding(
                          padding: const EdgeInsets.only(
                            bottom: EngrewSpacing.sm,
                          ),
                          child: LiquidGlassSurface(
                            forceGlass: true,
                            borderRadius: 20,
                            padding: EdgeInsets.zero,
                            child: ListTile(
                              onTap: () => _openReceiptSheet(tx),
                              leading: CircleAvatar(
                                backgroundColor:
                                    (tx.isCredit
                                            ? EngrewColors.liveLight
                                            : EngrewColors.teal400)
                                        .withValues(alpha: 0.16),
                                child: Icon(
                                  tx.isCredit
                                      ? Icons.arrow_downward_rounded
                                      : Icons.arrow_upward_rounded,
                                  color: tx.isCredit
                                      ? EngrewColors.liveLight
                                      : EngrewColors.teal400,
                                ),
                              ),
                              title: Text(
                                tx.title,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                '${IsraelTime.formatDateShort(tx.createdAt)} · Tap for receipt',
                                style: theme.textTheme.labelSmall,
                              ),
                              trailing: Text(
                                tx.deltaLabel,
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: tx.isCredit
                                      ? EngrewColors.liveLight
                                      : EngrewColors.goldText(theme.brightness),
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LiquidGlassSurface(
      forceGlass: true,
      borderRadius: 20,
      padding: const EdgeInsets.symmetric(
        horizontal: EngrewSpacing.sm,
        vertical: EngrewSpacing.md,
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}

class _ReceiptSheet extends StatelessWidget {
  const _ReceiptSheet({required this.tx});

  final WalletTransactionItem tx;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.all(EngrewSpacing.md),
      padding: const EdgeInsets.all(EngrewSpacing.xl),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF061A22) : Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: const Color(0xFFD4AF37).withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.receipt_long_rounded,
                color: EngrewColors.goldText(theme.brightness),
              ),
              const SizedBox(width: 8),
              Text(
                'Official Receipt',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const Divider(),
          _ReceiptRow(
            'Ref ID',
            tx.id.length > 10 ? tx.id.substring(0, 10) : tx.id,
          ),
          _ReceiptRow('Type', tx.type),
          _ReceiptRow('Description', tx.title),
          _ReceiptRow('Amount', tx.deltaLabel),
          _ReceiptRow('Date', IsraelTime.formatDateShort(tx.createdAt)),
          const SizedBox(height: EngrewSpacing.md),
          EngrewButton(
            label: 'Done',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: EngrewColors.mutedText(theme.brightness),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BuyPackageSheet extends ConsumerStatefulWidget {
  const _BuyPackageSheet();

  @override
  ConsumerState<_BuyPackageSheet> createState() => _BuyPackageSheetState();
}

class _BuyPackageSheetState extends ConsumerState<_BuyPackageSheet> {
  final _couponCtrl = TextEditingController();
  CouponValidationResult? _appliedCoupon;
  bool _checkingCoupon = false;

  @override
  void dispose() {
    _couponCtrl.dispose();
    super.dispose();
  }

  Future<void> _validateCoupon() async {
    if (_couponCtrl.text.trim().isEmpty) return;
    setState(() => _checkingCoupon = true);
    try {
      final res = await ref
          .read(studentExtrasRepositoryProvider)
          .validateCoupon(code: _couponCtrl.text.trim());
      if (mounted) {
        setState(() => _appliedCoupon = res);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Coupon ${res.code} applied!')));
      }
    } on AppFailure catch (e) {
      if (mounted) {
        setState(() => _appliedCoupon = null);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _checkingCoupon = false);
    }
  }

  Future<void> _contactWhatsAppForPackage(PackageCatalogItem pkg) async {
    final discounted = _discountedPrice(pkg.price);
    final couponNote = _appliedCoupon != null
        ? ' (Coupon: ${_appliedCoupon!.code})'
        : '';
    final message = Uri.encodeComponent(
      'Hello Engrew! I would like to activate the "${pkg.name}" package (${pkg.lessonsCount} lessons — ${pkg.currency} ${discounted.toStringAsFixed(0)})$couponNote.',
    );
    final uri = Uri.parse('https://wa.me/972547919168?text=$message');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  double _discountedPrice(double basePrice) {
    final coupon = _appliedCoupon;
    if (coupon == null) return basePrice;
    if (coupon.discountPercent > 0) {
      return (basePrice * (1 - coupon.discountPercent / 100)).clamp(
        0,
        basePrice,
      );
    }
    if (coupon.discountAmount > 0) {
      return (basePrice - coupon.discountAmount).clamp(0, basePrice);
    }
    return basePrice;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final localeCode = ref.watch(localeProvider).languageCode;
    final pkgsAsync = ref.watch(packagesCatalogProvider);

    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      maxChildSize: 0.92,
      minChildSize: 0.45,
      builder: (_, scrollCtrl) => Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF061A22) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.all(EngrewSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'Lesson Packages & Coupons',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: EngrewSpacing.sm),

            // Coupon Input Row
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _couponCtrl,
                    decoration: InputDecoration(
                      hintText: 'Promo coupon code',
                      filled: true,
                      fillColor: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : EngrewColors.teal900.withValues(alpha: 0.06),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _checkingCoupon ? null : _validateCoupon,
                  child: Text(_checkingCoupon ? '...' : 'Apply'),
                ),
              ],
            ),
            if (_appliedCoupon != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Applied: ${_appliedCoupon!.code} (${_appliedCoupon!.discountPercent > 0 ? '${_appliedCoupon!.discountPercent.round()}% off' : '-${_appliedCoupon!.discountAmount.round()}'})',
                  style: const TextStyle(
                    color: EngrewColors.liveLight,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            const SizedBox(height: EngrewSpacing.md),

            Expanded(
              child: pkgsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Center(child: Text(err.toString())),
                data: (pkgs) => ListView.separated(
                  controller: scrollCtrl,
                  itemCount: pkgs.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: EngrewSpacing.sm),
                  itemBuilder: (_, idx) {
                    final pkg = pkgs[idx];
                    final finalPrice = _discountedPrice(pkg.price);
                    return LiquidGlassSurface(
                      forceGlass: true,
                      borderRadius: 20,
                      padding: const EdgeInsets.all(EngrewSpacing.md),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        pkg.localizedName(localeCode),
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                    if (pkg.isPopular) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          color: const Color(0xFFD4AF37)
                                              .withValues(alpha: 0.2),
                                        ),
                                        child: Text(
                                          'Popular',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                            color: EngrewColors.goldText(
                                              theme.brightness,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${pkg.lessonsCount} lessons · ${pkg.validityDays} days validity',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: EngrewColors.mutedText(
                                      theme.brightness,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: () => _contactWhatsAppForPackage(pkg),
                            child: Text(
                              '${pkg.currency} ${finalPrice.round()}',
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
