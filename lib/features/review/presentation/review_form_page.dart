import 'package:flutter/material.dart';

import '../data/review_models.dart';
import 'review_common.dart';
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
    final counterpart =
        widget.pending?.counterpart ?? widget.existing!.reviewee;
    final itemName = widget.pending?.itemName ?? widget.existing!.itemName;
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Ubah Ulasan' : 'Beri Ulasan')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
          children: [
            Text(
              'Transaksi: $itemName',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text('Kamu menilai @$counterpart'),
            const SizedBox(height: 16),
            FormField<int>(
              initialValue: _rating,
              validator: (_) =>
                  _rating == 0 ? 'Pilih rating 1 sampai 5 bintang.' : null,
              builder: (field) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Rating'),
                  StarRating(
                    rating: _rating,
                    size: 32,
                    onChanged: (value) {
                      setState(() => _rating = value);
                      field.didChange(value);
                    },
                  ),
                  if (field.hasError)
                    Text(
                      field.errorText!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _comment,
              maxLength: maxComment,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Ceritakan pengalamanmu (opsional)',
                helperText: 'Ulasan tampil di profil pihak yang kamu nilai.',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _submitting ? null : _submit,
              icon: _submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send),
              label: Text(_isEdit ? 'Simpan perubahan' : 'Kirim ulasan'),
            ),
          ],
        ),
      ),
    );
  }
}
