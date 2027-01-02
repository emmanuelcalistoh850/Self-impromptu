import 'package:flutter/foundation.dart';

/// In-process signal that a shared Archive/Study book record has changed.
/// SQLite remains the source of truth; listeners reload rows when notified.
class BookProgressEvents extends ChangeNotifier {
  BookProgressEvents._();
  static final BookProgressEvents changes = BookProgressEvents._();

  void changed() => notifyListeners();

  static void notifyChanged() => changes.changed();
}
