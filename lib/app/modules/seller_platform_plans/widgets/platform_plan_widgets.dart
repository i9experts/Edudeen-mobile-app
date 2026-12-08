import 'package:book_store_app/app/components/custom_confirm_dialog.dart';
import 'package:book_store_app/app/data/models/platform_plans/platform_addon_model.dart';
import 'package:book_store_app/app/data/models/platform_plans/platform_entitlements_model.dart';
import 'package:book_store_app/app/data/models/platform_plans/platform_invoice_model.dart';
import 'package:book_store_app/app/data/models/platform_plans/platform_plan_model.dart';
import 'package:book_store_app/app/data/models/platform_plans/platform_subscription_model.dart';
import 'package:book_store_app/app/modules/seller_platform_plans/controllers/seller_platform_plans_controller.dart';
import 'package:book_store_app/app/modules/seller/widgets/seller_sheet.dart';
import 'package:book_store_app/core/theme/base_spacing.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_seller.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

String _fmtDate(DateTime? d) => d == null ? '—' : DateFormat('MMM d, yyyy').format(d);

// ── Current plan card ────────────────────────────────────────────────────────

/// Read-only plan status (no price, no actions, no links) shown while
/// [AppFeatures.digitalPurchases] is off.
class PlanStatusCard extends StatelessWidget {
  final PlatformSubscriptionModel sub;
  const PlanStatusCard({super.key, required this.sub});

  String get _statusLabel => switch (sub.status) {
        'active' => 'Active',
        'trialing' => 'Trial',
        'past_due' => 'Not active',
        'expired' => 'Expired',
        'canceled' || 'cancelled' => 'Canceled',
        final s => s.isEmpty ? 'Canceled' : '${s[0].toUpperCase()}${s.substring(1).replaceAll('_', ' ')}',
      };

  LuxeTone get _tone => switch (sub.status) {
        'active' => LuxeTone.ok,
        'trialing' => LuxeTone.gold,
        'past_due' || 'expired' => LuxeTone.bad,
        _ => LuxeTone.muted,
      };

  @override
  Widget build(BuildContext context) {
    return LuxeHeroCard(
      padding: const EdgeInsets.all(20),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Your plan', style: TextStyle(fontSize: 12, color: Luxe.mutedOnDark, letterSpacing: .4)),
            const SizedBox(height: 6),
            Text(sub.plan?.name ?? 'Starter', style: const TextStyle(fontFamily: Luxe.serif, fontSize: 28, fontWeight: FontWeight.w600, color: Colors.white)),
            const SizedBox(height: 10),
            DecoratedBox(
              decoration: BoxDecoration(color: const Color(0xFFF7F4EC), borderRadius: BorderRadius.circular(99)),
              child: LuxeBadge('Status: $_statusLabel', tone: _tone),
            ),
          ],
        ),
      ),
    );
  }
}

class MyPlanCard extends StatelessWidget {
  final PlatformSubscriptionModel sub;
  final SellerPlatformPlansController controller;
  const MyPlanCard({super.key, required this.sub, required this.controller});

  LuxeTone get _tone => switch (sub.status) {
        'active' => LuxeTone.ok,
        'trialing' => LuxeTone.gold,
        'past_due' || 'expired' => LuxeTone.bad,
        _ => LuxeTone.muted,
      };

  String get _statusLabel => switch (sub.status) {
        'active' => 'Active',
        'trialing' => 'Trial',
        'past_due' => 'Payment past due',
        // Plan lapse statuses (docs 2.8): expired | past_due | canceled.
        'expired' => 'Expired',
        'canceled' || 'cancelled' => 'Canceled',
        final s => s.isEmpty ? 'Canceled' : '${s[0].toUpperCase()}${s.substring(1).replaceAll('_', ' ')}',
      };

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final plan = sub.plan;
    const light = TextStyle(fontSize: 13, color: Luxe.mutedOnDark, height: 1.35);
    return LuxeHeroCard(
      padding: const EdgeInsets.all(20),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Your plan', style: TextStyle(fontSize: 12, color: Luxe.mutedOnDark, letterSpacing: .4)),
            const SizedBox(height: 6),
            Text(plan?.name ?? 'Free', style: const TextStyle(fontFamily: Luxe.serif, fontSize: 28, fontWeight: FontWeight.w600, color: Colors.white)),
            const SizedBox(height: 10),
            DecoratedBox(
              decoration: BoxDecoration(color: const Color(0xFFF7F4EC), borderRadius: BorderRadius.circular(99)),
              child: LuxeBadge('Status: $_statusLabel', tone: _tone),
            ),
            if (sub.amountUSD > 0) ...[
              const SizedBox(height: 10),
              Text(
                '\$${sub.amountUSD.toStringAsFixed(0)}/${sub.billingInterval == 'yearly' ? 'yr' : 'mo'}${sub.nextBillingDate != null ? ' · renews ${_fmtDate(sub.nextBillingDate)}' : ''}',
                style: light,
              ),
            ],
            if (sub.isTrialing && sub.trialEndsAt != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text('Trial ends ${_fmtDate(sub.trialEndsAt)}', style: light)),
            if (sub.creditBalanceUSD > 0)
              Padding(padding: const EdgeInsets.only(top: 4), child: Text('Credit balance: \$${sub.creditBalanceUSD.toStringAsFixed(2)}', style: light)),
            if (!sub.isFreePlan) ...[
              const SizedBox(height: 16),
              Obx(() {
                final busy = controller.isUpdating.value;
                return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (sub.cancelAtPeriodEnd) ...[
                    Text('Your plan moves to the free tier on ${_fmtDate(sub.currentPeriodEnd)}. You keep full access until then.', style: light),
                    const SizedBox(height: 10),
                    LuxeButton(
                      key: const Key('reactivate_plan'),
                      label: 'Reactivate plan',
                      height: 48,
                      loading: busy,
                      onPressed: busy ? null : controller.reactivatePlan,
                    ),
                  ] else
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        key: const Key('cancel_plan'),
                        style: TextButton.styleFrom(minimumSize: const Size(64, 44), foregroundColor: cs.errorContainer),
                        onPressed: busy ? null : () => _showCancelDialog(context),
                        child: const Text('Cancel plan', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                ]);
              }),
            ],
          ],
        ),
      ),
    );
  }

  void _showCancelDialog(BuildContext context) {
    final reasonCtrl = TextEditingController();
    CustomConfirmDialog.show(
      context,
      title: 'Cancel Plan?',
      confirmLabel: 'Cancel Plan',
      confirmColor: Theme.of(context).colorScheme.error,
      contentBuilder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Your store moves to the free plan at the end of the current billing period — you keep full access until then.', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12)),
          SizedBox(height: BaseSpacing.xs),
          LuxeField(
            controller: reasonCtrl,
            label: 'Reason (optional)',
            
            maxLength: 500,
          ),
        ],
      ),
      onConfirm: () {
        final reason = reasonCtrl.text.trim();
        controller.cancelPlan(reason.isEmpty ? null : reason);
      },
    );
  }
}

// ── Usage / entitlements card ────────────────────────────────────────────────

class UsageCard extends StatelessWidget {
  final PlatformEntitlementsModel data;
  const UsageCard({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    return SellerFormSection(
      title: 'Usage',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _UsageBar(label: 'Products', usage: data.products),
          const SizedBox(height: 14),
          _UsageBar(label: 'Staff accounts', usage: data.staffAccounts),
          const SizedBox(height: 14),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: SellerStatCard(label: 'AI credits', valueText: '${data.aiCreditsBalance} left')),
                const SizedBox(width: 10),
                Expanded(child: SellerStatCard(label: 'Transaction fee', valueText: '${(data.transactionFeeRate * 100).toStringAsFixed(1)}%')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Usage meter: gold normally, amber from 80%, red at 100% (never for
/// unlimited allowances).
class _UsageBar extends StatelessWidget {
  final String label;
  final EntitlementUsage usage;
  const _UsageBar({required this.label, required this.usage});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final full = !usage.isUnlimited && usage.ratio >= 1;
    final nearLimit = !usage.isUnlimited && usage.ratio >= 0.8;
    final color = full ? const Color(0xFFDE4560) : (nearLimit ? const Color(0xFFE39B2D) : Luxe.gold);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: cs.onSurfaceVariant))),
            Text(usage.label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: full ? const Color(0xFFDE4560) : (nearLimit ? const Color(0xFFB97A14) : cs.onSurface))),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: Container(
            height: 8,
            width: double.infinity,
            color: cs.outlineVariant.withValues(alpha: .6),
            child: FractionallySizedBox(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: usage.isUnlimited ? 0.06 : usage.ratio.clamp(0.0, 1.0),
              child: Container(color: color),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Billing interval toggle ──────────────────────────────────────────────────


// Shared Luxe pieces for the cards below.
TextStyle _serif(BuildContext c, {double size = 16}) =>
    TextStyle(fontFamily: Luxe.serif, fontSize: size, fontWeight: FontWeight.w600, color: Theme.of(c).colorScheme.onSurface);

class BillingIntervalToggle extends StatelessWidget {
  final SellerPlatformPlansController controller;
  const BillingIntervalToggle({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isYearly = controller.billingInterval.value == 'yearly';
      return Row(mainAxisSize: MainAxisSize.min, children: [
        LuxeChip(
          key: const Key('interval_monthly'),
          label: 'Monthly',
          selected: !isYearly,
          onTap: () {
            if (isYearly) controller.toggleBillingInterval();
          },
        ),
        const SizedBox(width: 8),
        LuxeChip(
          key: const Key('interval_yearly'),
          label: 'Yearly',
          selected: isYearly,
          onTap: () {
            if (!isYearly) controller.toggleBillingInterval();
          },
        ),
      ]);
    });
  }
}

// ── Plan card ────────────────────────────────────────────────────────────────

class PlanCard extends StatelessWidget {
  final PlatformPlanModel plan;
  final bool isCurrent;
  final bool isYearly;
  final SellerPlatformPlansController controller;
  const PlanCard({
    super.key,
    required this.plan,
    required this.isCurrent,
    required this.isYearly,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final price = plan.priceFor(isYearly ? 'yearly' : 'monthly');
    final priceText = plan.isCustomPricing
        ? 'Custom pricing'
        : plan.isFree
            ? 'Free'
            : '\$${price.toStringAsFixed(0)}/${isYearly ? 'yr' : 'mo'}';
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: isCurrent ? Border.all(color: cs.primary, width: 1.5) : null,
      ),
      child: LuxeSurface(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Text(plan.name, style: _serif(context, size: 18))),
              const SizedBox(width: 8),
              if (isCurrent) const LuxeBadge('Current plan', tone: LuxeTone.ok)
              else if (plan.badge != null && plan.badge!.isNotEmpty) LuxeBadge(plan.badge!, tone: LuxeTone.gold),
            ]),
            const SizedBox(height: 4),
            Text(priceText, style: TextStyle(fontFamily: Luxe.serif, fontSize: 22, fontWeight: FontWeight.w600, color: cs.primary)),
            if (plan.trialDays > 0 && !isCurrent)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('${plan.trialDays}-day free trial',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: cs.tertiary)),
              ),
            if (plan.description != null && plan.description!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(plan.description!, style: TextStyle(fontSize: 13, height: 1.4, color: cs.onSurfaceVariant)),
            ],
            if (plan.featureBullets.isNotEmpty) const SizedBox(height: 10),
            ...plan.featureBullets.map(
              (f) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.check_rounded, size: 16, color: cs.primary),
                  const SizedBox(width: 8),
                  Expanded(child: Text(f, style: TextStyle(fontSize: 13, height: 1.35, color: cs.onSurface))),
                ]),
              ),
            ),
            if (!isCurrent && !plan.isCustomPricing) ...[
              const SizedBox(height: 8),
              Obx(() {
                // Tapping goes straight to `selectPlan`, which dry-runs
                // `preview-change-plan` and opens `PlanChangePreviewSheet` with
                // the real amount-due/credit math.
                final busy = controller.isUpdating.value || controller.isPreviewing.value;
                return LuxeButton(
                  key: Key('switch_${plan.name}'),
                  label: 'Switch to ${plan.name}',
                  height: 48,
                  loading: busy,
                  onPressed: busy ? null : () => controller.selectPlan(plan),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Add-ons card ─────────────────────────────────────────────────────────────

class AddonsCard extends StatelessWidget {
  final SellerPlatformPlansController controller;
  const AddonsCard({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return LuxeSurface(
      padding: const EdgeInsets.all(16),
      child: Obx(() {
        final active = controller.activeAddons;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(child: Text('Add-ons', style: _serif(context))),
              TextButton(
                key: const Key('add_addon'),
                style: TextButton.styleFrom(minimumSize: const Size(64, 44), foregroundColor: cs.primary),
                onPressed: () => _showCatalogSheet(context),
                child: const Text('+ Add', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ]),
            if (active.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 4),
                child: Text('No active add-ons. Boost your plan with extras.',
                    style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant)),
              )
            else
              ...active.map((a) => _AddonRow(addon: a, controller: controller)),
          ],
        );
      }),
    );
  }

  void _showCatalogSheet(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    showSellerSheet(SellerSheetFrame(
      title: 'Add-ons',
      subtitle: 'Pick an extra for your plan.',
      children: [
        for (final entry in kAddonCatalog)
          InkWell(
            key: Key('addon_${entry.type}'),
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              Get.back();
              CustomConfirmDialog.show(
                context,
                title: 'Buy ${entry.name}?',
                message: '\$${entry.unitPriceUSD.toStringAsFixed(0)}${entry.recurring ? '/month, cancel anytime' : ' one-time'}.',
                confirmLabel: 'Buy',
                onConfirm: () => controller.purchaseAddon(entry.type),
              );
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(entry.name, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: cs.onSurface)),
                      Text(entry.description, style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant)),
                    ]),
                  ),
                  const SizedBox(width: 10),
                  Text('\$${entry.unitPriceUSD.toStringAsFixed(0)}${entry.recurring ? '/mo' : ''}',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: cs.primary)),
                ]),
              ),
            ),
          ),
      ],
    ));
  }
}

class _AddonRow extends StatelessWidget {
  final PlatformAddonModel addon;
  final SellerPlatformPlansController controller;
  const _AddonRow({required this.addon, required this.controller});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final entry = addonCatalogEntry(addon.addonType);
    final detail =
        '\$${addon.priceUSD.toStringAsFixed(0)}${addon.recurring ? '/mo' : ' one-time'}${addon.quantity > 1 ? ' · ×${addon.quantity}' : ''}${addon.nextBillingDate != null ? ' · renews ${_fmtDate(addon.nextBillingDate)}' : ''}';
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(entry?.name ?? addon.addonType, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: cs.onSurface)),
            Text(detail, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
          ]),
        ),
        if (addon.recurring)
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(64, 44), foregroundColor: cs.error),
            onPressed: () => CustomConfirmDialog.show(
              context,
              title: 'Cancel ${entry?.name ?? 'add-on'}?',
              message: 'It stays active until the end of the current billing period.',
              confirmLabel: 'Cancel Add-on',
              confirmColor: cs.error,
              onConfirm: () => controller.cancelAddon(addon),
            ),
            child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
      ]),
    );
  }
}

// ── Billing history card ─────────────────────────────────────────────────────

/// The store's recent platform-plan invoices
/// (`GET /api/platform-plans/:storeId/invoices`).
class BillingHistoryCard extends StatelessWidget {
  final SellerPlatformPlansController controller;
  const BillingHistoryCard({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Obx(() {
      if (controller.invoices.isEmpty) return const SizedBox.shrink();
      return LuxeSurface(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(child: Text('Billing history', style: _serif(context))),
              if (controller.invoicesTotal.value > controller.invoices.length)
                Text('Last ${controller.invoices.length} of ${controller.invoicesTotal.value}',
                    style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
            ]),
            const SizedBox(height: 8),
            ...controller.invoices.map((invoice) => _InvoiceRow(invoice: invoice)),
          ],
        ),
      );
    });
  }
}

class _InvoiceRow extends StatelessWidget {
  final PlatformInvoiceModel invoice;
  const _InvoiceRow({required this.invoice});

  LuxeTone get _tone => switch (invoice.status) {
        'paid' => LuxeTone.ok,
        'pending' => LuxeTone.warn,
        'failed' => LuxeTone.bad,
        _ => LuxeTone.muted, // refunded / partially_refunded
      };

  String get _statusLabel => switch (invoice.status) {
        'paid' => 'Paid',
        'pending' => 'Pending',
        'failed' => 'Failed',
        'refunded' => 'Refunded',
        'partially_refunded' => 'Partial refund',
        _ => invoice.status,
      };

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(invoice.invoiceNumber, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: cs.onSurface)),
            Text(_fmtDate(invoice.paidAt ?? invoice.createdAt), style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
          ]),
        ),
        const SizedBox(width: 10),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('\$${invoice.amountUSD.toStringAsFixed(2)}', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: cs.onSurface)),
          const SizedBox(height: 2),
          LuxeBadge(_statusLabel, tone: _tone),
        ]),
      ]),
    );
  }
}
