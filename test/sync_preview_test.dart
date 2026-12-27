import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kazumi/korean/sync_preview.dart';

void main() {
  testWidgets('live subtitles stay above controls and return on dismissal', (t) async {
    final preview = SyncPreview();
    final line = ValueNotifier('첫 줄\n둘째 줄');
    final caption = ValueListenableBuilder<String>(
      valueListenable: line,
      builder: (_, value, _) => Text(value, textAlign: TextAlign.center),
    );
    await t.binding.setSurfaceSize(const Size(740, 340));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(MaterialApp(home: Scaffold(body: Builder(builder: (ctx) =>
      Stack(children: [
        Positioned(left: 0, right: 0, bottom: 22, child: preview.inPlayer(caption)),
        TextButton(onPressed: () => preview.show(ctx, caption,
          const SizedBox(height: 120, width: double.infinity, child: Text('controls'))),
          child: const Text('open')),
      ]),
    ))));
    for (final back in [false, true]) {
      final original = t.getBottomLeft(find.text(line.value)).dy;
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      for (final size in [const Size(740, 340), const Size(340, 740)]) {
        await t.binding.setSurfaceSize(size);
        line.value = 'sync\n${size.width}';
        await t.pumpAndSettle();
        expect(find.text(line.value), findsOneWidget);
        expect(t.getBottomLeft(find.text(line.value)).dy,
          lessThan(t.getTopLeft(find.text('controls')).dy));
      }
      if (back) {
        await t.binding.handlePopRoute();
      } else {
        await t.tapAt(const Offset(50, 50));
      }
      await t.binding.setSurfaceSize(const Size(740, 340));
      await t.pumpAndSettle();
      expect(find.text('controls'), findsNothing);
      expect(t.getBottomLeft(find.text(line.value)).dy, original);
    }
  });
}
