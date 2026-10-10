class PostAuthorModel {
  final int id;
  final String name;
  final String? avatarUrl;

  PostAuthorModel({
    required this.id,
    required this.name,
    this.avatarUrl,
  });

  factory PostAuthorModel.fromJson(Map<String, dynamic> json) {
    return PostAuthorModel(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      name: json['name'] as String? ?? 'Атлет',
      avatarUrl: json['avatar_url'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'avatar_url': avatarUrl,
      };
}

class PostModel {
  final int id;
  final String title;
  final String body;
  final String category;
  final String? imageUrl;
  int likesCount;
  bool isLikedByMe;
  final bool isPinned;
  final DateTime createdAt;
  final PostAuthorModel author;
  final String? status; // 'pending' | 'approved'

  PostModel({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    this.imageUrl,
    this.likesCount = 0,
    this.isLikedByMe = false,
    this.isPinned = false,
    required this.createdAt,
    required this.author,
    this.status,
  });

  bool get isPending => status == 'pending';

  factory PostModel.fromJson(Map<String, dynamic> json) {
    DateTime parsedDate;
    try {
      parsedDate = DateTime.parse(json['created_at'].toString());
    } catch (_) {
      parsedDate = DateTime.now();
    }

    final authorMap = json['author'] as Map<String, dynamic>? ?? {};

    return PostModel(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      category: json['category'] as String? ?? 'workout',
      imageUrl: json['image_url'] as String?,
      likesCount: json['likes_count'] is int
          ? json['likes_count'] as int
          : int.tryParse(json['likes_count']?.toString() ?? '0') ?? 0,
      isLikedByMe: json['is_liked_by_me'] == true || json['is_liked_by_me'] == 1,
      isPinned: json['is_pinned'] == true || json['is_pinned'] == 1,
      createdAt: parsedDate,
      author: PostAuthorModel.fromJson(authorMap),
      status: json['status'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'category': category,
        'image_url': imageUrl,
        'likes_count': likesCount,
        'is_liked_by_me': isLikedByMe,
        'is_pinned': isPinned,
        'created_at': createdAt.toIso8601String(),
        'author': author.toJson(),
        if (status != null) 'status': status,
      };
}
