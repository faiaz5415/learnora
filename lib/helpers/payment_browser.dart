import 'package:flutter/services.dart';

abstract final class PaymentBrowser {
  static const _channel = MethodChannel('learnora/payment_browser');

  static Future<bool> open(Uri uri) async {
    if (uri.scheme != 'https' || uri.host.isEmpty || uri.userInfo.isNotEmpty) {
      return false;
    }
    try {
      return await _channel.invokeMethod<bool>('open', uri.toString()) == true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
