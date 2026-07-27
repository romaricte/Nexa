import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'nexa_error_view.dart';
import 'nexa_loading_view.dart';

class AsyncValueView<T> extends StatelessWidget {
  const AsyncValueView({
    required this.value,
    required this.data,
    this.onRetry,
    this.loadingLabel = 'Chargement…',
    super.key,
  });

  final AsyncValue<T> value;
  final Widget Function(T value) data;
  final VoidCallback? onRetry;
  final String loadingLabel;

  @override
  Widget build(BuildContext context) {
    return switch (value) {
      AsyncData<T>(:final value) => data(value),
      AsyncError<T>(:final error) => NexaErrorView(
        message: error.toString(),
        onRetry: onRetry,
      ),
      _ => NexaLoadingView(label: loadingLabel),
    };
  }
}
