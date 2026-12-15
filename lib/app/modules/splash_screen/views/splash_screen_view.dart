import 'package:book_store_app/app/modules/splash_screen/controllers/splash_screen_controller.dart';
import 'package:book_store_app/core/design/edudeen_logo.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

/// Animated Luxe splash, on a 5.2 s timeline that matches the navigation delay
/// in [SplashScreenController]: the logo tile pops and its outline draws in,
/// then the "EDUDEEN" wordmark rises letter by letter, and a loading bar runs.
class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView>
    with SingleTickerProviderStateMixin {
  static const _total = Duration(milliseconds: 5200);
  static const _word = 'EDUDEEN';

  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: _total,
  )..forward();

  @override
  void initState() {
    super.initState();
    // The binding registers the controller lazily; creating it here starts
    // its navigation timer (onboarding / home / seller by saved session).
    Get.find<SplashScreenController>();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Luxe.midnight,
        body: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value;
            return LayoutBuilder(
              builder: (context, box) {
                final w = box.maxWidth, h = box.maxHeight;
                final cy = h * .41;
                final pop = Luxe.seg(t, .03, .27, Curves.easeOutBack);
                final popEase = Luxe.seg(t, .03, .27, Curves.easeOut);
                return Semantics(
                  label: 'Edudeen',
                  child: Stack(
                    children: [
                      const Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: Luxe.nightBackdrop,
                          ),
                        ),
                      ),
                      // Aura
                      Positioned(
                        left: w / 2 - 230,
                        top: cy - 230,
                        child: Opacity(
                          opacity: Luxe.seg(t, 0, .3),
                          child: Container(
                            width: 460,
                            height: 460,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  Luxe.gold.withValues(alpha: .32),
                                  Luxe.gold.withValues(alpha: .1),
                                  Luxe.gold.withValues(alpha: 0),
                                ],
                                stops: const [0, .38, .68],
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Logo tile
                      Positioned(
                        left: w / 2 - 50,
                        top: cy - 50,
                        child: Opacity(
                          opacity: popEase,
                          child: Transform.rotate(
                            angle: (1 - popEase) * -.35,
                            child: Transform.scale(
                              scale: pop.clamp(0.0, 1.2),
                              child: EdudeenLogoTile(
                                size: 100,
                                radius: 30,
                                progress: Luxe.seg(
                                  t,
                                  .08,
                                  .42,
                                  Curves.easeInOut,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Wordmark: starts only after the logo has finished (t = .42)
                      Positioned(
                        left: 0,
                        right: 0,
                        top: cy + 70,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          textDirection: TextDirection.ltr,
                          children: [
                            for (var i = 0; i < _word.length; i++)
                              Builder(
                                builder: (_) {
                                  final p = Luxe.seg(
                                    t,
                                    .44 + i * .03,
                                    .56 + i * .03,
                                    Curves.easeOutCubic,
                                  );
                                  return Opacity(
                                    opacity: p,
                                    child: Transform.translate(
                                      offset: Offset(0, 14 * (1 - p)),
                                      child: Text(
                                        _word[i],
                                        style: const TextStyle(
                                          fontFamily: Luxe.serif,
                                          fontSize: 24,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 4,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                          ],
                        ),
                      ),
                      // Loader
                      Positioned(
                        left: 90,
                        right: 90,
                        bottom: 96,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(9),
                          child: Container(
                            height: 3,
                            color: Colors.white.withValues(alpha: .12),
                            alignment: AlignmentDirectional.centerStart,
                            child: FractionallySizedBox(
                              widthFactor: Luxe.seg(
                                t,
                                .08,
                                .98,
                                Curves.easeInOut,
                              ),
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [Luxe.goldDeep, Luxe.goldLight],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Luxe.gold.withValues(alpha: .8),
                                      blurRadius: 12,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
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
