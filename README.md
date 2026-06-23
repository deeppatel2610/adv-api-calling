# 📡 Advanced API Calling & Storage Integration Guide

This project is a technical showcase demonstrating **Advanced API Calling** in a Flutter environment. Rather than focusing on simple mock UI rendering, its primary objective is to illustrate how to build a robust, production-grade network layer using **Dio**, custom **Interceptors**, mapped **Exception hierarchies**, and **SharedPreferences caching**.

---

## 🛠️ Service Layer Architecture & File Details

The `lib/service/` folder encapsulates the core of the network layer. Each file has a dedicated role in the request lifecycle:

```
                  ┌──────────────────────────────────────────┐
                  │               View / UI                  │
                  └────────────────────┬─────────────────────┘
                                       │
                                       ▼
                  ┌──────────────────────────────────────────┐
                  │              ApiService                  │
                  └────────────────────┬─────────────────────┘
                                       │
                                       ▼
                  ┌──────────────────────────────────────────┐
                  │              DioClient                   │
                  └──────────────┬───────────────────▲───────┘
                                 │                   │
                     1. Intercept│       4. Throw    │3. Map
                      Request    │        Custom Err │  Status
                                 ▼                   │  Code
                  ┌──────────────────────────────────┴───────┐
                  │            DioInterceptor                ├─► [dio_exception.dart]
                  └──────────────┬───────────────────────────┘
                                 │
                     2. Send     │
                        HTTP     ▼
                  ┌──────────────────────────────────────────┐
                  │             Remote API                   │
                  │   (jsonplaceholder.typicode.com)          │
                  └──────────────────────────────────────────┘
```

### 1. `dio_client.dart`
*   **Purpose**: A generic wrapper class around the main `Dio` client.
*   **Advanced Features**:
    *   Defines default connection and receive timeouts (`60 seconds`).
    *   Appends essential common headers (`Content-Type: application/json` and `Accept: application/json`).
    *   Appends logging interceptors (`PrettyDioLogger`) and custom status parsers (`DioInterceptor`) to the Dio chain.
    *   Exposes generic asynchronous `get`, `post`, `put`, and `delete` request wrappers that automatically catch low-level `SocketException` (network disconnection) and rethrow them safely.

### 2. `dio_interceptor.dart`
*   **Purpose**: Custom request/response middleware extending Dio's standard `Interceptor` class.
*   **Advanced Features**:
    *   Interceptors decouple error mapping from business logic by hooking into `onError(DioException err, ErrorInterceptorHandler handler)`.
    *   Inspects failure conditions (`DioExceptionType`) and maps raw HTTP status codes directly to dedicated error objects:
        *   **Timeout Types** -> Throws `TimeOutException`
        *   **400 Bad Request** -> Throws `BadRequestException`
        *   **401/403 Unauthorized** -> Throws `UnauthorisedException`
        *   **404 Not Found** -> Throws `FileNotFoundException`
        *   **500 Internal Server Error** -> Throws `InternalServerException`
        *   **502/503 Gateway Errors** -> Throws `BadGateWayException`
        *   **Unknown Network Faults** -> Throws `ConnectionException` ("Please check your network connection")

### 3. `dio_exception.dart`
*   **Purpose**: Defines a strongly-typed custom exception hierarchy extending the standard `Exception` interface.
*   **Advanced Features**:
    *   Provides a base class `DioExceptions` that forces child objects to hold the original `RequestOptions` metadata and a human-readable `message`.
    *   This hierarchy allows the presentation layer to implement clean error filters:
        ```dart
        try {
          await _apiService.deletePost(id);
        } on UnauthorisedException catch (e) {
          // Trigger logout or show session expired banner
        } on ConnectionException catch (e) {
          // Show offline/connection status banner
        }
        ```

### 4. `local_storage.dart`
*   **Purpose**: An asynchronous wrapper helper class around `SharedPreferences`.
*   **Advanced Features**:
    *   Exposes clean, type-safe static wrappers for persistence (`saveString`, `getString`, `saveInt`, `saveDouble`, `saveBool`, `saveStringList`).
    *   Used as a cache buffer database for the network layer: saves page 1 request responses locally so that the application displays populated values on boot before executing network calls.

### 5. `api_endpoint.dart`
*   **Purpose**: Organizes and decouples hardcoded request routes and query endpoint paths from the network code.

### 6. `api_service.dart`
*   **Purpose**: The central API calling class wrapping all 8 requested operations.
*   **Advanced Features**:
    *   **Advanced Query Param Pagination**: Implements paginated list fetches (`getPosts({int page, int limit})`) mapping arguments to Dio's `queryParameters` map (`_page` and `_limit`), matching typical mock server specifications.
    *   **Nested Routes vs. Query Parameter comparison**: Resolves nested comments (`GET /posts/{postId}/comments`) alongside query parameter parameters (`GET /comments?postId={postId}`) to demonstrate different URL design patterns.
    *   **HTTP PATCH Workaround**: Since `DioClient` lacks a native `.patch()` method and its static `_dio` variable is file-private, `ApiService` creates a dedicated secondary `Dio` instance for PATCH requests. This client is configured to match the parent client's parameters and utilizes `DioInterceptor` and `PrettyDioLogger` to preserve identical error mapping.

---

## 🔁 Request Lifecycle Flow Chart

1.  **Request Call**: The UI triggers `ApiService.getPost(1)`.
2.  **Dio Client**: Calls `DioClient.get('/posts/1')`.
3.  **Interceptor Trigger**: `DioInterceptor.onRequest` is fired (adds authentication tokens, custom headers, or checks logs).
4.  **Network Request**: Sent to the JSONPlaceholder server.
5.  **Error Scenario (e.g., Server returns 404)**:
    *   `DioInterceptor.onError` intercepts the error response.
    *   The interceptor inspects the status code `404` and instantiates a `FileNotFoundException` containing the custom parsed message.
    *   The interceptor throws `FileNotFoundException`.
6.  **Presentation Catch**:
    *   The View catching block captures `on DioExceptions catch (e)`.
    *   Extracts `e.message` (e.g., "File not found") and displays it directly via snackbar/terminal logs on the device screen.
