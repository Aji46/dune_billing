import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:share_plus/share_plus.dart';

class WhatsAppInvoiceShareService {
  static const _channel = MethodChannel('dune_billing/whatsapp');

  static Future<bool> openWhatsAppWebChat({
    required String phone,
  }) {
    final uri = Uri.https('web.whatsapp.com', '/send', {'phone': phone});
    return launchUrl(uri, webOnlyWindowName: '_blank');
  }

  static Future<void> send({
    required Uint8List pdf,
    required String filename,
  }) async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      await _channel.invokeMethod<void>('sendPdfToWhatsApp', {
        'bytes': pdf,
        'filename': filename,
      });
      return;
    }

    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(pdf, mimeType: 'application/pdf'),
        ],
        fileNameOverrides: [filename],
        title: filename,
      ),
    );
  }
}
