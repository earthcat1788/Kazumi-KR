import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:kazumi/bean/settings/settings_detail_scaffold.dart';
import 'ko.dart';

const languages={'zh-Hans':'중국어 간체','zh-Hant':'중국어 번체','ja':'일본어','en':'영어'};
class KoreanSettings extends StatefulWidget {
  const KoreanSettings({super.key});
  @override
  State<KoreanSettings> createState()=>_KoreanSettingsState();
}
class _KoreanSettingsState extends State<KoreanSettings>{
  final token=TextEditingController();
  bool busy=false;
  String status='';
  @override
  void dispose(){token.dispose();super.dispose();}
  Future<String> save(String value)async{
    if(value.isNotEmpty){
      try{await Ko.request('configuration',value,{});}
      on DioException catch(e){return e.response?.statusCode==401?'인증 실패. 키를 확인하세요.':'TMDB에 연결할 수 없습니다. 기존 설정을 유지합니다.';}
    }
    bool stored=false;
    try{stored=await Ko.bridge.invokeMethod<bool>('saveKey',{'key':value})??false;}catch(_){}
    Ko.key=value;
    Ko.refresh();
    if(mounted)token.clear();
    if(!stored)return value.isEmpty?'저장된 키를 삭제하지 못했습니다. 이번 실행에서만 해제합니다.':'키체인에 저장할 수 없어 이번 실행에서만 적용합니다.';
    return value.isEmpty?'키를 삭제했습니다.':'TMDB 연결을 확인하고 저장했습니다.';
  }
  Future<void> perform(Future<String> Function() action)async{
    if(busy)return;
    setState((){busy=true;status='처리 중…';});
    String message;
    try{message=await action();}catch(_){message='처리하지 못했습니다. iOS 버전과 네트워크를 확인하세요.';}
    if(mounted)setState((){busy=false;status=message;});
  }
  @override
  Widget build(BuildContext context)=>SettingsDetailScaffold(
    title:const Text('한국어 콘텐츠'),body:ValueListenableBuilder<int>(
      valueListenable:Ko.revision,builder:(context,_,child)=>ListView(padding:const EdgeInsets.all(16),children:[
        for(final e in {'metadata':'작품명과 줄거리','comments':'감상평·답글·화면 댓글 번역','subs':'재생 시 한국어 자막 우선'}.entries)
          SwitchListTile(title:Text(e.value),value:Ko.enabled(e.key),onChanged:(v)=>Ko.change(e.key,v)),
        const Divider(),
        const ListTile(title:Text('Apple 기기 내 번역 · iOS 26 이상'),subtitle:Text('번역할 원본 언어를 눌러 한국어와 함께 준비하세요. 번역할 수 없을 때는 원문이 표시됩니다. 화면 댓글은 재생 시점에 맞춰 미리 번역합니다.')),
        Wrap(spacing:8,children:[for(final e in languages.entries)
          ActionChip(label:Text(e.value),onPressed:busy?null:()=>perform(()async{
            final ok=await Ko.bridge.invokeMethod<bool>('prepare',{'code':e.key});
            Ko.refresh();
            return ok==true?'${e.value} → 한국어 준비 완료':'준비되지 않았습니다. Apple 번역 앱에서 언어를 다운로드하세요.';
          }))]),
        TextButton(onPressed:busy?null:()=>perform(()async{
          Ko.refresh();
          final translated=await Ko.translate('你好，很高兴认识你。',code:'zh-Hans');
          return RegExp('[가-힣]').hasMatch(translated)?'번역 결과 · $translated':'중국어 간체와 한국어를 먼저 준비하세요.';
        }),child:const Text('중국어 번역 테스트')),
        if(status.isNotEmpty)Padding(padding:const EdgeInsets.all(8),child:Text(status)),
        const Divider(),
        ListTile(title:Text(Ko.key.isEmpty?'TMDB 연결 · 선택 사항':'TMDB 연결됨'),subtitle:const Text('등록하면 작품 원제를 TMDB로 보내 한국어 정보를 조회합니다. 정확히 일치하지 않으면 기기 내 번역을 사용합니다. 키는 이 기기의 키체인에 보관합니다.')),
        TextField(controller:token,obscureText:true,enableSuggestions:false,autocorrect:false,
          decoration:const InputDecoration(labelText:'API 읽기 액세스 토큰 또는 v3 키',border:OutlineInputBorder())),
        const SizedBox(height:10),
        Wrap(spacing:8,children:[
          FilledButton(onPressed:busy?null:(){final v=token.text.trim();if(v.isNotEmpty)perform(()=>save(v));},child:const Text('확인 및 저장')),
          if(Ko.key.isNotEmpty)TextButton(onPressed:busy?null:()=>perform(()=>save('')),child:const Text('연결 해제')),
          TextButton(onPressed:()=>launchUrl(Uri.parse('https://www.themoviedb.org/settings/api'),mode:LaunchMode.externalApplication),child:const Text('TMDB 키 관리')),
        ]),
        const Text('영상에 합쳐진 자막은 자동 번역할 수 없습니다. 재생 화면의 ⋮ 메뉴에서 별도 자막 파일을 열 수 있습니다.'),
      ])));
}
