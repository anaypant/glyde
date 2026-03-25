/// ACS-recommended tasks for the realtor.
///
/// Tasks appear when ACS is not certain enough to auto-execute an action
/// (per safe mode). They are suggestions for the realtor to review and
/// optionally act on in their CRM.
///
/// General task type with specific subtypes for contacts, emails/texts, etc.
enum TaskType {
  /// Task related to a contact (e.g. review, merge, update)
  contact,

  /// Task related to sending or following up on an email
  email,

  /// Task related to sending or following up on a text/SMS
  text,

  /// Task related to scheduling or completing a follow-up
  followUp,

  /// Task related to lead qualification or scoring
  lead,

  /// Generic/other task type
  other,
}

/// A single ACS-recommended task for the realtor.
class Task {
  Task({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.actionLabel,
    this.entityId,
    this.entityType,
    this.reason,
    this.priority,
    this.metadata,
    this.createdAt,
  });

  final String id;
  final TaskType type;
  final String title;
  final String description;
  final String actionLabel;

  /// Optional: ID of the related entity (contact, email thread, etc.)
  final String? entityId;

  /// Optional: Type of entity (e.g. "contact", "email_thread")
  final String? entityType;

  /// Optional: Why ACS recommends this (e.g. "Low confidence", "Safe mode")
  final String? reason;

  /// Optional: 1-5, higher = more urgent
  final int? priority;

  final Map<String, dynamic>? metadata;
  final String? createdAt;

  /// Property image URLs from appointment prep (Zillow/Redfin og:image).
  List<String> get propertyImages {
    final meta = metadata;
    if (meta == null) return const [];
    final imgs = meta['property_images'];
    if (imgs is! List) return const [];
    return imgs
        .whereType<String>()
        .where((u) => u.startsWith('http://') || u.startsWith('https://'))
        .toList();
  }

  /// Icon for the task type.
  String get iconName {
    switch (type) {
      case TaskType.contact:
        return 'person';
      case TaskType.email:
        return 'mail';
      case TaskType.text:
        return 'message';
      case TaskType.followUp:
        return 'schedule';
      case TaskType.lead:
        return 'flag';
      case TaskType.other:
        return 'task_alt';
    }
  }

  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      id: json['id'] as String? ?? '',
      type: _parseTaskType(json['type'] as String?),
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      actionLabel: json['action_label'] as String? ?? 'Review',
      entityId: json['entity_id'] as String?,
      entityType: json['entity_type'] as String?,
      reason: json['reason'] as String?,
      priority: json['priority'] as int?,
      metadata: json['metadata'] as Map<String, dynamic>?,
      createdAt: json['created_at'] as String?,
    );
  }

  static TaskType _parseTaskType(String? s) {
    if (s == null) return TaskType.other;
    switch (s.toLowerCase()) {
      case 'contact':
        return TaskType.contact;
      case 'email':
        return TaskType.email;
      case 'text':
      case 'sms':
        return TaskType.text;
      case 'follow_up':
      case 'followup':
        return TaskType.followUp;
      case 'lead':
        return TaskType.lead;
      default:
        return TaskType.other;
    }
  }
}
