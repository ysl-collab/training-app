import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants/enums.dart';

class Booking {
  final String id;
  final String clientId;
  final String clientName;
  final String? clientPhotoUrl;
  final String trainerId;
  final String trainerName;
  final String clubId;
  final String clubName;
  final DateTime date;
  final String timeSlot; // "10:00 – 11:00"
  final BookingStatus status;
  final double price;
  final String priceItemName;
  final int durationMinutes;
  final bool attended;
  final String? trainerComment;
  final int? reviewStars;
  final String? reviewText;
  final bool reviewSubmitted;
  final String? paymentId; // YuKassa payment ID
  final bool isPaid;
  final DateTime createdAt;

  const Booking({
    required this.id,
    required this.clientId,
    required this.clientName,
    this.clientPhotoUrl,
    required this.trainerId,
    required this.trainerName,
    required this.clubId,
    required this.clubName,
    required this.date,
    required this.timeSlot,
    required this.status,
    required this.price,
    required this.priceItemName,
    required this.durationMinutes,
    this.attended = false,
    this.trainerComment,
    this.reviewStars,
    this.reviewText,
    this.reviewSubmitted = false,
    this.paymentId,
    this.isPaid = false,
    required this.createdAt,
  });

  factory Booking.fromApiModel(dynamic model) {
    final clientName = model.client?.name ?? 'Клиент';
    final trainerName = model.trainer?.user?.name ?? 'Тренер';
    final clubName = model.club?.name ?? 'Фитнес-клуб';
    final bookedAt = model.bookedAt is DateTime ? model.bookedAt as DateTime : DateTime.now();
    final timeStr = '${bookedAt.hour.toString().padLeft(2, '0')}:${bookedAt.minute.toString().padLeft(2, '0')}';

    return Booking(
      id: model.id.toString(),
      clientId: model.clientId.toString(),
      clientName: clientName,
      clientPhotoUrl: model.client?.avatar != null
          ? (model.client!.avatar!.startsWith('http')
              ? model.client!.avatar
              : 'http://185.250.44.6/storage/${model.client!.avatar}')
          : null,
      trainerId: model.trainerId.toString(),
      trainerName: trainerName,
      clubId: (model.clubId ?? 1).toString(),
      clubName: clubName,
      date: bookedAt,
      timeSlot: timeStr,
      status: BookingStatus.fromString(model.status?.toString() ?? 'pending'),
      price: model.price ?? 0.0,
      priceItemName: model.notes ?? 'Персональная тренировка',
      durationMinutes: 60,
      attended: model.isCompleted,
      isPaid: true,
      createdAt: bookedAt,
    );
  }

  factory Booking.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Booking(
      id: doc.id,
      clientId: data['clientId'] ?? '',
      clientName: data['clientName'] ?? '',
      clientPhotoUrl: data['clientPhotoUrl'],
      trainerId: data['trainerId'] ?? '',
      trainerName: data['trainerName'] ?? '',
      clubId: data['clubId'] ?? '',
      clubName: data['clubName'] ?? '',
      date: (data['date'] as Timestamp).toDate(),
      timeSlot: data['timeSlot'] ?? '',
      status: BookingStatus.fromString(data['status'] ?? 'pending'),
      price: (data['price'] as num?)?.toDouble() ?? 0.0,
      priceItemName: data['priceItemName'] ?? '',
      durationMinutes: data['durationMinutes'] ?? 60,
      attended: data['attended'] ?? false,
      trainerComment: data['trainerComment'],
      reviewStars: data['reviewStars'],
      reviewText: data['reviewText'],
      reviewSubmitted: data['reviewSubmitted'] ?? false,
      paymentId: data['paymentId'],
      isPaid: data['isPaid'] ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'clientId': clientId,
      'clientName': clientName,
      'clientPhotoUrl': clientPhotoUrl,
      'trainerId': trainerId,
      'trainerName': trainerName,
      'clubId': clubId,
      'clubName': clubName,
      'date': Timestamp.fromDate(date),
      'timeSlot': timeSlot,
      'status': status.name,
      'price': price,
      'priceItemName': priceItemName,
      'durationMinutes': durationMinutes,
      'attended': attended,
      'trainerComment': trainerComment,
      'reviewStars': reviewStars,
      'reviewText': reviewText,
      'reviewSubmitted': reviewSubmitted,
      'paymentId': paymentId,
      'isPaid': isPaid,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'clientId': clientId,
      'clientName': clientName,
      'clientPhotoUrl': clientPhotoUrl,
      'trainerId': trainerId,
      'trainerName': trainerName,
      'clubId': clubId,
      'clubName': clubName,
      'date': date.toIso8601String(),
      'timeSlot': timeSlot,
      'status': status.name,
      'price': price,
      'priceItemName': priceItemName,
      'durationMinutes': durationMinutes,
      'attended': attended,
      'trainerComment': trainerComment,
      'reviewStars': reviewStars,
      'reviewText': reviewText,
      'reviewSubmitted': reviewSubmitted,
      'paymentId': paymentId,
      'isPaid': isPaid,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Booking.fromMap(Map<String, dynamic> map) {
    return Booking(
      id: map['id']?.toString() ?? '',
      clientId: map['clientId']?.toString() ?? '',
      clientName: map['clientName']?.toString() ?? '',
      clientPhotoUrl: map['clientPhotoUrl']?.toString(),
      trainerId: map['trainerId']?.toString() ?? '',
      trainerName: map['trainerName']?.toString() ?? '',
      clubId: map['clubId']?.toString() ?? '',
      clubName: map['clubName']?.toString() ?? '',
      date: DateTime.tryParse(map['date']?.toString() ?? '') ?? DateTime.now(),
      timeSlot: map['timeSlot']?.toString() ?? '',
      status: BookingStatus.fromString(map['status']?.toString() ?? 'pending'),
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      priceItemName: map['priceItemName']?.toString() ?? '',
      durationMinutes: (map['durationMinutes'] as num?)?.toInt() ?? 60,
      attended: map['attended'] == true,
      trainerComment: map['trainerComment']?.toString(),
      reviewStars: (map['reviewStars'] as num?)?.toInt(),
      reviewText: map['reviewText']?.toString(),
      reviewSubmitted: map['reviewSubmitted'] == true,
      paymentId: map['paymentId']?.toString(),
      isPaid: map['isPaid'] == true,
      createdAt: DateTime.tryParse(map['createdAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }

  Booking copyWith({
    BookingStatus? status,
    bool? attended,
    String? trainerComment,
    int? reviewStars,
    String? reviewText,
    bool? reviewSubmitted,
    String? paymentId,
    bool? isPaid,
  }) {
    return Booking(
      id: id,
      clientId: clientId,
      clientName: clientName,
      clientPhotoUrl: clientPhotoUrl,
      trainerId: trainerId,
      trainerName: trainerName,
      clubId: clubId,
      clubName: clubName,
      date: date,
      timeSlot: timeSlot,
      status: status ?? this.status,
      price: price,
      priceItemName: priceItemName,
      durationMinutes: durationMinutes,
      attended: attended ?? this.attended,
      trainerComment: trainerComment ?? this.trainerComment,
      reviewStars: reviewStars ?? this.reviewStars,
      reviewText: reviewText ?? this.reviewText,
      reviewSubmitted: reviewSubmitted ?? this.reviewSubmitted,
      paymentId: paymentId ?? this.paymentId,
      isPaid: isPaid ?? this.isPaid,
      createdAt: createdAt,
    );
  }
}
