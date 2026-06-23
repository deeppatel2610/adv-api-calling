import 'package:auth_api_calling/service/dio_exception.dart';
import 'package:dio/dio.dart';

class DioInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    // Do something before request is sent.
    super.onRequest(options, handler);
  }

  // @override
  // void onResponse(Response response, ResponseInterceptorHandler handler) {
  //   super.onResponse(response, handler);
  // }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _handleError(err);
    super.onError(err, handler);
  }

  _handleError(DioException err) {
    switch (err.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        throw TimeOutException(err.message!, err.requestOptions);
      case DioExceptionType.badResponse:
        switch (err.response?.statusCode) {
          case 400:
            throw BadRequestException(
              err.error.toString(),
              err.requestOptions,
            );
          case 401:
          // _handleSessionExpire();
          case 403:
            throw UnauthorisedException(
              err.error.toString(),
              err.requestOptions,
            );
          case 404:
            throw FileNotFoundException(
              err.error.toString(),
              err.requestOptions,
            );
          case 500:
            throw InternalServerException(
              err.error.toString(),
              err.requestOptions,
            );
          case 502:
            throw BadGateWayException(
              err.error.toString(),
              err.requestOptions,
            );
          case 503:
            throw BadGateWayException(
              err.error.toString(),
              err.requestOptions,
            );
        }
        break;
      case DioExceptionType.unknown:
        throw ConnectionException(
          'Please check your network connection',
          err.requestOptions,
        );
      default:
        throw err;
    }
  }

// void _handleSessionExpire() {
//   scaffoldMessengerKey.currentState!
//       .showSnackBar(SnackBar(
//           backgroundColor: AppColors.white,
//           duration: const Duration(seconds: 2),
//           dismissDirection: DismissDirection.horizontal,
//           shape: RoundedRectangleBorder(
//               borderRadius: const BorderRadius.all(Radius.circular(12)),
//               side: BorderSide(color: AppColors.appColor, width: 1)),
//           action: SnackBarAction(
//               label: 'Login',
//               textColor: AppColors.red,
//               onPressed: () {
//                 LSProvider.removeSharedPre().then((value) {
//                   Get.offAllNamed(Routes.AUTH);
//                 });
//               }),
//           padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
//           behavior: SnackBarBehavior.floating,
//           content: Column(
//             mainAxisAlignment: MainAxisAlignment.start,
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text(
//                 "Unauthorized",
//                 style: TextStyle(
//                   fontSize: 14,
//                   color: AppColors.red,
//                 ),
//               ),
//               Text(
//                 "Session expire please login again !",
//                 style: TextStyle(
//                   fontSize: 12,
//                   color: AppColors.red,
//                 ),
//               ),
//             ],
//           )))
//       .closed
//       .whenComplete(() {
//     LSProvider.removeSharedPre().then((value) {
//       Get.offAllNamed(Routes.AUTH);
//     });
//   });
// }
}
