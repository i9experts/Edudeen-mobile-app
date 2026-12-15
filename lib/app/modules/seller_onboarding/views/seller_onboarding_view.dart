import 'package:book_store_app/app/modules/seller_onboarding/controllers/seller_onboarding_controller.dart';
import 'package:book_store_app/app/modules/seller_onboarding/widgets/onboarding_bottom_bar.dart';
import 'package:book_store_app/app/modules/seller_onboarding/widgets/onboarding_step_bar.dart';
import 'package:book_store_app/app/modules/seller_onboarding/widgets/step2_store_info_form.dart';
import 'package:book_store_app/app/modules/seller_onboarding/widgets/step3_seller_type_grid.dart';
import 'package:book_store_app/app/modules/seller_onboarding/widgets/step4_what_you_sell_grid.dart';
import 'package:book_store_app/app/modules/seller_onboarding/widgets/step5_go_live.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SellerOnboardingView extends StatelessWidget {
  SellerOnboardingView({super.key});

  final SellerOnboardingController controller = Get.put(
    SellerOnboardingController(),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Set up your store',
                  style: TextStyle(fontFamily: Luxe.serif, fontSize: 18, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurface)),
            ),
          ),
          OnboardingStepBar(controller: controller),
          Expanded(
            child: Obx(() {
              if (controller.isBootstrapping.value) {
                return const Center(child: CircularProgressIndicator(color: Luxe.gold));
              }
              return AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                // Top-aligned: short steps must not float in the middle of the screen.
                layoutBuilder: (current, previous) => Stack(
                  alignment: Alignment.topCenter,
                  children: [...previous, if (current != null) current],
                ),
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position:
                        Tween<Offset>(
                          begin: const Offset(0.06, 0),
                          end: Offset.zero,
                        ).animate(
                          CurvedAnimation(parent: anim, curve: Curves.easeOut),
                        ),
                    child: child,
                  ),
                ),
                child: _stepContent(controller.step.value),
              );
            }),
          ),
        ],
      )),
      bottomNavigationBar: OnboardingBottomBar(controller: controller),
    );
  }

  Widget _stepContent(OnboardingStep step) {
    switch (step) {
      case OnboardingStep.storeInfo:
        return Step2StoreInfoForm(
          key: const ValueKey('s1'),
          controller: controller,
        );
      case OnboardingStep.sellerType:
        return Step3SellerTypeGrid(
          key: const ValueKey('s2'),
          controller: controller,
        );
      case OnboardingStep.whatYouSell:
        return Step4WhatYouSellGrid(
          key: const ValueKey('s3'),
          controller: controller,
        );
      case OnboardingStep.goLive:
        return Step5GoLive(key: const ValueKey('s4'), controller: controller);
    }
  }
}

// ── Top header (logo + sign-in link) ─────────────────────────────────────────
