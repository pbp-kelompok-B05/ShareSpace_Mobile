import 'dart:js_interop';

@JS('document.cookie')
external JSString get _documentCookie;

String? readLoanCsrfToken(Uri apiUri) {
  if (apiUri.origin != Uri.base.origin) {
    return null;
  }

  const prefix = 'csrftoken=';
  final cookies = _documentCookie.toDart.split(';');

  for (final cookie in cookies) {
    final value = cookie.trim();

    if (value.startsWith(prefix)) {
      return value.substring(prefix.length);
    }
  }

  return null;
}
