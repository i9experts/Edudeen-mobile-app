import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Share a product as a link. WhatsApp first (most buyers share there), the system share sheet as the fallback.
class ProductShare {
  static const _site = 'https://www.edudeen.com';

  /// Public product page (the same URL the website and search engines use).
  static String url(String slug) => '$_site/product/${Uri.encodeComponent(slug)}';

  static String message({required String name, required String slug}) => '${'Check this out on Edudeen'.tr}:\n$name\n${url(slug)}';

  /// Opens the WhatsApp app with the text ready to send. An https://wa.me link is not used: the browser takes it when
  /// WhatsApp is missing, so the launch "succeeds" and the system share sheet never shows.
  static Uri whatsAppUri(String text) => Uri.parse('whatsapp://send?text=${Uri.encodeComponent(text)}');

  /// Returns false when WhatsApp could not be opened (the caller can fall back to [system]).
  static Future<bool> whatsApp({required String name, required String slug, Future<bool> Function(Uri uri)? launcher}) async {
    final uri = whatsAppUri(message(name: name, slug: slug));
    try {
      return await (launcher ?? (u) => launchUrl(u, mode: LaunchMode.externalApplication))(uri);
    } catch (_) {
      return false;
    }
  }

  static Future<void> system({required String name, required String slug}) => SharePlus.instance.share(ShareParams(text: message(name: name, slug: slug)));
}
