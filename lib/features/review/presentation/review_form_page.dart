import 'package:flutter/material.dart';

import '../data/review_models.dart';
import 'review_common.dart';
import 'widgets/review_ui.dart';
import 'widgets/star_rating.dart';

/// Formulir tulis ulasan baru ([pending]) atau ubah ulasan lama ([existing]).
/// Mengembalikan `true` lewat Navigator.pop saat berhasil disimpan.
class ReviewFormPage extends StatefulWidget {
  const ReviewFormPage({
    super.key,
    required this.session,
    this.pending,
    this.existing,
  }) : assert((pending == null) != (existing == null));

  final ReviewSession session;
  final PendingReview? pending;
  final MyReview? existing;

  @override
  State<ReviewFormPage> createState() => _ReviewFormPageState();
}

class _ReviewFormPageState extends State<ReviewFormPage> {
  static const maxComment = 1000;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _comment;
  late int _rating;
  bool _submitting = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _rating = widget.existing?.rating ?? 0;
    _comment = TextEditingController(text: widget.existing?.comment ?? '');
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    final service = widget.session.service;
    final token = widget.session.token;
    try {
      if (_isEdit) {
        await service.updateReview(
          widget.existing!.id,
          rating: _rating,
          comment: _comment.text.trim(),
          token: token,
        );
      } else {
        await service.createReview(
          loanId: widget.pending!.loanId,
          rating: _rating,
          comment: _comment.text.trim(),
          token: token,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) await showReviewError(context, error);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final counterpart =
        widget.pending?.counterpart ?? widget.existing!.reviewee;
    final itemName = widget.pending?.itemName ?? widget.existing!.itemName;
    final role = widget.pending != null
        ? (widget.pending!.isBorrower ? 'Pemilik' : 'Peminjam')
        : (widget.existing!.reviewerRole == 'borrower'
              ? 'Pemilik'
              : 'Peminjam');
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Ubah Ulasan' : 'Beri Ulasan')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            ReviewPanel(
              child: Row(
                children: [
                  const IconTile(icon: Icons.inventory_2_outlined, size: 56),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Eyebrow('Transaksi selesai'),
                        const SizedBox(height: 2),
                        Text(
                          itemName,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '$role: @$counterpart',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            ReviewPanel(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
              child: FormField<int>(
                initialValue: _rating,
                validator: (_) =>
                    _rating == 0 ? 'Pilih rating 1 sampai 5 bintang.' : null,
                builder: (field) => Column(
                  children: [
                    const Eyebrow('Penilaian peminjaman', center: true),
                    const SizedBox(height: 6),
                    Text(
                      'Bagaimana pengalamanmu dengan @$counterpart?',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    StarRating(
                      rating: _rating,
                      size: 40,
                      onChanged: (value) {
                        setState(() => _rating = value);
                        field.didChange(value);
                      },
                    ),
                    const SizedBox(height: 10),
                    Text(
                      field.errorText ?? 'Pilih 1–5 bintang (wajib)',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: field.hasError ? theme.colorScheme.error : muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const FieldLabel('Komentar (opsional)'),
            TextFormField(
              controller: _comment,
              maxLength: maxComment,
              maxLines: 4,
              decoration: reviewInputDecoration(
                context,
                hintText:
                    'Ceritakan kondisi barang, ketepatan waktu COD, atau '
                    'keramahan pemilik…',
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              style: reviewPrimaryStyle(context),
              child: _submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_isEdit ? 'Simpan Perubahan' : 'Kirim Ulasan'),
            ),
          ],
        ),
      ),
    );
  }
}
