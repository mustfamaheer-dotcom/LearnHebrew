import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_failure.dart';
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

/// Full-parity **Liquid Glass** Session Wallet, Transaction Ledger, Official
/// Receipt Viewer, Package Store, Promo Coupon Validator & Level Exams entry.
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
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _BuyPackageSheet(),
    );
  }

  void _openReceiptSheet(WalletTransactionItem tx) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _ReceiptSheet(tx: tx),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final walletAsync = ref.watch(studentWalletProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(l10n.walletTitle),
        actions: [
          IconButton(
            tooltip: 'Level Exams',
            icon: const Icon(Icons.quiz_outlined),
            onPressed: () => context.push(AppRoutes.studentExams),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: EngrewSpacing.md),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: EngrewColors.olive500,
                foregroundColor: Colors.white,
                visualDensity: VisualDensity.compact,
              ),
              onPressed: _openBuyPackageSheet,
              icon: const Icon(Icons.add_card_rounded, size: 16),
              label: const Text('Packages'),
            ),
          ),
        ],
      ),
      body: EngrewAmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () async => ref.invalidate(studentWalletProvider),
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
                    Row(
                      children: [
                        Expanded(
                          child: _SummaryStat(
                            label: l10n.walletSummaryDeposited,
                            value: '${wallet.deposited}',
                            color: EngrewColors.liveLight,
                          ),
                        ),
                        const SizedBox(width: EngrewSpacing.sm),
                        Expanded(
                          child: _SummaryStat(
                            label: l10n.walletSummarySpent,
                            value: '${wallet.spent}',
                            color: EngrewColors.teal400,
                          ),
                        ),
                        const SizedBox(width: EngrewSpacing.sm),
                        Expanded(
                          child: _SummaryStat(
                            label: l10n.walletSummaryRefunded,
                            value: '${wallet.refunded}',
                            color: const Color(0xFFF6DE96),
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
                        fillColor: Colors.white.withValues(alpha: 0.08),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(EngrewRadii.pill),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.sm),

                    // Type Filter Chips
                    SizedBox(
                      height: 38,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          for (final f in const [
                            ('ALL', 'All'),
                            ('BOOKINGS', 'Bookings'),
                            ('DEPOSITS', 'Deposits'),
                            ('REFUNDS', 'Refunds'),
                          ])
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(f.$2),
                                selected: _filter == f.$1,
                                onSelected: (_) =>
                                    setState(() => _filter = f.$1),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.md),

                    if (filtered.isEmpty)
                      LiquidGlassSurface(
                        forceGlass: true,
                        borderRadius: 22,
                        padding: const EdgeInsets.all(EngrewSpacing.xl),
                        child: Text(
                          l10n.transactionsEmpty,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium,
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
                                      : const Color(0xFFF6DE96),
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
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LiquidGlassSurface(
      forceGlass: true,
      borderRadius: 20,
      padding: const EdgeInsets.all(EngrewSpacing.md),
      child: Column(
        children: [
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
    return Container(
      margin: const EdgeInsets.all(EngrewSpacing.md),
      padding: const EdgeInsets.all(EngrewSpacing.xl),
      decoration: BoxDecoration(
        color: const Color(0xFF061A22),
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
              const Icon(Icons.receipt_long_rounded, color: Color(0xFFF6DE96)),
              const SizedBox(width: 8),
              Text(
                'Official Receipt',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.close_rounded, color: Colors.white),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const Divider(color: Colors.white24),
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.white60)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: Colors.white,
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
  final _notesCtrl = TextEditingController();
  CouponValidationResult? _appliedCoupon;
  bool _checkingCoupon = false;
  bool _submitting = false;

  @override
  void dispose() {
    _couponCtrl.dispose();
    _notesCtrl.dispose();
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

  Future<void> _requestPackage(PackageCatalogItem pkg) async {
    setState(() => _submitting = true);
    try {
      await ref
          .read(studentExtrasRepositoryProvider)
          .submitPackagePaymentRequest(
            packageId: pkg.id,
            amount: pkg.price,
            currency: pkg.currency,
            notes: [
              if (_appliedCoupon != null) 'Coupon: ${_appliedCoupon!.code}',
              if (_notesCtrl.text.trim().isNotEmpty) _notesCtrl.text.trim(),
            ].join(' | '),
          );
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Payment request submitted for ${pkg.name}.')),
        );
      }
    } on AppFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pkgsAsync = ref.watch(packagesCatalogProvider);

    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      maxChildSize: 0.92,
      minChildSize: 0.45,
      builder: (_, scrollCtrl) => Container(
        decoration: const BoxDecoration(
          color: Color(0xFF061A22),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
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
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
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
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Promo coupon code',
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.08),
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
                  'Applied: ${_appliedCoupon!.code} (${_appliedCoupon!.discountPercent.round()}% off)',
                  style: const TextStyle(
                    color: EngrewColors.liveLight,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            const SizedBox(height: EngrewSpacing.md),

            TextField(
              controller: _notesCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Payment reference / bank note (optional)',
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.06),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: EngrewSpacing.md),

            Expanded(
              child: pkgsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Center(
                  child: Text(
                    err.toString(),
                    style: const TextStyle(color: Colors.white70),
                  ),
                ),
                data: (pkgs) => ListView.separated(
                  controller: scrollCtrl,
                  itemCount: pkgs.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: EngrewSpacing.sm),
                  itemBuilder: (_, idx) {
                    final pkg = pkgs[idx];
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
                                Text(
                                  pkg.name,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${pkg.lessonsCount} lessons · ${pkg.validityDays} days validity',
                                  style: const TextStyle(
                                    color: Colors.white60,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: _submitting
                                ? null
                                : () => _requestPackage(pkg),
                            child: Text('${pkg.currency} ${pkg.price.round()}'),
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
