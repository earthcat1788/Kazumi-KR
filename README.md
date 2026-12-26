# Kazumi 2.5.1 한국어판 소스

2026년 12월 27일 수정. [원본 태그](https://github.com/Predidit/Kazumi/tree/2.5.1)의 커밋 3f28ae8b90579a71b5d28e3c7e588fb578c78566을 기반으로 한 비공식 한국어판입니다. 원저작자 Predidit 및 Kazumi 기여자의 GPL-3.0 라이선스를 따릅니다. 원본 IPA는 수정하지 않았습니다. 앱과 글꼴의 라이선스는 LICENSE와 licenses/NotoSansCJKkr-OFL.txt에서 확인할 수 있습니다.

## 변경 사항

- 앱의 기본 언어와 Flutter 기본 대화상자를 한국어로 설정했습니다. 초기 안내, 탐색, 검색, 재생, 다운로드, 규칙 관리, 설정, 동기화 및 오류 문구를 번역했습니다. ko_dictionary.json은 번역 대조용 자료입니다. 실제 수정은 lib의 각 화면에서 합니다.
- Noto Sans CJK KR Regular를 기본 글꼴로 등록했습니다. 이전 설정이 남아 있다면 디자인 설정에서 시스템 글꼴 사용을 꺼야 적용됩니다. 사진 선택 및 저장 권한의 용도도 한국어로 표시합니다.
- API 요청, 분류 및 정렬용 원문은 보존하고 자주 쓰이는 메타데이터는 lib/utils/ko_labels.dart에서 표시할 때 변환합니다. 외부 제공처의 제목, 줄거리, 자막, 사용자 댓글, 규칙 이름 등은 원문이 표시될 수 있습니다.
- 공개 소스에는 배포용 인증 정보가 없습니다. 새 설치에서 KAZUMI_APPID와 KAZUMI_KEY가 없으면 Bangumi 직접 연결이 기본입니다. 기존 설정이 미러라면 네트워크 설정에서 직접 연결을 선택할 수 있습니다. DANDANAPI_APPID와 DANDANAPI_KEY가 없으면 DandanPlay 댓글 기능이 제한될 수 있습니다. 키는 앱에 포함되므로 배포 권한이 있는 값만 사용하세요.

## 빌드
 
저장소에는 글꼴이 분할 저장되어 있습니다. 아래 빌드 스크립트가 자동으로 복원하고 SHA-256을 검사합니다. 개발 환경에서 직접 실행할 때는 먼저 `bash tool/prepare_font.sh`를 실행하세요.

macOS에서 Xcode, iOS SDK, Flutter stable 3.50.3 이상, CocoaPods, CMake, Ninja가 필요합니다. 원본 IPA의 빌드 SDK는 iOS 27.1입니다. 의존성은 빌드 시 내려받습니다.

프로젝트 루트에서 다음 명령을 실행합니다.

```bash
bash tool/build_ios_ko.sh
```

성공 시 build/Kazumi_2.5.1_KO_unsigned.ipa가 생성됩니다. 실제 기기에 설치하려면 별도 서명이 필요합니다. 번들 ID는 기존 com.example.kazumi입니다. 같은 서명 환경에서는 기존 앱과 겹칠 수 있으므로 설치 전에 데이터를 백업하세요.

GitHub에서는 압축 안쪽의 프로젝트 루트가 저장소 루트가 되도록 구성합니다. 기존 배포 자동화 대신 .github/workflows/ios-ko.yml 하나만 넣었습니다. Actions에서 Kazumi Korean iOS를 main 브랜치에 푸시하거나 수동 실행하면 성공 시 IPA를 아티팩트로 받습니다. macos-latest의 SDK는 고정하지 않았습니다. 원본과 다른 버전의 Xcode가 사용될 수 있습니다. 

## 검증 범위

Dart 소스 419개 구문 분석, 폰트의 완성형 한글 11,172자 확인, iOS plist와 YAML 파싱, 셸 구문 및 압축 무결성 검사를 수행했습니다. Flutter 타입 검사, 원본 테스트, Xcode 빌드와 기기 실행은 미검증입니다. 원본 테스트에는 중국어 문구를 기대하는 경우가 있을 수 있습니다.

첫 실행 시 약관과 하단 탭, 장르 필터와 검색 결과, 회차 전환, 재생 설정, 다운로드, 동기화 화면 순서로 확인하세요. 접은 화면과 펼친 화면에서 긴 문구가 잘리는지, 시스템 글꼴 전환 후에도 한글이 표시되는지 확인하는 것이 좋습니다.
