import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// A human-readable device label, not a persistent hardware identifier.
class DeviceNameService {
  const DeviceNameService();

  static const channel = MethodChannel('learnora/device_info');
  static const _maxLength = 80;

  Future<String> getName() async {
    final fallback = kIsWeb
        ? 'Web browser'
        : switch (defaultTargetPlatform) {
            TargetPlatform.android => 'Android device',
            TargetPlatform.iOS => 'iOS device',
            TargetPlatform.macOS => 'Mac',
            TargetPlatform.windows => 'Windows device',
            TargetPlatform.linux => 'Linux device',
            TargetPlatform.fuchsia => 'Fuchsia device',
          };
    try {
      final info = await channel
          .invokeMapMethod<String, String>('getDeviceModel')
          .timeout(const Duration(seconds: 2));
      return formatName(info?['manufacturer'], info?['model'], fallback);
    } on Object {
      // Authentication must still work when native device info is unavailable.
      return fallback;
    }
  }

  @visibleForTesting
  static String formatName(
    String? manufacturer,
    String? model,
    String fallback,
  ) {
    String clean(String? value) => (value ?? '')
        .replaceAll(RegExp(r'[\x00-\x1f\x7f]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    final brand = clean(manufacturer);
    final device = clean(model);
    if (device.isEmpty || device.toLowerCase() == 'unknown') return fallback;

    final hasBrand =
        brand.isEmpty ||
        brand.toLowerCase() == 'unknown' ||
        device.toLowerCase() == brand.toLowerCase() ||
        device.toLowerCase().startsWith('${brand.toLowerCase()} ');
    final displayBrand = brand.isEmpty
        ? ''
        : '${brand[0].toUpperCase()}${brand.substring(1)}';
    final name = hasBrand ? device : '$displayBrand $device';
    return String.fromCharCodes(name.runes.take(_maxLength));
  }
}
