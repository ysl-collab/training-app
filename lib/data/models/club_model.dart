class ClubModel {
  final int id;
  final String name;
  final String slug;
  final String sportType;
  final String address;
  final String city;
  final String? description;
  final String? phone;
  final String? email;
  final String? coverImage;
  final String? logo;
  final String primaryColor;
  final String accentColor;
  final double rating;
  final int reviewsCount;
  final List<String> amenities;

  ClubModel({
    required this.id,
    required this.name,
    required this.slug,
    required this.sportType,
    required this.address,
    required this.city,
    this.description,
    this.phone,
    this.email,
    this.coverImage,
    this.logo,
    this.primaryColor = '#1A1A2E',
    this.accentColor = '#E94560',
    this.rating = 0.0,
    this.reviewsCount = 0,
    this.amenities = const [],
  });

  factory ClubModel.fromJson(Map<String, dynamic> json) {
    return ClubModel(
      id: json['id'] is int ? json['id'] as int : int.tryParse(json['id'].toString()) ?? 0,
      name: json['name'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      sportType: json['sport_type'] as String? ?? 'fitness',
      address: json['address'] as String? ?? '',
      city: json['city'] as String? ?? '',
      description: json['description'] as String?,
      phone: json['phone'] as String?,
      email: json['email'] as String?,
      coverImage: json['cover_image'] as String?,
      logo: json['logo'] as String?,
      primaryColor: json['primary_color'] as String? ?? '#1A1A2E',
      accentColor: json['accent_color'] as String? ?? '#E94560',
      rating: json['rating'] != null ? double.tryParse(json['rating'].toString()) ?? 0.0 : 0.0,
      reviewsCount: json['reviews_count'] is int ? json['reviews_count'] as int : int.tryParse(json['reviews_count']?.toString() ?? '0') ?? 0,
      amenities: json['amenities'] is List
          ? List<String>.from((json['amenities'] as List).map((e) => e.toString()))
          : const [],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'slug': slug,
    'sport_type': sportType,
    'address': address,
    'city': city,
    'description': description,
    'phone': phone,
    'email': email,
    'cover_image': coverImage,
    'logo': logo,
    'primary_color': primaryColor,
    'accent_color': accentColor,
    'rating': rating,
    'reviews_count': reviewsCount,
    'amenities': amenities,
  };
}
