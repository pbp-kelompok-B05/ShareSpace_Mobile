import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import '../../../config/api_config.dart';

// Membuka popup reCAPTCHA pada Flutter Web.
Future<String?> openLoanRecaptcha(BuildContext context) async {
  final uri = Uri.parse(
    '${ApiConfig.baseUrl}/loans/mobile/recaptcha/?platform=web',
  );

  // Buka halaman Django di popup.
  final popup = web.window.open(
    uri.toString(),
    '_blank',
    'width=450,height=600',
  );

  if (popup == null) {
    throw Exception('Popup diblokir oleh browser.');
  }

  final result = Completer<String?>();

  // Terima pesan dari halaman Django.
  void receiveMessage(web.Event event) {
    final message = event as web.MessageEvent;

    // Pastikan pesan berasal dari server Django dan popup yang dibuka.
    if (message.origin != uri.origin) return;
    if (message.source != popup) return;

    final data = message.data.dartify();

    if (data is! Map) return;
    if (data['type'] != 'loan-recaptcha') return;

    final token = data['token'];

    if (token is String && token.trim().isNotEmpty) {
      if (!result.isCompleted) {
        result.complete(token);
      }
    }
  }

  final listener = receiveMessage.toJS;

  web.window.addEventListener('message', listener);

  // Periksa apakah pengguna menutup popup atau meninggalkan form.
  final timer = Timer.periodic(
    const Duration(milliseconds: 500),
    (timer) {
      if (popup.closed || !context.mounted) {
        if (!result.isCompleted) {
          result.complete(null);
        }
      }
    },
  );

  try {
    return await result.future.timeout(
      const Duration(minutes: 5),
    );
  } finally {
    timer.cancel();

    web.window.removeEventListener('message', listener);

    if (!popup.closed) {
      popup.close();
    }
  }
}
