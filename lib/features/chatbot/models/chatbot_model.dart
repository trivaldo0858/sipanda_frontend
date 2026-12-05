class ChatbotBootstrap {
  final int? conversationId;
  final String? conversationTitle;
  final List<ChatMessage> messages;
  final ChatContact contact;
  final String? childName;
  final List<String> quickQuestions;

  ChatbotBootstrap({
    this.conversationId,
    this.conversationTitle,
    required this.messages,
    required this.contact,
    this.childName,
    required this.quickQuestions,
  });

  factory ChatbotBootstrap.fromJson(Map<String, dynamic> json) {
    final conversation = _asMap(json['percakapan']);
    return ChatbotBootstrap(
      conversationId: _asInt(conversation['id']),
      conversationTitle: conversation['judul'] as String?,
      messages: _asList(
        json['messages'],
      ).map((item) => ChatMessage.fromJson(_asMap(item))).toList(),
      contact: ChatContact.fromJson(_asMap(json['contact_bidan'])),
      childName: _asMap(json['anak'])['nama'] as String?,
      quickQuestions: _asList(
        json['quick_questions'],
      ).map((item) => item.toString()).toList(),
    );
  }
}

class ChatbotParentInfo {
  final String? motherName;
  final String? fatherName;

  const ChatbotParentInfo({this.motherName, this.fatherName});

  factory ChatbotParentInfo.fromJson(Map<String, dynamic> json) {
    final orangTua = _asMap(json['orang_tua']);
    return ChatbotParentInfo(
      motherName: _cleanName(json['nama_ibu'] ?? orangTua['nama_ibu']),
      fatherName: _cleanName(json['nama_ayah'] ?? orangTua['nama_ayah']),
    );
  }
}

class ChatbotSendResult {
  final ChatMessage? message;
  final ChatContact? contact;

  ChatbotSendResult({this.message, this.contact});

  factory ChatbotSendResult.fromJson(Map<String, dynamic> json) =>
      ChatbotSendResult(
        message: json['message'] is Map
            ? ChatMessage.fromJson(_asMap(json['message']))
            : null,
        contact: json['contact_bidan'] is Map
            ? ChatContact.fromJson(_asMap(json['contact_bidan']))
            : null,
      );
}

class ChatbotPollResult {
  final List<ChatMessage> messages;
  final ChatContact? activeConsultation;
  final bool hasUnread;

  ChatbotPollResult({
    required this.messages,
    this.activeConsultation,
    required this.hasUnread,
  });

  factory ChatbotPollResult.fromJson(Map<String, dynamic> json) =>
      ChatbotPollResult(
        messages: _asList(
          json['messages'],
        ).map((item) => ChatMessage.fromJson(_asMap(item))).toList(),
        activeConsultation: json['active_consultation'] is Map
            ? ChatContact.fromConsultationJson(
                _asMap(json['active_consultation']),
              )
            : null,
        hasUnread: json['has_unread'] == true,
      );
}

class ChatContact {
  final bool visible;
  final bool active;
  final String? nextSchedule;
  final bool hasActiveConsultation;
  final String? activeStatus;

  const ChatContact({
    this.visible = true,
    this.active = false,
    this.nextSchedule,
    this.hasActiveConsultation = false,
    this.activeStatus,
  });

  factory ChatContact.fromJson(Map<String, dynamic> json) => ChatContact(
    visible: json['visible'] != false,
    active: json['active'] == true,
    nextSchedule: json['next_schedule'] as String?,
    hasActiveConsultation: json['has_active_consultation'] == true,
    activeStatus: json['active_status'] as String?,
  );

  factory ChatContact.fromConsultationJson(Map<String, dynamic> json) =>
      ChatContact(
        visible: true,
        active: false,
        hasActiveConsultation: true,
        activeStatus: json['status'] as String?,
      );
}

class ChatMessage {
  final int id;
  final String sender;
  final String? content;
  final List<ChatSource> sources;
  final String type;
  final DateTime? createdAt;
  final List<ChatAttachment> attachments;
  final bool optimistic;

  ChatMessage({
    required this.id,
    required this.sender,
    this.content,
    required this.sources,
    required this.type,
    this.createdAt,
    required this.attachments,
    this.optimistic = false,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
    id: _asInt(json['id']) ?? 0,
    sender: json['pengirim'] as String? ?? 'sistem',
    content: json['isi'] as String?,
    sources: _asList(json['sumber']).map(ChatSource.fromJson).toList(),
    type: json['tipe_pesan'] as String? ?? 'text',
    createdAt: _asDateTime(json['created_at']),
    attachments: _asList(
      json['lampiran'],
    ).map(ChatAttachment.fromJson).toList(),
  );
}

class ChatSource {
  final String title;
  final String institution;
  final String? publicationDate;
  final String? url;

  ChatSource({
    required this.title,
    required this.institution,
    this.publicationDate,
    this.url,
  });

  factory ChatSource.fromJson(dynamic value) {
    final json = _asMap(value);
    return ChatSource(
      title: json['judul'] as String? ?? '',
      institution: json['institusi'] as String? ?? '',
      publicationDate: json['tanggal_publikasi'] as String?,
      url: json['url'] as String?,
    );
  }
}

class ChatAttachment {
  final int id;
  final String fileName;
  final String mimeType;
  final String url;

  ChatAttachment({
    required this.id,
    required this.fileName,
    required this.mimeType,
    required this.url,
  });

  factory ChatAttachment.fromJson(dynamic value) {
    final json = _asMap(value);
    return ChatAttachment(
      id: _asInt(json['id']) ?? 0,
      fileName: json['nama_asli'] as String? ?? 'Lampiran',
      mimeType: json['mime_type'] as String? ?? 'image/jpeg',
      url: json['url'] as String? ?? '',
    );
  }
}

Map<String, dynamic> _asMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, item) => MapEntry(key.toString(), item));
  }
  return <String, dynamic>{};
}

List<dynamic> _asList(dynamic value) => value is List ? value : const [];

int? _asInt(dynamic value) => value is num ? value.toInt() : null;

DateTime? _asDateTime(dynamic value) {
  if (value is! String || value.isEmpty) return null;
  return DateTime.tryParse(value);
}

String? _cleanName(dynamic value) {
  if (value is! String) return null;
  final name = value.trim();
  return name.isEmpty ? null : name;
}
