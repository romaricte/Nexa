import 'package:equatable/equatable.dart';

import '../../catalog/domain/catalog_models.dart';

enum ProductSearchSort {
  relevance,
  priceAscending,
  priceDescending,
  ratingDescending,
}

class ProductSearchFilters extends Equatable {
  const ProductSearchFilters({this.shopId, this.onlyAvailable = true});

  final String? shopId;
  final bool onlyAvailable;

  ProductSearchFilters copyWith({
    String? shopId,
    bool clearShop = false,
    bool? onlyAvailable,
  }) {
    return ProductSearchFilters(
      shopId: clearShop ? null : shopId ?? this.shopId,
      onlyAvailable: onlyAvailable ?? this.onlyAvailable,
    );
  }

  @override
  List<Object?> get props => [shopId, onlyAvailable];
}

class ProductSearchItem extends Equatable {
  const ProductSearchItem({required this.product, required this.shop});

  final Product product;
  final Shop shop;

  @override
  List<Object?> get props => [product, shop];
}

class ProductSearchPage extends Equatable {
  const ProductSearchPage({
    required this.items,
    required this.offset,
    required this.hasMore,
    required this.total,
  });

  final List<ProductSearchItem> items;
  final int offset;
  final bool hasMore;
  final int total;

  @override
  List<Object?> get props => [items, offset, hasMore, total];
}

class SearchPreferencesState extends Equatable {
  const SearchPreferencesState({
    this.history = const [],
    this.favoriteProductIds = const {},
  });

  final List<String> history;
  final Set<String> favoriteProductIds;

  bool isFavorite(String productId) => favoriteProductIds.contains(productId);

  @override
  List<Object?> get props => [history, favoriteProductIds];
}
