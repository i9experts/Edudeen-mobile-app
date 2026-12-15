import 'package:book_store_app/app/modules/seller_onboarding/controllers/seller_onboarding_controller.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class OnboardingBottomBar extends StatelessWidget {
  final SellerOnboardingController controller;

  const OnboardingBottomBar({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Obx(() {
      final showBack = !controller.isFirstStep && !controller.isLastStep;
      final canProceed = controller.canProceed;
      final isSaving = controller.isSaving.value || controller.isBootstrapping.value;
      return Container(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.of(context).padding.bottom),
        decoration: BoxDecoration(color: cs.surface, border: Border(top: BorderSide(color: cs.outlineVariant))),
        child: Row(children: [
          if (showBack) ...[
            LuxeButton(
              key: const Key('onboarding_back'),
              label: 'Back',
              icon: Icons.arrow_back_rounded,
              style: LuxeButtonStyle.ghost,
              expand: false,
              height: 52,
              onPressed: controller.goBack,
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: LuxeButton(
              key: const Key('onboarding_next'),
              label: controller.primaryButtonLabel,
              height: 52,
              loading: isSaving,
              onPressed: canProceed && !isSaving ? (controller.isLastStep ? controller.complete : controller.goNext) : null,
            ),
          ),
        ]),
      );
    });
  }
}
