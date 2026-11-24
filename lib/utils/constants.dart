class AppConstants {
  // Layout -------------------------------------------------------------

  /// Below this width: phone layout (single column, bottom bar).
  static const double mobileBreakpoint = 600.0;

  /// From this width: chats list + open chat side by side.
  static const double tabletBreakpoint = 840.0;

  /// From this width: navigation rail shows labels.
  static const double desktopBreakpoint = 1200.0;

  /// Content never gets wider than this, so text stays readable on big screens.
  static const double maxContentWidth = 700.0;

  /// Chats page shows list + open chat side by side from this (own) width.
  static const double splitViewMinWidth = 700.0;

  /// Side navigation rail needs at least this much height for its buttons.
  static const double railMinHeight = 360.0;

  /// The chat list in the split view is 35% of the width, kept between these.
  static const double sidebarMinWidth = 260.0;
  static const double sidebarMaxWidth = 400.0;

  // Location -------------------------------------------------------------

  /// Only send a new location after moving at least this far (meters).
  static const int locationDistanceFilter = 3;

  /// Never write a location to Firestore more often than this.
  static const Duration locationMinInterval = Duration(seconds: 3);

  /// Distance change (meters) needed before showing closer / further.
  static const double trendThreshold = 2.0;

  // Usernames -------------------------------------------------------------

  static const int usernameMinLength = 3;
  static const int usernameMaxLength = 20;
}
