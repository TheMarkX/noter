class RecoveryDraft {
  final String fileName;
  final String content;
  final DateTime savedAt;

  const RecoveryDraft({
    required this.fileName,
    required this.content,
    required this.savedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'fileName': fileName,
      'content': content,
      'savedAt': savedAt.toIso8601String(),
    };
  }

  factory RecoveryDraft.fromJson(Map<String, dynamic> json) {
    return RecoveryDraft(
      fileName: json['fileName'] as String,
      content: json['content'] as String,
      savedAt: DateTime.parse(json['savedAt'] as String),
    );
  }
}
