import 'dart:js_interop';

@JS('UniNotifications.requestPermission')
external JSPromise<JSString> _requestPermission();

@JS('UniNotifications.show')
external void _showNotification(JSString title, JSString body);

@JS('UniNotifications.permission')
external JSString get _permission;

class BrowserNotifications {
  static String get permission => _permission.toDart;

  static Future<String> requestPermission() async {
    final JSString result = await _requestPermission().toDart;
    return result.toDart;
  }

  static void show(String title, String body) {
    _showNotification(title.toJS, body.toJS);
  }
}
