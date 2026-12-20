import 'package:url_launcher/url_launcher.dart';
import '../core/utils.dart';

class WhatsappService {
  Future<bool> openStatement(String phone, String message) async {
    final normalized = normalizePhone(phone);
    if (normalized.isEmpty) return false;
    return launchUrl(
        Uri.parse(
            'https://wa.me/$normalized?text=${Uri.encodeComponent(message)}'),
        mode: LaunchMode.externalApplication);
  }

  Future<bool> call(String phone) =>
      launchUrl(Uri.parse('tel:${phone.replaceAll(RegExp(r'\D'), '')}'));
}
