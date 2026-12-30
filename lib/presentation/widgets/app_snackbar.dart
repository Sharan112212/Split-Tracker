import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Shared key so [SnackBarDismissObserver] can dismiss snackbars on route changes.
final GlobalKey<ScaffoldMessengerState> appScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

/// Default auto-dismiss duration for all TripSplit snackbars (including those
/// with an action button).
const Duration kAppSnackBarDuration = Duration(seconds: 4);

/// Shows a non-persistent floating snackbar using one consistent helper across
/// the entire app.
///
/// Explicitly sets `persist: false` because Material 3 / Flutter 3.47+ defaults
/// `persist` to `true` whenever a `SnackBarAction` is attached.
void showAppSnackBar(
  BuildContext context, {
  required String message,
  String? actionLabel,
  VoidCallback? onAction,
  Duration duration = kAppSnackBarDuration,
}) {
  final messenger =
      ScaffoldMessenger.maybeOf(context) ?? appScaffoldMessengerKey.currentState;
  if (messenger == null) return;

  final actionColor = context.colors.primaryLight;
  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        duration: duration,
        persist: false,
        action: actionLabel != null && onAction != null
            ? SnackBarAction(
                label: actionLabel,
                textColor: actionColor,
                onPressed: onAction,
              )
            : null,
      ),
    );
}

/// Immediately clears any visible or queued snackbar.
void dismissAppSnackBars([BuildContext? context]) {
  final messenger = context != null
      ? (ScaffoldMessenger.maybeOf(context) ??
          appScaffoldMessengerKey.currentState)
      : appScaffoldMessengerKey.currentState;
  messenger?.clearSnackBars();
}

/// Clears active snackbars whenever the user leaves or switches screens.
class SnackBarDismissObserver extends NavigatorObserver {
  void _clear() {
    appScaffoldMessengerKey.currentState?.clearSnackBars();
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    if (previousRoute != null) _clear();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _clear();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    _clear();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didRemove(route, previousRoute);
    _clear();
  }
}
