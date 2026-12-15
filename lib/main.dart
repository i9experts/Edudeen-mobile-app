import 'dart:async';
import 'package:book_store_app/app/notification/fcm_service.dart';
import 'package:book_store_app/app/routes/incoming_links.dart';
import 'package:book_store_app/app/services/device_camera.dart';
import 'package:book_store_app/app/services/error_monitoring.dart';
import 'package:book_store_app/app/network/api_constaints.dart';
import 'package:book_store_app/app/notification/fcm_background_handler.dart';
import 'package:book_store_app/app/notification/local_notification_service.dart';
import 'package:book_store_app/app/modules/maintenance/views/maintenance_view.dart';
import 'package:book_store_app/app/routes/app_pages.dart';
import 'package:book_store_app/app/services/maintenance_service.dart';
import 'package:book_store_app/app/services/platform_config_service.dart';
import 'package:book_store_app/config/resources/app_theme.dart';
import 'package:book_store_app/core/i18n/app_translations.dart';
import 'package:book_store_app/core/i18n/locale_service.dart';
import 'package:book_store_app/shared_prefrences/app_prefrences.dart';
import 'package:book_store_app/firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Release builds print nothing: many legacy call sites log API bodies.
  if (kReleaseMode) {
    debugPrint = (String? message, {int? wrapWidth}) {};
  }
  ApiConstants.warnIfDebugBuildUsesProduction();
  await initializeDateFormatting('ur');
  await DeviceCamera.init();
  // Initialize SharedPreferences
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Must be registered before runApp() — see the handler's own doc comment
  // for why it has to be a top-level function.
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  // Cold start from a notification tap: its data.link opens after splash.
  unawaited(FcmService.handleLaunchMessage());
  // App Links / Universal Links (R2), including the one that started the app.
  unawaited(IncomingLinks.listenForAppLinks());
  // Creates the Android notification channel + initializes the local-
  // notifications plugin so FcmService's foreground-message listener can
  // actually display something once it starts running.
  await LocalNotificationService().init();
  await SharedPreferences.getInstance();
  await AppPreferences.initSecureStorage();
  await LocaleService.init();
  // App-wide services: maintenance state (fed by every 503) and the public
  // platform config (cached, refreshed quietly). Neither blocks startup.
  Get.put(MaintenanceService(), permanent: true).check();
  Get.put(PlatformConfigService(), permanent: true).load();
  // R5: Sentry only when built with --dart-define=SENTRY_DSN=...
  await ErrorMonitoring.run(() => runApp(const MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ResponsiveSizer(
      builder: (context, orientation, screenType) {
        return GetMaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.light,
          debugShowCheckedModeBanner: false,
          title: "Edudeen",
          // English + Urdu (RTL). Material widgets mirror automatically.
          translations: AppTranslations(),
          locale: LocaleService.current,
          fallbackLocale: LocaleService.english,
          supportedLocales: LocaleService.supported,
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          initialRoute: AppPages.initialRoute,
          getPages: AppPages.routes,
          // Clamp OS accessibility text scaling (0.85-1.15) so extreme settings
          // cannot blow out the hand-fit layouts (icon buttons, search bar,
          // badges, bottom bars).
          //
          // Edge-to-edge (targetSdk 36): on Android the system navigation bar is
          // transparent and the app draws behind it. Many screens (plain Scaffold +
          // scroll view) never added that inset, so their last button or row was
          // cut off or hidden under the back/home/recents buttons. The whole app
          // now lives ABOVE the navigation bar instead: the bottom inset is taken
          // off the app area here (and removed from MediaQuery so no screen counts
          // it twice), and a strip in the page colour fills the bar's area.
          // While the keyboard is up it covers the bar, so no padding is kept.
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            final android = defaultTargetPlatform == TargetPlatform.android;
            final navInset = android ? mq.viewPadding.bottom : 0.0;
            final lift = (navInset - mq.viewInsets.bottom).clamp(0.0, navInset);
            // Phones narrower than 400 dp (most Android phones, 360 dp) get a
            // slightly smaller base text so the Luxe type scale, tuned for wider
            // screens, no longer looks oversized there.
            final compact = mq.size.shortestSide < 400 ? 0.92 : 1.0;
            // Fallback status-bar style (dark icons for the light pages). Night
            // screens (splash, onboarding, auth) set their own light style
            // deeper in the tree, which wins over this one.
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: const SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: Brightness.dark,
                statusBarBrightness: Brightness.light,
              ),
              child: MediaQuery(
                data: mq.copyWith(
                  textScaler: TextScaler.linear(
                    mq.textScaler.scale(1).clamp(0.85, 1.15) * compact,
                  ),
                  padding: android
                      ? mq.padding.copyWith(bottom: 0)
                      : mq.padding,
                  viewPadding: android
                      ? mq.viewPadding.copyWith(bottom: 0)
                      : mq.viewPadding,
                ),
                child: Stack(
                  children: [
                    Positioned.fill(
                      bottom: lift,
                      child: MaintenanceGate(child: child!),
                    ),
                    if (navInset > 0)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: navInset,
                        child: IgnorePointer(
                          child: ColoredBox(
                            color: Theme.of(context).scaffoldBackgroundColor,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
