import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teleporter/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMessageHandler(
        'dev.flutter.pigeon.wakelock_plus_platform_interface.WakelockPlusApi.toggle',
        (message) async =>
            const StandardMessageCodec().encodeMessage(<Object?>[null]),
      );
  testWidgets('Camera failure keeps script and playback usable', (
    tester,
  ) async {
    await tester.pumpWidget(const TeleporterApp());
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('teleporter'), findsOneWidget);
    expect(find.textContaining('Merhaba!'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.play_arrow).last);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byIcon(Icons.pause), findsOneWidget);
    await tester.tap(find.byTooltip('Başa dön'));
    await tester.pump();
    expect(find.byIcon(Icons.pause), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}
