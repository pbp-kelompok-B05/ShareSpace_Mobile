import 'cod_location.dart';

/// Satu tempat publik dari API: GET /api/cod/places/
///
/// Contoh item respons server:
/// {
///   "osm_id": "node/13857754733",
///   "name": "Warkop Contoh",
///   "address": "",
///   "kind": "cafe",
///   "latitude": -6.4087908,
///   "longitude": 106.8771142,
///   "distance_meters": null   <- terisi hanya jika server menghitung jarak
/// }
class Place {
  const Place({
    required this.osmId,
    required this.name,
    required this.address,
    required this.kind,
    required this.latitude,
    required this.longitude,
    this.distanceMeters,
  });

  final String osmId;
  final String name;
  final String address;

  /// Jenis tempat dari server, mis. "cafe", "library", "place_of_worship".
  final String kind;
  final double latitude;
  final double longitude;
  final double? distanceMeters;

  /// Teks alamat untuk ditampilkan (sama seperti di versi web).
  String get addressLabel =>
      address.trim().isEmpty ? 'Alamat belum tersedia' : address;

  /// Nama jenis dalam bahasa Indonesia untuk label di UI.
  String get kindLabel => kindLabels[kind] ?? 'Lainnya';

  /// Jarak untuk ditampilkan, mis. "350 m" atau "1,2 km". Null jika tidak ada.
  String? get distanceLabel {
    final meters = distanceMeters;
    if (meters == null) return null;
    if (meters < 1000) return '${meters.round()} m';
    return '${(meters / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';
  }

  factory Place.fromJson(Map<String, dynamic> json) {
    return Place(
      osmId: json['osm_id'] as String,
      name: json['name'] as String,
      address: (json['address'] as String?) ?? '',
      kind: (json['kind'] as String?) ?? '',
      latitude: _toDouble(json['latitude']),
      longitude: _toDouble(json['longitude']),
      distanceMeters: json['distance_meters'] == null
          ? null
          : _toDouble(json['distance_meters']),
    );
  }

  /// Dipakai tombol "Pilih Lokasi": mengubah tempat ini menjadi draf lokasi
  /// COD (belum punya id) untuk mengisi form.
  CodLocation toCodLocation() {
    return CodLocation(
      name: name,
      address: address,
      latitude: latitude,
      longitude: longitude,
    );
  }

  static const Map<String, String> kindLabels = {
    'library': 'Perpustakaan',
    'cafe': 'Kafe',
    'park': 'Taman',
    'community_centre': 'Pusat Komunitas',
    'convenience': 'Minimarket',
    'supermarket': 'Supermarket',
    'mall': 'Mall',
    'place_of_worship': 'Tempat Ibadah',
  };

  static double _toDouble(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.parse(value);
    throw FormatException('Bukan angka: $value');
  }
}

/// Respons berhalaman dari /api/cod/places/ (count, next, previous, results).
class PlacePage {
  const PlacePage({
    required this.count,
    required this.next,
    required this.previous,
    required this.results,
  });

  final int count;
  final String? next;
  final String? previous;
  final List<Place> results;

  bool get hasNext => next != null;

  factory PlacePage.fromJson(Map<String, dynamic> json) {
    return PlacePage(
      count: json['count'] as int,
      next: json['next'] as String?,
      previous: json['previous'] as String?,
      results: (json['results'] as List<dynamic>)
          .map((e) => Place.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
