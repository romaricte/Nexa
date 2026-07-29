import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_logger.dart';

final class NexaProviderObserver extends ProviderObserver {
  const NexaProviderObserver(this._logger);

  final AppLogger _logger;

  @override
  void providerDidFail(
    ProviderObserverContext context,
    Object error,
    StackTrace stackTrace,
  ) {
    _logger.error(
      'Échec Riverpod',
      error: error,
      stackTrace: stackTrace,
      context: {
        'provider': context.provider.name ?? context.provider.toString(),
      },
    );
  }
}
