import 'package:flutter/material.dart';

import '../data/item.dart';
import '../data/item_draft.dart';
import '../data/item_options.dart';
import '../data/item_service.dart';

/// Form tambah barang (kosong) atau edit barang ([item] terisi).
///
/// Validasi klien berjalan sebelum request. Error 400 dari server ditampilkan
/// di bawah field yang bersangkutan dan hilang saat field itu diedit. Saat
/// sukses, halaman menutup dan mengembalikan [Item] hasil dari server.
class ItemFormPage extends StatefulWidget {
  const ItemFormPage({super.key, required this.service, this.item});

  final ItemService service;

  /// Barang yang diedit; null berarti mode tambah.
  final Item? item;

  @override
  State<ItemFormPage> createState() => _ItemFormPageState();
}

class _ItemFormPageState extends State<ItemFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name =
      TextEditingController(text: widget.item?.name);
  late final TextEditingController _description =
      TextEditingController(text: widget.item?.description);
  late final TextEditingController _imageUrl =
      TextEditingController(text: widget.item?.imageUrl);
  late String? _category = _validOrNull(widget.item?.category, categoryOptions);
  late String? _condition =
      _validOrNull(widget.item?.condition, conditionOptions);

  bool _submitting = false;
  Map<String, List<String>> _serverErrors = const {};

  bool get _editing => widget.item != null;

  /// Nilai dari server yang tidak ada di daftar pilihan dijadikan kosong,
  /// supaya Dropdown tidak error dan user diminta memilih ulang.
  static String? _validOrNull(String? value, List<FilterOption> options) =>
      options.any((o) => o.value == value) ? value : null;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _imageUrl.dispose();
    super.dispose();
  }

  /// Ada isian yang berbeda dari keadaan awal (untuk konfirmasi buang).
  bool get _dirty {
    final item = widget.item;
    return _name.text.trim() != (item?.name ?? '') ||
        _description.text.trim() != (item?.description ?? '') ||
        _imageUrl.text.trim() != (item?.imageUrl ?? '') ||
        _category != _validOrNull(item?.category, categoryOptions) ||
        _condition != _validOrNull(item?.condition, conditionOptions);
  }

  /// Pesan error server untuk [field], atau null.
  String? _serverError(String field) => _serverErrors[field]?.join(' ');

  /// Hapus error server milik [field] begitu user mengubah isinya.
  void _clearServerError(String field) {
    if (!_serverErrors.containsKey(field)) return;
    setState(() {
      _serverErrors = Map.of(_serverErrors)..remove(field);
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_submitting) return;
    if (!_formKey.currentState!.validate()) return;

    final draft = ItemDraft(
      name: _name.text,
      description: _description.text,
      category: _category!,
      condition: _condition!,
      imageUrl: _imageUrl.text,
    );
    setState(() {
      _submitting = true;
      _serverErrors = const {};
    });
    try {
      final item = _editing
          ? await widget.service.updateItem(widget.item!.id, draft)
          : await widget.service.createItem(draft);
      if (!mounted) return;
      Navigator.of(context).pop(item);
    } on ValidationException catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _serverErrors = e.fieldErrors;
      });
      // Field yang tidak ada di form, atau error umum, tidak punya tempat di
      // bawah field; tampilkan sebagai SnackBar.
      const formFields = {
        'name',
        'description',
        'category',
        'condition',
        'image_url',
      };
      final orphan = e.fieldErrors.entries
          .where((entry) => !formFields.contains(entry.key))
          .expand((entry) => entry.value);
      if (e.fieldErrors.isEmpty || orphan.isNotEmpty) {
        _showMessage(orphan.isEmpty ? e.message : orphan.join(' '));
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _showMessage(e.message);
    }
  }

  Future<bool> _confirmDiscard() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Buang perubahan?'),
        content: const Text('Isian yang belum disimpan akan hilang.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Lanjut mengisi'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Buang'),
          ),
        ],
      ),
    );
    return discard ?? false;
  }

  @override
  Widget build(BuildContext context) {
    // Tombol kembali: tahan jika ada perubahan atau request sedang berjalan.
    return PopScope(
      canPop: !_dirty && !_submitting,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || _submitting) return;
        final discard = await _confirmDiscard();
        if (discard && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_editing ? 'Edit Barang' : 'Tambah Barang'),
        ),
        // Scaffold otomatis menyesuaikan diri dengan keyboard; konten scroll.
        body: SafeArea(
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            // Bangun ulang agar `canPop` (bergantung pada isian) selalu terbaru.
            onChanged: () => setState(() {}),
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: _buildFields(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: _name,
          enabled: !_submitting,
          maxLength: nameMaxLength,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: 'Nama barang',
            errorText: _serverError('name'),
          ),
          validator: validateName,
          onChanged: (_) => _clearServerError('name'),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _description,
          enabled: !_submitting,
          maxLength: descriptionMaxLength,
          minLines: 4,
          maxLines: 8,
          keyboardType: TextInputType.multiline,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: 'Deskripsi',
            helperText: 'Minimal $descriptionMinLength karakter.',
            alignLabelWithHint: true,
            errorText: _serverError('description'),
          ),
          validator: validateDescription,
          onChanged: (_) => _clearServerError('description'),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _category,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: 'Kategori',
            errorText: _serverError('category'),
          ),
          items: [
            for (final o in categoryOptions)
              DropdownMenuItem(value: o.value, child: Text(o.label)),
          ],
          validator: validateCategory,
          onChanged: _submitting
              ? null
              : (value) {
                  setState(() => _category = value);
                  _clearServerError('category');
                },
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          initialValue: _condition,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: 'Kondisi',
            errorText: _serverError('condition'),
          ),
          items: [
            for (final o in conditionOptions)
              DropdownMenuItem(value: o.value, child: Text(o.label)),
          ],
          validator: validateCondition,
          onChanged: _submitting
              ? null
              : (value) {
                  setState(() => _condition = value);
                  _clearServerError('condition');
                },
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _imageUrl,
          enabled: !_submitting,
          maxLength: imageUrlMaxLength,
          keyboardType: TextInputType.url,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: 'URL foto (opsional)',
            helperText: 'Diawali http:// atau https://',
            errorText: _serverError('image_url'),
          ),
          validator: validateImageUrl,
          onChanged: (_) => _clearServerError('image_url'),
          onFieldSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(_editing ? 'Simpan perubahan' : 'Simpan'),
        ),
      ],
    );
  }
}
