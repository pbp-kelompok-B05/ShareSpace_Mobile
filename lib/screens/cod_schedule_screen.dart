import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../features/cod/data/cod_api_client.dart';
import '../features/cod/models/cod_location.dart';
import '../features/cod/presentation/cod_map.dart';
import '../services/auth_state.dart';

/// Halaman Kelola Jadwal COD yang dibuka dari Detail Peminjaman suatu transaksi.
class CodScheduleScreen extends StatefulWidget {
  const CodScheduleScreen({
    super.key,
    this.loanId = '',
    this.token,
    this.itemTitle,
    this.transactionCode,
    this.borrowerName,
    this.ownerName,
    this.statusLabel,
    this.periodText,
    this.startDateText,
    this.endDateText,
    this.apiClient,
    this.showAppBar = true,
  });

  final String loanId;
  final String? token;
  final String? itemTitle;
  final String? transactionCode;
  final String? borrowerName;
  final String? ownerName;
  final String? statusLabel;
  final String? periodText;
  final String? startDateText;
  final String? endDateText;
  final CodApiClient? apiClient;
  final bool showAppBar;

  @override
  State<CodScheduleScreen> createState() => _CodScheduleScreenState();
}

class _CodScheduleScreenState extends State<CodScheduleScreen> {
  late final CodApiClient _apiClient;
  final TextEditingController _fallbackLoanIdController =
      TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  String _activeToken = '';
  bool _hasInitialLoadTriggered = false;
  bool _hasMutated = false;

  List<CodLocation> _locations = const [];
  String? _selectedLocationId;
  bool _isLoadingLocations = false;

  List<Map<String, dynamic>> _schedules = const [];
  bool _isLoadingSchedules = false;
  String? _schedulesError;

  String _scheduleType = 'pickup';
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _selectedTime = const TimeOfDay(hour: 10, minute: 0);

  String? _editingScheduleId;
  String? _deletingScheduleId;
  bool _isSubmitting = false;

  CodLocation? get _selectedLocationObject {
    if (_selectedLocationId == null || _selectedLocationId!.isEmpty) {
      return null;
    }
    for (final loc in _locations) {
      if (loc.id == _selectedLocationId) return loc;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _apiClient = widget.apiClient ?? CodApiClient();
    _fallbackLoanIdController.text = widget.loanId;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAuthAndLoad();
  }

  @override
  void didUpdateWidget(covariant CodScheduleScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Jika halaman dipakai ulang untuk transaksi lain, muat ulang datanya.
    if (oldWidget.loanId != widget.loanId) {
      _fallbackLoanIdController.text = widget.loanId;
      _editingScheduleId = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadSchedules();
      });
    }
  }

  void _syncAuthAndLoad() {
    String nextToken = widget.token ?? '';
    try {
      final authState = Provider.of<AuthState>(context);
      if (nextToken.isEmpty && authState.token != null) {
        nextToken = authState.token!;
      }
    } on ProviderNotFoundException {
      // Aman jika dipakai tanpa Provider.
    }

    final tokenChanged = nextToken != _activeToken;
    _activeToken = nextToken;

    if (!_hasInitialLoadTriggered || tokenChanged) {
      _hasInitialLoadTriggered = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadData();
      });
    }
  }

  @override
  void dispose() {
    _fallbackLoanIdController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String get _effectiveLoanId {
    if (widget.loanId.trim().isNotEmpty) {
      return widget.loanId.trim();
    }
    return _fallbackLoanIdController.text.trim();
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    final colorScheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? colorScheme.error : null,
        ),
      );
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() {
      _isLoadingLocations = true;
    });

    try {
      final locs = await _apiClient.fetchLocations(token: _activeToken);
      if (!mounted) return;

      String? chosenLocationId = _selectedLocationId;
      if ((chosenLocationId == null || chosenLocationId.isEmpty) &&
          locs.isNotEmpty) {
        chosenLocationId = locs.first.id;
      }

      setState(() {
        _locations = locs;
        _selectedLocationId = chosenLocationId;
      });
    } on CodApiException catch (e) {
      _showSnackBar(
        'Gagal memuat lokasi COD: ${e.message} (status: ${e.statusCode})',
        isError: true,
      );
    } catch (e) {
      // Error non-API (mis. jaringan putus) tidak boleh lolos tanpa tertangani.
      _showSnackBar('Gagal memuat lokasi COD: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingLocations = false;
        });
      }
    }

    await _loadSchedules();
  }

  Future<void> _loadSchedules() async {
    if (!mounted) return;
    final loanId = _effectiveLoanId;
    if (loanId.isEmpty) {
      setState(() {
        _isLoadingSchedules = false;
        _schedules = const [];
      });
      return;
    }

    setState(() {
      _isLoadingSchedules = true;
      _schedulesError = null;
    });

    try {
      final list = await _apiClient.fetchSchedulesByLoan(
        token: _activeToken,
        loanId: loanId,
      );
      if (!mounted) return;
      setState(() {
        _schedules = list;
      });
    } on CodApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _schedules = const [];
        _schedulesError = '${e.message} (status: ${e.statusCode})';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _schedules = const [];
        _schedulesError = 'Gagal memuat jadwal: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingSchedules = false;
        });
      }
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var firstDate = today.subtract(const Duration(days: 1));
    // Saat mengedit jadwal lama, initialDate tidak boleh lebih awal dari
    // firstDate (kalau tidak, showDatePicker melempar assertion error).
    if (_selectedDate.isBefore(firstDate)) {
      firstDate = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
      );
    }
    final lastDate = today.add(const Duration(days: 365));
    final initial = _selectedDate.isAfter(lastDate) ? lastDate : _selectedDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null && mounted) {
      setState(() => _selectedTime = picked);
    }
  }

  DateTime get _combinedDateTime => DateTime(
    _selectedDate.year,
    _selectedDate.month,
    _selectedDate.day,
    _selectedTime.hour,
    _selectedTime.minute,
  );

  String _formatDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    return '$d/$m/${dt.year}';
  }

  String _formatTime(TimeOfDay t) {
    final h = t.hour.toString().padLeft(2, '0');
    final min = t.minute.toString().padLeft(2, '0');
    return '$h:$min';
  }

  /// Menampilkan waktu jadwal dalam zona waktu lokal (bukan string ISO mentah).
  String _formatScheduleTime(Map<String, dynamic> schedule) {
    final raw = (schedule['scheduled_time'] ?? schedule['scheduled_at'] ?? '')
        .toString();
    final dt = DateTime.tryParse(raw)?.toLocal();
    if (dt == null) return raw;
    return '${_formatDate(dt)} '
        '${_formatTime(TimeOfDay(hour: dt.hour, minute: dt.minute))}';
  }

  void _startEdit(Map<String, dynamic> schedule) {
    final id = schedule['id']?.toString();
    final locRaw = schedule['cod_location'] ?? schedule['location'];
    String? locId;
    if (locRaw is Map) {
      locId = locRaw['id']?.toString();
    } else if (locRaw != null) {
      locId = locRaw.toString();
    } else if (schedule['location_id'] != null) {
      locId = schedule['location_id'].toString();
    }

    final typeRaw = (schedule['schedule_type'] ?? schedule['kind'] ?? 'pickup')
        .toString();
    final dtRaw = (schedule['scheduled_time'] ?? schedule['scheduled_at'] ?? '')
        .toString();
    final parsedDt = DateTime.tryParse(dtRaw)?.toLocal();

    setState(() {
      _editingScheduleId = id;
      if (locId != null && locId.isNotEmpty) {
        _selectedLocationId = locId;
      }
      _scheduleType = typeRaw == 'return' ? 'return' : 'pickup';
      if (parsedDt != null) {
        _selectedDate = DateTime(parsedDt.year, parsedDt.month, parsedDt.day);
        _selectedTime = TimeOfDay(hour: parsedDt.hour, minute: parsedDt.minute);
      }
      _notesController.text = (schedule['notes'] ?? '').toString();
    });
  }

  void _resetForm() {
    setState(() {
      _editingScheduleId = null;
      _scheduleType = 'pickup';
      _selectedDate = DateTime.now().add(const Duration(days: 1));
      _selectedTime = const TimeOfDay(hour: 10, minute: 0);
      _notesController.clear();
    });
  }

  Future<void> _submitSchedule() async {
    final loanId = _effectiveLoanId;
    if (loanId.isEmpty) {
      _showSnackBar('ID transaksi peminjaman tidak ditemukan.', isError: true);
      return;
    }
    if (_selectedLocationId == null || _selectedLocationId!.isEmpty) {
      _showSnackBar('Pilih titik lokasi COD terlebih dahulu.', isError: true);
      return;
    }
    // Jadwal baru tidak boleh di masa lalu (saat edit tetap dibolehkan agar
    // catatan/lokasi jadwal lama masih bisa diperbaiki).
    if (_editingScheduleId == null &&
        _combinedDateTime.isBefore(DateTime.now())) {
      _showSnackBar('Waktu pertemuan tidak boleh di masa lalu.', isError: true);
      return;
    }

    setState(() => _isSubmitting = true);

    // Dikirim dalam UTC agar backend tidak salah menafsirkan zona waktu.
    // Hapus .toUtc() jika backend mengharapkan waktu lokal tanpa offset.
    final payload = <String, dynamic>{
      'cod_location': _selectedLocationId,
      'schedule_type': _scheduleType,
      'scheduled_time': _combinedDateTime.toUtc().toIso8601String(),
      'notes': _notesController.text.trim(),
    };

    try {
      if (_editingScheduleId != null && _editingScheduleId!.isNotEmpty) {
        await _apiClient.updateSchedule(
          token: _activeToken,
          scheduleId: _editingScheduleId!,
          payload: payload,
        );
        _showSnackBar('Jadwal COD berhasil diperbarui.');
      } else {
        await _apiClient.createSchedule(
          token: _activeToken,
          loanId: loanId,
          payload: payload,
        );
        _showSnackBar('Jadwal COD berhasil disimpan.');
      }

      if (!mounted) return;
      _hasMutated = true;
      _resetForm();
      await _loadSchedules();
    } on CodApiException catch (e) {
      if (!mounted) return;
      _showSnackBar('${e.message} (status: ${e.statusCode})', isError: true);
    } catch (e) {
      _showSnackBar('Gagal menyimpan jadwal: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<bool> _confirmDelete() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus jadwal COD?'),
        content: const Text('Jadwal yang dihapus tidak dapat dikembalikan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    return result == true;
  }

  Future<void> _deleteSchedule(String scheduleId) async {
    if (scheduleId.isEmpty || _deletingScheduleId != null) return;

    final confirmed = await _confirmDelete();
    if (!confirmed || !mounted) return;

    setState(() => _deletingScheduleId = scheduleId);

    try {
      await _apiClient.deleteSchedule(
        token: _activeToken,
        scheduleId: scheduleId,
      );
      if (!mounted) return;
      _hasMutated = true;
      if (_editingScheduleId == scheduleId) {
        _resetForm();
      }
      _showSnackBar('Jadwal COD dihapus.');
      await _loadSchedules();
    } on CodApiException catch (e) {
      if (!mounted) return;
      _showSnackBar('${e.message} (status: ${e.statusCode})', isError: true);
    } catch (e) {
      _showSnackBar('Gagal menghapus jadwal: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _deletingScheduleId = null);
      }
    }
  }

  String _resolveLocationName(Map<String, dynamic> schedule) {
    if (schedule['location_name'] != null &&
        schedule['location_name'].toString().isNotEmpty) {
      return schedule['location_name'].toString();
    }
    final locRaw = schedule['cod_location'] ?? schedule['location'];
    if (locRaw is Map && locRaw['name'] != null) {
      return locRaw['name'].toString();
    }
    final locId = (locRaw ?? schedule['location_id'] ?? '').toString();
    for (final loc in _locations) {
      if (loc.id == locId) return loc.name;
    }
    return locId.isEmpty ? 'Lokasi COD' : 'Lokasi #$locId';
  }

  bool _hasText(String? s) => s != null && s.trim().isNotEmpty;

  Widget _buildBody(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasLoanContext = widget.loanId.trim().isNotEmpty;

    final locationDropdownValue =
        _locations.any((l) => l.id == _selectedLocationId)
        ? _selectedLocationId
        : null;

    final summaryBoxes = <Widget>[
      _SummaryBox(
        label: 'Barang',
        value: _hasText(widget.itemTitle) ? widget.itemTitle!.trim() : '-',
      ),
      if (_hasText(widget.borrowerName))
        _SummaryBox(label: 'Peminjam', value: widget.borrowerName!.trim()),
      if (_hasText(widget.ownerName))
        _SummaryBox(label: 'Pemilik', value: widget.ownerName!.trim()),
      if (_hasText(widget.startDateText))
        _SummaryBox(
          label: 'Tanggal Mulai',
          value: widget.startDateText!.trim(),
        ),
      if (_hasText(widget.endDateText))
        _SummaryBox(
          label: 'Batas Pengembalian',
          value: widget.endDateText!.trim(),
        ),
      if (!_hasText(widget.startDateText) && _hasText(widget.periodText))
        _SummaryBox(label: 'Periode', value: widget.periodText!.trim()),
    ];

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          // Subjudul. Tombol kembali ditaruh di bawah teks (bukan satu Row)
          // agar teks tidak terjepit di layar sempit.
          Text(
            'Tentukan lokasi dan waktu pertemuan untuk pengambilan '
            'atau pengembalian barang.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          if (widget.showAppBar) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.of(context).pop(_hasMutated),
                icon: const Icon(Icons.arrow_back, size: 18),
                label: const Text('Kembali ke Peminjaman'),
              ),
            ),
          ],

          const SizedBox(height: 14),

          CodMap(
            locations: _locations,
            selectedLocation: _selectedLocationObject,
            allowPickPoint: false,
            onSelectLocation: (loc) {
              if (_isSubmitting) return;
              setState(() => _selectedLocationId = loc.id);
              _showSnackBar('Lokasi dipilih: ${loc.name}');
            },
          ),
          if (_selectedLocationObject != null) ...[
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                'Lokasi terpilih: ${_selectedLocationObject!.name} • '
                '${_selectedLocationObject!.address}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),

          // Ringkasan Transaksi
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'RINGKASAN TRANSAKSI',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: colorScheme.primary,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Informasi Peminjaman',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_hasText(widget.statusLabel)) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '• ${widget.statusLabel!.trim()}',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: colorScheme.onSecondaryContainer,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (_hasText(widget.transactionCode)) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Kode Transaksi: ${widget.transactionCode!.trim()}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Wrap(spacing: 10, runSpacing: 10, children: summaryBoxes),
                  if (!hasLoanContext) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _fallbackLoanIdController,
                            decoration: const InputDecoration(
                              labelText: 'ID Transaksi (UUID)',
                            ),
                            onSubmitted: (_) => _loadSchedules(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: _isLoadingSchedules
                              ? null
                              : _loadSchedules,
                          child: const Text('Muat'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Form Tambah / Ubah Jadwal COD
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _editingScheduleId != null
                        ? 'Ubah Jadwal COD'
                        : 'Atur Jadwal COD Baru',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    // Key memaksa field dibangun ulang saat nilai berubah dari
                    // luar (Ubah/Batal), karena initialValue hanya dibaca sekali.
                    key: ValueKey('type-$_scheduleType'),
                    isExpanded: true,
                    initialValue: _scheduleType,
                    decoration: const InputDecoration(
                      labelText: 'Jenis Jadwal',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'pickup',
                        child: Text('Pengambilan (Pickup)'),
                      ),
                      DropdownMenuItem(
                        value: 'return',
                        child: Text('Pengembalian (Return)'),
                      ),
                    ],
                    onChanged: _isSubmitting
                        ? null
                        : (val) {
                            if (val != null) {
                              setState(() => _scheduleType = val);
                            }
                          },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    key: ValueKey(
                      'loc-$locationDropdownValue-${_locations.length}',
                    ),
                    isExpanded: true,
                    initialValue: locationDropdownValue,
                    decoration: InputDecoration(
                      labelText: 'Titik Lokasi COD',
                      helperText: _isLoadingLocations
                          ? 'Memuat daftar lokasi COD...'
                          : null,
                    ),
                    items: _locations
                        .map(
                          (loc) => DropdownMenuItem<String>(
                            value: loc.id,
                            child: Text(
                              loc.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: _isSubmitting
                        ? null
                        : (val) {
                            setState(() => _selectedLocationId = val);
                          },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isSubmitting ? null : _pickDate,
                          icon: const Icon(Icons.calendar_today, size: 18),
                          label: Text('Tanggal: ${_formatDate(_selectedDate)}'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isSubmitting ? null : _pickTime,
                          icon: const Icon(Icons.access_time, size: 18),
                          label: Text('Jam: ${_formatTime(_selectedTime)}'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _notesController,
                    enabled: !_isSubmitting,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Catatan Pertemuan (opsional)',
                      hintText: 'Contoh: Bertemu di lobby utama',
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _isSubmitting ? null : _submitSchedule,
                          icon: _isSubmitting
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.check),
                          label: Text(
                            _isSubmitting
                                ? 'Menyimpan...'
                                : (_editingScheduleId != null
                                      ? 'Simpan Perubahan'
                                      : 'Simpan Jadwal'),
                          ),
                        ),
                      ),
                      if (_editingScheduleId != null) ...[
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: _isSubmitting ? null : _resetForm,
                          child: const Text('Batal'),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Jadwal COD yang sudah terdaftar untuk transaksi ini
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Jadwal COD Transaksi (${_schedules.length})',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_isLoadingSchedules)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_schedulesError != null)
                    Text(
                      _schedulesError!,
                      style: TextStyle(color: colorScheme.error),
                    )
                  else if (_schedules.isEmpty)
                    Text(
                      'Belum ada jadwal COD untuk transaksi ini.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    )
                  else
                    for (final item in _schedules) ...[
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.event_available_outlined),
                        title: Text(
                          '${_resolveLocationName(item)} • '
                          '${(item['schedule_type_label'] ?? item['schedule_type'] ?? 'pickup').toString().toUpperCase()}',
                        ),
                        subtitle: Text(
                          [
                            _formatScheduleTime(item),
                            if ((item['notes'] ?? '').toString().isNotEmpty)
                              item['notes'].toString(),
                          ].join(' • '),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Ubah',
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => _startEdit(item),
                            ),
                            IconButton(
                              tooltip: 'Hapus',
                              icon:
                                  _deletingScheduleId == item['id']?.toString()
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.delete_outline),
                              onPressed: _deletingScheduleId != null
                                  ? null
                                  : () => _deleteSchedule(
                                      item['id']?.toString() ?? '',
                                    ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                    ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final body = _buildBody(context);
    if (!widget.showAppBar) return body;

    // Mengirim balik _hasMutated agar halaman sebelumnya bisa refresh data.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).pop(_hasMutated);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Kelola Jadwal COD'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.of(context).pop(_hasMutated),
          ),
        ),
        body: SafeArea(child: body),
      ),
    );
  }
}

class _SummaryBox extends StatelessWidget {
  const _SummaryBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      constraints: const BoxConstraints(minWidth: 140),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
