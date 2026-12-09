import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../config/api_config.dart';

// Membuka halaman verifikasi dan mengembalikan token.
Future<String?> openLoanRecaptcha(BuildContext context) {
  return Navigator.push<String>(
    context,
    MaterialPageRoute(
      builder: (_) => const LoanRecaptchaPage(),
    ),
  );
}

class LoanRecaptchaPage extends StatefulWidget {
  const LoanRecaptchaPage({super.key});

  @override
  State<LoanRecaptchaPage> createState() {
    return _LoanRecaptchaPageState();
  }
}

class _LoanRecaptchaPageState extends State<LoanRecaptchaPage> {
  late final WebViewController _controller;

  bool _loading = true;
  bool _checking = false;
  String? _error;

  final _url = Uri.parse(
    '${ApiConfig.baseUrl}/loans/mobile/recaptcha/',
  );

  @override
  void initState() {
    super.initState();

    _controller = WebViewController();

    _prepareWebView();
  }

  // Menyiapkan WebView dan membuka halaman Django.
  Future _prepareWebView() async {
    try {
      await _controller.setJavaScriptMode(
        JavaScriptMode.unrestricted,
      );

      await _controller.setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);

            // Izinkan iframe Google di dalam halaman.
            if (!request.isMainFrame) {
              return NavigationDecision.navigate;
            }

            // Halaman utama harus tetap halaman reCAPTCHA Django.
            if (uri == _url) {
              return NavigationDecision.navigate;
            }

            return NavigationDecision.prevent;
          },
          onPageFinished: (url) {
            if (!mounted) return;

            setState(() {
              _loading = false;
            });
          },
          onWebResourceError: (error) {
            if (!mounted || error.isForMainFrame != true) {
              return;
            }

            setState(() {
              _loading = false;
              _error = 'Gagal memuat halaman verifikasi.';
            });
          },
        ),
      );

      await _controller.loadRequest(_url);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = 'Tidak dapat membuka halaman verifikasi.';
      });
    }
  }

  // Mengambil token dari JavaScript pada halaman Django.
  Future _checkVerification() async {
    if (_checking) return;

    setState(() {
      _checking = true;
      _error = null;
    });

    try {
      final currentUrl = await _controller.currentUrl();

      if (currentUrl != _url.toString()) {
        throw Exception('Halaman verifikasi tidak sesuai.');
      }

      final result = await _controller.runJavaScriptReturningResult(
        'window.loanCaptchaToken || ""',
      );

      String token = result.toString();

      // Android dapat mengembalikan string berformat JSON.
      if (token.startsWith('"')) {
        token = jsonDecode(token) as String;
      }

      if (!mounted) return;

      if (token.trim().isEmpty || token == 'null') {
        setState(() {
          _error = 'Selesaikan reCAPTCHA terlebih dahulu.';
        });

        return;
      }

      // Kembali ke form sambil membawa token.
      Navigator.pop(context, token);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = 'Gagal mengambil hasil verifikasi.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _checking = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Verifikasi Peminjaman'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_loading)
              const LinearProgressIndicator(),

            Expanded(
              child: WebViewWidget(
                controller: _controller,
              ),
            ),

            if (_error != null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  _error!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _loading || _checking
                      ? null
                      : _checkVerification,
                  child: const Text('Lanjutkan'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}