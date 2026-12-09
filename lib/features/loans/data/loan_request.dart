class LoanRequest {
  const LoanRequest({
    required this.id,
    required this.itemId,
    required this.itemName,
    required this.imageUrl,
    required this.ownerId,
    required this.ownerName,
    required this.borrowerId,
    required this.borrowerName,
    required this.startDate,
    required this.dueDate,
    required this.notes,
    required this.status,
    required this.statusLabel,
    required this.returnRequestedAt,
    required this.returnRequested,
    required this.contactUrl,
    required this.availableActions,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final int itemId;
  final String itemName;
  final String imageUrl;
  final int ownerId;
  final String ownerName;
  final int borrowerId;
  final String borrowerName;
  final DateTime startDate;
  final DateTime dueDate;
  final String notes;
  final String status;
  final String statusLabel;
  final DateTime? returnRequestedAt;
  final bool returnRequested;
  final String? contactUrl;
  final List<String> availableActions;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory LoanRequest.fromJson(Map<String, dynamic> json) {
    final returnRequestedAt = json['return_requested_at'] as String?;

    return LoanRequest(
      id: json['id'] as String,
      itemId: json['item'] as int,
      itemName: json['item_name'] as String,
      imageUrl: json['image_url'] as String,
      ownerId: json['owner'] as int,
      ownerName: json['owner_name'] as String,
      borrowerId: json['borrower'] as int,
      borrowerName: json['borrower_name'] as String,
      startDate: DateTime.parse(json['start_date'] as String),
      dueDate: DateTime.parse(json['due_date'] as String),
      notes: json['notes'] as String,
      status: json['status'] as String,
      statusLabel: json['status_label'] as String,
      returnRequestedAt: returnRequestedAt == null
          ? null
          : DateTime.parse(returnRequestedAt),
      returnRequested: json['return_requested'] as bool,
      contactUrl: json['contact_url'] as String?,
      availableActions: List<String>.from(json['available_actions'] as List),
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }
}
