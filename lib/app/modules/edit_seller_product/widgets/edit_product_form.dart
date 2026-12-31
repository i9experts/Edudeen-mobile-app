import 'package:book_store_app/app/modules/seller/widgets/practice_editor_section.dart';
import 'package:book_store_app/app/modules/add_seller_product/widgets/digital_file_upload_tile.dart';
import 'package:book_store_app/app/modules/add_seller_product/widgets/product_publish_mode_selector.dart';
import 'package:book_store_app/app/modules/add_seller_product/widgets/shared_form_widgets.dart';
import 'package:book_store_app/app/modules/add_seller_product/widgets/variant_card.dart';
import 'package:book_store_app/app/modules/edit_seller_product/controllers/edit_seller_product_controller.dart';
import 'package:book_store_app/app/modules/seller/widgets/publish_fields_section.dart';
import 'package:book_store_app/app/modules/seller/widgets/store_currency_prefix.dart';
import 'package:book_store_app/app/modules/seller_products/widgets/product_list_actions.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_seller.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/app/modules/seller/utils/product_limits.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Edit Product: the same fields as Add Product, as section cards, with the
/// product's status and Edudeen's note (when it was sent back) on top.
class EditProductForm extends StatelessWidget {
  final EditSellerProductController controller;

  const EditProductForm({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 14);
    final cs = Theme.of(context).colorScheme;
    final p = controller.product;
    final raw = rawStatusLabel(p);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Status + admin note ─────────────────────────────────────
          Row(children: [
            Expanded(child: Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: Luxe.serif, fontSize: 20, fontWeight: FontWeight.w600, color: cs.onSurface))),
            const SizedBox(width: 8),
            if (raw != null) LuxeBadge(raw.$1, tone: raw.$2),
          ]),
          if (p.needsChanges) ...[
            const SizedBox(height: 12),
            SellerNoteCard(
              tone: LuxeTone.bad,
              icon: Icons.report_gmailerrorred_rounded,
              title: 'Edudeen asked for changes',
              text: p.adminNote == null ? 'Please review your listing and save again.' : p.adminNote!,
            ),
          ],
          const SizedBox(height: 14),

          SellerFormSection(
            title: 'Basics',
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              FormFieldSection(
                label: 'Product Name',
                required: true,
                child: SellerInput(controller: controller.nameCtrl, onChanged: (v) => controller.name.value = v, hintText: 'e.g. Grade 5 Math Bundle'),
              ),
              gap,
              FormFieldSection(
                label: 'Description',
                hint: 'Optional',
                child: SellerInput(controller: controller.descCtrl, onChanged: (v) => controller.description.value = v, hintText: 'Describe your product...', maxLines: 4),
              ),
            ]),
          ),
          gap,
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
          SellerFormSection(title: 'Card style & class', child: _PublishFields(controller: controller)),
          gap,
          if (!controller.isPhysical) ...[
            SellerFormSection(
              title: 'Practice questions',
              child: Obx(() {
                controller.practiceLoaded.value; // rebuild once the product (and its questions) is read
                if (controller.practiceReadOnly) {
                  return Text('This product has ${controller.practiceExistingCount} practice questions. They stay as they are; open the product on the web to change them.', key: const Key('practiceReadOnly'));
                }
                if (controller.isLoadingDetails.value) return const SizedBox(height: 24);
                return PracticeEditorSection(draft: controller.practice, problem: controller.practiceProblem.value, onChanged: () => controller.practiceProblem.value = null);
              }),
            ),
            gap,
          ],
          if (!controller.isPhysical) ...[
            SellerFormSection(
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
                if (controller.isDigital) ...[
                  gap,
                  FormFieldSection(
                    label: 'Compare At Price',
                    hint: 'Optional',
                    child: SellerInput(
                      controller: controller.compareAtPriceCtrl,
                      onChanged: (v) => controller.compareAtPrice.value = v,
                      hintText: '0.00',
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      prefixIcon: const StoreCurrencyPrefix(),
                    ),
                  ),
                ],
              ]),
            ),
            gap,
          ],
          if (controller.isPhysical) ...[
            SellerFormSection(
              title: 'Variants',
              hint: 'Add one card per option combination (e.g. color/size). Price, stock and weight live on each variant.',
              child: _VariantsSection(controller: controller),
            ),
            gap,
            SellerFormSection(
              title: 'Discovery',
              child: FormFieldSection(
                label: 'Tags',
                hint: 'Optional, comma-separated',
                child: SellerInput(controller: controller.tagsCtrl, onChanged: (v) => controller.tags.value = v, hintText: 'clothing, cotton, summer'),
              ),
            ),
            gap,
          ],
          if (controller.isDigital) ...[
            _DigitalExtraFields(controller: controller),
            gap,
          ],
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

// ── Variants section (Physical only) ──────────────────────────────────────────

class _VariantsSection extends StatelessWidget {
  final EditSellerProductController controller;
  const _VariantsSection({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isLoadingVariants.value) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 20),
          child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: Luxe.goldDeep)),
        );
      }
      if (controller.detailsLoadFailed.value && controller.variants.isEmpty) {
        return SellerNoteCard(
          key: const Key('variantsError'),
          tone: LuxeTone.bad,
          icon: Icons.cloud_off_rounded,
          title: 'Could not load the variants',
          text: 'Your price, stock and weight are not shown so nothing is overwritten. Try again.',
          action: LuxeButton(key: const Key('variantsRetry'), label: 'Retry', style: LuxeButtonStyle.ghost, expand: false, height: 44, onPressed: controller.loadDetails),
        );
      }
      return Column(
        children: [
          ...List.generate(
              controller.variants.length,
              (i) => VariantCard(
                    key: ValueKey(controller.variants[i].remoteId ?? 'new_$i'),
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
      );
    });
  }
}

// ── Digital extra fields ──────────────────────────────────────────────────────

class _DigitalExtraFields extends StatelessWidget {
  final EditSellerProductController controller;
  const _DigitalExtraFields({required this.controller});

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
              hint: 'Optional',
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
            // Buyer preview toggle — a watermarked/trimmed sample before
            // purchase. Never exposes the original file.
            Obx(() => SellerToggleTile(
                  icon: Icons.visibility_outlined,
                  title: 'Let buyers preview before buying',
                  subtitle: 'Shows a watermarked sample of your first file',
                  value: controller.previewEnabled.value,
                  onChanged: controller.previewEnabled.toggle,
                )),
            gap,
            FormFieldSection(
              label: 'Buyer Delivery Message',
              hint: 'Optional note shown to the buyer after purchase',
              child: SellerInput(
                controller: controller.buyerDeliveryMsgCtrl,
                onChanged: (v) => controller.buyerDeliveryMessage.value = v,
                hintText: 'Thank you! Here are your download instructions...',
                maxLines: 3,
              ),
            ),
          ]),
        ),
      ],
    );
  }
}

/// Card style + class range, loaded from the full product (skeleton while
/// loading, error + Retry if the product could not be read).
class _PublishFields extends StatelessWidget {
  final EditSellerProductController controller;
  const _PublishFields({required this.controller});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Obx(() {
      if (controller.isLoadingDetails.value) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final h in const [18.0, 48.0, 18.0, 48.0]) ...[
              Container(height: h, decoration: BoxDecoration(color: cs.surfaceContainerHighest, borderRadius: BorderRadius.circular(12))),
              const SizedBox(height: 8),
            ],
          ],
        );
      }
      if (controller.detailsLoadFailed.value) {
        return Row(
          children: [
            Expanded(child: Text('Could not load card style and class range.', style: TextStyle(fontSize: 13, color: cs.error))),
            LuxeButton(label: 'Retry', style: LuxeButtonStyle.ghost, expand: false, height: 44, onPressed: controller.loadDetails),
          ],
        );
      }
      return PublishFieldsSection(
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
      );
    });
  }
}
