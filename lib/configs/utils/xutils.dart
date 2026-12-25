import 'package:blob_flutter/configs/routes/route_names.dart';
import 'package:blob_flutter/configs/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

abstract final class XUtils {
  const XUtils._();

  static Size getScreenSize(BuildContext context) {
    final mq = MediaQuery.maybeOf(context);
    if (mq != null) return mq.size;
    final view = View.maybeOf(context);
    return view == null ? Size.zero : view.physicalSize / view.devicePixelRatio;
  }

  static bool isLandscape(BuildContext context) =>
      MediaQuery.orientationOf(context) == Orientation.landscape;

  static EdgeInsets getScreenPadding(BuildContext context) {
    return MediaQuery.paddingOf(context);
  }

  static bool isShellTab(String routeName) {
    final path = routeName.split('?').first;
    return path == RouteNames.stickers ||
        path == RouteNames.blobbers ||
        path == RouteNames.prints ||
        path == RouteNames.collections ||
        path == RouteNames.search ||
        path.startsWith('${RouteNames.search}?');
  }

  /// Web links only: many come from members. Doesn't ask `canLaunchUrl`, which
  /// answers false on Android 11+ for anything the manifest doesn't declare.
  static Future<void> launchURL(String url) async {
    try {
      final trimmed = url.trim();
      final uri = Uri.parse(
        trimmed.contains('://') ? trimmed : 'https://$trimmed',
      );
      if (!uri.isScheme('https') && !uri.isScheme('http')) {
        return appLog.warning('Not a web link: $uri');
      }
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened) appLog.warning('Could not open $uri');
    } catch (e) {
      appLog.severe('Exception caught in launchURL(): $e');
    }
  }

  static Future<void> launchGoogleMaps(
    double latitude,
    double longitude,
  ) async {
    try {
      final Uri uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude',
      );
      await launchURL(uri.toString());
    } catch (e) {
      appLog.severe('Exception caught in launchGoogleMaps(): $e');
    }
  }

  static Future<void> launchEmail({
    String? scheme,
    String? path,
    String? subject,
    String? body,
  }) async {
    try {
      String query = '';
      if (subject != null) {
        query += 'subject=${Uri.encodeComponent(subject)}';
      }
      if (body != null) {
        if (query.isNotEmpty) query += '&';
        query += 'body=${Uri.encodeComponent(body)}';
      }

      final Uri emailUri = Uri(
        scheme: scheme ?? 'mailto',
        path: path,
        query: query.isNotEmpty ? query : null,
      );
      // Skip canLaunchUrl — Android 11+ often returns false for mailto.
      final launched = await launchUrl(
        emailUri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) appLog.warning('Could not launch $emailUri');
    } catch (e) {
      appLog.severe('Exception caught in launchEmail(): $e');
    }
  }

  static Future<void> launchPhoneCall({required String phoneNumber}) async {
    if (phoneNumber == 'N/A' || phoneNumber.isEmpty) {
      appLog.warning('Phone number is not available');
      return;
    }

    try {
      final Uri phoneUri = Uri(scheme: 'tel', path: phoneNumber);
      if (await canLaunchUrl(phoneUri)) {
        await launchUrl(phoneUri);
      }
    } catch (e) {
      appLog.severe('Exception caught in launchPhoneCall(): $e');
    }
  }

  static Future<void> launchWhatsApp({required String phoneNumber}) async {
    if (phoneNumber == 'N/A' || phoneNumber.isEmpty) {
      appLog.warning('WhatsApp number is not available');
      return;
    }

    try {
      final Uri whatsappUri = Uri.parse('https://wa.me/$phoneNumber');
      if (await canLaunchUrl(whatsappUri)) {
        await launchUrl(whatsappUri);
      }
    } catch (e) {
      appLog.severe('Exception caught in launchWhatsApp(): $e');
    }
  }

  static void safePop<T>(BuildContext context, {T? returnValue}) {
    if (!context.mounted) return;
    if (Navigator.maybeOf(context) != null && Navigator.canPop(context)) {
      if (returnValue != null) {
        Navigator.of(context).pop(returnValue);
      } else {
        Navigator.of(context).pop();
      }
      return;
    }
    context.go(RouteNames.home);
  }

  /// Shell tabs use `go`; everything else uses `push` / `pushOrPopTo`.
  static void openAppPath(BuildContext context, String routeName) {
    if (isShellTab(routeName) || routeName == RouteNames.home) {
      context.go(routeName);
    } else {
      context.pushOrPopTo(routeName);
    }
  }

  /// https → browser; otherwise in-app path.
  static void openRedirect(BuildContext context, {String? path, String? url}) {
    final external = url?.trim();
    if (external != null && external.isNotEmpty) {
      launchURL(external);
      return;
    }
    final inApp = path?.trim();
    if (inApp != null && inApp.isNotEmpty) openAppPath(context, inApp);
  }

  static Future<void> lockOrientationToPortrait() async {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }

  static Future<void> lockOrientationToLandscape() async {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeRight,
      DeviceOrientation.landscapeLeft,
    ]);
  }

  static String wrapWithLTRUnicode(String text) => '\u2066$text\u2069';
}

extension PushOrPopTo on BuildContext {
  /// Pops back to [location] if that page is already under us; otherwise pushes.
  void pushOrPopTo(String location, {Object? extra}) {
    try {
      if (!_stackHas(location)) {
        push(location, extra: extra);
        return;
      }
      do {
        pop();
      } while (canPop() && !_isCurrent(location));
    } catch (e) {
      appLog.severe('Exception caught in pushOrPopTo(): $e');
    }
  }

  bool _stackHas(String location) {
    final matches = GoRouter.of(this)
        .routerDelegate
        .currentConfiguration
        .matches;
    return matches
        .take(matches.length - 1)
        .any((match) => _isRoute(match, location));
  }

  bool _isCurrent(String location) {
    final matches = GoRouter.of(this)
        .routerDelegate
        .currentConfiguration
        .matches;
    return matches.isNotEmpty && _isRoute(matches.last, location);
  }

  // Concrete uri path — works for static and REST (`/stickers/:id` → `/stickers/abc`).
  bool _isRoute(RouteMatchBase match, String location) =>
      match is ImperativeRouteMatch && match.matches.uri.path == location;
}
