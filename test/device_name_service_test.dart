import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnora/helpers/device_name_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('formats Android manufacturer and model without duplicating brand', () {
    expect(
      DeviceNameService.formatName('Google', 'Pixel 6', 'Android device'),
      'Google Pixel 6',
    );
    expect(
      DeviceNameService.formatName(
        'google',
        'Google Pixel 9',
        'Android device',
      ),
      'Google Pixel 9',
    );
    expect(
      DeviceNameService.formatName('samsung', 'SM-S921B', 'Android device'),
      'Samsung SM-S921B',
    );
  });

  test('missing model uses a fallback and long names are bounded', () {
    expect(
      DeviceNameService.formatName('Google', null, 'Android device'),
      'Android device',
    );
    expect(
      DeviceNameService.formatName('Google', 'unknown', 'Android device'),
      'Android device',
    );
    expect(
      DeviceNameService.formatName(
        'Google',
        'x' * 200,
        'Android device',
      ).runes.length,
      80,
    );
  });

  test(
    'platform channel retrieves model and missing plugin never blocks auth',
    () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() {
        messenger.setMockMethodCallHandler(DeviceNameService.channel, null);
        debugDefaultTargetPlatformOverride = null;
      });
      messenger.setMockMethodCallHandler(DeviceNameService.channel, (
        call,
      ) async {
        expect(call.method, 'getDeviceModel');
        return {'manufacturer': 'Google', 'model': 'Pixel 6'};
      });
      expect(await const DeviceNameService().getName(), 'Google Pixel 6');
      messenger.setMockMethodCallHandler(DeviceNameService.channel, null);
      expect(await const DeviceNameService().getName(), 'Android device');
    },
  );
}
