import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:book_store_app/app/modules/security/widgets/login_code_sheet.dart';
import 'dart:io';
import 'package:book_store_app/utils/password_rules.dart';

import 'package:dio/dio.dart';

import 'package:book_store_app/app/components/custom_app_snack_bar.dart';
import 'package:book_store_app/app/data/models/common_models/auth_response_model.dart';
import 'package:book_store_app/app/data/models/common_models/user_model.dart';
import 'package:book_store_app/app/data/repositories/auth_repository.dart';
import 'package:book_store_app/app/data/repositories/cart_repository.dart';
import 'package:book_store_app/app/data/repositories/upload_repository.dart';
import 'package:book_store_app/app/data/services/auth_gate_service.dart';
import 'package:book_store_app/app/data/services/social_auth_service.dart';
import 'package:book_store_app/app/network/api_error.dart';
import 'package:book_store_app/app/modules/cart/controllers/cart_controller.dart';
import 'package:book_store_app/app/routes/app_pages.dart';
import 'package:book_store_app/core/base/base_controller.dart';
import 'package:book_store_app/shared_prefrences/app_prefrences.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:flutter/material.dart';
import 'package:book_store_app/app/modules/profile/controllers/profile_controller.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

class AuthController extends BaseController {
  AuthController({
    AuthRepository? authRepository,
    UploadRepository? uploadRepository,
    SocialAuthService? socialAuthService,
  }) : _authRepository = authRepository ?? AuthRepository(),
       _uploadRepository = uploadRepository ?? UploadRepository(),
       _socialAuth = socialAuthService ?? SocialAuthService();

  /// The one AuthController: created once and kept for the whole app session
  /// (registered at startup; this accessor registers it if a test or an early
  /// caller gets there first). Nothing else calls `Get.put(AuthController())`.
  static AuthController get to => Get.isRegistered<AuthController>() ? Get.find<AuthController>() : Get.put(AuthController(), permanent: true);

  final AuthRepository _authRepository;
  final UploadRepository _uploadRepository;
  final SocialAuthService _socialAuth;
  // Observables
  final Rx<UserModel?> currentUser = Rx<UserModel?>(null);
  final RxBool isSocialLoading = false.obs;
  // Which provider's button should show its own spinner — the other two
  // stay disabled but plain, rather than all three animating identically.
  final RxString activeSocialProvider = ''.obs;
  final RxBool isPasswordVisible = false.obs;
  final RxBool isConfirmPasswordVisible = false.obs;
  // Profile photo picked at signup time — the upload endpoint requires a
  // bearer token the user doesn't have yet at this point (registration is
  // OTP-gated), so this is only uploaded once OTP verification hands back
  // real tokens (see `finishProfileSetupAfterVerification`).
  final Rx<File?> registerProfileImage = Rx<File?>(null);
  final RxBool isPickingRegisterImage = false.obs;

  /// The login form is in "Seller login" mode (intent role = seller).
  final RxBool sellerIntent = false.obs;

  /// A buyer-role login was refused. Shown as a gentle pointer to the Seller
  /// login. The API never says whether an email belongs to a seller (that
  /// would let anyone probe accounts), so the hint is not email-specific.
  final RxBool sellerLoginHint = false.obs;

  @override
  void onInit() {
    super.onInit();
    checkAuthStatus();
    AppPreferences.getIntentRole().then((r) => sellerIntent.value = r == 'seller');
  }

  /// Switch this login to the Seller login (same form, role = seller).
  Future<void> useSellerLogin() async {
    await AppPreferences.saveIntentRole('seller');
    sellerIntent.value = true;
    sellerLoginHint.value = false;
  }

  /// Check if user is already logged in
  Future<void> checkAuthStatus() async {
    try {
      final token = await AppPreferences.getAccessTokenAsync();
      if (token == null || token.isEmpty) return;

      final user = await _authRepository.getMe(token: token);
      if (user != null) {
        currentUser.value = user;
      } else {
        // No answer from the server (usually no internet): show the saved profile instead of "Guest"
        // and refresh it as soon as the phone is online again.
        currentUser.value = await _authRepository.cachedMe();
        if (currentUser.value != null) _refreshWhenOnline(token);
      }
    } catch (e) {
      debugPrint('Auth status check error: $e');
    }
  }

  StreamSubscription<List<ConnectivityResult>>? _onlineWatch;

  void _refreshWhenOnline(String token) {
    _onlineWatch?.cancel();
    _onlineWatch = Connectivity().onConnectivityChanged.listen((result) async {
      // connectivity_plus reports a list of connections.
      if (result.contains(ConnectivityResult.none)) return;
      final fresh = currentUser.value == null ? null : await _authRepository.getMe(token: token);
      // Signed out meanwhile: stop. Server still unreachable: wait for the next change.
      if (currentUser.value != null && fresh == null) return;
      _onlineWatch?.cancel();
      _onlineWatch = null;
      if (currentUser.value != null) currentUser.value = fresh;
    });
  }

  @override
  void onClose() {
    _onlineWatch?.cancel();
    super.onClose();
  }

  /// Toggle password visibility
  void togglePasswordVisibility() {
    isPasswordVisible.value = !isPasswordVisible.value;
  }

  /// Toggle confirm password visibility
  void toggleConfirmPasswordVisibility() {
    isConfirmPasswordVisible.value = !isConfirmPasswordVisible.value;
  }

  /// Validate email
  @override
  String? validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your email';
    }

    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value)) {
      return 'Please enter a valid email';
    }

    return null;
  }

  /// Validate password
  @override
  String? validatePassword(String? value, {int minLength = 6}) {
    if (value == null || value.isEmpty) {
      return 'Please enter your password';
    }

    if (value.length < minLength) {
      return 'Password must be at least $minLength characters';
    }

    return null;
  }

  /// Validate a NEW password (sign-up): 8–72 characters, as the API requires.
  String? validateNewPassword(String? value) => PasswordRules.validateNew(value);

  /// Validate confirm password
  String? validateConfirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }

    if (value != password) {
      return 'Passwords do not match';
    }

    return null;
  }

  /// Validate name
  String? validateName(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your name';
    }

    if (value.length < 2) {
      return 'Name must be at least 2 characters';
    }

    return null;
  }

  /// Validate phone (optional but if filled must be valid)
  String? validatePhone(String? value) {
    if (value != null && value.isNotEmpty) {
      // Remove any spaces or dashes
      String cleanedValue = value.replaceAll(RegExp(r'[\s\-]'), '');
      if (cleanedValue.length < 10) {
        return 'Please enter a valid phone number';
      }
    }
    return null;
  }

  Future<void> signInWithGoogle() async {
    if (isSocialLoading.value) return;
    try {
      isSocialLoading.value = true;
      activeSocialProvider.value = 'google';

      // 1. Get Google credentials
      final dto = await _socialAuth.signInWithGoogle();
      if (dto == null) {
        // User cancelled
        return;
      }

      // 2. Send to backend — AuthRepository.socialLogin persists tokens/user itself
      if (dto.token == null || dto.token!.isEmpty) {
        _showError(_socialErrorMessage(null, dto.authProvider));
        return;
      }

      final role = await AppPreferences.getIntentRole();
      final auth = await _authRepository.socialLogin(
        dto.copyWith(role: role ?? 'user'),
      );

      if (auth == null) {
        _showError('Google sign in failed. Please try again.');
        return;
      }

      await _navigateByRole(auth.user.role);
      _showSuccess('Welcome ${auth.user.name}!');
    } catch (e) {
      debugPrint('❌ Google sign in error: $e');
      _showError(_socialErrorMessage(e, 'Google'));
    } finally {
      isSocialLoading.value = false;
      activeSocialProvider.value = '';
    }
  }

  Future<void> signInWithApple() async {
    if (isSocialLoading.value) return;
    try {
      isSocialLoading.value = true;
      activeSocialProvider.value = 'apple';

      final dto = await _socialAuth.signInWithApple();
      if (dto == null) return;

      if (dto.token == null || dto.token!.isEmpty) {
        _showError(_socialErrorMessage(null, dto.authProvider));
        return;
      }

      final role = await AppPreferences.getIntentRole();
      final auth = await _authRepository.socialLogin(
        dto.copyWith(role: role ?? 'user'),
      );

      if (auth == null) {
        _showError('Apple sign in failed. Please try again.');
        return;
      }

      await _navigateByRole(auth.user.role);
      _showSuccess('Welcome!');
    } catch (e) {
      debugPrint('❌ Apple sign in error: $e');
      _showError(_socialErrorMessage(e, 'Apple'));
    } finally {
      isSocialLoading.value = false;
      activeSocialProvider.value = '';
    }
  }

  /// Register new user
  /// The signup form validates itself, then passes its values in.
  Future<void> register({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    String phone = '',
    String address = '',
  }) async {
    isLoading.value = true;

    try {
      // Combine first and last name
      final fullName =
          '${firstName.trim()} ${lastName.trim()}';
      final role = await AppPreferences.getIntentRole();
      final success = await _authRepository.register(
        name: fullName,
        email: email.trim().toLowerCase(),
        password: password,
        phone: phone.trim().isNotEmpty ? phone.trim() : null,
        address: address.trim().isNotEmpty ? address.trim() : null,
        role: role ?? "user",
      );
      if (success) {
        ToastUtil.showToast("OTP sent to your email");

        Get.toNamed(
          Routes.otpView,
          arguments: {
            'email': email.trim(),
            'type': 'verify_email',
          },
        );
      }
    } catch (e) {
      debugPrint('Register error: $e');
      ToastUtil.showToast('Registration failed. Please try again.');
    } finally {
      isLoading.value = false;
    }
  }

  /// Login user
  /// The login form validates itself, then passes its values in.
  Future<void> login({required String email, required String password}) async {
    isLoading.value = true;

    try {
      final role = await AppPreferences.getIntentRole();
      AuthResponseModel? authResponse;
      _authRepository.loginCodes = const {};
      while (true) {
        try {
          final answer = await _authRepository.login(
            email: email.trim().toLowerCase(),
            password: password,
            role: role ?? "user",
          );
          authResponse = answer;
          break;
        } on LoginChallenge catch (challenge) {
          // Too many wrong codes: stop here.
          if (challenge.locked) {
            ToastUtil.showToast(challenge.message, error: true);
            return;
          }
          // An expired e-mail code: sign in again to get a new one.
          if (challenge.expired) {
            ToastUtil.showToast(challenge.message);
            _authRepository.loginCodes = const {};
            continue;
          }
          final code = await LoginCodeSheet.show(challenge);
          if (code == null) return;
          _authRepository.loginCodes = {challenge.isAuthenticator ? 'totp' : 'deviceCode': code};
        }
      }
      _authRepository.loginCodes = const {};
      debugPrint("auth response: $authResponse");
      sellerIntent.value = role == 'seller';
      sellerLoginHint.value = authResponse == null && role != 'seller';

      if (authResponse != null) {
        currentUser.value = authResponse.user;
        await AppPreferences.setTokens(
          accessToken: authResponse.token.accessToken,
          refreshToken: authResponse.token.refreshToken,
        );
        await AppPreferences.saveUserData(
          userId: authResponse.user.id,
          name: authResponse.user.name,
          email: authResponse.user.email,
          role: authResponse.user.role,
        );
        ToastUtil.showToast('Login successful!');
        clearLoginForm();
        await _navigateByRole(authResponse.user.role);
        debugPrint('User logged in successfully: ${authResponse.user.email}');
      }
    } catch (e) {
      debugPrint('Login error: $e');
      ToastUtil.showToast('Login failed. Please check your credentials.');
    } finally {
      isLoading.value = false;
    }
  }

  /// Clears the signed-in user and makes the next login form open in Buyer
  /// mode. Shared by buyer and seller sign-out.
  Future<void> resetToBuyerAfterSignOut() async {
    currentUser.value = null;
    sellerIntent.value = false;
    sellerLoginHint.value = false;
    await AppPreferences.saveIntentRole('user');
  }

  /// Logout user
  Future<void> logout() async {
    // Clear user data. The next login form opens in Buyer mode (a seller
    // chooses the Seller login again on purpose).
    await resetToBuyerAfterSignOut();

    await _authRepository.logout();
    // Home / Account read the permanent ProfileController: clear it so the
    // previous buyer's name (and personal rails) never show to a guest.
    ProfileController.onSessionChanged(null);
    // Logout returns to guest-mode Home, not a login wall.
    Get.offAllNamed(Routes.mainHome);
    ToastUtil.showToast('Logged out successfully');
  }

  /// Reset what the controller keeps for the login form (the text fields
  /// belong to the screen and go with it).
  void clearLoginForm() {
    isPasswordVisible.value = false;
  }

  /// Reset what the controller keeps for the register form.
  void clearRegisterForm() {
    registerProfileImage.value = null;
    isPasswordVisible.value = false;
    isConfirmPasswordVisible.value = false;
  }

  /// Pick a profile photo at signup time. Just held locally — see
  /// `registerProfileImage`'s doc comment for why it isn't uploaded yet.
  Future<void> pickRegisterProfileImage() async {
    isPickingRegisterImage.value = true;
    try {
      final file = await _uploadRepository.pickImage(
        source: ImageSource.gallery,
      );
      if (file != null) registerProfileImage.value = file;
    } finally {
      isPickingRegisterImage.value = false;
    }
  }

  /// Called right after OTP verification succeeds (i.e. the moment real
  /// tokens exist) to upload any profile photo picked during signup and
  /// attach it to the now-verified user. Failures here must never block
  /// navigation — signup itself already succeeded.
  Future<void> finishProfileSetupAfterVerification(
    AuthResponseModel auth,
  ) async {
    final file = registerProfileImage.value;
    if (file == null) return;

    try {
      final imageUrl = await _uploadRepository.uploadImage(file);
      if (imageUrl == null) return;

      final updatedUser = await _authRepository.updateProfile(
        token: auth.token.accessToken,
        profileImage: imageUrl,
      );
      if (updatedUser != null) currentUser.value = updatedUser;
    } catch (e) {
      debugPrint('❌ finishProfileSetupAfterVerification error: $e');
    } finally {
      registerProfileImage.value = null;
    }
  }

  /// Get user profile
  Future<void> getUserProfile() async {
    final token = await AppPreferences.getAccessTokenAsync();
    if (token == null || token.isEmpty) return;

    final user = await _authRepository.getUserProfile(token: token);
    if (user != null) {
      currentUser.value = user;
    }
  }
  // ─────────────────────────────────────────
  // UI HELPERS
  // ─────────────────────────────────────────

  Future<void> _navigateByRole(String role) async {
    ProfileController.onSessionChanged(currentUser.value);
    // Buyer login/signup only — a seller account has no guest cart to merge.
    if (role != 'seller') await _mergeGuestCartAndRefresh();

    // This login/social-login was opened to resume a protected guest action
    // (wishlist, message seller, ...) — pop back to where the guard was
    // triggered and let that awaiting call resume, instead of navigating.
    if (AuthGateService.instance.isAwaitingResume) {
      AuthGateService.instance.resolveSuccess();
      return;
    }
    switch (role) {
      case 'seller':
        // SellerStoresController handles redirect to onboarding if no stores
        Get.offAllNamed(Routes.sellerStores);
        break;
      default:
        Get.offAllNamed(Routes.mainHome);
    }
  }

  /// Folds any locally-held guest cart into the now-logged-in buyer's
  /// account cart (summing quantities on conflict — see
  /// `CartRepository.mergeGuestCartIntoAccount`), then refreshes the shared
  /// `CartController` so the badge/cart screen reflect it immediately.
  Future<void> _mergeGuestCartAndRefresh() async {
    await CartRepository().mergeGuestCartIntoAccount();
    if (Get.isRegistered<CartController>()) {
      await Get.find<CartController>().refreshCart();
    }
  }

  void _showSuccess(String message) {
    CustomAppSnackbar.success(message);
  }

  /// The server's own message when it sent one (e.g. "did not share a verified
  /// email address. Please sign up with email instead."), else a generic one.
  String _socialErrorMessage(Object? e, String provider) {
    if (e is SocialAuthException) return e.message;
    if (e is DioException) {
      final apiMessage = ApiError.fromDio(e);
      if (apiMessage != null) return apiMessage;
    }
    final label = provider.isEmpty
        ? provider
        : provider[0].toUpperCase() + provider.substring(1);
    return e == null
        ? '$label did not return a sign-in token. Please try again.'
        : '$label sign in failed. Please try again.';
  }

  void _showError(String message) {
    CustomAppSnackbar.error(message);
  }

  /// Check if user is logged in
  bool get isLoggedIn => currentUser.value != null;

  /// Get user name
  String get userName => currentUser.value?.name ?? 'Guest';

  /// Get user email
  String get userEmail => currentUser.value?.email ?? '';
}
