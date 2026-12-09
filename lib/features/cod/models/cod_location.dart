/// Satu lokasi COD dari API: GET /api/cod/locations/
///
/// Contoh respons server:
/// {
///   "id": "b84f26f4-529c-41d3-8263-a5bbaae6a644",
///   "name": "FKM Park",
///   "address": "Alamat belum tersedia",
///   "latitude": "-6.362233",      <- dikirim sebagai string (kolom desimal)
///   "longitude": "106.829469",
///   "notes": "",
///   "created_by": 10,
///   "created_at": "2026-12-07T12:48:42.516912Z",
///   "updated_at": "2026-12-07T12:48:42.517332Z"
/// }
class CodLocation {
  const CodLocation({
    this.id = '',
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    this.notes = '',
    this.createdBy,
    this.createdAt,
    this.updatedAt,
  });

  /// UUID dari server. Kosong untuk lokasi yang belum disimpan.
  final String id;
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final String notes;

  /// Diisi server dari akun yang login; tidak ikut dikirim saat POST/PUT.
  final int? createdBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Teks alamat untuk ditampilkan (sama seperti di versi web).
  String get addressLabel =>
      address.trim().isEmpty ? 'Alamat belum tersedia' : address;

  factory CodLocation.fromJson(Map<String, dynamic> json) {
    return CodLocation(
      id: (json['id'] ?? '').toString(),
      name: json['name'] as String,
      address: (json['address'] as String?) ?? '',
      latitude: _toDouble(json['latitude']),
      longitude: _toDouble(json['longitude']),
      notes: (json['notes'] as String?) ?? '',
      createdBy: json['created_by'] as int?,
      createdAt: _toDate(json['created_at']),
      updatedAt: _toDate(json['updated_at']),
    );
  }

  /// Body untuk POST/PUT. Koordinat dikirim sebagai string 6 desimal,
  /// sama dengan format yang dikembalikan server.
  Map<String, dynamic> toJson() => {
    'name': name,
    'address': address,
    'latitude': latitude.toStringAsFixed(6),
    'longitude': longitude.toStringAsFixed(6),
    'notes': notes,
  };

  /// Salinan dengan sebagian field diubah (berguna untuk form edit).
  CodLocation copyWith({
    String? name,
    String? address,
    double? latitude,
    double? longitude,
    String? notes,
  }) {
    return CodLocation(
      id: id,
      name: name ?? this.name,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      notes: notes ?? this.notes,
      createdBy: createdBy,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  /// DRF bisa mengirim angka sebagai number ATAU string.
  static double _toDouble(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.parse(value);
    throw FormatException('Koordinat bukan angka: $value');
  }

  static DateTime? _toDate(Object? value) =>
      value is String ? DateTime.tryParse(value) : null;
}
