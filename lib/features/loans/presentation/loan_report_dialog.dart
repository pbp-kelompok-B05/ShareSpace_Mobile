import 'package:flutter/material.dart';
import '../../review/data/review_models.dart';
import '../../review/data/review_service.dart';

class LoanReportDialog extends StatefulWidget {
  const LoanReportDialog({
    super.key,
    required this.loanId,
    required this.itemName,
    required this.token,
    required this.service,
    required this.choices,
    this.onUnauthorized,
  });

  final String loanId;
  final String itemName;
  final String token;
  final ReviewService service;
  final ReportChoices choices;
  final VoidCallback? onUnauthorized;

  @override
  State<LoanReportDialog> createState() {
    return _LoanReportDialogState();
  }
}

class _LoanReportDialogState extends State<LoanReportDialog> {
  final _descriptionController = TextEditingController();

  String? _reason;
  String? _error;
  bool _submitting = false;

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  // Mengirim laporan transaksi.
  Future _submitReport() async {
    if (_submitting) return;

    final reason = _reason;
    final description = _descriptionController.text.trim();

    if (reason == null) {
      setState(() {
        _error = 'Pilih alasan laporan.';
      });
      return;
    }

    if (description.length < 20) {
      setState(() {
        _error = 'Deskripsi minimal 20 karakter.';
      });
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await widget.service.createReport(
        targetType: ReportTargetType.loan,
        targetId: widget.loanId,
        reason: reason,
        description: description,
        token: widget.token,
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } on ReviewApiException catch (error) {
      if (!mounted) return;

      if (error.isUnauthorized) {
        widget.onUnauthorized?.call();
      }

      setState(() {
        _error = error.message;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = 'Gagal mengirim laporan.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_submitting,
      child: AlertDialog(
        title: const Text('Laporkan transaksi'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.itemName),

              const SizedBox(height: 16),

              DropdownButtonFormField<String>(
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Alasan laporan',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final reason in widget.choices.reasons)
                    DropdownMenuItem(
                      value: reason.value,
                      child: Text(reason.label),
                    ),
                ],
                onChanged: _submitting
                    ? null
                    : (value) {
                        setState(() {
                          _reason = value;
                        });
                      },
              ),

              const SizedBox(height: 16),

              TextField(
                controller: _descriptionController,
                enabled: !_submitting,
                maxLines: 4,
                maxLength: 1000,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi masalah',
                  helperText: 'Minimal 20 karakter',
                  border: OutlineInputBorder(),
                ),
              ),

              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),

              if (_submitting)
                const LinearProgressIndicator(),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _submitting
                ? null
                : () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: _submitting ? null : _submitReport,
            child: const Text('Kirim laporan'),
          ),
        ],
      ),
    );
  }
}
