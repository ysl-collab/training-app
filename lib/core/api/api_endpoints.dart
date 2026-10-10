class ApiEndpoints {
  // Configurable base URL pointing to live Laravel VPS server
  static const String defaultBaseUrl = 'http://185.250.44.6/api/v1';
  static const String webBaseUrl = 'http://185.250.44.6/api/v1';

  // Auth
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String logout = '/auth/logout';
  static const String me = '/auth/me';

  // Clubs
  static const String clubs = '/clubs';
  static String clubBySlug(String slug) => '/clubs/$slug';
  static String clubById(int id) => '/clubs/$id';

  // Trainers
  static const String trainers = '/trainers';
  static String trainerById(int id) => '/trainers/$id';
  static String trainerAvailableSlots(int trainerId) => '/trainers/$trainerId/available-slots';

  // Bookings
  static const String bookings = '/bookings';
  static String bookingById(int id) => '/bookings/$id';
  static String cancelBooking(int id) => '/bookings/$id/cancel';

  // Trainer specific schedule & deadline grid
  static const String trainerSchedule = '/trainer/schedule';
  static String trainerScheduleSlot(int id) => '/trainer/schedule/$id';
  static const String trainerScheduleGrid = '/trainer/schedule/grid';
  static const String trainerScheduleGridBulkSync = '/trainer/schedule/grid/bulk-sync';
  static const String trainerScheduleGridToggleSlot = '/trainer/schedule/grid/toggle-slot';
  static const String trainerScheduleGridDeadline = '/trainer/schedule/grid/deadline';

  // Trainer breaks / rest ranges
  static const String trainerBreaks = '/trainer/breaks';
  static String trainerBreakById(int id) => '/trainer/breaks/$id';

  // Attendance & QR
  static const String trainerQr = '/trainer/qr';
  static const String trainerQrRefresh = '/trainer/qr/refresh';
  static const String trainerCheckin = '/trainer/checkin';
  static const String trainerAttendance = '/trainer/attendance';

  // Client QR & Scan
  static const String scanQr = '/qr/scan';

  // Social Feed & Posts
  static const String posts = '/posts';
  static String postLike(int id) => '/posts/$id/like';

  // Reviews
  static const String reviews = '/reviews';
}

