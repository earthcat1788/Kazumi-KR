import 'package:flutter/material.dart';

import 'package:kazumi/bean/settings/settings_detail_scaffold.dart';
import 'package:kazumi/bean/widget/content_section.dart';
import 'package:kazumi/pages/about/about_widgets.dart';
import 'package:kazumi/request/config/api_endpoints.dart';

class CreditsPage extends StatelessWidget {
  const CreditsPage({super.key});

  @override
  Widget build(BuildContext context) => SettingsDetailScaffold(
        title: const Text('감사의 말'),
        body: AboutContent(
          children: [
            ContentSection.group(
              title: '기여',
              children: const [
                AboutLinkTile(
                  icon: Icons.people_outline_rounded,
                  title: '기여자',
                  url: '${ApiEndpoints.sourceUrl}/graphs/contributors',
                ),
                AboutLinkTile(
                  icon: Icons.brush_rounded,
                  title: '아이콘 제작자',
                  subtitle: 'Pixiv',
                  url: ApiEndpoints.iconUrl,
                ),
              ],
            ),
            const SizedBox(height: 24),
            ContentSection.group(
              title: '서비스',
              children: const [
                AboutLinkTile(
                  icon: Icons.menu_book_rounded,
                  title: 'Bangumi',
                  subtitle: '작품 정보',
                  url: ApiEndpoints.bangumiIndex,
                ),
                AboutLinkTile(
                  icon: Icons.subtitles_rounded,
                  title: 'DandanPlay',
                  subtitle: '화면 댓글',
                  url: ApiEndpoints.dandanIndex,
                ),
                AboutLinkTile(
                  icon: Icons.image_search_rounded,
                  title: 'trace.moe',
                  subtitle: '이미지로 작품 찾기',
                  url: 'https://trace.moe',
                ),
              ],
            ),
            const SizedBox(height: 24),
            ContentSection.group(
              title: '오픈 소스 프로젝트',
              children: const [
                AboutLinkTile(
                  icon: Icons.flutter_dash_rounded,
                  title: 'Flutter',
                  subtitle: '앱 프레임워크',
                  url: 'https://flutter.dev',
                ),
                AboutLinkTile(
                  icon: Icons.play_circle_outline_rounded,
                  title: 'media-kit',
                  subtitle: '동영상 재생',
                  url: 'https://github.com/media-kit/media-kit',
                ),
                AboutLinkTile(
                  icon: Icons.auto_awesome_rounded,
                  title: 'Anime4K',
                  subtitle: '실시간 초해상도',
                  url: 'https://github.com/bloc97/Anime4K',
                ),
                AboutLinkTile(
                  icon: Icons.sync_rounded,
                  title: 'Syncplay',
                  subtitle: '재생 동기화',
                  url: 'https://github.com/Syncplay/syncplay',
                ),
                AboutLinkTile(
                  icon: Icons.account_tree_rounded,
                  title: 'XpathSelector',
                  subtitle: 'XPath 분석',
                  url: 'https://github.com/simonkimi/xpath_selector',
                ),
                AboutLinkTile(
                  icon: Icons.video_settings_rounded,
                  title: 'avbuild',
                  subtitle: '비표준 영상 스트림 지원',
                  url: 'https://github.com/wang-bin/avbuild',
                ),
                AboutLinkTile(
                  icon: Icons.storage_rounded,
                  title: 'Hive CE',
                  subtitle: '로컬 저장소',
                  url: 'https://github.com/IO-Design-Team/hive_ce',
                ),
              ],
            ),
          ],
        ),
      );
}
