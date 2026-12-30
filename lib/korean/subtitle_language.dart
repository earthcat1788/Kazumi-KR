/// The last pass makes a request without a language filter. It is not
/// the language of a downloaded file.
enum SubtitleStage {
  korean('ko', '한국어', 'kr', 'korean'),
  english('en', '영어', 'eng', 'english'),
  japanese('ja', '일본어', 'ja', 'japanese'),
  all('', '전체 언어', 'multi', '');

  final String code, label, gom, subSource;
  const SubtitleStage(this.code, this.label, this.gom, this.subSource);

  SubtitleStage? get next => this == all ? null : values[index + 1];
  Map<String,String> get subdlFilter => {if (this != all) 'languages':code.toUpperCase()};
  Map<String,String> get openFilter => {if (this != all) 'languages':code};
  Map<String,String> get sourceFilter => {if (this != all) 'language':subSource};

  bool continueSearch({required bool hasExactMatch}) => !hasExactMatch && next != null;

  bool accepts(String language) => this == all || language == code;

  // A provider can omit the language of a filtered result. Never infer
  // Korean (or any other language) from an unrestricted request.
  String resolve(Object? raw) => subtitleLanguage(raw, fallback: this == all ? 'und' : code);
}

const subtitleOrder = '한국어 → 영어 → 일본어 → 전체 언어';

const _names = <String,String>{
  'ko':'한국어','en':'영어','ja':'일본어','ar':'아랍어',
  'zh-Hans':'중국어 간체','zh-Hant':'중국어 번체','yue':'광둥어',
  'es':'스페인어','es-419':'중남미 스페인어','pt':'포르투갈어','pt-BR':'브라질 포르투갈어',
  'fr':'프랑스어','fr-CA':'캐나다 프랑스어','de':'독일어','ru':'러시아어','it':'이탈리아어',
  'id':'인도네시아어','th':'태국어','vi':'베트남어','tr':'튀르키예어','fa':'페르시아어',
  'ms':'말레이어','hi':'힌디어','nl':'네덜란드어','pl':'폴란드어','uk':'우크라이나어',
  'he':'히브리어','ro':'루마니아어','el':'그리스어','bn':'벵골어','cs':'체코어','da':'덴마크어',
  'sv':'스웨덴어','fi':'핀란드어','no':'노르웨이어','hu':'헝가리어','ur':'우르두어',
  'tl':'타갈로그어','ta':'타밀어','te':'텔루구어','bg':'불가리아어','hr':'크로아티아어',
  'sr':'세르비아어','sk':'슬로바키아어','sl':'슬로베니아어','ca':'카탈루냐어',
  'my':'미얀마어','ml':'말라얄람어','si':'싱할라어','sw':'스와힐리어','und':'언어 미상','mul':'다국어',
};

const _aliases = <String,String>{
  'kor':'ko','korean':'ko','한국어':'ko','한글':'ko','kr':'ko',
  'eng':'en','english':'en','영어':'en',
  'jpn':'ja','jp':'ja','japanese':'ja','日本語':'ja','일본어':'ja',
  'ara':'ar','arabic':'ar','العربية':'ar','아랍어':'ar',
  'zho':'zh-Hans','chi':'zh-Hans','chinese':'zh-Hans','zh':'zh-Hans','zh-cn':'zh-Hans',
  'zh-hans':'zh-Hans','chinese (simplified)':'zh-Hans','chinese simplified':'zh-Hans',
  'simplified chinese':'zh-Hans','zh-bg':'zh-Hant','zh-hant':'zh-Hant','zh-tw':'zh-Hant',
  'zh-hk':'zh-Hant','chinese (traditional)':'zh-Hant','chinese traditional':'zh-Hant',
  'traditional chinese':'zh-Hant','chinese bg code':'zh-Hant','cantonese':'yue',
  'spa':'es','spanish':'es','es-la':'es-419','spanish (latin america)':'es-419',
  'es-419':'es-419','por':'pt','portuguese':'pt','br-pt':'pt-BR','pt-br':'pt-BR',
  'brazilian portuguese':'pt-BR','portuguese (brazilian)':'pt-BR','portuguese-brazilian':'pt-BR',
  'pob':'pt-BR','fr-ca':'fr-CA','french canadian':'fr-CA','french':'fr','fra':'fr','fre':'fr',
  'german':'de','ger':'de','deu':'de','russian':'ru','rus':'ru','italian':'it','ita':'it',
  'indonesian':'id','ind':'id','thai':'th','tha':'th','vietnamese':'vi','vie':'vi',
  'turkish':'tr','tur':'tr','persian':'fa','farsi':'fa','farsi/persian':'fa','fas':'fa',
  'malay':'ms','hindi':'hi','dutch':'nl','polish':'pl','ukrainian':'uk','hebrew':'he',
  'romanian':'ro','greek':'el','bengali':'bn','czech':'cs','danish':'da','swedish':'sv',
  'finnish':'fi','norwegian':'no','hungarian':'hu','urdu':'ur','tagalog':'tl','filipino':'fil',
  'tamil':'ta','telugu':'te','bulgarian':'bg','croatian':'hr','serbian':'sr','slovak':'sk',
  'slovenian':'sl','catalan':'ca','burmese':'my','malayalam':'ml','sinhala':'si','swahili':'sw',
  'albanian':'sq','azerbaijani':'az','basque':'eu','belarusian':'be','bosnian':'bs',
  'esperanto':'eo','estonian':'et','galician':'gl','georgian':'ka','icelandic':'is',
  'irish':'ga','javanese':'jv','kurdish':'ku','latvian':'lv','lithuanian':'lt',
  'macedonian':'mk','mongolian':'mn','nepali':'ne','khmer':'km','kannada':'kn','armenian':'hy',
  'multi':'mul','multilingual':'mul','en-de':'mul','nl-en':'mul','bg-en':'mul','hu-en':'mul',
  'etc':'und','other':'und','others':'und','기타':'und',
};

String subtitleLanguage(Object? raw, {String fallback='und'}) {
  if (raw is Map) raw = raw['code'] ?? raw['iso639_1'] ?? raw['name'];
  final value = (raw ?? '').toString().toLowerCase().trim().replaceAll('_','-');
  if (value.isEmpty) return fallback;
  final alias = _aliases[value];
  if (alias != null) return alias;
  if (value.startsWith('zh-hant-')) return 'zh-Hant';
  final base = value.split('-').first;
  return _aliases[base] ?? (RegExp(r'^[a-z]{2,3}$').hasMatch(base) ? base : 'und');
}

String subtitleLabel(String code) => _names[code] ?? code.toUpperCase();
String subtitleStorage(String cache, String code) => code == 'ko' ? cache : '$code.$cache';

/// Avoid retaining only Latin text when processing Japanese or other scripts.
bool hasCaptionText(String text) => RegExp(r'\p{L}', unicode:true).hasMatch(text);

