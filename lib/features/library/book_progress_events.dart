import 'package:flutter/foundation.dart';

/// In-process signal that a shared Archive/Study book record has changed.
/// SQLite remains the source of truth; listeners reload rows when notified.
class BookProgressEvents {
  BookProgressEvents._();
  static final ChangeNotifier changes = ChangeNotifier();
  static void notifyChanged() => changes.notifyListeners();
}
