import 'package:book_store_app/app/modules/seller/widgets/practice_editor_section.dart';
import 'package:book_store_app/app/modules/seller/utils/publish_rules.dart';
import 'package:book_store_app/app/modules/add_seller_product/controllers/add_seller_product_controller.dart';
import 'package:book_store_app/app/modules/add_seller_product/widgets/digital_file_upload_tile.dart';
import 'package:book_store_app/app/modules/add_seller_product/widgets/product_publish_mode_selector.dart';
import 'package:book_store_app/app/modules/add_seller_product/widgets/shared_form_widgets.dart';
import 'package:book_store_app/app/modules/add_seller_product/widgets/subcategory_picker_sheet.dart';
import 'package:book_store_app/app/modules/add_seller_product/widgets/variant_card.dart';
import 'package:book_store_app/app/modules/seller/widgets/publish_fields_section.dart';
import 'package:book_store_app/app/modules/seller/widgets/store_currency_prefix.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_seller.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/app/modules/seller/utils/product_limits.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Step 2 of Add Product: the details form, grouped into section cards.
/// Fields, validation and controller bindings are unchanged.
class AddProductDetailsForm extends StatelessWidget {
  final AddSellerProductController controller;

  const AddProductDetailsForm({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 14);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _TypePreviewBadge(controller: controller),
          const SizedBox(height: 16),

          // ── Basics ──────────────────────────────────────────────────
          SellerFormSection(
            title: 'Basics',
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Obx(() => FormFieldSection(
                    label: 'Product Name',
                    required: true,
                    hint: ListingRules.titleWarning(controller.productName.value) ??
                        'Best with 15 characters or more, e.g. Grade 5 Complete Course Book Set - Publisher Name',
                    error: controller.titleError.value,
                    child: SellerInput(
                      controller: controller.nameCtrl,
                      onChanged: (v) {
                        controller.productName.value = v;
                        controller.titleError.value = null;
                      },
                      hintText: 'e.g. Grade 5 English Workbook - Oxford',
                    ),
                  )),
              gap,
              Obx(() => FormFieldSection(
                    label: 'Description',
                    required: true,
                    hint: 'At least 20 characters',
                    error: controller.descriptionError.value,
                    child: SellerInput(
                      controller: controller.descCtrl,
                      onChanged: (v) {
                        controller.description.value = v;
                        controller.descriptionError.value = null;
                      },
                      hintText: 'Describe your product...',
                      maxLines: 4,
                    ),
                  )),
            ]),
          ),
          gap,

          // ── Photos ──────────────────────────────────────────────────
          SellerFormSection(
            title: 'Photos',
            child: ImagesSection(
              label: 'Product Images',
              hint: 'Up to $kMaxProductImages images — the first is the cover buyers see',
              images: controller.productImages,
              isUploading: controller.isUploadingImage,
              onAdd: controller.pickAndUploadImage,
              onRemove: controller.removeImage,
            ),
          ),
          gap,

          // ── Product card style + class range (needed to go live) ────
          SellerFormSection(
            title: 'Card style & class',
            child: Obx(() => PublishFieldsSection(
                  coverStyle: controller.coverStyle.value,
                  classFrom: controller.classFrom.value,
                  classTo: controller.classTo.value,
                  onCoverStyleChanged: controller.setCoverStyle,
                  onClassFromChanged: controller.setClassFrom,
                  onClassToChanged: controller.setClassTo,
                  classRangeRequired: !controller.isPhysical,
                  errorText: controller.publishFieldsError.value,
                  showResourceFields: !controller.isPhysical,
                  resourceType: controller.resourceType.value,
                  unit: controller.unit,
                  onResourceTypeChanged: (v) => controller.resourceType.value = v,
                  onUnitChanged: (v) => controller.unit = v,
                )),
          ),
          gap,

          // ── Online practice (digital only, optional) ────────────────
          Obx(() {
            if (controller.isPhysical) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: SellerFormSection(
                title: 'Practice questions',
                child: PracticeEditorSection(draft: controller.practice, problem: controller.practiceProblem.value, onChanged: () => controller.practiceProblem.value = null),
              ),
            );
          }),

          // ── Price (digital only — physical prices live per-variant) ──
          Obx(() {
            if (controller.isPhysical) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: SellerFormSection(
                title: 'Pricing',
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  FormFieldSection(
                    label: 'Price',
                    required: true,
                    child: SellerInput(
                      controller: controller.priceCtrl,
                      onChanged: (v) => controller.price.value = v,
                      hintText: '0.00',
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      prefixIcon: const StoreCurrencyPrefix(),
                    ),
                  ),
                  gap,
                  FormFieldSection(
                    label: 'Compare At Price',
                    hint: 'Original / crossed-out price',
                    child: SellerInput(
                      controller: controller.compareAtPriceCtrl,
                      onChanged: (v) => controller.compareAtPrice.value = v,
                      hintText: '0.00',
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      prefixIcon: const StoreCurrencyPrefix(),
                    ),
                  ),
                ]),
              ),
            );
          }),

          // ── Physical-product-only fields ────────────────────────────
          Obx(() {
            if (!controller.isPhysical) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SellerFormSection(
                  title: 'Variants',
                  hint: 'Add one card per option combination (e.g. color/size). Price, stock and weight live on each variant.',
                  child: Obx(() => Column(
                        children: [
                          ...List.generate(
                              controller.variants.length,
                              (i) => VariantCard(
                                    key: ValueKey(i),
                                    index: i,
                                    entry: controller.variants[i],
                                    canRemove: controller.variants.length > 1,
                                    onRemove: () => controller.removeVariant(i),
                                    onSetDefault: () => controller.setDefaultVariant(i),
                                    onAddImage: () => controller.pickAndUploadVariantImage(i),
                                    onRemoveImage: (imgIdx) => controller.removeVariantImage(i, imgIdx),
                                  )),
                          SellerAddButton(label: 'Add Variant', onTap: controller.addVariant),
                        ],
                      )),
                ),
                gap,
                SellerFormSection(
                  title: 'Discovery',
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    FormFieldSection(
                      label: 'Tags',
                      hint: 'Comma-separated, e.g. clothing, cotton',
                      child: SellerInput(controller: controller.tagsCtrl, onChanged: (v) => controller.tags.value = v, hintText: 'clothing, cotton, summer'),
                    ),
                    gap,
                    _SubcategoryField(controller: controller),
                    gap,
                    _ListedToggle(controller: controller),
                  ]),
                ),
                gap,
              ],
            );
          }),

          // ── Digital-product-only fields (files, license, downloads) ──
          Obx(() => controller.isDigital ? _DigitalFields(controller: controller) : const SizedBox.shrink()),

          // ── Availability (publish now / schedule / draft) ───────────
          SellerFormSection(
            title: 'Availability',
            child: Obx(() => ProductPublishModeSelector(
                  mode: controller.publishMode.value,
                  onModeChanged: (m) => controller.publishMode.value = m,
                  scheduledAt: controller.scheduledAt.value,
                  onScheduledAtChanged: (dt) => controller.scheduledAt.value = dt,
                )),
          ),
        ],
      ),
    );
  }
}

// ── Type badge shown at top of form ──────────────────────────────────────────

class _TypePreviewBadge extends StatelessWidget {
  final AddSellerProductController controller;

  const _TypePreviewBadge({required this.controller});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Obx(
      () => Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: Luxe.gold.withValues(alpha: .16), borderRadius: BorderRadius.circular(16)),
            alignment: Alignment.center,
            child: Text(controller.selectedTypeEmoji, style: const TextStyle(fontSize: 24)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Product Details', style: TextStyle(fontFamily: Luxe.serif, fontSize: 22, fontWeight: FontWeight.w600, color: cs.onSurface)),
                Text('${controller.selectedTypeName} product', style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SubcategoryField extends StatelessWidget {
  final AddSellerProductController controller;
  const _SubcategoryField({required this.controller});

  @override
  Widget build(BuildContext context) {
    return FormFieldSection(
      label: 'Subcategory',
      hint: 'Optional — helps buyers find this product more precisely',
      child: Obx(
        () => SellerPickerField(
          text: controller.selectedSubCategoryName.value,
          placeholder: 'None selected',
          loading: controller.isLoadingSubcategories.value,
          onTap: () => SubcategoryPickerSheet.show(context, controller),
        ),
      ),
    );
  }
}

class _ListedToggle extends StatelessWidget {
  final AddSellerProductController controller;
  const _ListedToggle({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => SellerToggleTile(
        icon: Icons.store_rounded,
        title: 'List on EduDeen Marketplace',
        subtitle: 'Make visible to all marketplace buyers',
        value: controller.isListedOnSolvexo.value,
        onChanged: controller.isListedOnSolvexo.toggle,
      ),
    );
  }
}

// ── Digital-only fields ───────────────────────────────────────────────────────

class _DigitalFields extends StatelessWidget {
  final AddSellerProductController controller;
  const _DigitalFields({required this.controller});

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 14);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SellerFormSection(
          title: 'Files',
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            FormFieldSection(
              label: 'Downloadable Files',
              hint: 'Add file URL and display name',
              child: Obx(() => Column(
                    children: [
                      ...List.generate(controller.digitalFiles.length, (i) {
                        return DigitalFileUploadTile(
                          key: ValueKey(i),
                          entry: controller.digitalFiles[i],
                          onPickFile: () => controller.pickAndUploadDigitalFile(i),
                          onRemove: () => controller.removeDigitalFile(i),
                        );
                      }),
                      SellerAddButton(label: 'Add File', onTap: controller.addDigitalFile),
                    ],
                  )),
            ),
            gap,
            // Free sample — required to publish digital (docs Part B 2.9)
            FormFieldSection(
              label: 'Free sample',
              required: true,
              hint: 'Needed to publish. A short part of your file; buyers see a protected preview, not a download.',
              child: DigitalFileUploadTile(
                entry: controller.sample,
                onPickFile: controller.pickAndUploadSample,
                onRemove: controller.removeSample,
              ),
            ),
          ]),
        ),
        gap,
        SellerFormSection(
          title: 'Delivery & license',
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            FormFieldSection(
              label: 'Download Limit',
              hint: 'How many times the buyer can download',
              child: Obx(() => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!controller.unlimitedDownload.value)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: SellerInput(controller: controller.downloadLimitCountCtrl, onChanged: (v) => controller.downloadLimitCount.value = v, hintText: 'e.g. 5', keyboardType: TextInputType.number),
                        ),
                      SellerCheckRow(label: 'Unlimited downloads', value: controller.unlimitedDownload.value, onChanged: controller.unlimitedDownload.toggle),
                    ],
                  )),
            ),
            gap,
            FormFieldSection(
              label: 'Link Expiry Days',
              hint: 'Leave empty for no expiry',
              child: SellerInput(controller: controller.linkExpiryDaysCtrl, onChanged: (v) => controller.linkExpiryDays.value = v, hintText: 'e.g. 30', keyboardType: TextInputType.number),
            ),
            gap,
            FormFieldSection(
              label: 'License Type',
              child: Obx(() => LuxeSegmented(
                    items: const ['Personal', 'Commercial'],
                    index: controller.licenseType.value == 'commercial' ? 1 : 0,
                    onChanged: (i) => controller.licenseType.value = i == 1 ? 'commercial' : 'personal',
                  )),
            ),
            gap,
            Obx(() => SellerToggleTile(
                  icon: Icons.picture_as_pdf_rounded,
                  title: 'PDF Stamping',
                  subtitle: "Stamp buyer's name/email on each page",
                  value: controller.pdfStampingEnabled.value,
                  onChanged: controller.pdfStampingEnabled.toggle,
                )),
            const SizedBox(height: 10),
            // Buyer preview toggle — lets buyers view a watermarked/trimmed
            // sample before purchasing. Never exposes the original file.
            Obx(() => SellerToggleTile(
                  icon: Icons.visibility_outlined,
                  title: 'Let buyers preview before buying',
                  subtitle: 'Shows a watermarked sample of your first file',
                  value: controller.previewEnabled.value,
                  onChanged: controller.previewEnabled.toggle,
                )),
          ]),
        ),
        gap,
        SellerFormSection(
          title: 'Discovery',
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _SubcategoryField(controller: controller),
            gap,
            _ListedToggle(controller: controller),
            gap,
            FormFieldSection(
              label: 'Tags',
              hint: 'Comma-separated, e.g. ebook, design',
              child: SellerInput(controller: controller.tagsCtrl, onChanged: (v) => controller.tags.value = v, hintText: 'ebook, design, template'),
            ),
            gap,
            FormFieldSection(
              label: 'Buyer Delivery Message',
              hint: 'Optional note shown to buyer after purchase',
              child: SellerInput(
                controller: controller.buyerDeliveryMsgCtrl,
                onChanged: (v) => controller.buyerDeliveryMessage.value = v,
                hintText: 'Thank you! Here are your download instructions...',
                maxLines: 3,
              ),
            ),
          ]),
        ),
        gap,
      ],
    );
  }
}
