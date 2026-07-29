import 'package:equatable/equatable.dart';

enum CatalogSource { remote, cache, demo }

class Shop extends Equatable {
  const Shop({
    required this.id,
    required this.name,
    required this.slug,
    required this.description,
    required this.isOpen,
    this.imageUrl,
  });

  final String id;
  final String name;
  final String slug;
  final String description;
  final bool isOpen;
  final String? imageUrl;

  @override
  List<Object?> get props => [id, name, slug, description, isOpen, imageUrl];
}

class Category extends Equatable {
  const Category({
    required this.id,
    required this.shopId,
    required this.name,
    required this.slug,
  });

  final String id;
  final String shopId;
  final String name;
  final String slug;

  @override
  List<Object?> get props => [id, shopId, name, slug];
}

class ProductVariant extends Equatable {
  const ProductVariant({
    required this.id,
    required this.productId,
    required this.name,
    required this.sku,
    required this.priceMinor,
    required this.stockAvailable,
    required this.isActive,
  });

  final String id;
  final String productId;
  final String name;
  final String sku;
  final int priceMinor;
  final int stockAvailable;
  final bool isActive;

  bool get isAvailable => isActive && stockAvailable > 0;

  @override
  List<Object?> get props => [
    id,
    productId,
    name,
    sku,
    priceMinor,
    stockAvailable,
    isActive,
  ];
}

class Product extends Equatable {
  const Product({
    required this.id,
    required this.shopId,
    required this.name,
    required this.description,
    required this.variants,
    this.categoryId,
    this.imageUrl,
    this.rating,
  });

  final String id;
  final String shopId;
  final String? categoryId;
  final String name;
  final String description;
  final String? imageUrl;
  final double? rating;
  final List<ProductVariant> variants;

  Iterable<ProductVariant> get availableVariants =>
      variants.where((variant) => variant.isAvailable);

  int? get minimumPriceMinor {
    final prices = availableVariants
        .map((variant) => variant.priceMinor)
        .toList();
    if (prices.isEmpty) return null;
    return prices.reduce((left, right) => left < right ? left : right);
  }

  bool get isAvailable => availableVariants.isNotEmpty;

  @override
  List<Object?> get props => [
    id,
    shopId,
    categoryId,
    name,
    description,
    imageUrl,
    rating,
    variants,
  ];
}

class CatalogSnapshot<T> extends Equatable {
  const CatalogSnapshot({
    required this.data,
    required this.source,
    required this.isStale,
    this.cachedAt,
  });

  final T data;
  final CatalogSource source;
  final bool isStale;
  final DateTime? cachedAt;

  @override
  List<Object?> get props => [data, source, isStale, cachedAt];
}

class CatalogPage<T> extends Equatable {
  const CatalogPage({
    required this.items,
    required this.offset,
    required this.hasMore,
  });

  final List<T> items;
  final int offset;
  final bool hasMore;

  @override
  List<Object?> get props => [items, offset, hasMore];
}

extension XafFormatting on int {
  String get asXaf {
    final digits = toString();
    final buffer = StringBuffer();
    for (var index = 0; index < digits.length; index++) {
      if (index > 0 && (digits.length - index) % 3 == 0) {
        buffer.write(' ');
      }
      buffer.write(digits[index]);
    }
    return '${buffer.toString()} FCFA';
  }
}
