// Conditional export for web vs non-web platforms so VM unit/widget tests compile cleanly.
export 'web_helper_stub.dart' if (dart.library.html) 'web_helper_web.dart';
