import 'package:book_store_app/app/modules/seller_onboarding/controllers/seller_onboarding_controller.dart';
import 'package:book_store_app/app/modules/seller_onboarding/widgets/onboarding_option_card.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Last step: a summary of what the seller chose. Stores go live at once
/// (docs section 11: seller verification is retired), so there is no
/// "verify your business / wait for approval" promise here.
class Step5GoLive extends StatelessWidget {
  final SellerOnboardingController controller;

  const Step5GoLive({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const OnboardingStepHeader(
          title: 'Your store is ready to open',
          hint: 'Check the details below. You can change most of them later in Settings.',
        ),
        Obx(() => LuxeSurface(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Your Edudeen setup', style: TextStyle(fontFamily: Luxe.serif, fontSize: 16, fontWeight: FontWeight.w600, color: cs.onSurface)),
                const SizedBox(height: 10),
                _Row(label: 'Store', value: controller.storeName.value.isEmpty ? '—' : controller.storeName.value),
                _Row(label: 'Currency', value: controller.storeCurrency.value.isEmpty ? '—' : controller.storeCurrency.value),
                _Row(label: 'Seller type', value: controller.sellerTypeName.isEmpty ? '—' : controller.sellerTypeName),
                _Row(label: 'You sell', value: controller.activatedProductsLabel),
              ]),
            )),
        const SizedBox(height: 12),
        // No plan to choose: the backend puts every new store on the free plan.
        // Wording stays neutral (no buy / upgrade / billing offer) per the seller wording rule.
        Obx(() => LuxeSurface(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Your plan', style: TextStyle(fontFamily: Luxe.serif, fontSize: 16, fontWeight: FontWeight.w600, color: cs.onSurface)),
                const SizedBox(height: 8),
                Text(
                  controller.freePlanName.value.isEmpty
                      ? 'You start on the free plan. You can look at your plan any time from More > Plan.'
                      : 'You start on the ${controller.freePlanName.value} plan. You can look at your plan any time from More > Plan.',
                  style: TextStyle(fontSize: 14, height: 1.35, color: cs.onSurface),
                ),
                if (controller.freePlanTrialDays.value > 0) ...[
                  const SizedBox(height: 6),
                  Text('Includes a ${controller.freePlanTrialDays.value}-day free trial.', style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant)),
                ],
                for (final b in controller.freePlanBullets) ...[
                  const SizedBox(height: 6),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(Icons.check_rounded, size: 16, color: cs.primary),
                    const SizedBox(width: 8),
                    Expanded(child: Text(b, style: TextStyle(fontSize: 13, height: 1.3, color: cs.onSurfaceVariant))),
                  ]),
                ],
              ]),
            )),
        const SizedBox(height: 12),
        LuxeSurface(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('What happens next', style: TextStyle(fontFamily: Luxe.serif, fontSize: 16, fontWeight: FontWeight.w600, color: cs.onSurface)),
            const SizedBox(height: 10),
            const _Next(n: '1', text: 'Your store opens straight away.'),
            const _Next(n: '2', text: 'Add your first product from the Products tab.'),
            const _Next(n: '3', text: 'Set up a payout method so you can get paid.'),
          ]),
        ),
      ]),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  const _Row({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 96, child: Text(label, style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant))),
        Expanded(child: Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: cs.onSurface))),
      ]),
    );
  }
}

class _Next extends StatelessWidget {
  final String n;
  final String text;
  const _Next({required this.n, required this.text});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle, color: cs.primaryContainer),
          child: Text(n, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: cs.onPrimaryContainer)),
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: TextStyle(fontSize: 14, height: 1.35, color: cs.onSurface))),
      ]),
    );
  }
}
