import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:kazumi/bean/widget/error_widget.dart';
import 'package:kazumi/bean/widget/state_presentation.dart';
import 'package:kazumi/services/network/bangumi_acceleration.dart';

class BangumiMirrorErrorWidget extends StatelessWidget {
  const BangumiMirrorErrorWidget({
    super.key,
    required this.onRetry,
    this.onSettingsReturned,
  });

  final VoidCallback onRetry;
  final VoidCallback? onSettingsReturned;

  @override
  Widget build(BuildContext context) {
    final acceleration = BangumiAcceleration.current;

    return GeneralErrorWidget(
      title: '작품을 불러올 수 없습니다',
      errMsg: '네트워크 연결이나 가속 설정을 확인하고 다시 시도하세요.\n작품 정보 가속: ${acceleration.label}',
      icon: Icons.cloud_off_rounded,
      onRetry: onRetry,
      actions: [
        StateActionButton.tonal(
          onPressed: () async {
            await context.pushNamed('/settings/proxy/');
            onSettingsReturned?.call();
          },
          icon: Icons.tune_rounded,
          text: '가속 설정',
        ),
      ],
    );
  }
}
