// Web implementation using dart:js for legacy Google Apps Script and window.open.
// ignore: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:js' as js;

void webOpenUrl(String url) {
  js.context.callMethod('open', [url, '_blank']);
}

void webSendAppsScriptPost(String url, String body) {
  js.context.callMethod('fetch', [
    url,
    js.JsObject.jsify({
      'method': 'POST',
      'mode': 'no-cors',
      'headers': {'Content-Type': 'text/plain;charset=utf-8'},
      'body': body,
    }),
  ]);
}

void webSendAppsScriptGet(String url, {bool retryAfter3s = false}) {
  final escapedUrl = url.replaceAll('"', '\\"');
  final retrySnippet = retryAfter3s
      ? '''
        setTimeout(function() {
          var xhr2 = new XMLHttpRequest();
          xhr2.open("GET", "$escapedUrl", true);
          xhr2.send();
        }, 3000);
      '''
      : '';
  js.context.callMethod('eval', [
    '''
    (function() {
      var xhr = new XMLHttpRequest();
      xhr.open("GET", "$escapedUrl", true);
      xhr.send();
      $retrySnippet
    })();
    ''',
  ]);
}
