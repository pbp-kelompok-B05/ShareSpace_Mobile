import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../services/auth_state.dart';
import '../data/review_service.dart';

/// Akses bersama ke [ReviewService] dan token login untuk halaman Modul 5.
class ReviewSession {
  const ReviewSession({
    required this.service,
    required this.token,
    required this.username,
  });

  final ReviewService service;
  final String token;
  final String username;
}

/// Pemformat tanggal singkat tanpa package tambahan, mis. "8 Des 2026".
String formatDate(DateTime? value) {
  if (value == null) return '';
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  final local = value.toLocal();
  return '${local.day} ${months[local.month - 1]} ${local.year}';
}

/// Menampilkan galat API sebagai SnackBar; token kedaluwarsa membuat pengguna keluar.
Future<void> showReviewError(BuildContext context, Object error) async {
  final message = error is ReviewApiException
      ? error.message
      : 'Terjadi kesalahan. Coba lagi.';
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
  if (error is ReviewApiException && error.isUnauthorized) {
    await context.read<AuthState>().logout();
  }
}

void showReviewMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Tampilan galat dengan tombol coba lagi, dipakai FutureBuilder di setiap tab.
class ErrorRetry extends StatelessWidget {
  const ErrorRetry({super.key, required this.error, required this.onRetry});

  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final message = error is ReviewApiException
        ? (error as ReviewApiException).message
        : 'Gagal memuat data.';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: 40,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pesan keadaan kosong yang tetap bisa ditarik untuk refresh.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      child: Column(
        children: [
          Icon(icon, size: 40, color: muted),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: muted),
          ),
        ],
      ),
    );
  }
}
