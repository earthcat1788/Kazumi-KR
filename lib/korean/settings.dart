import 'cache_size.dart';
import 'subtitle_language.dart';
import 'package:kazumi/utils/dandan_credentials.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:kazumi/bean/settings/settings_detail_scaffold.dart';
import 'ko.dart';

const languages={'zh-Hans':'중국어 간체','zh-Hant':'중국어 번체','ja':'일본어','en':'영어','ar':'아랍어'};
class KoreanSettings extends StatefulWidget {
  const KoreanSettings({super.key});
  @override
  State<KoreanSettings> createState()=>_KoreanSettingsState();
}
class _KoreanSettingsState extends State<KoreanSettings>{
  final token=TextEditingController();
  bool busy=false;
  bool showTmdbStatus=false;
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
  Future<void> perform(Future<String> Function() action,{bool tmdb=false})async{
    if(busy)return;
    setState((){busy=true;showTmdbStatus=tmdb;status='처리 중…';});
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
        _serviceCard(context, Icons.menu_book_outlined, '한국어 작품명', [
          const ListTile(title:Text('기본 제공 · 별도 가입이나 키 입력 없음'),
            subtitle:Text('직접 수정한 이름과 한글판 목록을 먼저 적용합니다. 이어서 TMDB 한국어 정보, 애니시아, 작품 별칭, 위키백과를 확인합니다. 제목을 누르면 전체 이름과 출처를 볼 수 있고, 길게 누르면 수정할 수 있습니다.')),
          ValueListenableBuilder<String>(valueListenable:TitleService.status,builder:(context,message,_)=>ListTile(
            leading:const Icon(Icons.storage_rounded),
            title:Text(TitleService.stats),
            subtitle:message.isEmpty?null:Text(message))),
          SwitchListTile(title:const Text('한글판 작품명 자동 업데이트'),
            subtitle:const Text('앱을 시작할 때 하루 한 번 GitHub에서 수정된 제목을 확인합니다. 연결할 수 없으면 저장된 목록을 사용합니다.'),
            value:TitleService.updates,onChanged:(v)=>Ko.change('catalogUpdates',v)),
          SwitchListTile(title:const Text('애니시아 편성표로 보완'),
            subtitle:const Text('공개 편성표를 받아 기기에서 원제·공식 사이트·방영일을 대조합니다. 두 서비스에 내 검색어나 시청 기록을 보내지 않습니다.'),
            value:TitleService.anissia,onChanged:(v)=>Ko.change('anissia',v)),
          SwitchListTile(title:const Text('위키백과 한국어 작품명 보완'),
            subtitle:const Text('한국어 작품명을 찾지 못하면 일본어 위키백과에 원제를 보내 한국어 문서명을 찾습니다.'),
            value:Ko.prefs?.getBool('ko.wiki')??false,onChanged:(v)=>Ko.change('wiki',v)),
          SwitchListTile(title:const Text('작품명 기계번역 허용'),
            subtitle:const Text('한국어 이름을 못 찾으면 Apple 번역과 원제를 함께 표시합니다. 끄면 원제만 표시하며 줄거리 번역은 유지합니다.'),
            value:Ko.enabled('machineTitle'),onChanged:(v)=>Ko.change('machineTitle',v)),
          Padding(padding:const EdgeInsets.symmetric(horizontal:14,vertical:8),child:Wrap(spacing:8,children:[
            OutlinedButton.icon(icon:const Icon(Icons.refresh),label:const Text('지금 업데이트'),
              onPressed:busy||!(TitleService.anissia||TitleService.updates)?null:()=>perform(()=>TitleService.refresh(force:true))),
            TextButton(onPressed:()=>launchUrl(Uri.parse('https://github.com/earthcat1788/Kazumi-KR/blob/main/README.md#korean-titles'),mode:LaunchMode.externalApplication),child:const Text('동작 방식과 출처')),
          ])),
        ]),
        const Divider(),
        const ListTile(title:Text('댓글 번역 방식'),subtitle:Text('외국어 자막에도 적용됩니다. GPT API는 전송 전 확인하고 ChatGPT 직접 번역은 한 회차를 통째로 복사하거나 공유한 뒤 번역 파일을 적용하세요.')),
        for(final e in {'apple':'Apple 기기 내 번역 · 기본','manual':'ChatGPT 무료 · 직접 번역','gpt':'GPT API · 자동 번역'}.entries)
          ListTile(leading:Icon(Ko.engine==e.key?Icons.radio_button_checked:Icons.radio_button_unchecked),
            title:Text(e.value),onTap:()async{
              if(e.key=='gpt' && Ko.engine!='gpt'){
                final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('GPT API 자동 번역'),content:const Text('화면에 불러온 감상평과 답글 본문을 OpenAI로 보냅니다. API 비용이 발생합니다. 앱 실행당 최대 100회 요청하며 키가 없거나 실패하면 원문을 표시합니다.'),actions:[
                  TextButton(onPressed:()=>Navigator.pop(c),child:const Text('취소')),
                  TextButton(onPressed:()=>Navigator.pop(c,true),child:const Text('사용'))]));
                if(yes!=true)return;
              }
              await Ko.prefs?.setString('ko.engine',e.key);
              Ko.refresh();
            }),
        if(Ko.engine=='manual')const Text('감상평이나 답글에서 복사 후 ChatGPT를 열고 전송하세요. 답변을 복사해 앱에서 붙여넣으면 저장됩니다. 화면 댓글은 원문으로 표시합니다.'),
        if(Ko.engine=='gpt')...[
          SwitchListTile(title:const Text('화면 댓글도 GPT로 전송'),subtitle:const Text('재생 중 추가 비용이 발생할 수 있습니다.'),value:Ko.prefs?.getBool('ko.gptLive')??false,onChanged:(v)=>Ko.change('gptLive',v)),
          ValueListenableBuilder<String>(valueListenable:Ko.apiStatus,builder:(context,v,_)=>Text(v)),
        ],
        const ServiceKey('gpt','GPT'),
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
        if(!showTmdbStatus&&status.isNotEmpty)Padding(padding:const EdgeInsets.all(8),child:Text(status)),
        const Divider(),
        _serviceCard(context, Icons.photo_library_outlined, 'TMDB 연결', [
          ListTile(
            title:Text(Ko.key.isEmpty
                ? '한글 포스터를 불러오려면 TMDB 연결이 필요합니다.'
                : 'TMDB에 등록된 한글 포스터를 우선 표시합니다.'),
            subtitle:Text(Ko.enabled('metadata')
                ? '한글 포스터가 없으면 기존 표지를 유지합니다. 한국어 작품명과 줄거리도 함께 보완합니다.'
                : '한글 포스터를 표시하려면 위의 ‘작품명과 줄거리’를 켜 주세요.'),
          ),
          Padding(
            padding:const EdgeInsets.fromLTRB(16,8,16,16),
            child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              TextField(controller:token,obscureText:true,enableSuggestions:false,autocorrect:false,
                decoration:InputDecoration(labelText:'API 읽기 액세스 토큰 또는 v3 키',border:const OutlineInputBorder(),
                  suffixIcon:IconButton(tooltip:'붙여넣기',icon:const Icon(Icons.content_paste),onPressed:()=>pasteKey(token)))),
              const SizedBox(height:10),
              Wrap(spacing:8,runSpacing:4,children:[
                FilledButton(onPressed:busy?null:(){final v=token.text.trim();if(v.isNotEmpty)perform(()=>save(v),tmdb:true);},child:const Text('확인 및 저장')),
                if(Ko.key.isNotEmpty)TextButton(onPressed:busy?null:()=>perform(()=>save(''),tmdb:true),child:const Text('연결 해제')),
                TextButton(onPressed:()=>launchUrl(Uri.parse('https://www.themoviedb.org/settings/api'),mode:LaunchMode.externalApplication),child:const Text('TMDB 키 관리')),
              ]),
              if(showTmdbStatus&&status.isNotEmpty)
                Padding(padding:const EdgeInsets.only(top:8),child:Text(status)),
              const SizedBox(height:8),
              Text('작품 ID가 없거나 한글로 검색할 때 작품명이나 검색어를 TMDB에 보낼 수 있습니다. 키는 이 기기의 키체인에 보관합니다.',
                style:Theme.of(context).textTheme.bodySmall),
            ]),
          ),
        ],badge:Ko.key.isEmpty?'권장 사항':'연결됨'),
        const SizedBox(height:12),
        _serviceCard(context, Icons.subtitles_outlined, '외부 자막 API 키', [
          SwitchListTile(title:const Text('외부 자막 자동 검색'),value:Ko.prefs?.getBool('ko.autoSearch')??false,
            subtitle:const Text('재생할 때 작품명과 회차를 곰랩 및 키를 등록한 사이트에 전송합니다. $subtitleOrder 순서로 찾습니다. 정확히 일치하는 파일이 한 건뿐이면 자동 적용합니다. 결과 목록에서 다음 언어로 넘어갈 수도 있습니다.'),
            onChanged:(v)=>Ko.change('autoSearch',v)),
          const ServiceKey('subdl','SubDL'),
          const ServiceKey('opensubtitles','OpenSubtitles'),
          const ServiceKey('subsource','SubSource'),
          const ListTile(subtitle:Text('씨네스트는 검색 페이지에서 직접 확인하세요. 자막 사이트별 로그인이나 다운로드 한도가 적용될 수 있습니다.')),
        ]),
        const SizedBox(height:12),
        _serviceCard(context, Icons.forum_outlined, '화면 댓글 API 인증', const [
          ListTile(subtitle:Text('DanDanPlay는 App ID와 App Secret이 모두 필요합니다. 등록하지 않아도 Gamer와 Bilibili에서 댓글을 조회합니다. 댓글 제공처 검색창에 Gamer 회차 링크를 붙여넣을 수 있습니다.')),
          ServiceKey('dandanId','DanDanPlay App ID'),
          ServiceKey('dandanSecret','DanDanPlay App Secret'),
          ListTile(subtitle:Text('작품 목록은 bangumi-data를 가공했습니다 (CC BY 4.0).')),
        ]),
        const Divider(),
        _CacheMeter(key:ValueKey(Ko.revision.value)),
        ListTile(title:const Text('한국어 콘텐츠 캐시 비우기'),subtitle:const Text('표지, 작품 정보, 번역문, 검색으로 받은 자막을 삭제합니다. 직접 연 자막 파일과 API 키, 시청 기록은 유지됩니다.'),trailing:const Icon(Icons.delete_outline),onTap:()async{
          final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('저장한 한국어 콘텐츠를 삭제할까요?'),actions:[
            TextButton(onPressed:()=>Navigator.pop(c),child:const Text('취소')),
            TextButton(onPressed:()=>Navigator.pop(c,true),child:const Text('삭제'))]));
          if(ok==true)await LocalKo.clear();
        }),
        const Text('영상에 합쳐진 자막은 자동 번역할 수 없습니다. 재생 화면의 ⋮ 메뉴에서 별도 자막 파일을 열 수 있습니다.'),
      ])));
}

Widget _serviceCard(BuildContext context, IconData icon, String title, List<Widget> items, {String? badge}) {
  final theme = Theme.of(context);
  final heading = Text(title, style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary));
  return Card.outlined(
    margin: EdgeInsets.zero,
    child: Column(children: [
      ListTile(
        leading: Icon(icon, color: theme.colorScheme.primary),
        title: badge == null ? heading : Wrap(
          spacing: 10, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            heading,
            DecoratedBox(
              decoration: ShapeDecoration(color: theme.colorScheme.secondaryContainer, shape: const StadiumBorder()),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                child: Text(badge, style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSecondaryContainer)),
              ),
            ),
          ],
        ),
      ),
      const Divider(height: 1),
      ...items,
    ]),
  );
}

Future<void> pasteKey(TextEditingController c) async {
  final value=(await Clipboard.getData('text/plain'))?.text?.trim();
  if(value!=null&&value.isNotEmpty)c.text=value;
}

class ServiceKey extends StatefulWidget{
  final String service,name;
  const ServiceKey(this.service,this.name,{super.key});
  @override
  State<ServiceKey> createState()=>_KeyState();
}
class _KeyState extends State<ServiceKey>{
  final input=TextEditingController();
  String note='';
  @override
  void dispose(){input.dispose();super.dispose();}
  Future<void> save(String value)async{
    final service=widget.service;
    if(value.contains(RegExp(r'\s')))return;
    bool saved=false;
    try{
      saved=await Ko.bridge.invokeMethod<bool>('saveKey',{'service':service,'key':value})??false;
    }catch(_){}
    Ko.keys[service]=value;
    if(service=='dandanId')personalDandan['id']=value;
    if(service=='dandanSecret')personalDandan['value']=value;
    Ko.refresh();
    if(mounted)setState((){
      input.clear();
      note=saved?(value.isEmpty?'삭제했습니다.':'저장했습니다. 첫 요청에서 인증을 확인합니다.'):'키체인 오류로 이번 실행에서만 적용합니다.';
    });
  }
  @override
  Widget build(BuildContext context){
    final set=Ko.keys[widget.service]?.isNotEmpty==true;
    final label=widget.service.startsWith('dandan')?widget.name:'${widget.name} API 키';
    return ExpansionTile(title:Text(label),subtitle:Text(set?'등록됨':'미등록'),children:[
      TextField(controller:input,obscureText:true,enableSuggestions:false,autocorrect:false,
        decoration:InputDecoration(labelText:label,border:const OutlineInputBorder(),
        suffixIcon:IconButton(tooltip:'붙여넣기',icon:const Icon(Icons.content_paste),onPressed:()=>pasteKey(input)))),
      Wrap(children:[
        TextButton(onPressed:(){if(input.text.trim().isNotEmpty)save(input.text.trim());},child:const Text('저장')),
        if(set)TextButton(onPressed:()=>save(''),child:const Text('삭제')),
        if(set&&widget.service=='gpt')TextButton(onPressed:()async{
          final t=await Ko.gpt('今日は楽しかった。');
          if(mounted)setState(()=>note=t??Ko.apiStatus.value);
        },child:const Text('유료 번역 테스트')),
      ]),
      if(note.isNotEmpty)Text(note),
    ]);
  }
}

class _CacheMeter extends StatefulWidget{
  const _CacheMeter({super.key});
  @override
  State<_CacheMeter> createState()=>_CacheMeterState();
}

class _CacheMeterState extends State<_CacheMeter>{
  Future<({int posters,int database})> read()async{
    final box=LocalKo.box,folder=LocalKo.folder;
    final path=box?.path;
    if(box==null||folder==null||path==null)throw StateError('Cache unavailable');
    await box.flush();
    return measureCache(folder,path);
  }
  late var usage=read();
  @override
  Widget build(BuildContext context)=>FutureBuilder<({int posters,int database})>(
    future:usage,builder:(context,state){
      final data=state.data;
      return ListTile(
        title:Text(data==null?'한국어 콘텐츠 캐시':'한국어 콘텐츠 캐시 · ${formatCacheSize(data.posters+data.database)}'),
        subtitle:Text(data==null?(state.hasError?'용량을 확인할 수 없습니다':'용량 계산 중…'):
          '표지 ${formatCacheSize(data.posters)} · 작품 정보, 번역 및 자막 ${formatCacheSize(data.database)}'),
        trailing:IconButton(tooltip:'용량 새로고침',icon:const Icon(Icons.refresh),
          onPressed:state.connectionState==ConnectionState.waiting?null:()=>setState((){usage=read();})));
    });
}
