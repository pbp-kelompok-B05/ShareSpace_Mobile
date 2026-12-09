/// Model data Modul 5 (Review, Reputasi & Laporan) sesuai serializer DRF
/// di `review/serializers.py` (Django).
library;

DateTime? _parseDate(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

String _string(Object? value) => value?.toString() ?? '';

int _int(Object? value) => value is num ? value.toInt() : 0;

/// Satu halaman hasil `PageNumberPagination` DRF.
class Paginated<T> {
  const Paginated({
    required this.count,
    required this.hasNext,
    required this.results,
  });

  factory Paginated.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) parse,
  ) {
    final rows = json['results'];
    return Paginated(
      count: _int(json['count']),
      hasNext: json['next'] != null,
      results: rows is List
          ? rows.whereType<Map<String, dynamic>>().map(parse).toList()
          : <T>[],
    );
  }

  final int count;
  final bool hasNext;
  final List<T> results;
}

class TrustLevel {
  const TrustLevel({required this.key, required this.label});

  factory TrustLevel.fromJson(Map<String, dynamic> json) =>
      TrustLevel(key: _string(json['key']), label: _string(json['label']));

  final String key;
  final String label;
}

class StarCount {
  const StarCount({
    required this.stars,
    required this.count,
    required this.percent,
  });

  factory StarCount.fromJson(Map<String, dynamic> json) => StarCount(
    stars: _int(json['stars']),
    count: _int(json['count']),
    percent: _int(json['percent']),
  );

  final int stars;
  final int count;
  final int percent;
}

/// Ringkasan reputasi dan Trust Score seorang pengguna.
class Reputation {
  const Reputation({
    required this.username,
    required this.averageRating,
    required this.reviewCount,
    required this.completedCount,
    required this.score,
    required this.level,
    required this.distribution,
  });

  factory Reputation.fromJson(Map<String, dynamic> json) {
    final distribution = json['distribution'];
    final level = json['level'];
    return Reputation(
      username: _string(json['username']),
      averageRating: (json['average_rating'] as num?)?.toDouble(),
      reviewCount: _int(json['review_count']),
      completedCount: _int(json['completed_count']),
      score: (json['score'] as num?)?.toInt(),
      level: level is Map<String, dynamic>
          ? TrustLevel.fromJson(level)
          : const TrustLevel(key: '', label: '-'),
      distribution: distribution is List
          ? distribution
                .whereType<Map<String, dynamic>>()
                .map(StarCount.fromJson)
                .toList()
          : const [],
    );
  }

  final String username;

  /// `null` jika belum ada ulasan.
  final double? averageRating;
  final int reviewCount;
  final int completedCount;

  /// Trust Score 0–100; `null` jika data belum cukup.
  final int? score;
  final TrustLevel level;
  final List<StarCount> distribution;
}

/// Ulasan publik yang diterima seorang pengguna.
class ReceivedReview {
  const ReceivedReview({
    required this.id,
    required this.reviewer,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  factory ReceivedReview.fromJson(Map<String, dynamic> json) => ReceivedReview(
    id: _string(json['id']),
    reviewer: _string(json['reviewer']),
    rating: _int(json['rating']),
    comment: _string(json['comment']),
    createdAt: _parseDate(json['created_at']),
  );

  final String id;
  final String reviewer;
  final int rating;
  final String comment;
  final DateTime? createdAt;
}

enum ReviewTab {
  written('written', 'Kutulis'),
  received('received', 'Kuterima');

  const ReviewTab(this.value, this.label);

  final String value;
  final String label;
}

/// Ulasan yang ditulis atau diterima pengguna yang sedang login.
class MyReview {
  const MyReview({
    required this.id,
    required this.loanId,
    required this.itemName,
    required this.reviewer,
    required this.reviewee,
    required this.reviewerRole,
    required this.rating,
    required this.comment,
    required this.isHidden,
    required this.canEdit,
    required this.createdAt,
  });

  factory MyReview.fromJson(Map<String, dynamic> json) => MyReview(
    id: _string(json['id']),
    loanId: _string(json['loan_id']),
    itemName: _string(json['item_name']),
    reviewer: _string(json['reviewer']),
    reviewee: _string(json['reviewee']),
    reviewerRole: _string(json['reviewer_role']),
    rating: _int(json['rating']),
    comment: _string(json['comment']),
    isHidden: json['is_hidden'] == true,
    canEdit: json['can_edit'] == true,
    createdAt: _parseDate(json['created_at']),
  );

  final String id;
  final String loanId;
  final String itemName;
  final String reviewer;
  final String reviewee;
  final String reviewerRole;
  final int rating;
  final String comment;
  final bool isHidden;
  final bool canEdit;
  final DateTime? createdAt;
}

/// Transaksi selesai yang belum diulas pengguna.
class PendingReview {
  const PendingReview({
    required this.loanId,
    required this.itemName,
    required this.counterpart,
    required this.role,
  });

  factory PendingReview.fromJson(Map<String, dynamic> json) => PendingReview(
    loanId: _string(json['loan_id']),
    itemName: _string(json['item_name']),
    counterpart: _string(json['counterpart']),
    role: _string(json['role']),
  );

  final String loanId;
  final String itemName;

  /// Username pihak lain yang akan dinilai.
  final String counterpart;
  final String role;

  bool get isBorrower => role == 'borrower';
}

enum ReportTargetType {
  item('item', 'Barang', 'ID barang'),
  user('user', 'Pengguna', 'Username'),
  loan('loan', 'Transaksi', 'ID transaksi');

  const ReportTargetType(this.value, this.label, this.idLabel);

  final String value;
  final String label;

  /// Label kolom identitas target pada formulir laporan.
  final String idLabel;

  static ReportTargetType fromValue(String value) =>
      values.firstWhere((type) => type.value == value, orElse: () => user);
}

class Report {
  const Report({
    required this.id,
    required this.targetType,
    required this.targetId,
    required this.targetLabel,
    required this.reason,
    required this.reasonLabel,
    required this.description,
    required this.status,
    required this.statusLabel,
    required this.adminNote,
    required this.canEdit,
    required this.createdAt,
  });

  factory Report.fromJson(Map<String, dynamic> json) => Report(
    id: _string(json['id']),
    targetType: ReportTargetType.fromValue(_string(json['target_type'])),
    targetId: _string(json['target_id']),
    targetLabel: _string(json['target_label']),
    reason: _string(json['reason']),
    reasonLabel: _string(json['reason_label']),
    description: _string(json['description']),
    status: _string(json['status']),
    statusLabel: _string(json['status_label']),
    adminNote: _string(json['admin_note']),
    canEdit: json['can_edit'] == true,
    createdAt: _parseDate(json['created_at']),
  );

  final String id;
  final ReportTargetType targetType;
  final String targetId;
  final String targetLabel;
  final String reason;
  final String reasonLabel;
  final String description;
  final String status;
  final String statusLabel;
  final String adminNote;
  final bool canEdit;
  final DateTime? createdAt;
}

class ChoiceOption {
  const ChoiceOption({required this.value, required this.label});

  factory ChoiceOption.fromJson(Map<String, dynamic> json) => ChoiceOption(
    value: _string(json['value']),
    label: _string(json['label']),
  );

  final String value;
  final String label;
}

/// Pilihan alasan dan status laporan dari server.
class ReportChoices {
  const ReportChoices({required this.reasons, required this.statuses});

  factory ReportChoices.fromJson(Map<String, dynamic> json) {
    List<ChoiceOption> parse(Object? rows) => rows is List
        ? rows
              .whereType<Map<String, dynamic>>()
              .map(ChoiceOption.fromJson)
              .toList()
        : const [];
    return ReportChoices(
      reasons: parse(json['reasons']),
      statuses: parse(json['statuses']),
    );
  }

  final List<ChoiceOption> reasons;
  final List<ChoiceOption> statuses;
}
