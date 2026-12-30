import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kazumi/bean/settings/settings_detail_scaffold.dart';
import 'package:kazumi/korean/ko.dart';
import 'package:kazumi/korean/settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Korean title switches and outlined TMDB settings', (tester) async {
    // Use a phone-width pane and lay out the whole list to check card boundaries.
    await tester.binding.setSurfaceSize(const Size(390, 10000));
    final previousKey = Ko.key;
    final previousPrefs = Ko.prefs;
    addTearDown(() async {
      Ko.key = previousKey;
      Ko.prefs = previousPrefs;
      await tester.binding.setSurfaceSize(null);
    });
    SharedPreferences.setMockInitialValues({'ko.wiki': true});
    Ko.prefs = await SharedPreferences.getInstance();
    Ko.key = '';
    await tester.pumpWidget(MaterialApp(
      home: SettingsPaneScope(
        embedded: true, showBackButton: false, onBack: () {},
        child: const KoreanSettings(),
      ),
    ));
    await tester.pumpAndSettle();

    Finder card(String heading) => find.ancestor(
      of: find.text(heading), matching: find.byType(Card),
    );
    final titleCard = card('한국어 작품명');
    final switches = tester.widgetList<SwitchListTile>(
      find.descendant(of: titleCard, matching: find.byType(SwitchListTile)),
    ).toList();
    final titles = switches.map((s) => (s.title as Text).data).toList();
    final anissia = titles.indexOf('애니시아 편성표로 보완');
    expect(anissia, greaterThanOrEqualTo(0));
    expect(titles[anissia + 1], '위키백과 한국어 작품명 보완');
    expect(switches[anissia + 1].value, isTrue);
    expect(find.text('위키백과 한국어 작품명 보완'), findsOneWidget);
    await tester.tap(find.text('위키백과 한국어 작품명 보완'));
    await tester.pumpAndSettle();
    expect(Ko.prefs!.getBool('ko.wiki'), isFalse);

    final tmdb = card('TMDB 연결');
    final subtitles = card('외부 자막 API 키');
    expect(tmdb, findsOneWidget);
    expect(subtitles, findsOneWidget);
    expect(tester.getBottomLeft(tmdb).dy, lessThan(tester.getTopLeft(subtitles).dy));
    expect(tester.getSize(tmdb).width, tester.getSize(subtitles).width);
    Finder inside(String text) => find.descendant(of: tmdb, matching: find.text(text));
    expect(inside('권장 사항'), findsOneWidget);
    expect(inside('한글 포스터를 불러오려면 TMDB 연결이 필요합니다.'), findsOneWidget);
    expect(inside('확인 및 저장'), findsOneWidget);
    expect(inside('TMDB 키 관리'), findsOneWidget);
    expect(inside('연결 해제'), findsNothing);
    final field = tester.widget<TextField>(find.descendant(of: tmdb, matching: find.byType(TextField)));
    expect(field.obscureText, isTrue);
    expect(field.decoration?.suffixIcon, isA<IconButton>());
    Ko.key = 'local-test-value';
    Ko.refresh();
    await tester.pumpAndSettle();
    expect(inside('권장 사항'), findsNothing);
    expect(inside('연결됨'), findsOneWidget);
    expect(inside('연결 해제'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
