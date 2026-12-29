import 'package:flutter_test/flutter_test.dart';
import 'package:kazumi/services/update/korean_release.dart';

void main() {
  test('compare stable Korean releases by version and build', () {
    String? check(Map<String, dynamic> data) => newerKoreanRelease(data, '2.5.2', 20519);
    expect(check({'tag_name':'catboo2', 'name':'Kazumi-KR v1.5',
      'body':'* 버전: 2.5.1 (20518)\r\n* 이전 버전: 2.5.1 (20511)'}), isNull);
    expect(check({'tag_name':'catboo3','body':'* 버전: 2.5.2 (20519)'}), isNull);
    expect(check({'tag_name':'catboo4','body':'* 버전: 2.5.2 (20520)'}), '2.5.2 (20520)');
    expect(check({'tag_name':'v2.5.2-20520'}), '2.5.2 (20520)');
    expect(check({'tag_name':'2.5.2','assets':[{'name':'Kazumi_2.5.2_KO_20521_unsigned.ipa'}]}), '2.5.2 (20521)');
    expect(check({'tag_name':'v2.5.10'}), '2.5.10');
    expect(check({'tag_name':'v2.6.0','prerelease':true}), isNull);
    expect(check({'tag_name':'v2.6.0','draft':true}), isNull);
  });
}
