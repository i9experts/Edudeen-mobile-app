import 'package:book_store_app/core/design/luxe.dart';
import 'dart:async';
import 'dart:io';

import 'package:book_store_app/app/components/app_image_picker.dart';
import 'package:book_store_app/app/data/models/common_models/store_model.dart';
import 'package:book_store_app/app/data/repositories/category_repository.dart';
import 'package:book_store_app/app/data/repositories/seller_repository.dart';
import 'package:book_store_app/app/data/repositories/upload_repository.dart';
import 'package:book_store_app/app/modules/category/models/category_model.dart';
import 'package:book_store_app/app/modules/seller/utils/store_currency.dart';
import 'package:book_store_app/app/routes/app_pages.dart';
import 'package:book_store_app/shared_prefrences/app_prefrences.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:book_store_app/app/modules/seller/widgets/seller_sheet.dart' show SellerSheetFrame;
import 'package:flutter/material.dart';
import 'package:get/get.dart';

// ── Enums ──────────────────────────────────────────────────────────────────────

enum OnboardingStep { storeInfo, sellerType, whatYouSell, goLive }

enum SellerTypeOption {
  creator,
  educator,
  retailer,
  brandBusiness,
  freelancer,
  mixOfAbove,
}

// Edudeen only sells physical and digital products (docs Part B 1). The old
// `educational_resources` type is retired (Part B 11) and read as digital.
enum WhatYouSellOption {
  physicalProducts,
  digitalDownloads,
}

// ── Data models ────────────────────────────────────────────────────────────────

class ActivatedTool {
  final String name;
  final Color textColor;
  final Color bgColor;
  const ActivatedTool(this.name, this.textColor, this.bgColor);
}

class SellerTypeData {
  final SellerTypeOption type;
  final String emoji;
  final String name;
  final String description;
  const SellerTypeData({
    required this.type,
    required this.emoji,
    required this.name,
    required this.description,
  });
}

class WhatYouSellData {
  final WhatYouSellOption option;
  final String emoji;
  final String name;
  final String description;
  final List<ActivatedTool> tools;
  const WhatYouSellData({
    required this.option,
    required this.emoji,
    required this.name,
    required this.description,
    required this.tools,
  });
}

// ── Static data ────────────────────────────────────────────────────────────────

const kSellerTypes = [
  SellerTypeData(
    type: SellerTypeOption.creator,
    emoji: '🎨',
    name: 'Creator',
    description: 'Sell digital art, templates, fonts, music, presets',
  ),
  SellerTypeData(
    type: SellerTypeOption.educator,
    emoji: '📚',
    name: 'Educator',
    description: 'Worksheets, lesson plans, curriculum, assessments',
  ),
  SellerTypeData(
    type: SellerTypeOption.retailer,
    emoji: '🏪',
    name: 'Retailer',
    description: 'Physical goods, handmade products, branded items',
  ),
  SellerTypeData(
    type: SellerTypeOption.brandBusiness,
    emoji: '💼',
    name: 'Brand / Business',
    description: 'Run a full online store with inventory',
  ),
  SellerTypeData(
    type: SellerTypeOption.freelancer,
    emoji: '💻',
    name: 'Freelancer',
    description: 'Tutors and teachers selling their own materials',
  ),
  SellerTypeData(
    type: SellerTypeOption.mixOfAbove,
    emoji: '🌐',
    name: 'Mix of the above',
    description: 'I sell across multiple categories and formats',
  ),
];

const kWhatYouSell = [
  WhatYouSellData(
    option: WhatYouSellOption.physicalProducts,
    emoji: '📦',
    name: 'Physical Products',
    description: 'Ship items to customers',
    tools: [
      ActivatedTool(
        'Inventory Manager',
        Color(0xFF17A07A),
        Color(0xFF17A07A),
      ),
      ActivatedTool('Shipping Manager', Luxe.royal, Luxe.royal),
    ],
  ),
  WhatYouSellData(
    option: WhatYouSellOption.digitalDownloads,
    emoji: '💾',
    name: 'Digital Downloads',
    description: 'PDFs, files, audio, video',
    tools: [
      ActivatedTool(
        'Digital Delivery',
        Luxe.royal,
        Luxe.royal,
      ),
    ],
  ),
];

const kStoreCurrencies = ['PKR', 'USD'];

const kCountries = [
  'United States',
  'United Kingdom',
  'Canada',
  'Australia',
  'Germany',
  'France',
  'Netherlands',
  'UAE',
  'Saudi Arabia',
  'Malaysia',
  'Singapore',
  'Pakistan',
  'India',
  'South Africa',
];

// ── API value helpers ─────────────────────────────────────────────────────────

extension SellerTypeApi on SellerTypeOption {
  String get apiValue {
    switch (this) {
      case SellerTypeOption.creator:
        return 'creator';
      case SellerTypeOption.educator:
        return 'educator';
      case SellerTypeOption.retailer:
        return 'retailer';
      case SellerTypeOption.brandBusiness:
        return 'brand_business';
      case SellerTypeOption.freelancer:
        return 'freelancer';
      case SellerTypeOption.mixOfAbove:
        return 'mix'; // backend SellerType.MIX
    }
  }
}

extension WhatYouSellApi on WhatYouSellOption {
  String get apiValue {
    switch (this) {
      case WhatYouSellOption.physicalProducts:
        return 'physical_products';
      case WhatYouSellOption.digitalDownloads:
        return 'digital_downloads';
    }
  }
}

extension WhatYouSellFromApi on String {
  /// Reverse of [WhatYouSellApi.apiValue] — used to rehydrate a store's saved
  /// `productTypes` (backend strings) back into [WhatYouSellOption]s for edit UIs.
  WhatYouSellOption? get asWhatYouSellOption => this == 'educational_resources'
      ? WhatYouSellOption.digitalDownloads
      : WhatYouSellOption.values.firstWhereOrNull((o) => o.apiValue == this);
}

// ── Controller ─────────────────────────────────────────────────────────────────

class SellerOnboardingController extends GetxController {
  SellerOnboardingController({
    SellerRepository? sellerRepository,
    UploadRepository? uploadRepository,
    CategoryRepository? categoryRepository,
  }) : _sellerRepo = sellerRepository ?? SellerRepository(),
       _uploadRepo = uploadRepository ?? UploadRepository(),
       _categoryRepo = categoryRepository ?? CategoryRepository();

  // Starts at storeInfo — account creation is handled by AuthController
  final Rx<OnboardingStep> step = OnboardingStep.storeInfo.obs;
  final RxBool isSaving = false.obs;
  Rx<StoreModel?> createdStore = Rx(null);

  /// True while the wizard checks for an existing store and a saved draft, so
  /// the seller never sees an empty form flash and then jump.
  final RxBool isBootstrapping = true.obs;

  /// Furthest step reached (0-based), saved with the draft.
  int _maxReached = 0;

  /// The free plan the store starts on (shown on the last step). Empty until
  /// loaded; the backend subscribes the store to it on creation.
  final RxString freePlanName = ''.obs;
  final RxList<String> freePlanBullets = <String>[].obs;
  final RxInt freePlanTrialDays = 0.obs;

  final SellerRepository _sellerRepo;
  final UploadRepository _uploadRepo;
  final CategoryRepository _categoryRepo;

  // Step 1 — Store Info
  final RxString storeName = ''.obs;
  final RxString storeCategory = ''.obs; // display name shown in the picker
  final RxString storeCategoryId =
      ''.obs; // real category _id sent to the backend
  final RxString storeDescription = ''.obs;
  final Rx<File?> logoFile = Rx<File?>(null);
  // Currency for pricing/payouts — required, immutable after store creation.
  final RxString storeCurrency = ''.obs;

  // Admin-curated main categories a seller picks from — sellers cannot
  // create these themselves, only choose one.
  final RxList<CategoryModel> mainCategories = <CategoryModel>[].obs;
  final RxBool isLoadingCategories = false.obs;

  // Step 2 — Seller Type (single-select)
  final Rx<SellerTypeOption?> sellerType = Rx(null);

  // Step 3 — What You Sell (multi-select)
  final RxSet<WhatYouSellOption> whatYouSell = <WhatYouSellOption>{}.obs;

  // Text controllers
  late final TextEditingController storeNameCtrl;
  late final TextEditingController storeDescCtrl;

  // ── Computed ─────────────────────────────────────────────────────────────────

  bool get isFirstStep => step.value == OnboardingStep.storeInfo;
  bool get isLastStep => step.value == OnboardingStep.goLive;

  bool get canProceed {
    switch (step.value) {
      case OnboardingStep.storeInfo:
        return storeName.value.trim().isNotEmpty && storeCurrency.value.isNotEmpty;
      case OnboardingStep.sellerType:
        return sellerType.value != null;
      case OnboardingStep.whatYouSell:
        return whatYouSell.isNotEmpty;
      case OnboardingStep.goLive:
        return true;
    }
  }

  String get primaryButtonLabel {
    switch (step.value) {
      case OnboardingStep.sellerType:
        return canProceed ? 'Continue' : 'Select one to continue';
      case OnboardingStep.whatYouSell:
        return canProceed ? 'Continue' : 'Select at least one';
      case OnboardingStep.goLive:
        return 'Go to My Dashboard';
      default:
        return 'Continue';
    }
  }

  List<ActivatedTool> get activatedTools {
    final tools = <ActivatedTool>[];
    final seen = <String>{};
    for (final data in kWhatYouSell) {
      if (whatYouSell.contains(data.option)) {
        for (final t in data.tools) {
          if (seen.add(t.name)) tools.add(t);
        }
      }
    }
    return tools;
  }

  String get sellerTypeName {
    final t = kSellerTypes.firstWhereOrNull((t) => t.type == sellerType.value);
    return t?.name ?? '';
  }

  String get activatedProductsLabel {
    final names = kWhatYouSell
        .where((d) => whatYouSell.contains(d.option))
        .map((d) => d.name)
        .join(', ');
    return names.isEmpty ? 'None selected' : names;
  }

  // ── Actions ───────────────────────────────────────────────────────────────────

  void goNext() {
    final idx = step.value.index;
    if (idx < OnboardingStep.values.length - 1) {
      step.value = OnboardingStep.values[idx + 1];
      if (step.value.index > _maxReached) _maxReached = step.value.index;
      _saveDraft();
    }
  }

  void goBack() {
    final idx = step.value.index;
    if (idx > 0) {
      step.value = OnboardingStep.values[idx - 1];
      _saveDraft();
    } else {
      Get.back();
    }
  }

  // ── Draft (resume where the seller left off) ──────────────────────────────

  /// The form as the draft endpoint stores it. Only fields that have a value
  /// are included, so the body never carries a null.
  Map<String, dynamic> draftForm() => {
        if (storeName.value.trim().isNotEmpty) 'storeName': storeName.value.trim(),
        if (storeCategoryId.value.isNotEmpty) 'categoryId': storeCategoryId.value,
        if (storeCategory.value.isNotEmpty) 'categoryName': storeCategory.value,
        if (storeDescription.value.trim().isNotEmpty) 'description': storeDescription.value.trim(),
        if (storeCurrency.value.isNotEmpty) 'baseCurrency': storeCurrency.value,
        if (sellerType.value != null) 'sellerType': sellerType.value!.apiValue,
        if (whatYouSell.isNotEmpty) 'productTypes': whatYouSell.map((o) => o.apiValue).toList(),
      };

  /// Fire-and-forget: called on every step change, not on every keystroke.
  void _saveDraft() {
    if (createdStore.value != null) return;
    unawaited(_sellerRepo.saveOnboardingDraft(
      step: step.value.index + 1,
      maxReached: _maxReached + 1,
      form: draftForm(),
    ));
  }

  /// Fills the wizard from a saved draft. Tolerant of a draft written by the
  /// web wizard (which has more steps and may omit fields): unknown values are
  /// ignored and the step is pulled back to the first one still incomplete.
  void applyDraft(Map<String, dynamic> draft) {
    final form = draft['form'] is Map ? Map<String, dynamic>.from(draft['form'] as Map) : <String, dynamic>{};

    final name = form['storeName'];
    if (name is String && name.trim().isNotEmpty) {
      storeName.value = name;
      storeNameCtrl.text = name;
    }
    final desc = form['description'];
    if (desc is String && desc.trim().isNotEmpty) {
      storeDescription.value = desc;
      storeDescCtrl.text = desc;
    }
    final cat = form['categoryId'];
    if (cat is String && cat.isNotEmpty) {
      storeCategoryId.value = cat;
      final n = form['categoryName'];
      if (n is String) storeCategory.value = n;
    }
    final cur = form['baseCurrency'];
    if (cur is String && kStoreCurrencies.contains(cur)) storeCurrency.value = cur;
    final type = form['sellerType'];
    if (type is String) {
      sellerType.value = SellerTypeOption.values.firstWhereOrNull((t) => t.apiValue == type);
    }
    final pts = form['productTypes'];
    if (pts is List) {
      for (final pt in pts) {
        final o = pt is String ? pt.asWhatYouSellOption : null;
        if (o != null) whatYouSell.add(o);
      }
    }

    final saved = (draft['step'] is num ? (draft['step'] as num).toInt() : 1) - 1;
    final last = OnboardingStep.values.length - 1;
    var target = saved.clamp(0, last);
    // Never land on a step whose earlier steps are still incomplete.
    for (var i = 0; i < target; i++) {
      if (!_stepComplete(OnboardingStep.values[i])) {
        target = i;
        break;
      }
    }
    step.value = OnboardingStep.values[target];
    final mr = (draft['maxReached'] is num ? (draft['maxReached'] as num).toInt() : 1) - 1;
    _maxReached = mr.clamp(target, last);
  }

  bool _stepComplete(OnboardingStep s) {
    switch (s) {
      case OnboardingStep.storeInfo:
        return storeName.value.trim().isNotEmpty && storeCurrency.value.isNotEmpty;
      case OnboardingStep.sellerType:
        return sellerType.value != null;
      case OnboardingStep.whatYouSell:
        return whatYouSell.isNotEmpty;
      case OnboardingStep.goLive:
        return true;
    }
  }

  /// Sellers who already own a store skip onboarding. Returns true when the
  /// seller was sent to a dashboard/picker.
  Future<bool> _redirectIfHasStore() async {
    final stores = await _sellerRepo.getMyStores();
    if (stores == null || stores.isEmpty) return false;
    if (stores.length == 1) {
      final only = stores.first;
      await AppPreferences.saveStoreId(only.id);
      await AppPreferences.saveStoreName(only.name);
      await StoreCurrency.set(only.baseCurrency);
      Get.offAllNamed(Routes.sellerHome);
    } else {
      Get.offAllNamed(Routes.sellerStores);
    }
    return true;
  }

  Future<void> _bootstrap() async {
    try {
      if (await _redirectIfHasStore()) return;
      final results = await Future.wait([_sellerRepo.getOnboardingDraft(), _sellerRepo.getFreePlan()]);
      final draft = results[0];
      if (draft != null) applyDraft(draft);
      final plan = results[1];
      if (plan != null) {
        freePlanName.value = (plan['name'] ?? '').toString();
        freePlanTrialDays.value = plan['trialDays'] is num ? (plan['trialDays'] as num).toInt() : 0;
        final bullets = plan['featureBullets'];
        if (bullets is List) {
          freePlanBullets.assignAll(bullets.map((e) => e.toString()).where((e) => e.trim().isNotEmpty).take(4));
        }
      }
    } finally {
      isBootstrapping.value = false;
    }
  }

  void selectSellerType(SellerTypeOption type) => sellerType.value = type;

  void toggleWhatYouSell(WhatYouSellOption option) {
    if (whatYouSell.contains(option)) {
      whatYouSell.remove(option);
    } else {
      whatYouSell.add(option);
    }
  }

  void pickLogo() {
    AppImagePicker.show(
      title: 'Store Logo',
      canRemove: logoFile.value != null,
      onPicked: (file) => logoFile.value = file,
      onRemove: () => logoFile.value = null,
    );
  }

  Future<void> _fetchMainCategories() async {
    isLoadingCategories.value = true;
    final trees = await _categoryRepo.getAllCategoryTrees();
    // `getAllCategoryTrees` returns only root categories already, but
    // filter defensively in case that ever changes.
    mainCategories.assignAll(trees.where((c) => c.isParent));
    isLoadingCategories.value = false;
  }

  Future<void> pickCategory() async {
    if (mainCategories.isEmpty && !isLoadingCategories.value) {
      await _fetchMainCategories();
    }
    if (mainCategories.isEmpty) {
      ToastUtil.showToast('No store categories are available right now.');
      return;
    }

    Get.bottomSheet(
      _PickerSheet(
        title: 'Store Category',
        items: mainCategories.map((c) => c.name).toList(),
        selected: storeCategory.value,
        onSelect: (name) {
          storeCategory.value = name;
          storeCategoryId.value =
              mainCategories.firstWhereOrNull((c) => c.name == name)?.id ?? '';
        },
      ),
      backgroundColor: Get.theme.colorScheme.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    );
  }

  void pickCurrency() {
    Get.bottomSheet(
      _PickerSheet(
        title: 'Store Currency',
        items: kStoreCurrencies,
        selected: storeCurrency.value,
        onSelect: (code) => storeCurrency.value = code,
      ),
      backgroundColor: Get.theme.colorScheme.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    );
  }

  Future<void> complete() async {
    if (isSaving.value) return;
    isSaving.value = true;

    // Upload logo first if one was selected, then pass the URL to createStore
    String? logoUrl;
    if (logoFile.value != null) {
      logoUrl = await _uploadRepo.uploadFile(logoFile.value!);
      if (logoUrl == null) {
        ToastUtil.showToast('Logo upload failed. Please try again.');
        isSaving.value = false;
        return;
      }
    }

    final store = await _sellerRepo.createStore(
      name: storeName.value.trim(),
      sellerType: sellerType.value?.apiValue ?? 'creator',
      productTypes: whatYouSell.map((o) => o.apiValue).toList(),
      description: storeDescription.value.trim(),
      categoryId: storeCategoryId.value.trim(),
      logoUrl: logoUrl,
      baseCurrency: storeCurrency.value,
    );

    isSaving.value = false;

    if (store == null && _sellerRepo.lastCreateStoreStatus == 409) {
      // The seller already has the most stores one account can run (the API
      // message was just shown). Send them to the stores they have instead.
      await _redirectIfHasStore();
      return;
    }

    if (store != null) {
      createdStore.value = store;
      // The API clears the saved draft when the store is created.
      _maxReached = 0;
      await StoreCurrency.set(store.baseCurrency);
      await AppPreferences.saveStoreId(store.id);
      await AppPreferences.saveStoreName(store.name);
      // Stores are active at once (verification retired, docs §11).
      Get.offAllNamed(Routes.sellerHome);
    }
    // On failure, _sellerRepo already shows a toast — stay on screen.
  }

  // ── Lifecycle ─────────────────────────────────────────────────────────────────

  @override
  void onInit() {
    super.onInit();
    storeNameCtrl = TextEditingController();
    storeDescCtrl = TextEditingController();
    _fetchMainCategories();
    _bootstrap();
  }

  @override
  void onClose() {
    storeNameCtrl.dispose();
    storeDescCtrl.dispose();
    super.onClose();
  }
}

// ── Reusable picker bottom sheet ──────────────────────────────────────────────

class _PickerSheet extends StatelessWidget {
  final String title;
  final List<String> items;
  final String selected;
  final ValueChanged<String> onSelect;

  const _PickerSheet({
    required this.title,
    required this.items,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SellerSheetFrame(
      title: title,
      children: [
        for (final item in items)
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              onSelect(item);
              Get.back();
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Row(children: [
                Expanded(
                  child: Text(item,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: item == selected ? FontWeight.w700 : FontWeight.w500,
                        color: item == selected ? cs.primary : cs.onSurface,
                      )),
                ),
                if (item == selected) Icon(Icons.check_rounded, color: cs.primary, size: 20),
              ]),
            ),
          ),
      ],
    );
  }
}
