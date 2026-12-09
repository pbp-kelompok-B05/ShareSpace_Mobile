/// Ringkasan reputasi & Trust Score dari endpoint profil DRF (Modul 1).
class ReputationSummary {
  const ReputationSummary({
    required this.trustScore,
    required this.trustLevel,
    required this.trustDescription,
    required this.averageRating,
    required this.reviewsCount,
    required this.completedLoansCount,
    required this.borrowedLoansCount,
    required this.ownedItemsCount,
  });

  /// Null jika pengguna belum memiliki cukup riwayat transaksi (selaras dengan web).
  final int? trustScore;
  final String trustLevel;
  final String trustDescription;
  final double? averageRating;
  final int reviewsCount;
  final int completedLoansCount;
  final int borrowedLoansCount;
  final int ownedItemsCount;

  factory ReputationSummary.fromJson(Map<String, dynamic> json) {
    final rawScore = json['trust_score'];
    final rawRating = json['average_rating'];
    return ReputationSummary(
      trustScore: rawScore is num ? rawScore.toInt() : null,
      trustLevel: (json['trust_level'] as String?) ?? 'Pengguna baru',
      trustDescription: (json['trust_description'] as String?) ?? '',
      averageRating: rawRating is num ? rawRating.toDouble() : null,
      reviewsCount: (json['reviews_count'] as num?)?.toInt() ?? 0,
      completedLoansCount:
          (json['completed_loans_count'] as num?)?.toInt() ?? 0,
      borrowedLoansCount: (json['borrowed_loans_count'] as num?)?.toInt() ?? 0,
      ownedItemsCount: (json['owned_items_count'] as num?)?.toInt() ?? 0,
    );
  }

  static const ReputationSummary empty = ReputationSummary(
    trustScore: null,
    trustLevel: 'Pengguna baru',
    trustDescription:
        'Belum cukup riwayat transaksi untuk menghitung Trust Score.',
    averageRating: null,
    reviewsCount: 0,
    completedLoansCount: 0,
    borrowedLoansCount: 0,
    ownedItemsCount: 0,
  );
}

/// Model profil lengkap milik pengguna yang sedang login (`GET/PATCH /profiles/me/`).
class UserProfile {
  const UserProfile({
    required this.id,
    required this.username,
    required this.email,
    required this.fullName,
    required this.npm,
    required this.phoneNumber,
    required this.address,
    required this.profilePictureUrl,
    required this.authProvider,
    required this.authProviderDisplay,
    required this.isVerified,
    required this.reputation,
    this.dateJoined,
    this.lastLogin,
  });

  final int id;
  final String username;
  final String email;
  final String fullName;
  final String npm;
  final String phoneNumber;
  final String address;
  final String profilePictureUrl;
  final String authProvider;
  final String authProviderDisplay;
  final bool isVerified;
  final ReputationSummary reputation;
  final DateTime? dateJoined;
  final DateTime? lastLogin;

  /// Nama tampilan utama: fallback ke username jika nama lengkap belum diisi.
  String get displayName => fullName.trim().isNotEmpty ? fullName : username;

  bool get isSsoUi => authProvider == 'sso_ui';

  bool get isExternalAuth =>
      authProvider == 'sso_ui' || authProvider == 'google';

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final rawRep = json['reputation'];
    final rawJoined = json['date_joined'];
    final rawLastLogin = json['last_login'];
    return UserProfile(
      id: (json['id'] as num?)?.toInt() ?? 0,
      username: (json['username'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      fullName: (json['full_name'] as String?) ?? '',
      npm: (json['npm'] as String?) ?? '',
      phoneNumber: (json['phone_number'] as String?) ?? '',
      address: (json['address'] as String?) ?? '',
      profilePictureUrl: (json['profile_picture_url'] as String?) ?? '',
      authProvider: (json['auth_provider'] as String?) ?? 'local',
      authProviderDisplay:
          (json['auth_provider_display'] as String?) ?? 'Lokal',
      isVerified: (json['is_verified'] as bool?) ?? false,
      reputation: rawRep is Map<String, dynamic>
          ? ReputationSummary.fromJson(rawRep)
          : ReputationSummary.empty,
      dateJoined: rawJoined is String ? DateTime.tryParse(rawJoined) : null,
      lastLogin: rawLastLogin is String
          ? DateTime.tryParse(rawLastLogin)
          : null,
    );
  }
}

/// Model profil publik pengguna (`GET /profiles/` dan `GET /profiles/<username>/`).
class PublicUserProfile {
  const PublicUserProfile({
    required this.id,
    required this.username,
    required this.fullName,
    required this.profilePictureUrl,
    required this.authProvider,
    required this.authProviderDisplay,
    required this.isVerified,
    this.reputation,
    this.dateJoined,
  });

  final int id;
  final String username;
  final String fullName;
  final String profilePictureUrl;
  final String authProvider;
  final String authProviderDisplay;
  final bool isVerified;
  final ReputationSummary? reputation;
  final DateTime? dateJoined;

  String get displayName => fullName.trim().isNotEmpty ? fullName : username;

  bool get isExternalAuth =>
      authProvider == 'sso_ui' || authProvider == 'google';

  factory PublicUserProfile.fromJson(Map<String, dynamic> json) {
    final rawRep = json['reputation'];
    final rawJoined = json['date_joined'];
    return PublicUserProfile(
      id: (json['id'] as num?)?.toInt() ?? 0,
      username: (json['username'] as String?) ?? '',
      fullName: (json['full_name'] as String?) ?? '',
      profilePictureUrl: (json['profile_picture_url'] as String?) ?? '',
      authProvider: (json['auth_provider'] as String?) ?? 'local',
      authProviderDisplay:
          (json['auth_provider_display'] as String?) ?? 'Lokal',
      isVerified: (json['is_verified'] as bool?) ?? false,
      reputation: rawRep is Map<String, dynamic>
          ? ReputationSummary.fromJson(rawRep)
          : null,
      dateJoined: rawJoined is String ? DateTime.tryParse(rawJoined) : null,
    );
  }
}
