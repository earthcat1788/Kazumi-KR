import 'package:flutter/material.dart';

import 'package:kazumi/bean/dialog/adaptive_bottom_sheet.dart';
import 'package:kazumi/bean/dialog/material_bottom_sheet.dart';
import 'package:kazumi/bean/widget/split_list_row.dart';

enum DanmakuDestination {
  chatRoom,
  remoteDanmaku,
}

Future<DanmakuDestination?> showDanmakuDestinationSheet(BuildContext context) {
  return showAdaptiveBottomSheet<DanmakuDestination>(
    context: context,
    builder: (context) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MaterialBottomSheetHeader(
          title: '보낼 곳',
          onClose: () => Navigator.of(context).pop(),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: materialBottomSheetContentPadding,
            child: SplitListGroup(
              children: [
                Builder(
                  builder: (context) => ListTile(
                    statesController: SplitListRow.statesOf(context),
                    leading: const Icon(Icons.groups_rounded),
                    title: const Text('같이 보기 채팅방'),
                    subtitle: const Text('같은 방 친구들과 채팅'),
                    onTap: () =>
                        Navigator.of(context).pop(DanmakuDestination.chatRoom),
                  ),
                ),
                Builder(
                  builder: (context) => ListTile(
                    statesController: SplitListRow.statesOf(context),
                    leading: const Icon(Icons.subtitles_outlined),
                    title: const Text('화면 댓글'),
                    subtitle: const Text('서버의 댓글 목록에 전송'),
                    onTap: () => Navigator.of(context)
                        .pop(DanmakuDestination.remoteDanmaku),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
