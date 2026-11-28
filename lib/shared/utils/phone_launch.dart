import 'package:url_launcher/url_launcher.dart';

String normalizePhone(String raw) {
  final buffer = StringBuffer();
  final trimmed = raw.trim();
  for (var index = 0; index < trimmed.length; index++) {
    final char = trimmed[index];
    if (char == '+' && buffer.isEmpty) {
      buffer.write(char);
    } else if (char.compareTo('0') >= 0 && char.compareTo('9') <= 0) {
      buffer.write(char);
    }
  }
  return buffer.toString();
}

/// WhatsApp espera dígitos internacionales sin '+'.
String whatsAppNumber(String phone) {
  var normalized = normalizePhone(phone);
  if (normalized.startsWith('+')) {
    normalized = normalized.substring(1);
  }
  if (normalized.length == 9 && !normalized.startsWith('34')) {
    normalized = '34$normalized';
  }
  return normalized;
}

Future<bool> launchPhoneCall(String phone) async {
  final normalized = normalizePhone(phone);
  if (normalized.length < 3) return false;
  final uri = Uri(scheme: 'tel', path: normalized);
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}

Future<bool> launchSmsMessage(String phone, String message) async {
  final normalized = normalizePhone(phone);
  if (normalized.length < 3) return false;
  final uri = Uri(
    scheme: 'sms',
    path: normalized,
    queryParameters: {'body': message},
  );
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}

Future<bool> launchWhatsAppMessage(String phone, String message) async {
  final number = whatsAppNumber(phone);
  if (number.length < 8) return false;
  final uri = Uri.https('wa.me', '/$number', {'text': message});
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}
