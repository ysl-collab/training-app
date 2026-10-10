class FeedPost {
  final String id;
  final String title;
  final String authorId;
  final String authorName;
  final String? authorPhotoUrl;
  final String authorRole;
  final String content;
  final String category; // 'workout', 'nutrition', 'motivation', 'question'
  final String? imageUrl;
  final int likesCount;
  final List<String> likedByUids;
  final DateTime createdAt;
  final String status; // 'pending' | 'approved' | 'rejected'
  final String? rejectionReason;

  const FeedPost({
    required this.id,
    this.title = '',
    required this.authorId,
    required this.authorName,
    this.authorPhotoUrl,
    required this.authorRole,
    required this.content,
    this.category = 'workout',
    this.imageUrl,
    this.likesCount = 0,
    this.likedByUids = const [],
    required this.createdAt,
    this.status = 'approved',
    this.rejectionReason,
  });

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved' || status.isEmpty;
  bool get isRejected => status == 'rejected';

  FeedPost copyWith({
    String? id,
    String? title,
    String? authorId,
    String? authorName,
    String? authorPhotoUrl,
    String? authorRole,
    String? content,
    String? category,
    String? imageUrl,
    int? likesCount,
    List<String>? likedByUids,
    DateTime? createdAt,
    String? status,
    String? rejectionReason,
  }) {
    return FeedPost(
      id: id ?? this.id,
      title: title ?? this.title,
      authorId: authorId ?? this.authorId,
      authorName: authorName ?? this.authorName,
      authorPhotoUrl: authorPhotoUrl ?? this.authorPhotoUrl,
      authorRole: authorRole ?? this.authorRole,
      content: content ?? this.content,
      category: category ?? this.category,
      imageUrl: imageUrl ?? this.imageUrl,
      likesCount: likesCount ?? this.likesCount,
      likedByUids: likedByUids ?? this.likedByUids,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      rejectionReason: rejectionReason ?? this.rejectionReason,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'authorId': authorId,
        'authorName': authorName,
        'authorPhotoUrl': authorPhotoUrl,
        'authorRole': authorRole,
        'content': content,
        'category': category,
        'imageUrl': imageUrl,
        'likesCount': likesCount,
        'likedByUids': likedByUids,
        'createdAt': createdAt.toIso8601String(),
        'status': status,
        'rejectionReason': rejectionReason,
      };

  factory FeedPost.fromMap(Map<String, dynamic> map) {
    final rawContent = map['content']?.toString() ?? '';
    final rawTitle = map['title']?.toString() ?? '';
    final computedTitle = rawTitle.isNotEmpty
        ? rawTitle
        : (rawContent.contains('\n') ? rawContent.split('\n').first : rawContent);

    return FeedPost(
      id: map['id']?.toString() ?? '',
      title: computedTitle,
      authorId: map['authorId']?.toString() ?? '',
      authorName: map['authorName']?.toString() ?? 'Атлет',
      authorPhotoUrl: map['authorPhotoUrl']?.toString(),
      authorRole: map['authorRole']?.toString() ?? 'client',
      content: rawContent,
      category: map['category']?.toString() ?? 'workout',
      imageUrl: map['imageUrl']?.toString(),
      likesCount: (map['likesCount'] as num?)?.toInt() ?? 0,
      likedByUids: List<String>.from(map['likedByUids'] ?? []),
      createdAt: DateTime.tryParse(map['createdAt']?.toString() ?? '') ?? DateTime.now(),
      status: map['status']?.toString() ?? 'approved',
      rejectionReason: map['rejectionReason']?.toString(),
    );
  }
}
