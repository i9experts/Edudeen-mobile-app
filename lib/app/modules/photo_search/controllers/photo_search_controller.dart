import 'dart:io';

import 'package:book_store_app/app/data/repositories/image_search_repository.dart';
import 'package:get/get.dart';

/// State of one visit to the photo-search screen. The photo stays on the
/// device apart from the one upload; nothing is saved.
class PhotoSearchController extends GetxController {
  PhotoSearchController({ImageSearchRepository? repository}) : _repository = repository ?? ImageSearchRepository();

  final ImageSearchRepository _repository;

  final Rxn<File> photo = Rxn<File>();
  final RxBool loading = false.obs;
  final Rxn<PhotoSearchResult> result = Rxn<PhotoSearchResult>();
  final RxnString error = RxnString();
  final RxBool canRetry = true.obs;

  /// Only the answer for the latest photo is applied.
  int _run = 0;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is Map && args['photo'] is File) search(args['photo'] as File);
  }

  Future<void> search(File file) async {
    final run = ++_run;
    photo.value = file;
    loading.value = true;
    result.value = null;
    error.value = null;
    canRetry.value = true;
    try {
      final answer = await _repository.searchByImage(file);
      if (run != _run || isClosed) return;
      result.value = answer;
    } on PhotoSearchException catch (e) {
      if (run != _run || isClosed) return;
      error.value = e.message;
      canRetry.value = e.canRetry;
    } catch (_) {
      if (run != _run || isClosed) return;
      error.value = 'Search by photo failed. Please check your connection and try again.';
    } finally {
      if (run == _run && !isClosed) loading.value = false;
    }
  }

  void retry() {
    final file = photo.value;
    if (file != null) search(file);
  }
}
