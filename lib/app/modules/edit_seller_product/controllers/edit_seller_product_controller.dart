import 'package:book_store_app/app/modules/seller/models/practice_draft.dart';
import 'dart:async';
import 'package:book_store_app/utils/price_rules.dart';
import 'dart:io';

import 'package:book_store_app/app/data/models/common_models/variant_entry.dart';
import 'package:book_store_app/app/data/repositories/seller_product_repository.dart';
import 'package:book_store_app/app/data/repositories/upload_repository.dart';
import 'package:book_store_app/app/modules/add_seller_product/controllers/add_seller_product_controller.dart'
    show DigitalFileEntry, ProductPublishMode;
import 'package:book_store_app/app/modules/seller/utils/plan_lapse.dart';
import 'package:book_store_app/app/modules/seller/utils/publish_rules.dart';
import 'package:book_store_app/app/routes/app_pages.dart';
import 'package:book_store_app/app/modules/seller_products/controllers/seller_products_controller.dart';
import 'package:book_store_app/utils/custom_alert_dialog_util.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:book_store_app/utils/upload_rules.dart';
import 'package:file_picker/file_picker.dart';
import 'package:book_store_app/app/modules/seller/utils/product_limits.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

const List<String> kProductEmojis = [
  '📐',
  '☕',
  '🖼️',
  '➗',
  '🔬',
  '🧩',
  '📚',
  '📋',
  '💾',
  '🎨',
  '🧴',
  '👜',
  '📦',
  '🕯️',
  '✏️',
  '📷',
  '🎀',
  '📔',
  '💧',
  '🗝️',
  '🍜',
  '🐝',
  '🧸',
  '🎯',
  '🏆',
  '💡',
  '🔮',
  '🌿',
  '📱',
  '🖥️',
];

class EditSellerProductController extends GetxController {
  EditSellerProductController({
    SellerProductRepository? repository,
    UploadRepository? uploadRepository,
    SellerProduct? initialProduct,
  }) : _repo = repository ?? SellerProductRepository(),
       _uploadRepo = uploadRepository ?? UploadRepository(),
       _initialProduct = initialProduct;

  final SellerProductRepository _repo;
  final UploadRepository _uploadRepo;
  // Testing seam: `Get.arguments` has no public setter and the previous
  // unchecked `as SellerProduct` cast throws immediately if this route is
  // ever pushed without arguments (or with the wrong type) — accepting an
  // optional override here both makes this controller unit-testable and
  // removes that crash risk.
  final SellerProduct? _initialProduct;

  late SellerProduct product;

  // ── Core text controllers ─────────────────────────────────────────────────
  late final TextEditingController nameCtrl;
  late final TextEditingController descCtrl;
  late final TextEditingController priceCtrl;
  late final TextEditingController compareAtPriceCtrl;
  late final TextEditingController tagsCtrl;
  // Digital-only
  late final TextEditingController downloadLimitCountCtrl;
  late final TextEditingController linkExpiryDaysCtrl;
  late final TextEditingController buyerDeliveryMsgCtrl;

  // ── Core reactive state ───────────────────────────────────────────────────
  final RxString name = ''.obs;
  final RxString description = ''.obs;
  final RxString price = ''.obs;
  final RxString compareAtPrice = ''.obs;
  final RxString selectedEmoji = '📦'.obs;
  final Rx<ProductPublishMode> publishMode = ProductPublishMode.now.obs;
  final Rxn<DateTime> scheduledAt = Rxn<DateTime>();
  final RxBool isSaving = false.obs;
  final RxBool isDeleting = false.obs;
  // Product images (shared)
  final RxList<String> productImages = <String>[].obs;
  final RxBool isUploadingImage = false.obs;
  final RxString tags = ''.obs;
  // Physical-only: variants (each carries its own price/stock/attributes/images)
  final RxList<VariantEntry> variants = <VariantEntry>[].obs;
  final RxBool isLoadingVariants = false.obs;
  final List<String> _pendingVariantDeletions = [];
  // Digital-only
  final RxList<DigitalFileEntry> digitalFiles = <DigitalFileEntry>[].obs;
  // Free sample: required to publish digital (checklist #3).
  final DigitalFileEntry sample = DigitalFileEntry();
  final RxBool unlimitedDownload = true.obs;
  final RxString downloadLimitCount = ''.obs;
  final RxString linkExpiryDays = ''.obs;
  final RxBool pdfStampingEnabled = false.obs;
  final RxString licenseType = 'personal'.obs;
  final RxString buyerDeliveryMessage = ''.obs;
  // Watermarked/trimmed pre-purchase preview, derived server-side from the
  // first uploaded file (see solvexo-api ProductsService.prepareDigitalPreview).
  final RxBool previewEnabled = false.obs;
  // Publish fields (checklist #1), read from GET get-my-product/:id.
  final Rxn<String> coverStyle = Rxn<String>();
  final Rxn<String> classFrom = Rxn<String>();
  final Rxn<String> classTo = Rxn<String>();
  final RxnString publishFieldsError = RxnString();
  final Rxn<String> resourceType = Rxn<String>();
  String unit = '';

  /// Online practice questions. When the API sent only the counts (no questions), they stay as they are.
  PracticeDraft practice = PracticeDraft();
  bool practiceReadOnly = false;
  int practiceExistingCount = 0;
  bool _practiceWasSet = false;
  final RxnString practiceProblem = RxnString();

  /// Bumped when the questions are loaded, so the editor rebuilds with them.
  final RxInt practiceLoaded = 0.obs;
  final RxBool isLoadingDetails = false.obs;
  final RxBool detailsLoadFailed = false.obs;

  void setCoverStyle(String v) {
    coverStyle.value = v;
    publishFieldsError.value = null;
  }

  void setClassFrom(String? v) {
    classFrom.value = v;
    if (v != null &&
        classTo.value != null &&
        PublishRules.classIndex(classTo.value) < PublishRules.classIndex(v)) {
      classTo.value = null;
    }
    publishFieldsError.value = null;
  }

  void setClassTo(String? v) {
    classTo.value = v;
    publishFieldsError.value = null;
  }

  String? validatePublishFields() => PublishRules.validate(
        status: publishMode.value.apiStatus,
        isDigital: !isPhysical,
        coverStyle: coverStyle.value,
        classFrom: classFrom.value,
        classTo: classTo.value,
        hasSample: sample.isUploaded,
      );

  // ── Computed ──────────────────────────────────────────────────────────────

  bool get isPhysical => product.type == 'Physical';
  /// Legacy `educational` products were migrated to Digital (docs Part B 11)
  /// and are edited as Digital.
  bool get isDigital =>
      product.type == 'Digital' || product.type == 'Educational';

  bool get canSave {
    final hasValidPrice = isPhysical
        ? variants.isNotEmpty &&
            variants.every((v) => double.tryParse(v.priceCtrl.text.trim()) != null)
        : price.value.trim().isNotEmpty;
    return name.value.trim().isNotEmpty &&
        hasValidPrice &&
        (publishMode.value != ProductPublishMode.scheduled ||
            scheduledAt.value != null);
  }

  /// The product's publish mode as it was when the screen opened, derived
  /// from its list-level [ProductStatus] (active/lowStock/outOfStock all
  /// mean the product itself is live, just annotated with stock info).
  ProductPublishMode get _initialPublishMode => switch (product.status) {
    ProductStatus.draft => ProductPublishMode.draft,
    ProductStatus.scheduled => ProductPublishMode.scheduled,
    _ => ProductPublishMode.now,
  };

  bool get hasChanges =>
      name.value != product.name ||
      price.value != product.price.toStringAsFixed(2) ||
      selectedEmoji.value != product.emoji ||
      publishMode.value != _initialPublishMode ||
      scheduledAt.value != product.scheduledAt;

  // ── Product image management ──────────────────────────────────────────────

  Future<void> pickAndUploadImage() async {
    if (isUploadingImage.value || productImages.length >= kMaxProductImages) return;
    isUploadingImage.value = true;
    final url = await _uploadRepo.pickAndUpload(source: ImageSource.gallery);
    isUploadingImage.value = false;
    if (url != null) productImages.add(url);
  }

  void removeImage(int index) {
    if (index < productImages.length) productImages.removeAt(index);
  }

  // ── Variant management (physical products) ─────────────────────────────────

  /// Full product (all types): publish fields, and variants for physical.
  Future<void> loadDetails() async {
    isLoadingDetails.value = true;
    detailsLoadFailed.value = false;
    if (isPhysical) isLoadingVariants.value = true;
    final result = await _repo.getMyProduct(product.id);
    isLoadingDetails.value = false;
    isLoadingVariants.value = false;

    final p = result.product;
    if (p == null) {
      // No blank default variant (price 0 / stock 0) on failure: the form
      // shows an error with Retry, and Save stays off until the variants load.
      detailsLoadFailed.value = true;
      return;
    }
    coverStyle.value = PublishRules.knownCoverStyle(p['coverStyle'] as String?);
    classFrom.value = PublishRules.knownClass(p['classFrom'] as String?);
    classTo.value = PublishRules.knownClass(p['classTo'] as String?);
    resourceType.value = kResourceTypes.containsKey(p['resourceType']) ? p['resourceType'] as String : null;
    unit = (p['unit'] as String?) ?? '';
    final pr = p['practice'];
    final loaded = PracticeDraft.fromProduct(pr);
    if (loaded != null) {
      practice = loaded;
      _practiceWasSet = !loaded.isEmpty;
    } else if (pr is Map && (int.tryParse('${pr['count']}') ?? 0) > 0) {
      practiceReadOnly = true;
      practiceExistingCount = int.tryParse('${pr['count']}') ?? 0;
    }
    practiceLoaded.value++;
    final digital = p['digital'];
    final storedSample = digital is Map ? digital['sampleFile'] : null;
    if (storedSample is Map) {
      sample.fillFromStored(Map<String, dynamic>.from(storedSample));
    }

    if (!isPhysical || variants.isNotEmpty) return;
    for (final v in result.variants) {
      final entry = VariantEntry(price: (v['price'] as num?)?.toString() ?? '');
      entry.compareAtPriceCtrl.text = v['compareAtPrice']?.toString() ?? '';
      entry.stockCtrl.text = v['stock']?.toString() ?? '';
      entry.unlimitedStock.value = v['unlimitedStock'] as bool? ?? false;
      entry.shippingWeightCtrl.text = v['shippingWeight'] as String? ?? '';
      entry.images.assignAll((v['images'] as List?)?.cast<String>() ?? const []);
      entry.isDefault.value = v['isDefault'] as bool? ?? false;
      for (final o in (v['options'] as List? ?? [])) {
        final opt = o as Map<String, dynamic>;
        entry.options.add(VariantOptionEntry(
          name: opt['name'] as String? ?? '',
          value: opt['value'] as String? ?? '',
        ));
      }
      entry.remoteId = v['_id'] as String?;
      variants.add(entry);
    }

    if (variants.isEmpty) variants.add(VariantEntry()..isDefault.value = true);
  }

  void addVariant() => variants.add(VariantEntry());

  void removeVariant(int index) {
    if (variants.length <= 1) {
      ToastUtil.showToast('A product needs at least one variant.');
      return;
    }
    final entry = variants[index];
    if (entry.remoteId == null) {
      variants.removeAt(index);
      if (!variants.any((v) => v.isDefault.value)) {
        variants.first.isDefault.value = true;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) => entry.dispose());
      return;
    }

    showCustomDialog(
      title: 'Remove this variant?',
      content: 'This will delete the variant when you save changes.',
      rightButtonName: 'Remove',
      leftButtonName: 'Cancel',
      onLeftButtonTap: Get.back,
      onRightButtonTap: () {
        Get.back();
        _pendingVariantDeletions.add(entry.remoteId!);
        variants.removeAt(index);
        if (!variants.any((v) => v.isDefault.value)) {
          variants.first.isDefault.value = true;
        }
        WidgetsBinding.instance.addPostFrameCallback((_) => entry.dispose());
      },
    );
  }

  void setDefaultVariant(int index) {
    for (var i = 0; i < variants.length; i++) {
      variants[i].isDefault.value = i == index;
    }
  }

  Future<void> pickAndUploadVariantImage(int index) async {
    final v = variants[index];
    if (v.isUploadingImage.value || v.images.length >= kMaxProductImages) return;
    v.isUploadingImage.value = true;
    final url = await _uploadRepo.pickAndUpload(source: ImageSource.gallery);
    v.isUploadingImage.value = false;
    if (url != null) v.images.add(url);
  }

  void removeVariantImage(int variantIndex, int imageIndex) {
    final v = variants[variantIndex];
    if (imageIndex < v.images.length) v.images.removeAt(imageIndex);
  }

  // ── Digital file management ───────────────────────────────────────────────

  void addDigitalFile() => digitalFiles.add(DigitalFileEntry());

  void removeDigitalFile(int index) {
    if (index < digitalFiles.length) {
      final removed = digitalFiles.removeAt(index);
      WidgetsBinding.instance.addPostFrameCallback((_) => removed.dispose());
    }
  }

  Future<void> pickAndUploadDigitalFile(int index) async {
    if (index >= digitalFiles.length) return;
    await _pickAndUploadInto(digitalFiles[index]);
    digitalFiles.refresh();
  }

  Future<void> pickAndUploadSample() async {
    await _pickAndUploadInto(sample);
    if (sample.isUploaded) publishFieldsError.value = null;
  }

  void removeSample() => sample.clear();

  Future<void> _pickAndUploadInto(DigitalFileEntry entry) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: UploadRules.privateExtensions,
    );
    if (result == null || result.files.isEmpty) return;

    final picked = result.files.first;
    if (picked.path == null) return;

    entry.isUploading.value = true;

    final data = await _uploadRepo.uploadPrivateFile(File(picked.path!));

    entry.isUploading.value = false;

    // uploadPrivateFile already told the user why (server message included).
    if (data == null) return;

    entry.publicId.value = data['publicId'] as String? ?? '';
    entry.fileName.value = data['fileName'] as String? ?? picked.name;
    entry.fileSize.value = data['fileSize'] as int? ?? 0;
    entry.mimeType.value = data['mimeType'] as String? ?? '';

    if (entry.nameCtrl.text.trim().isEmpty) {
      entry.nameCtrl.text = data['fileName'] as String? ?? picked.name;
    }
  }

  // ── Actions ───────────────────────────────────────────────────────────────

  void pickEmoji(String emoji) {
    selectedEmoji.value = emoji;
    Get.back();
  }

  Future<void> saveChanges() async {
    if (!canSave || isSaving.value) return;
    final fieldsError = validatePublishFields();
    publishFieldsError.value = fieldsError;
    if (fieldsError != null) {
      ToastUtil.showToast(fieldsError);
      return;
    }
    practiceProblem.value = (isPhysical || practiceReadOnly) ? null : practice.validate();
    if (practiceProblem.value != null) {
      ToastUtil.showToast(practiceProblem.value!);
      return;
    }
    // Plan lapse (checklist #4): no activating; drafts can still be saved.
    if (publishMode.value != ProductPublishMode.draft) {
      final plan = await PlanGate.check();
      if (plan.lapsed) {
        ToastUtil.showToast('Your plan is not active. Save as draft or choose a plan.');
        Get.toNamed(Routes.sellerPlanExpired, arguments: {'status': plan.status});
        return;
      }
    }
    isSaving.value = true;

    if (!isPhysical) {
      final parsedPrice = double.tryParse(priceCtrl.text.trim());
      final priceError = PriceRules.validate(parsedPrice);
      if (priceError != null) {
        ToastUtil.showToast(priceError);
        isSaving.value = false;
        return;
      }

      final success = await _saveDigital(parsedPrice!);
      isSaving.value = false;
      if (success) {
        Get.back();
        ToastUtil.showToast('Product updated successfully!');
      }
      return;
    }

    final success = await _savePhysical();
    isSaving.value = false;
    if (success) {
      Get.back();
      ToastUtil.showToast('Product updated successfully!');
    }
  }

  Future<bool> _savePhysical() async {
    // Client-side duplicate/consistency check — mirrors the backend's rules.
    String optionsKey(List options) => (options
            .map((o) => '${(o['name'] as String).trim().toLowerCase()}:${(o['value'] as String).trim().toLowerCase()}')
            .toList()
          ..sort())
        .join(',');
    String nameSetKey(List options) =>
        ((options).map((o) => (o['name'] as String).trim().toLowerCase()).toList()..sort()).join('|');

    final variantJsonList = <Map<String, dynamic>>[];
    for (var i = 0; i < variants.length; i++) {
      final json = variants[i].toJson();
      if (json == null) {
        ToastUtil.showToast(
          'Variant ${i + 1}: ${PriceRules.validate(double.tryParse(variants[i].priceCtrl.text.trim()))}',
        );
        return false;
      }
      variantJsonList.add(json);
    }
    final nameSets = variantJsonList.map((v) => nameSetKey(v['options'] as List)).toSet();
    if (nameSets.length > 1) {
      ToastUtil.showToast('All variants must use the same attributes.');
      return false;
    }
    final keys = variantJsonList.map((v) => optionsKey(v['options'] as List)).toList();
    if (keys.toSet().length != keys.length) {
      ToastUtil.showToast('Each variant must have a unique combination of attributes.');
      return false;
    }

    final tagList = tagsCtrl.text
        .split(',')
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList();

    final productOk = await _repo.editProductFields(
      productId: product.id,
      name: nameCtrl.text.trim(),
      status: publishMode.value.apiStatus,
      scheduledAt: scheduledAt.value?.toIso8601String(),
      description: descCtrl.text.trim().isEmpty ? null : descCtrl.text.trim(),
      tags: tagList,
      images: productImages.toList(),
      coverStyle: coverStyle.value,
      classFrom: classFrom.value,
      classTo: classTo.value,
    );
    if (!productOk) return false;

    for (final id in _pendingVariantDeletions) {
      final ok = await _repo.deleteVariant(productId: product.id, variantId: id);
      if (!ok) return false;
    }
    _pendingVariantDeletions.clear();

    for (var i = 0; i < variants.length; i++) {
      final entry = variants[i];
      final json = variantJsonList[i];
      final ok = entry.remoteId == null
          ? await _repo.addVariant(productId: product.id, variant: json)
          : await _repo.updateVariant(
              productId: product.id,
              variantId: entry.remoteId!,
              variant: json,
            );
      if (!ok) return false;
    }

    return true;
  }

  Future<bool> _saveDigital(double parsedPrice) async {
    final parsedCompare = double.tryParse(compareAtPriceCtrl.text.trim());
    final compareError = PriceRules.validateOptional(parsedCompare);
    if (compareError != null) {
      ToastUtil.showToast(compareError);
      return false;
    }

    final files = digitalFiles
        .map((e) => e.toJson())
        .where((f) => (f['publicId'] as String).isNotEmpty)
        .toList();

    final String downloadLimit;
    if (unlimitedDownload.value) {
      downloadLimit = 'unlimited';
    } else {
      downloadLimit = downloadLimitCountCtrl.text.trim().isEmpty
          ? 'unlimited'
          : downloadLimitCountCtrl.text.trim();
    }

    final expiryRaw = linkExpiryDaysCtrl.text.trim();
    final int? parsedExpiry = expiryRaw.isEmpty
        ? null
        : int.tryParse(expiryRaw);

    final msg = buyerDeliveryMsgCtrl.text.trim();

    return _repo.editDigitalProduct(
      productId: product.id,
      variantId: product.variantId,
      name: nameCtrl.text.trim(),
      price: parsedPrice,
      status: publishMode.value.apiStatus,
      scheduledAt: scheduledAt.value?.toIso8601String(),
      description: descCtrl.text.trim().isEmpty ? null : descCtrl.text.trim(),
      compareAtPrice: parsedCompare,
      files: files,
      downloadLimit: downloadLimit,
      linkExpiryDays: parsedExpiry,
      pdfStampingEnabled: pdfStampingEnabled.value,
      licenseType: licenseType.value,
      buyerDeliveryMessage: msg.isEmpty ? null : msg,
      previewEnabled: previewEnabled.value,
      images: productImages.toList(),
      coverStyle: coverStyle.value,
      classFrom: classFrom.value,
      classTo: classTo.value,
      resourceType: resourceType.value,
      unit: unit.trim().isEmpty ? null : unit.trim(),
      sampleFile: sample.isUploaded ? sample.toSampleJson() : null,
      practice: practiceReadOnly ? null : practice.toJson(),
      clearPractice: !practiceReadOnly && practice.isEmpty && _practiceWasSet,
    );
  }

  Future<void> deleteProduct() async {
    isDeleting.value = true;
    final ok = await _repo.deleteProduct(product.id);
    isDeleting.value = false;
    if (ok) {
      Get.back(result: true);
      ToastUtil.showToast('${product.name} deleted.');
    }
  }

  // ── Lifecycle ──────────────────────────────────────────────────────────────

  @override
  void onInit() {
    super.onInit();
    product = _initialProduct ?? Get.arguments as SellerProduct;

    // Core
    nameCtrl = TextEditingController(text: product.name);
    descCtrl = TextEditingController(text: product.description ?? '');
    priceCtrl = TextEditingController(text: product.price.toStringAsFixed(2));
    compareAtPriceCtrl = TextEditingController(
      text: product.compareAtPrice != null
          ? product.compareAtPrice!.toStringAsFixed(2)
          : '',
    );
    tagsCtrl = TextEditingController(text: product.tags.join(', '));
    // Digital
    final isUnlimitedDl = product.downloadLimit == 'unlimited';
    downloadLimitCountCtrl = TextEditingController(
      text: isUnlimitedDl ? '' : product.downloadLimit,
    );
    linkExpiryDaysCtrl = TextEditingController(
      text: product.linkExpiryDays?.toString() ?? '',
    );
    buyerDeliveryMsgCtrl = TextEditingController(
      text: product.buyerDeliveryMessage ?? '',
    );

    // Reactive values
    name.value = product.name;
    price.value = product.price.toStringAsFixed(2);
    description.value = product.description ?? '';
    compareAtPrice.value = product.compareAtPrice?.toStringAsFixed(2) ?? '';
    tags.value = product.tags.join(', ');
    selectedEmoji.value = product.emoji;
    publishMode.value = _initialPublishMode;
    scheduledAt.value = product.scheduledAt;
    productImages.assignAll(product.images);
    unlimitedDownload.value = isUnlimitedDl;
    downloadLimitCount.value = isUnlimitedDl ? '' : product.downloadLimit;
    linkExpiryDays.value = product.linkExpiryDays?.toString() ?? '';
    pdfStampingEnabled.value = product.pdfStampingEnabled;
    licenseType.value = product.licenseType;
    buyerDeliveryMessage.value = product.buyerDeliveryMessage ?? '';
    previewEnabled.value = product.previewEnabled;

    // Pre-fill digital file entries from existing product data
    for (final f in product.digitalFiles) {
      final entry = DigitalFileEntry();
      // Accept both new 'publicId' and legacy 'url' field
      entry.publicId.value =
          f['publicId'] as String? ?? f['url'] as String? ?? '';
      entry.fileName.value = f['name'] as String? ?? '';
      entry.mimeType.value = f['mimeType'] as String? ?? '';
      entry.fileSize.value = f['size'] as int? ?? 0;
      entry.nameCtrl.text = f['name'] as String? ?? '';
      digitalFiles.add(entry);
    }

    unawaited(loadDetails());
  }

  @override
  void onClose() {
    nameCtrl.dispose();
    descCtrl.dispose();
    priceCtrl.dispose();
    compareAtPriceCtrl.dispose();
    tagsCtrl.dispose();
    downloadLimitCountCtrl.dispose();
    linkExpiryDaysCtrl.dispose();
    buyerDeliveryMsgCtrl.dispose();
    for (final f in digitalFiles) {
      f.dispose();
    }
    sample.dispose();
    for (final v in variants) {
      v.dispose();
    }
    super.onClose();
  }
}
