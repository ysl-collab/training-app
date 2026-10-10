import 'package:dio/dio.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final Map<String, dynamic>? errors;
  final dynamic data;

  ApiException({
    required this.message,
    this.statusCode,
    this.errors,
    this.data,
  });

  factory ApiException.fromDioException(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return ApiException(
          message: 'Таймаут подключения к серверу. Проверьте интернет-соединение.',
          statusCode: error.response?.statusCode,
        );
      case DioExceptionType.badResponse:
        final response = error.response;
        final data = response?.data;
        String message = 'Произошла ошибка сервера';
        Map<String, dynamic>? errors;

        if (data is Map<String, dynamic>) {
          if (data['message'] != null) {
            message = data['message'].toString();
          } else if (data['error'] != null) {
            message = data['error'].toString();
          }
          if (data['errors'] is Map<String, dynamic>) {
            errors = data['errors'] as Map<String, dynamic>;
            // Extract the first validation message if available
            final firstErrorKey = errors.keys.firstOrNull;
            if (firstErrorKey != null) {
              final val = errors[firstErrorKey];
              if (val is List && val.isNotEmpty) {
                message = val.first.toString();
              }
            }
          }
        }

        return ApiException(
          message: message,
          statusCode: response?.statusCode,
          errors: errors,
          data: data,
        );
      case DioExceptionType.cancel:
        return ApiException(message: 'Запрос был отменен');
      case DioExceptionType.connectionError:
        return ApiException(
          message: 'Не удалось подключиться к серверу API. Проверьте сетевое соединение.',
        );
      default:
        return ApiException(
          message: error.message ?? 'Неизвестная сетевая ошибка',
          statusCode: error.response?.statusCode,
        );
    }
  }

  @override
  String toString() => message;
}
