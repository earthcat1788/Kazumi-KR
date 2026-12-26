import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import 'package:kazumi/bean/widget/error_widget.dart';
import 'package:kazumi/bean/widget/loading_indicator.dart';
import 'package:kazumi/bean/widget/state_presentation.dart';
import 'package:kazumi/services/platform/app_exit.dart';

class StorageErrorPage extends StatelessWidget {
  const StorageErrorPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('내부 오류'),
      ),
      body: FutureBuilder<Directory>(
        future: getApplicationSupportDirectory(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done) {
            final path = snapshot.data?.path ?? '알 수 없는 경로';
            return GeneralErrorWidget(
              title: '로컬 저장소를 초기화할 수 없습니다',
              icon: Icons.storage_rounded,
              errMsg: '현재 저장 위치: \n$path\n\n앱을 종료한 후 이 폴더를 삭제하면 저장소가 초기화되고 로컬 데이터가 사라집니다.',
              actions: [
                StateActionButton(
                  onPressed: AppExit.quit,
                  text: '앱 종료',
                  icon: Icons.close_rounded,
                ),
              ],
            );
          } else {
            return const Center(child: LoadingIndicator());
          }
        },
      ),
    );
  }
}
