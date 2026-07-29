// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'catalog_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(shops)
final shopsProvider = ShopsProvider._();

final class ShopsProvider
    extends
        $FunctionalProvider<
          AsyncValue<CatalogSnapshot<List<Shop>>>,
          CatalogSnapshot<List<Shop>>,
          FutureOr<CatalogSnapshot<List<Shop>>>
        >
    with
        $FutureModifier<CatalogSnapshot<List<Shop>>>,
        $FutureProvider<CatalogSnapshot<List<Shop>>> {
  ShopsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'shopsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$shopsHash();

  @$internal
  @override
  $FutureProviderElement<CatalogSnapshot<List<Shop>>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<CatalogSnapshot<List<Shop>>> create(Ref ref) {
    return shops(ref);
  }
}

String _$shopsHash() => r'bb20747e16e58e6335c358dab6530befc5865f30';

@ProviderFor(shop)
final shopProvider = ShopFamily._();

final class ShopProvider
    extends
        $FunctionalProvider<
          AsyncValue<CatalogSnapshot<Shop>>,
          CatalogSnapshot<Shop>,
          FutureOr<CatalogSnapshot<Shop>>
        >
    with
        $FutureModifier<CatalogSnapshot<Shop>>,
        $FutureProvider<CatalogSnapshot<Shop>> {
  ShopProvider._({
    required ShopFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'shopProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$shopHash();

  @override
  String toString() {
    return r'shopProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<CatalogSnapshot<Shop>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<CatalogSnapshot<Shop>> create(Ref ref) {
    final argument = this.argument as String;
    return shop(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ShopProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$shopHash() => r'bae19b6282804000a2caf7393d3be4682f515861';

final class ShopFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<CatalogSnapshot<Shop>>, String> {
  ShopFamily._()
    : super(
        retry: null,
        name: r'shopProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  ShopProvider call(String id) => ShopProvider._(argument: id, from: this);

  @override
  String toString() => r'shopProvider';
}

@ProviderFor(shopCategories)
final shopCategoriesProvider = ShopCategoriesFamily._();

final class ShopCategoriesProvider
    extends
        $FunctionalProvider<
          AsyncValue<CatalogSnapshot<List<Category>>>,
          CatalogSnapshot<List<Category>>,
          FutureOr<CatalogSnapshot<List<Category>>>
        >
    with
        $FutureModifier<CatalogSnapshot<List<Category>>>,
        $FutureProvider<CatalogSnapshot<List<Category>>> {
  ShopCategoriesProvider._({
    required ShopCategoriesFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'shopCategoriesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$shopCategoriesHash();

  @override
  String toString() {
    return r'shopCategoriesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<CatalogSnapshot<List<Category>>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<CatalogSnapshot<List<Category>>> create(Ref ref) {
    final argument = this.argument as String;
    return shopCategories(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ShopCategoriesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$shopCategoriesHash() => r'6782bcfb84b583147d697ad83dce1a8fceb495b0';

final class ShopCategoriesFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<CatalogSnapshot<List<Category>>>,
          String
        > {
  ShopCategoriesFamily._()
    : super(
        retry: null,
        name: r'shopCategoriesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  ShopCategoriesProvider call(String shopId) =>
      ShopCategoriesProvider._(argument: shopId, from: this);

  @override
  String toString() => r'shopCategoriesProvider';
}

@ProviderFor(product)
final productProvider = ProductFamily._();

final class ProductProvider
    extends
        $FunctionalProvider<
          AsyncValue<CatalogSnapshot<Product>>,
          CatalogSnapshot<Product>,
          FutureOr<CatalogSnapshot<Product>>
        >
    with
        $FutureModifier<CatalogSnapshot<Product>>,
        $FutureProvider<CatalogSnapshot<Product>> {
  ProductProvider._({
    required ProductFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'productProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$productHash();

  @override
  String toString() {
    return r'productProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<CatalogSnapshot<Product>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<CatalogSnapshot<Product>> create(Ref ref) {
    final argument = this.argument as String;
    return product(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ProductProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$productHash() => r'ad6b83d05221eff991f15b737d6cd6190d161954';

final class ProductFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<CatalogSnapshot<Product>>, String> {
  ProductFamily._()
    : super(
        retry: null,
        name: r'productProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  ProductProvider call(String id) =>
      ProductProvider._(argument: id, from: this);

  @override
  String toString() => r'productProvider';
}

@ProviderFor(ShopProducts)
final shopProductsProvider = ShopProductsFamily._();

final class ShopProductsProvider
    extends $AsyncNotifierProvider<ShopProducts, ProductListState> {
  ShopProductsProvider._({
    required ShopProductsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'shopProductsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$shopProductsHash();

  @override
  String toString() {
    return r'shopProductsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  ShopProducts create() => ShopProducts();

  @override
  bool operator ==(Object other) {
    return other is ShopProductsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$shopProductsHash() => r'4cd1fa320a68416994ca0e0b20cf712c614c45df';

final class ShopProductsFamily extends $Family
    with
        $ClassFamilyOverride<
          ShopProducts,
          AsyncValue<ProductListState>,
          ProductListState,
          FutureOr<ProductListState>,
          String
        > {
  ShopProductsFamily._()
    : super(
        retry: null,
        name: r'shopProductsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  ShopProductsProvider call(String shopId) =>
      ShopProductsProvider._(argument: shopId, from: this);

  @override
  String toString() => r'shopProductsProvider';
}

abstract class _$ShopProducts extends $AsyncNotifier<ProductListState> {
  late final _$args = ref.$arg as String;
  String get shopId => _$args;

  FutureOr<ProductListState> build(String shopId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<ProductListState>, ProductListState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<ProductListState>, ProductListState>,
              AsyncValue<ProductListState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
