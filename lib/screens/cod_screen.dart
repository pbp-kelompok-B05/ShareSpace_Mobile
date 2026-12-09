import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../features/cod/data/cod_api_client.dart';
import '../features/cod/models/cod_location.dart';
import '../features/cod/models/place.dart';
import '../features/cod/presentation/cod_map.dart';
import '../features/cod/presentation/location_card.dart';
import '../features/cod/presentation/location_form.dart';
import '../features/cod/presentation/place_search_panel.dart';
import '../services/auth_state.dart';

/// Halaman utama Peta Lokasi COD. Tamu (belum login) hanya melihat ajakan masuk.
class CodScreen extends StatefulWidget {
  const CodScreen({
    super.key,
    this.token,
    this.currentUserId,
    this.isStaff = false,
    this.apiClient,
    this.initialCenterLatitude = -6.362233,
    this.initialCenterLongitude = 106.829469,
    this.showHeaderActionBar = true,
    this.allowUnauthenticatedTest = false,
    this.onLoginRequested,
  });

  final String? token;
  final int? currentUserId;
  final bool isStaff;
  final CodApiClient? apiClient;
  final double initialCenterLatitude;
  final double initialCenterLongitude;
  final bool showHeaderActionBar;

  /// Hanya untuk uji koneksi: jika `true`, tombol/form/pencarian tetap aktif
  /// meski token kosong. Biarkan `false` di aplikasi sebenarnya.
  final bool allowUnauthenticatedTest;

  /// Dipanggil saat tamu menekan tombol "Masuk" pada ajakan login.
  /// Jika null, tombol tidak ditampilkan.
  final VoidCallback? onLoginRequested;

  @override
  State<CodScreen> createState() => _CodScreenState();
}

class _CodScreenState extends State<CodScreen> {
  late final CodApiClient _apiClient;
  final TextEditingController _filterController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _formSectionKey = GlobalKey();

  String _activeToken = '';
  int? _resolvedUserId;
  bool _resolvedIsStaff = false;
  bool _hasInitialLoadTriggered = false;

  // State daftar lokasi COD tersimpan
  List<CodLocation> _locations = const [];
  bool _isLoadingLocations = false;
  String? _locationsError;
  String _filterQuery = '';
  CodLocation? _selectedLocation;
  String? _deletingLocationId;

  // State pencarian rekomendasi tempat (Places)
  PlacePage? _placePage;
  List<Place> _places = const [];
  bool _isSearchingPlaces = false;
  bool _isLoadingMorePlaces = false;
  String? _placesError;
  String _lastKind = 'all';
  int _lastRadiusMeters = 1000;
  String _lastKeyword = '';

  // State form & koordinat terpilih
  bool _showForm = false;
  CodLocation? _formInitialLocation;
  double? _pickedLatitude;
  double? _pickedLongitude;
  bool _isSubmittingForm = false;

  @override
  void initState() {
    super.initState();
    _apiClient = widget.apiClient ?? CodApiClient();
    _filterController.addListener(() {
      setState(() {
        _filterQuery = _filterController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAuthFromContext();
  }

  void _syncAuthFromContext() {
    String nextToken = widget.token ?? '';
    int? nextUserId = widget.currentUserId;
    bool nextIsStaff = widget.isStaff;

    try {
      final authState = Provider.of<AuthState>(context, listen: false);
      if (nextToken.isEmpty && authState.token != null) {
        nextToken = authState.token!;
      }

      final profile = authState.cachedProfile;
      if (profile != null) {
        try {
          final dynamic dynProfile = profile;
          if (nextUserId == null) {
            final dynamic rawId = dynProfile.id;
            if (rawId is int) {
              nextUserId = rawId;
            } else if (rawId != null) {
              nextUserId = int.tryParse(rawId.toString());
            }
          }
          if (!widget.isStaff) {
            final dynamic rawStaff = dynProfile.isStaff;
            if (rawStaff is bool && rawStaff) {
              nextIsStaff = true;
            }
          }
        } on NoSuchMethodError {
          // Abaikan jika field id/isStaff tidak ada pada profil.
        }
      }
    } on ProviderNotFoundException {
      // Aman jika CodScreen dipakai tanpa Provider.
    }

    final tokenChanged = nextToken != _activeToken;
    _activeToken = nextToken;
    _resolvedUserId = nextUserId;
    _resolvedIsStaff = nextIsStaff;

    if (tokenChanged && _activeToken.isEmpty && _hasInitialLoadTriggered) {
      // Pengguna keluar: buang data sesi sebelumnya.
      _locations = const [];
      _locationsError = null;
      _selectedLocation = null;
      _placePage = null;
      _places = const [];
      _placesError = null;
      _showForm = false;
      _formInitialLocation = null;
      _pickedLatitude = null;
      _pickedLongitude = null;
    }

    if (!_hasInitialLoadTriggered || tokenChanged) {
      _hasInitialLoadTriggered = true;
      if (_activeToken.isNotEmpty || widget.allowUnauthenticatedTest) {
        _loadLocations();
      }
    }
  }

  @override
  void dispose() {
    _filterController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  bool _canModifyLocation(CodLocation location) {
    if (widget.allowUnauthenticatedTest && _activeToken.isEmpty) return true;
    if (_resolvedIsStaff) return true;
    final userId = _resolvedUserId;
    if (userId == null || location.createdBy == null) return false;
    return location.createdBy == userId;
  }

  /// Pesan galat siap tampil. Galat login tidak menampilkan kode status mentah.
  String _describeError(CodApiException e) => e.loginRequired
      ? 'Sesi login tidak valid atau sudah berakhir. Silakan masuk kembali.'
      : '${e.message} (status: ${e.statusCode})';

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

  void _scrollToForm() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _formSectionKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _loadLocations() async {
    setState(() {
      _isLoadingLocations = true;
      _locationsError = null;
    });

    try {
      final items = await _apiClient.fetchLocations(token: _activeToken);
      if (!mounted) return;
      setState(() {
        _locations = items;
        if (_selectedLocation != null) {
          final stillExists = items.where((e) => e.id == _selectedLocation!.id);
          _selectedLocation = stillExists.isNotEmpty ? stillExists.first : null;
        }
      });
    } on CodApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _locationsError = _describeError(e);
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingLocations = false;
        });
      }
    }
  }

  Future<void> _handleSearchPlaces(PlaceSearchQuery query) async {
    setState(() {
      _isSearchingPlaces = true;
      _placesError = null;
      _lastKind = query.kind;
      _lastRadiusMeters = query.radiusMeters;
      _lastKeyword = query.keyword;
    });

    final centerLat =
        _pickedLatitude ??
        _selectedLocation?.latitude ??
        widget.initialCenterLatitude;
    final centerLon =
        _pickedLongitude ??
        _selectedLocation?.longitude ??
        widget.initialCenterLongitude;

    try {
      final page = await _apiClient.searchPlaces(
        token: _activeToken,
        keyword: query.keyword,
        kind: query.kind,
        latitude: centerLat,
        longitude: centerLon,
        radius: query.radiusMeters,
        page: 1,
      );
      if (!mounted) return;
      setState(() {
        _placePage = page;
        _places = page.results;
      });
    } on CodApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _placesError = _describeError(e);
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSearchingPlaces = false;
        });
      }
    }
  }

  Future<void> _handleLoadMorePlaces() async {
    final nextUrl = _placePage?.next;
    if (nextUrl == null || nextUrl.isEmpty || _isLoadingMorePlaces) {
      return;
    }

    setState(() {
      _isLoadingMorePlaces = true;
      _placesError = null;
    });

    try {
      final page = await _apiClient.fetchPlacesByUrl(
        token: _activeToken,
        pageUrl: nextUrl,
      );
      if (!mounted) return;
      setState(() {
        _placePage = page;
        _places = [..._places, ...page.results];
      });
    } on CodApiException catch (e) {
      if (!mounted) return;
      _showSnackBar(_describeError(e), isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingMorePlaces = false;
        });
      }
    }
  }

  void _openCreateForm({CodLocation? draft}) {
    setState(() {
      _showForm = true;
      _formInitialLocation = draft;
      _pickedLatitude = draft?.latitude;
      _pickedLongitude = draft?.longitude;
    });
    _scrollToForm();
  }

  void _openEditForm(CodLocation location) {
    setState(() {
      _selectedLocation = location;
      _showForm = true;
      _formInitialLocation = location;
      _pickedLatitude = location.latitude;
      _pickedLongitude = location.longitude;
    });
    _scrollToForm();
  }

  void _closeForm() {
    setState(() {
      _showForm = false;
      _formInitialLocation = null;
    });
  }

  void _handlePickCoordinate(double lat, double lon) {
    setState(() {
      _pickedLatitude = lat;
      _pickedLongitude = lon;
      if (!_showForm) {
        _showForm = true;
      }
    });
  }

  void _handleSelectLocation(CodLocation location) {
    setState(() {
      _selectedLocation = location;
      _pickedLatitude = location.latitude;
      _pickedLongitude = location.longitude;
    });
  }

  void _handleSelectPlace(Place place) {
    setState(() {
      _pickedLatitude = place.latitude;
      _pickedLongitude = place.longitude;
    });
  }

  void _handleUsePlaceAsDraft(Place place) {
    _openCreateForm(draft: place.toCodLocation());
  }

  Future<void> _handleSubmitForm(CodLocation draft) async {
    setState(() {
      _isSubmittingForm = true;
    });

    final isEditing = draft.id.isNotEmpty;

    try {
      final saved = isEditing
          ? await _apiClient.updateLocation(
              token: _activeToken,
              locationId: draft.id,
              location: draft,
            )
          : await _apiClient.createLocation(
              token: _activeToken,
              location: draft,
            );

      if (!mounted) return;
      setState(() {
        _showForm = false;
        _formInitialLocation = null;
        _selectedLocation = saved;
        _pickedLatitude = saved.latitude;
        _pickedLongitude = saved.longitude;
      });
      await _loadLocations();
      _showSnackBar(
        isEditing
            ? 'Lokasi COD berhasil diperbarui.'
            : 'Lokasi COD berhasil ditambahkan.',
      );
    } on CodApiException catch (e) {
      if (!mounted) return;
      _showSnackBar(_describeError(e), isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isSubmittingForm = false;
        });
      }
    }
  }

  Future<void> _handleDeleteLocation(CodLocation location) async {
    if (location.id.isEmpty || _deletingLocationId != null) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Lokasi COD'),
        content: Text(
          'Yakin ingin menghapus "${location.name}"? Tindakan ini tidak dapat dibatalkan.',
        ),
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

    if (confirmed != true || !mounted) return;

    setState(() {
      _deletingLocationId = location.id;
    });

    try {
      await _apiClient.deleteLocation(
        token: _activeToken,
        locationId: location.id,
      );
      if (!mounted) return;
      setState(() {
        if (_selectedLocation?.id == location.id) {
          _selectedLocation = null;
        }
        if (_formInitialLocation?.id == location.id) {
          _showForm = false;
          _formInitialLocation = null;
        }
      });
      await _loadLocations();
      _showSnackBar('Lokasi COD berhasil dihapus.');
    } on CodApiException catch (e) {
      if (!mounted) return;
      final msg = e.statusCode == 409
          ? 'Lokasi masih digunakan dalam jadwal COD sehingga tidak bisa dihapus.'
          : _describeError(e);
      _showSnackBar(msg, isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _deletingLocationId = null;
        });
      }
    }
  }

  List<CodLocation> get _filteredLocations {
    if (_filterQuery.isEmpty) return _locations;
    return _locations.where((loc) {
      final inName = loc.name.toLowerCase().contains(_filterQuery);
      final inAddress = loc.addressLabel.toLowerCase().contains(_filterQuery);
      final inNotes = loc.notes.toLowerCase().contains(_filterQuery);
      return inName || inAddress || inNotes;
    }).toList();
  }

  /// Judul halaman. Tombol ditaruh di bawah judul (dalam [Wrap]) agar tidak
  /// overflow pada layar sempit (320 px).
  Widget _buildHeader(ThemeData theme, bool canInteract) {
    final colorScheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Peta Lokasi COD',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Temukan titik pertemuan yang nyaman untuk pengambilan '
          'dan pengembalian barang komunitas.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        if (canInteract) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: () => _openCreateForm(),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Tambah Lokasi'),
              ),
              IconButton(
                onPressed: _isLoadingLocations ? null : _loadLocations,
                tooltip: 'Muat ulang lokasi',
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
        ],
      ],
    );
  }

  /// Ajakan masuk untuk tamu.
  Widget _buildLoginPrompt(ThemeData theme) {
    final colorScheme = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.lock_outline, color: colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Masuk untuk melanjutkan',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Lokasi COD hanya dapat dilihat dan dikelola setelah masuk '
              'ke akun ShareSpace.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            if (widget.onLoginRequested != null) ...[
              const SizedBox(height: 12),
              FilledButton(
                onPressed: widget.onLoginRequested,
                child: const Text('Masuk'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Provider.of<AuthState?>(context);

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final filtered = _filteredLocations;
    final canInteract =
        _activeToken.isNotEmpty || widget.allowUnauthenticatedTest;

    // Tamu: hanya ajakan masuk, tanpa memanggil API sama sekali.
    if (!canInteract) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.showHeaderActionBar) ...[
            _buildHeader(theme, false),
            const SizedBox(height: 14),
          ],
          _buildLoginPrompt(theme),
        ],
      );
    }

    return RefreshIndicator(
      onRefresh: _loadLocations,
      child: ListView(
        controller: _scrollController,
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.showHeaderActionBar) ...[
            _buildHeader(theme, canInteract),
            const SizedBox(height: 14),
          ],

          // 1. Panel pencarian rekomendasi tempat (/api/cod/places/)
          PlaceSearchPanel(
            initialKind: _lastKind,
            initialRadiusMeters: _lastRadiusMeters,
            initialKeyword: _lastKeyword,
            isSearching: _isSearchingPlaces,
            onSearch: _handleSearchPlaces,
          ),

          if (_placesError != null) ...[
            const SizedBox(height: 10),
            Text(_placesError!, style: TextStyle(color: colorScheme.error)),
          ],

          if (_places.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Hasil Rekomendasi Tempat (${_placePage?.count ?? _places.length})',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            for (final place in _places)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(Icons.place_outlined),
                  title: Text(place.name),
                  subtitle: Text(
                    [
                      place.kindLabel,
                      place.addressLabel,
                      if (place.distanceLabel != null) place.distanceLabel!,
                    ].join(' • '),
                  ),
                  trailing: TextButton(
                    onPressed: canInteract
                        ? () => _handleUsePlaceAsDraft(place)
                        : null,
                    child: const Text('Pilih Lokasi'),
                  ),
                  onTap: () => _handleSelectPlace(place),
                ),
              ),
            if (_placePage?.hasNext == true)
              Align(
                alignment: Alignment.center,
                child: OutlinedButton(
                  onPressed: _isLoadingMorePlaces
                      ? null
                      : _handleLoadMorePlaces,
                  child: Text(
                    _isLoadingMorePlaces ? 'Memuat...' : 'Muat Lebih Banyak',
                  ),
                ),
              ),
          ],

          const SizedBox(height: 16),

          // 2. Peta titik COD
          CodMap(
            locations: _locations,
            places: _places,
            selectedLocation: _selectedLocation,
            pickedLatitude: _pickedLatitude,
            pickedLongitude: _pickedLongitude,
            centerLatitude: widget.initialCenterLatitude,
            centerLongitude: widget.initialCenterLongitude,
            allowPickPoint: canInteract,
            onPickCoordinate: _handlePickCoordinate,
            onSelectLocation: _handleSelectLocation,
            onSelectPlace: _handleSelectPlace,
          ),

          const SizedBox(height: 16),

          // 3. Daftar lokasi COD tersimpan + filter nama/alamat
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Daftar Lokasi COD (${filtered.length})',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _filterController,
                    decoration: InputDecoration(
                      hintText: 'Cari nama atau alamat lokasi...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _filterQuery.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () => _filterController.clear(),
                              icon: const Icon(Icons.clear),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_isLoadingLocations && _locations.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_locationsError != null && _locations.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Column(
                        children: [
                          Text(
                            _locationsError!,
                            style: TextStyle(color: colorScheme.error),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton(
                            onPressed: _loadLocations,
                            child: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    )
                  else if (filtered.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        _filterQuery.isEmpty
                            ? 'Belum ada lokasi COD tersimpan.'
                            : 'Tidak ada lokasi yang cocok dengan pencarian.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  else
                    for (final loc in filtered) ...[
                      LocationCard(
                        location: loc,
                        isSelected: _selectedLocation?.id == loc.id,
                        canModify: _canModifyLocation(loc),
                        isDeleting: _deletingLocationId == loc.id,
                        onView: () => _handleSelectLocation(loc),
                        onEdit: () => _openEditForm(loc),
                        onDelete: () => _handleDeleteLocation(loc),
                      ),
                      const SizedBox(height: 10),
                    ],
                ],
              ),
            ),
          ),

          // 4. Form tambah / ubah lokasi COD
          if (_showForm && canInteract) ...[
            const SizedBox(height: 16),
            KeyedSubtree(
              key: _formSectionKey,
              child: LocationForm(
                initialLocation: _formInitialLocation,
                pickedLatitude: _pickedLatitude,
                pickedLongitude: _pickedLongitude,
                isSubmitting: _isSubmittingForm,
                onSubmit: _handleSubmitForm,
                onCancel: _closeForm,
                onCoordinatesChanged: (lat, lon) {
                  setState(() {
                    _pickedLatitude = lat;
                    _pickedLongitude = lon;
                  });
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}
