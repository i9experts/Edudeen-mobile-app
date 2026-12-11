import 'package:book_store_app/app/data/models/book_version.dart';
import 'package:book_store_app/app/modules/category/models/category_model.dart';
import 'package:book_store_app/shared_prefrences/app_prefrences.dart';
import 'package:book_store_app/app/modules/category/models/product_model.dart';
import 'package:book_store_app/app/modules/product_details/models/product_detail_response.dart';
import 'package:book_store_app/app/modules/product_preview/models/product_preview_model.dart';
import 'package:book_store_app/app/network/api_constaints.dart';
import 'package:book_store_app/app/network/base_client.dart';
import 'package:book_store_app/app/network/dio_exception_handler.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

class ProductRepository {
  final BaseClient _baseClient = BaseClient();

  /// GET /api/products/versions/:id. Empty when the book has no other edition
  /// or on any failure (the section simply hides).
  Future<List<BookVersion>> getVersions(String productId) async {
    try {
      final response = await _baseClient.get(ApiConstants.productVersions(productId));
      final body = response.data;
      if (body is! Map || body['success'] != true) return const [];
      final data = body['data'];
      final list = data is Map ? data['versions'] : null;
      if (list is! List) return const [];
      return [for (final v in list) if (v is Map) BookVersion.fromJson(Map<String, dynamic>.from(v))];
    } catch (e) {
      debugPrint('ProductRepository.getVersions failed: $e');
      return const [];
    }
  }
  Future<ProductListResponse?> getProductsByCategory({
    String? categoryId,
    int page = 1,
    int limit = 10,
    String? productType,
    double? minPrice,
    double? maxPrice,
    double? minRating,
    String? sortBy,
    String? classLevel,
    String? campaignId,
  }) async {
    try {
      final url = ApiConstants.getProductsByCategory(
        classLevel: classLevel,
        campaignId: campaignId,
        categoryId: categoryId,
        page: page,
        limit: limit,
        productType: productType,
        minPrice: minPrice,
        maxPrice: maxPrice,
        minRating: minRating,
        sortBy: sortBy,
      );
      final response = await _baseClient.get(url);
      if (response.data['success'] == true) {
        return ProductListResponse.fromJson(response.data['data']);
      }
      return null;
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e);
      return null;
    }
  }

  /// GET /api/products/bestsellers -> { data: { products: [...] } }. Empty
  /// list on any failure (the rail simply hides).
  Future<List<ProductModel>> getBestsellers({int limit = 10}) async {
    try {
      final response = await _baseClient.get(ApiConstants.bestsellers(limit: limit));
      if (response.data['success'] == true) {
        return ProductListResponse.fromJson(Map<String, dynamic>.from(response.data['data'] as Map)).products;
      }
    } on DioException catch (_) {}
    return const [];
  }

  /// "Recommended for you": signed-in buyers from their account, guests from
  /// the products viewed on this device. Empty on failure (rail hidden).
  Future<({List<ProductModel> products, String? reason})> getRecommended({int limit = 12}) async {
    try {
      final url = ApiConstants.recommended(limit: limit);
      final response = await AppPreferences.isLoggedIn()
          ? await _baseClient.get(url, requiresAuth: true)
          : await _baseClient.post(url, requiresAuth: false, data: {'viewedIds': await AppPreferences.getRecentlyViewedProductIds() ?? <String>[]});
      if (response.data['success'] == true) {
        final data = Map<String, dynamic>.from(response.data['data'] as Map);
        return (products: ProductListResponse.fromJson(data).products, reason: data['reason']?.toString());
      }
    } catch (_) {}
    return (products: const <ProductModel>[], reason: null);
  }

  /// Get all products with filters
  Future<ProductListResponse?> getProducts({
    String? search,
    String? category,
    double? minPrice,
    double? maxPrice,
    String? brand,
    String? sort,
    int page = 1,
    int limit = 10,
  }) async {
    try {
      final url = ApiConstants.getProductsWithFilters(
        search: search,
        category: category,
        minPrice: minPrice,
        maxPrice: maxPrice,
        brand: brand,
        sort: sort,
        page: page,
        limit: limit,
      );

      final response = await _baseClient.get(url);

      debugPrint("Get Products Response --> ${response.data}");

      if (response.statusCode == 200 && response.data['success'] == true) {
        return ProductListResponse.fromJson(response.data);
      }

      return null;
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e);
      return null;
    } catch (e) {
      debugPrint("Get Products error --> $e");
      return null;
    }
  }

  // /// Get featured products
  // Future<List<ProductModel>?> getFeaturedProducts() async {
  //   try {
  //     final response = await _baseClient.get(ApiConstants.featuredProducts);

  //     debugPrint("Get Featured Products Response --> ${response.data}");

  //     if (response.statusCode == 200 && response.data['success'] == true) {
  //       return (response.data['data'] as List)
  //           .map((product) => ProductModel.fromJson(product))
  //           .toList();
  //     }

  //     return null;
  //   } on DioException catch (e) {
  //     DioExceptionHandler.handleDioException(e);
  //     return null;
  //   } catch (e) {
  //     debugPrint("Get Featured Products error --> $e");
  //     return null;
  //   }
  // }

  /// Get single product by ID
  Future<ProductModel?> getProductById(String productId) async {
    try {
      final response = await _baseClient.get(
        ApiConstants.getProductById(productId),
      );

      debugPrint("Get Product By ID Response --> ${response.data}");

      if (response.statusCode == 200 && response.data['success'] == true) {
        return ProductModel.fromJson(response.data['data']);
      }

      return null;
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e);
      return null;
    } catch (e) {
      debugPrint("Get Product By ID error --> $e");
      return null;
    }
  }

  Future<ProductDetailResponse?> getProductDetailById(String id) async {
    try {
      // Send the buyer token when there is one: `canReview` / `hasReviewed` are
      // only included for a logged-in buyer.
      final response = await _baseClient.get(
        ApiConstants.getProductById(id),
        requiresAuth: await AppPreferences.isLoggedIn(),
      );
      if (response.data['success'] == true) {
        return ProductDetailResponse.fromJson(response.data);
      }
      return null;
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e);
      return null;
    }
  }

  Future<VariantDetailResponse?> getVariantById(String variantId) async {
    try {
      final response = await _baseClient.get(
        ApiConstants.getVariantById(variantId),
      );
      if (response.data['success'] == true) {
        return VariantDetailResponse.fromJson(response.data);
      }
      return null;
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e);
      return null;
    }
  }

  /// Public, pre-purchase preview of a digital product — a watermarked/trimmed
  /// derivative only, never the original file.
  Future<ProductPreviewModel?> getProductPreview(String productId) async {
    try {
      final response = await _baseClient.get(
        ApiConstants.getProductPreview(productId),
      );
      if (response.data['success'] == true) {
        return ProductPreviewModel.fromJson(response.data['data']);
      }
      return null;
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e);
      return null;
    }
  }

  /// Get all categories
  Future<List<CategoryModel>?> getCategories() async {
    try {
      final response = await _baseClient.get(ApiConstants.categories);

      debugPrint("Get Categories Response --> ${response.data}");

      if (response.statusCode == 200 && response.data['success'] == true) {
        return (response.data['data'] as List)
            .map((category) => CategoryModel.fromJson(category))
            .toList();
      }

      return null;
    } on DioException catch (e) {
      DioExceptionHandler.handleDioException(e);
      return null;
    } catch (e) {
      debugPrint("Get Categories error --> $e");
      return null;
    }
  }
}
