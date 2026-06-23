import 'package:auth_api_calling/models/post_model.dart';
import 'package:auth_api_calling/models/comment_model.dart';
import 'package:auth_api_calling/service/api_endpoint.dart';
import 'package:auth_api_calling/service/dio_client.dart';
import 'package:auth_api_calling/service/dio_interceptor.dart';
import 'package:dio/dio.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

// -------------------------
// 🚀 API Service
// -------------------------

class ApiService {
  late final DioClient _dioClient;
  late final Dio _patchDio;

  ApiService() {
    // Standard initialization of DioClient using ApiEndpoint.baseUrl
    _dioClient = DioClient(ApiEndpoint.baseUrl, Dio());

    // Dedicated Dio instance for PATCH calls (since DioClient lacks a patch method and _dio is private)
    _patchDio = Dio();
    _patchDio
      ..options.baseUrl = ApiEndpoint.baseUrl
      ..options.connectTimeout = const Duration(seconds: 60)
      ..options.receiveTimeout = const Duration(seconds: 60)
      ..options.headers = {
        'Content-Type': 'application/json; charset=UTF-8',
        'Accept': 'application/json',
      };

    _patchDio.interceptors.addAll([
      PrettyDioLogger(
        requestHeader: true,
        requestBody: true,
        responseBody: true,
        responseHeader: false,
        error: true,
        compact: true,
        maxWidth: 90,
      ),
      DioInterceptor(),
    ]);
  }

  // 1. GET /posts with pagination parameters
  Future<List<Post>> getPosts({int page = 1, int limit = 10}) async {
    final response = await _dioClient.get(
      ApiEndpoint.posts,
      queryParameters: {
        '_page': page,
        '_limit': limit,
      },
    );
    if (response is List) {
      return response.map((json) => Post.fromJson(json as Map<String, dynamic>)).toList();
    }
    throw const FormatException('Invalid posts response format');
  }

  // 2. GET /posts/1
  Future<Post> getPost(int id) async {
    final response = await _dioClient.get('${ApiEndpoint.posts}/$id');
    if (response is Map<String, dynamic>) {
      return Post.fromJson(response);
    }
    throw const FormatException('Invalid post response format');
  }

  // 3. GET /posts/1/comments
  Future<List<Comment>> getPostCommentsNested(int postId) async {
    final response = await _dioClient.get('${ApiEndpoint.posts}/$postId/comments');
    if (response is List) {
      return response.map((json) => Comment.fromJson(json as Map<String, dynamic>)).toList();
    }
    throw const FormatException('Invalid comments response format');
  }

  // 4. GET /comments?postId=1
  Future<List<Comment>> getCommentsByPostId(int postId) async {
    final response = await _dioClient.get(
      ApiEndpoint.comments,
      queryParameters: {'postId': postId},
    );
    if (response is List) {
      return response.map((json) => Comment.fromJson(json as Map<String, dynamic>)).toList();
    }
    throw const FormatException('Invalid comments query response format');
  }

  // 5. POST /posts
  Future<Post> createPost(Post post) async {
    final response = await _dioClient.post(
      ApiEndpoint.posts,
      data: post.toJson(),
    );
    if (response is Map<String, dynamic>) {
      return Post.fromJson(response);
    }
    throw const FormatException('Invalid create post response format');
  }

  // 6. PUT /posts/1
  Future<Post> updatePostPut(int id, Post post) async {
    final response = await _dioClient.put(
      '${ApiEndpoint.posts}/$id',
      data: post.toJson(),
    );
    if (response is Map<String, dynamic>) {
      return Post.fromJson(response);
    }
    throw const FormatException('Invalid put update response format');
  }

  // 7. PATCH /posts/1
  Future<Post> updatePostPatch(int id, Map<String, dynamic> data) async {
    try {
      final response = await _patchDio.patch(
        '${ApiEndpoint.posts}/$id',
        data: data,
      );
      if (response.data is Map<String, dynamic>) {
        return Post.fromJson(response.data as Map<String, dynamic>);
      }
      throw const FormatException('Invalid patch update response format');
    } on DioException {
      rethrow;
    }
  }

  // 8. DELETE /posts/1
  Future<void> deletePost(int id) async {
    await _dioClient.delete('${ApiEndpoint.posts}/$id');
  }
}
