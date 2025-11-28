class Note {
  final String id; // // MockAPI использует String для id
  final String title;
  final String body;
  final DateTime? createdAt;

  Note({
    required this.id,
    required this.title,
    required this.body,
    this.createdAt,
  });

  factory Note.fromJson(Map<String, dynamic> json) {
    return Note(
      // Преобразуем int в String, если приходит число
      id: json['id']?.toString() ?? '',
      title: json['title'] ?? '',
      body: json['body'] ?? '',
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'title': title, 'body': body};
  }

  // Метод для обновления, который не включает id
  Map<String, dynamic> toJsonForUpdate() {
    return {'title': title, 'body': body};
  }

  Note copyWith({String? id, String? title, String? body}) {
    return Note(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
    );
  }
}
