class SupportThread {
  final int id;
  final String subject;
  final String threadType;
  final String status;
  final int? relatedRequestId;
  final String? lastMessage;
  final String createdAt;
  final String? updatedAt;

  const SupportThread({
    required this.id,
    required this.subject,
    required this.threadType,
    required this.status,
    this.relatedRequestId,
    this.lastMessage,
    required this.createdAt,
    this.updatedAt,
  });

  factory SupportThread.fromJson(Map<String, dynamic> json) {
    return SupportThread(
      id: json['id'] ?? 0,
      subject: json['subject'] ?? '',
      threadType: json['thread_type'] ?? json['type'] ?? 'GENERAL',
      status: json['status'] ?? 'OPEN',
      relatedRequestId: json['related_request_id'] ?? json['request_id'],
      lastMessage: json['last_message'] ?? json['preview'],
      createdAt: json['created_at'] ?? '',
      updatedAt: json['updated_at'],
    );
  }

  bool get isOpen => status.toUpperCase() == 'OPEN';
}

class SupportMessage {
  final int id;
  final String content;
  final String senderType;
  final String createdAt;

  const SupportMessage({
    required this.id,
    required this.content,
    required this.senderType,
    required this.createdAt,
  });

  factory SupportMessage.fromJson(Map<String, dynamic> json) {
    return SupportMessage(
      id: json['id'] ?? 0,
      content: json['content'] ?? json['message'] ?? '',
      senderType: json['sender_type'] ?? json['sender'] ?? 'USER',
      createdAt: json['created_at'] ?? '',
    );
  }

  bool get isFromUser => senderType.toUpperCase() == 'USER' || senderType.toUpperCase() == 'DRIVER';
}
