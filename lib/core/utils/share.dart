import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Sharing and communication helper for HerTrust AI.
/// Allows direct WhatsApp sharing without paid APIs, SMS, and system share fallback.
class ShareHelper {
  /// Cleans and normalizes Pakistan phone numbers for WhatsApp wa.me links.
  /// Rule: Must have no spaces, dashes, or plus sign.
  /// Converts '03001234567' -> '923001234567'.
  static String normalizePhoneForWhatsApp(String phone) {
    String cleaned = phone.replaceAll(RegExp(r'[\s\-\(\)\+]'), '').trim();
    if (cleaned.startsWith('0')) {
      cleaned = '92${cleaned.substring(1)}';
    }
    return cleaned;
  }

  /// Opens WhatsApp chat with a pre-filled message using wa.me.
  /// If WhatsApp cannot be launched, falls back to native system share.
  static Future<void> openWhatsApp({
    required String phone,
    required String message,
  }) async {
    final cleanPhone = normalizePhoneForWhatsApp(phone);
    final encodedMessage = Uri.encodeComponent(message);
    final urlString = 'https://wa.me/$cleanPhone?text=$encodedMessage';
    final uri = Uri.parse(urlString);

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        // Fallback to system share sheet if WhatsApp app or link launch fails
        await SharePlus.instance.share(ShareParams(text: message));
      }
    } catch (e) {
      await SharePlus.instance.share(ShareParams(text: message));
    }
  }

  /// Opens phone dialer with the customer's phone number.
  static Future<void> makePhoneCall(String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[\s\-]'), '');
    final uri = Uri.parse('tel:$cleanPhone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  /// Opens SMS messaging app with pre-filled message.
  static Future<void> sendSms({
    required String phone,
    required String message,
  }) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[\s\-]'), '');
    final encodedMessage = Uri.encodeComponent(message);
    final uri = Uri.parse('sms:$cleanPhone?body=$encodedMessage');

    try {
      final launched = await launchUrl(uri);
      if (!launched) {
        await SharePlus.instance.share(ShareParams(text: message));
      }
    } catch (e) {
      await SharePlus.instance.share(ShareParams(text: message));
    }
  }

  /// Opens the native platform share sheet for plain text.
  static Future<void> shareText(String text, {String? subject}) async {
    await SharePlus.instance.share(ShareParams(text: text, subject: subject));
  }
}
