import 'package:flutter/material.dart';

import '../data/review_models.dart';
import 'review_common.dart';
import 'widgets/review_ui.dart';

/// Formulir kirim laporan baru, atau ubah alasan/deskripsi laporan [existing].
/// Mengembalikan [Report] hasil simpan lewat Navigator.pop.
class ReportFormPage extends StatefulWidget {
  const ReportFormPage({
    super.key,
    required this.session,
    required this.choices,
    this.existing,
  });

  final ReviewSession session;
  final ReportChoices choices;
  final Report? existing;

  @override
  State<ReportFormPage> createState() => _ReportFormPageState();
}

class _ReportFormPageState extends State<ReportFormPage> {
  static const minDescription = 20;
  static const maxDescription = 1000;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _targetId;
  late final TextEditingController _description;
  ReportTargetType _targetType = ReportTargetType.user;
  String? _reason;
  bool _submitting = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _targetId = TextEditingController(text: existing?.targetLabel ?? '');
    _description = TextEditingController(text: existing?.description ?? '');
    _targetType = existing?.targetType ?? ReportTargetType.user;
    _reason = existing?.reason;
  }

  @override
  void dispose() {
    _targetId.dispose();
    _description.dispose();
    super.dispose();
  }

  String? _validateTarget(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return '${_targetType.idLabel} wajib diisi.';
    if (_targetType == ReportTargetType.item && int.tryParse(text) == null) {
      return 'ID barang berupa angka.';
    }
    return null;
  }

  String? _validateDescription(String? value) {
    final length = value?.trim().length ?? 0;
    if (length < minDescription) {
      return 'Deskripsi minimal $minDescription karakter (sekarang $length).';
    }
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    final service = widget.session.service;
    final token = widget.session.token;
    try {
      final report = _isEdit
          ? await service.updateReport(
              widget.existing!.id,
              reason: _reason!,
              description: _description.text,
              token: token,
            )
          : await service.createReport(
              targetType: _targetType,
              targetId: _targetId.text,
              reason: _reason!,
              description: _description.text,
              token: token,
            );
      if (!mounted) return;
      Navigator.of(context).pop(report);
    } catch (error) {
      if (mounted) await showReviewError(context, error);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Ubah Laporan' : 'Buat Laporan')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            const Eyebrow('Jenis target'),
            const SizedBox(height: 8),
            // Target laporan tidak dapat diubah setelah dikirim.
            PillToggle<ReportTargetType>(
              options: [
                for (final type in const [
                  ReportTargetType.user,
                  ReportTargetType.item,
                  ReportTargetType.loan,
                ])
                  (type, type.label),
              ],
              selected: _targetType,
              onChanged: _isEdit
                  ? null
                  : (type) => setState(() => _targetType = type),
            ),
            const SizedBox(height: 16),
            FieldLabel(_isEdit ? 'Target' : _targetLabelTitle),
            TextFormField(
              controller: _targetId,
              enabled: !_isEdit,
              keyboardType: _targetType == ReportTargetType.item
                  ? TextInputType.number
                  : TextInputType.text,
              decoration: reviewInputDecoration(
                context,
                hintText: _isEdit ? null : _targetType.idLabel,
                helperText: _isEdit ? null : _targetHelp,
              ),
              validator: _isEdit ? null : _validateTarget,
            ),
            const SizedBox(height: 12),
            const FieldLabel('Alasan'),
            DropdownButtonFormField<String>(
              initialValue: _reason,
              isExpanded: true,
              hint: const Text('Alasan laporan'),
              decoration: reviewInputDecoration(context),
              items: [
                for (final reason in widget.choices.reasons)
                  DropdownMenuItem(
                    value: reason.value,
                    child: Text(reason.label),
                  ),
              ],
              onChanged: (value) => setState(() => _reason = value),
              validator: (value) =>
                  value == null ? 'Pilih alasan laporan.' : null,
            ),
            const SizedBox(height: 12),
            const FieldLabel('Deskripsi'),
            TextFormField(
              controller: _description,
              maxLength: maxDescription,
              maxLines: 5,
              decoration: reviewInputDecoration(
                context,
                hintText:
                    'Jelaskan kronologi kejadian secara singkat dan jelas…',
                helperText: 'Minimal $minDescription karakter',
              ),
              validator: _validateDescription,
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
                  : Text(_isEdit ? 'Simpan Perubahan' : 'Kirim Laporan'),
            ),
          ],
        ),
      ),
    );
  }

  String get _targetLabelTitle => switch (_targetType) {
    ReportTargetType.user => 'Pengguna yang Dilaporkan',
    ReportTargetType.item => 'Barang yang Dilaporkan',
    ReportTargetType.loan => 'Transaksi yang Dilaporkan',
  };

  String get _targetHelp => switch (_targetType) {
    ReportTargetType.user => 'Username akun yang ingin dilaporkan.',
    ReportTargetType.item => 'Angka ID barang dari halaman detail barang.',
    ReportTargetType.loan => 'ID transaksi dari halaman detail peminjaman.',
  };
}
