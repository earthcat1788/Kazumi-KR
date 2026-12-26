import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:kazumi/request/core/network_exception.dart';

class NetworkErrorMapper {
  const NetworkErrorMapper._();

  static Future<NetworkException> mapException(DioException error) async {
    switch (error.type) {
      case DioExceptionType.badCertificate:
        return NetworkException(
          type: NetworkExceptionType.badCertificate,
          message: '인증서 오류!',
          rawError: error,
          stackTrace: error.stackTrace,
        );
      case DioExceptionType.badResponse:
        final statusCode = error.response?.statusCode;
        return NetworkException(
          type: NetworkExceptionType.badResponse,
          message: '서버 오류. 잠시 후 다시 시도하세요!',
          statusCode: statusCode,
          rawError: error,
          stackTrace: error.stackTrace,
        );
      case DioExceptionType.cancel:
        return NetworkException(
          type: NetworkExceptionType.cancel,
          message: '요청이 취소되었습니다. 다시 요청하세요',
          rawError: error,
          stackTrace: error.stackTrace,
        );
      case DioExceptionType.connectionError:
        return NetworkException(
          type: NetworkExceptionType.connectionError,
          message: '연결 오류. 네트워크 설정을 확인하세요',
          rawError: error,
          stackTrace: error.stackTrace,
        );
      case DioExceptionType.connectionTimeout:
        return NetworkException(
          type: NetworkExceptionType.connectionTimeout,
          message: '연결 시간 초과. 네트워크 설정을 확인하세요',
          rawError: error,
          stackTrace: error.stackTrace,
        );
      case DioExceptionType.receiveTimeout:
        return NetworkException(
          type: NetworkExceptionType.receiveTimeout,
          message: '응답 시간 초과. 잠시 후 다시 시도하세요!',
          rawError: error,
          stackTrace: error.stackTrace,
        );
      case DioExceptionType.sendTimeout:
        return NetworkException(
          type: NetworkExceptionType.sendTimeout,
          message: '요청 전송 시간 초과. 네트워크 설정을 확인하세요',
          rawError: error,
          stackTrace: error.stackTrace,
        );
      case DioExceptionType.transformTimeout:
        return NetworkException(
          type: NetworkExceptionType.parseError,
          message: '응답 분석 시간 초과. 잠시 후 다시 시도하세요!',
          rawError: error,
          stackTrace: error.stackTrace,
        );
      case DioExceptionType.unknown:
        var connection = '';
        try {
          connection = await _connectionLabel().timeout(
            const Duration(seconds: 1),
          );
        } catch (_) {}
        return NetworkException(
          type: NetworkExceptionType.unknown,
          message: '$connection 네트워크 오류'.trimLeft(),
          rawError: error,
          stackTrace: error.stackTrace,
        );
    }
  }

  static NetworkException parse(Object error, StackTrace stackTrace) {
    return NetworkException(
      type: NetworkExceptionType.parseError,
      message: '응답 분석 실패',
      rawError: error,
      stackTrace: stackTrace,
    );
  }

  static Future<String> _connectionLabel() async {
    final connectivityResult = await Connectivity().checkConnectivity();
    if (connectivityResult.contains(ConnectivityResult.mobile)) {
      return '모바일 데이터 사용 중';
    }
    if (connectivityResult.contains(ConnectivityResult.wifi)) {
      return '사용 중 · wifi';
    }
    if (connectivityResult.contains(ConnectivityResult.ethernet)) {
      return '로컬 네트워크 사용 중';
    }
    if (connectivityResult.contains(ConnectivityResult.vpn)) {
      return '프록시 사용 중';
    }
    if (connectivityResult.contains(ConnectivityResult.other)) {
      return '기타 네트워크 사용 중';
    }
    if (connectivityResult.contains(ConnectivityResult.none)) {
      return '네트워크 연결 끊김';
    }
    return '';
  }
}
