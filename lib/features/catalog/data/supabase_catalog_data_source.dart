import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/catalog_models.dart';
import 'catalog_remote_data_source.dart';

class SupabaseCatalogDataSource implements CatalogRemoteDataSource {
  const SupabaseCatalogDataSource(this._client);

  final SupabaseClient _client;

  @override
  CatalogSource get source => CatalogSource.remote;

  static const _shopColumns = 'id,name,slug,description,image_url,is_open';
  static const _productColumns =
      'id,shop_id,category_id,name,description,image_url,rating,'
      'product_variants(id,product_id,name,sku,price_minor,'
      'stock_available,is_active)';

  @override
  Future<List<Shop>> fetchShops() async {
    final rows = await _client
        .from('shops')
        .select(_shopColumns)
        .eq('status', 'active')
        .order('name');
    return rows.map(_shopFromJson).toList();
  }

  @override
  Future<Shop> fetchShop(String id) async {
    final row = await _client
        .from('shops')
        .select(_shopColumns)
        .eq('id', id)
        .eq('status', 'active')
        .single();
    return _shopFromJson(row);
  }

  @override
  Future<List<Category>> fetchCategories(String shopId) async {
    final rows = await _client
        .from('categories')
        .select('id,shop_id,name,slug')
        .eq('shop_id', shopId)
        .eq('is_active', true)
        .order('position')
        .order('name');
    return rows.map(_categoryFromJson).toList();
  }

  @override
  Future<CatalogPage<Product>> fetchProducts({
    required String shopId,
    String? categoryId,
    required int offset,
    required int limit,
  }) async {
    final end = offset + limit - 1;
    final List<Map<String, dynamic>> rows;
    if (categoryId == null) {
      rows = await _client
          .from('products')
          .select(_productColumns)
          .eq('shop_id', shopId)
          .eq('status', 'active')
          .order('name')
          .range(offset, end);
    } else {
      rows = await _client
          .from('products')
          .select(_productColumns)
          .eq('shop_id', shopId)
          .eq('category_id', categoryId)
          .eq('status', 'active')
          .order('name')
          .range(offset, end);
    }
    final items = rows.map(_productFromJson).toList();
    return CatalogPage(
      items: items,
      offset: offset,
      hasMore: items.length == limit,
    );
  }

  @override
  Future<Product> fetchProduct(String id) async {
    final row = await _client
        .from('products')
        .select(_productColumns)
        .eq('id', id)
        .eq('status', 'active')
        .single();
    return _productFromJson(row);
  }

  Shop _shopFromJson(Map<String, dynamic> json) => Shop(
    id: json['id'] as String,
    name: json['name'] as String,
    slug: json['slug'] as String,
    description: json['description'] as String? ?? '',
    imageUrl: json['image_url'] as String?,
    isOpen: json['is_open'] as bool? ?? false,
  );

  Category _categoryFromJson(Map<String, dynamic> json) => Category(
    id: json['id'] as String,
    shopId: json['shop_id'] as String,
    name: json['name'] as String,
    slug: json['slug'] as String,
  );

  Product _productFromJson(Map<String, dynamic> json) {
    final variants = (json['product_variants'] as List<dynamic>? ?? const [])
        .map((item) => _variantFromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
    return Product(
      id: json['id'] as String,
      shopId: json['shop_id'] as String,
      categoryId: json['category_id'] as String?,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      imageUrl: json['image_url'] as String?,
      rating: (json['rating'] as num?)?.toDouble(),
      variants: variants,
    );
  }

  ProductVariant _variantFromJson(Map<String, dynamic> json) {
    return ProductVariant(
      id: json['id'] as String,
      productId: json['product_id'] as String,
      name: json['name'] as String,
      sku: json['sku'] as String,
      priceMinor: (json['price_minor'] as num).toInt(),
      stockAvailable: (json['stock_available'] as num).toInt(),
      isActive: json['is_active'] as bool? ?? true,
    );
  }
}
