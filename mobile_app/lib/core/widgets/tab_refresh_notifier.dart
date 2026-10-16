import 'package:flutter/foundation.dart';

/// Bumped every time a bottom navigation tab is opened so screens that live
/// inside an `IndexedStack` (and therefore survive tab switches) can re-fetch
/// the latest backend catalog without losing their scroll or search state.
class TabRefreshNotifier extends ValueNotifier<int> {
  TabRefreshNotifier() : super(0);

  void bump() => value++;
}