// DanDanPlay API credentials for the client signature flow.
// Release/PR CI injects them via --dart-define=DANDANAPI_APPID / DANDANAPI_KEY.
Map<String,String> get dandanCredentials =>
    personalDandan['id']?.isNotEmpty==true && personalDandan['value']?.isNotEmpty==true
    ? personalDandan : _builtIn;
final personalDandan=<String,String>{};
bool get hasDandan => dandanCredentials.values.every((s)=>s.isNotEmpty);
const Map<String, String> _builtIn = {
  'id': String.fromEnvironment('DANDANAPI_APPID'),
  'value': String.fromEnvironment('DANDANAPI_KEY'),
};
