import 'package:flutter/widgets.dart';

abstract final class NexaRadii {
  static const double small = 8;
  static const double medium = 16;
  static const double large = 24;

  static const BorderRadius smallBorder = BorderRadius.all(
    Radius.circular(small),
  );
  static const BorderRadius mediumBorder = BorderRadius.all(
    Radius.circular(medium),
  );
  static const BorderRadius largeBorder = BorderRadius.all(
    Radius.circular(large),
  );
}
