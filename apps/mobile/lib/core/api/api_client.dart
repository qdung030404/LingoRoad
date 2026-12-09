import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../config/app_config.dart';
import '../auth/auth_identity.dart';
import '../l10n/app_localizations.dart';
import '../l10n/l10n_keys.dart';

typedef Json = Map<String, dynamic>;

class ApiFailure implements Exception {
  const ApiFailure(
    this.message, {
    this.code = 'NETWORK',
    this.status,
    this.params = const <String, Object?>{},
    this.l10nKey,
  });
  final String message;
  final String code;
  final int? status;
  final Map<String, Object?> params;
  final String? l10nKey;
  bool get unauthorized => status == 401;
  @override
  String toString() => message;
}

abstract class TokenStore {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> clear();
}

class SecureTokenStore implements TokenStore {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  static const _key = 'lingoroad.refreshToken';
  @override
  Future<String?> read() => _storage.read(key: _key);
  @override
  Future<void> write(String token) => _storage.write(key: _key, value: token);
  @override
  Future<void> clear() => _storage.delete(key: _key);
}

class ApiClient {
  ApiClient({
    required this.config,
    required this.store,
    Dio? dio,
    this.identity,
  }) : dio =
           dio ??
           Dio(
             BaseOptions(
               connectTimeout: const Duration(seconds: 15),
               receiveTimeout: const Duration(seconds: 20),
             ),
           );
  final AppConfig config;
  final TokenStore store;
  final Dio dio;
  final AuthIdentity? identity;
  String? accessToken;
  String localeCode = 'vi';
  Future<void>? _refreshing;
  int _sessionEpoch = 0;
  void Function()? onUnauthorized;

  Future<Json> request(
    String method,
    String path, {
    Json? data,
    bool auth = true,
    Duration? receiveTimeout,
  }) => _request(
    method,
    path,
    data: data,
    auth: auth,
    receiveTimeout: receiveTimeout,
  );

  Future<Json> multipartRequest(
    String method,
    String path, {
    required Future<FormData> Function() factory,
  }) => _request(method, path, multipart: factory);

  Stream<({String event, Json data})> streamSse(
    String method,
    String path, {
    Json? data,
    bool auth = true,
  }) async* {
    final epoch = _sessionEpoch;
    if (auth && identity != null) {
      final token = await identity!.idToken();
      _checkSession(epoch);
      accessToken = token;
    }
    String? sentToken = accessToken;
    Response<ResponseBody> response;
    try {
      response = await _openSseResponse(
        method,
        path,
        data,
        auth ? sentToken : null,
      );
    } on ApiFailure catch (e) {
      if (!auth || !e.unauthorized || epoch != _sessionEpoch) rethrow;
      if (accessToken == sentToken) await refresh();
      _checkSession(epoch);
      response = await _openSseResponse(method, path, data, accessToken);
    }

    final byteStream = response.data?.stream;
    if (byteStream == null) return;

    var buffer = '';
    await for (final Uint8List chunk in byteStream) {
      _checkSession(epoch);
      buffer += utf8.decode(chunk, allowMalformed: true);
      var sepIdx = buffer.indexOf('\n\n');
      while (sepIdx >= 0) {
        final rawBlock = buffer.substring(0, sepIdx).trim();
        buffer = buffer.substring(sepIdx + 2);
        final parsed = _parseSseBlock(rawBlock);
        if (parsed != null) yield parsed;
        sepIdx = buffer.indexOf('\n\n');
      }
    }
    if (buffer.trim().isNotEmpty) {
      final parsed = _parseSseBlock(buffer.trim());
      if (parsed != null) yield parsed;
    }
  }

  Future<Response<ResponseBody>> _openSseResponse(
    String method,
    String path,
    Json? data,
    String? token,
  ) async {
    try {
      return await dio.request<ResponseBody>(
        config.resolve(path).toString(),
        data: data,
        options: Options(
          method: method,
          responseType: ResponseType.stream,
          receiveTimeout: const Duration(seconds: 40),
          headers: {
            'Accept': 'text/event-stream',
            'Accept-Language': localeCode,
            if (token != null) 'Authorization': 'Bearer $token',
          },
        ),
      );
    } on DioException catch (e) {
      if (e.response != null) {
        dynamic errData = e.response!.data;
        if (errData is ResponseBody) {
          final bytes = await errData.stream.fold<List<int>>(
            <int>[],
            (acc, chunk) => acc..addAll(chunk),
          );
          try {
            errData = jsonDecode(utf8.decode(bytes, allowMalformed: true));
          } catch (_) {
            errData = null;
          }
        }
        throw _failure(
          errData,
          e.response!.statusCode,
          retryAfter: e.response!.headers.value('retry-after'),
        );
      }
      throw ApiFailure(
        AppLocalizations.current.tr(L10nKeys.errorsApiStreamFallback),
        code: 'STREAM_FALLBACK',
        l10nKey: L10nKeys.errorsApiStreamFallback,
      );
    }
  }

  ({String event, Json data})? _parseSseBlock(String block) {
    if (block.isEmpty) return null;
    var eventName = 'message';
    final dataLines = <String>[];
    for (final line in block.split(RegExp(r'\r?\n'))) {
      if (line.startsWith('event:')) {
        eventName = line.substring(6).trim();
      } else if (line.startsWith('data:')) {
        dataLines.add(line.substring(5).trim());
      }
    }
    if (dataLines.isEmpty) return null;
    try {
      final decoded = jsonDecode(dataLines.join('\n'));
      if (decoded is Map) {
        return (event: eventName, data: Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return null;
  }

  Future<Json> _request(
    String method,
    String path, {
    Json? data,
    bool auth = true,
    Future<FormData> Function()? multipart,
    Duration? receiveTimeout,
  }) async {
    final epoch = _sessionEpoch;
    String? sentToken;
    try {
      if (auth && identity != null) {
        final token = await identity!.idToken();
        _checkSession(epoch);
        accessToken = token;
      }
      sentToken = accessToken;
      _checkSession(epoch);
      final result = await _send(
        method,
        path,
        data,
        auth ? sentToken : null,
        multipart: multipart,
        epoch: epoch,
        receiveTimeout: receiveTimeout,
      );
      _checkSession(epoch);
      return result;
    } on ApiFailure catch (e) {
      if (!auth || !e.unauthorized) rethrow;
      if (epoch != _sessionEpoch) rethrow;
      try {
        if (accessToken == sentToken) await refresh();
        _checkSession(epoch);
        final result = await _send(
          method,
          path,
          data,
          accessToken,
          multipart: multipart,
          epoch: epoch,
          receiveTimeout: receiveTimeout,
        );
        _checkSession(epoch);
        return result;
      } on ApiFailure catch (retryError) {
        if (retryError.unauthorized && epoch == _sessionEpoch) {
          await clearSession();
          onUnauthorized?.call();
        }
        rethrow;
      }
    }
  }

  Future<Json> _send(
    String method,
    String path,
    Json? data,
    String? token, {
    Future<FormData> Function()? multipart,
    required int epoch,
    Duration? receiveTimeout,
  }) async {
    try {
      final bodyData = multipart == null ? data : await multipart();
      _checkSession(epoch);
      final response = await dio.request<dynamic>(
        config.resolve(path).toString(),
        data: bodyData,
        options: Options(
          method: method,
          receiveTimeout:
              receiveTimeout ??
              (multipart == null
                  ? null
                  : Duration(
                      seconds: path.startsWith('/speaking/') ? 135 : 65,
                    )),
          headers: <String, String>{
            'Accept-Language': localeCode,
            if (token != null) 'Authorization': 'Bearer $token',
          },
        ),
      );
      final body = response.data;
      if (body is! Map || body['success'] != true) {
        throw _failure(
          body,
          response.statusCode,
          retryAfter: response.headers.value('retry-after'),
        );
      }
      return body['data'] is Map
          ? Map<String, dynamic>.from(body['data'] as Map)
          : <String, dynamic>{};
    } on DioException catch (e) {
      if (e.response != null) {
        throw _failure(
          e.response!.data,
          e.response!.statusCode,
          retryAfter: e.response!.headers.value('retry-after'),
        );
      }
      if (e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.connectionTimeout) {
        throw ApiFailure(
          AppLocalizations.current.tr(L10nKeys.errorsApiTimeout),
          code: 'TIMEOUT',
          l10nKey: L10nKeys.errorsApiTimeout,
        );
      }
      throw ApiFailure(
        AppLocalizations.current.tr(L10nKeys.errorsApiNetwork),
        code: 'NETWORK',
        l10nKey: L10nKeys.errorsApiNetwork,
      );
    }
  }

  ApiFailure _failure(dynamic body, int? status, {String? retryAfter}) {
    final error = body is Map ? body['error'] : null;
    final raw = error is Map ? error['message'] : null;
    final rawMessage = raw is List ? raw.join('\n') : raw?.toString();
    final message = (rawMessage != null && rawMessage.trim().isNotEmpty)
        ? rawMessage
        : null;
    if (status == 429) {
      final int? retrySeconds = int.tryParse(retryAfter?.trim() ?? '');
      final Map<String, Object?> params =
          retrySeconds != null && retrySeconds > 0
          ? <String, Object?>{'seconds': retrySeconds}
          : const <String, Object?>{};
      final String rateKey = retrySeconds != null && retrySeconds > 0
          ? L10nKeys.errorsApiRateLimitedSeconds
          : L10nKeys.errorsApiRateLimited;
      final String defaultMessage = AppLocalizations.current.tr(
        rateKey,
        args: params,
      );
      return ApiFailure(
        message ?? defaultMessage,
        status: 429,
        code: 'RATE_LIMITED',
        params: params,
        l10nKey: message == null ? rateKey : null,
      );
    }
    return ApiFailure(
      message ?? AppLocalizations.current.tr(L10nKeys.errorsApiRequestFailed),
      status: status,
      code: error is Map
          ? error['code']?.toString() ?? 'API_ERROR'
          : 'API_ERROR',
      l10nKey: message == null ? L10nKeys.errorsApiRequestFailed : null,
    );
  }

  Future<void> acceptTokens(Json tokens) async {
    await store.write(tokens['refreshToken'] as String);
    accessToken = tokens['accessToken'] as String;
  }

  Future<void> refresh() {
    if (_refreshing != null) return _refreshing!;
    final pending = _refresh(_sessionEpoch);
    _refreshing = pending;
    return pending.whenComplete(() {
      if (identical(_refreshing, pending)) _refreshing = null;
    });
  }

  void _checkSession(int epoch) {
    if (epoch != _sessionEpoch) {
      throw ApiFailure(
        AppLocalizations.current.tr(L10nKeys.errorsApiSessionChanged),
        code: 'AUTH_SESSION_CHANGED',
        l10nKey: L10nKeys.errorsApiSessionChanged,
      );
    }
  }

  Future<void> _refresh(int epoch) async {
    if (identity != null) {
      final token = await identity!.idToken(forceRefresh: true);
      _checkSession(epoch);
      accessToken = token;
      if (accessToken == null || accessToken!.isEmpty) {
        throw ApiFailure(
          AppLocalizations.current.tr(L10nKeys.errorsApiUnauthorized),
          status: 401,
          code: 'UNAUTHORIZED',
          l10nKey: L10nKeys.errorsApiUnauthorized,
        );
      }
      return;
    }
    final token = await store.read();
    if (token == null) {
      throw ApiFailure(
        AppLocalizations.current.tr(L10nKeys.errorsApiUnauthorized),
        status: 401,
        code: 'UNAUTHORIZED',
        l10nKey: L10nKeys.errorsApiUnauthorized,
      );
    }
    final tokens = await request(
      'POST',
      '/auth/refresh',
      data: {'refreshToken': token},
      auth: false,
    );
    _checkSession(epoch);
    await acceptTokens(tokens);
  }

  void invalidateSessionRequests() {
    _sessionEpoch++;
    accessToken = null;
    _refreshing = null;
  }

  Future<void> clearSession() async {
    invalidateSessionRequests();
    try {
      await identity?.signOut();
    } finally {
      await store.clear();
    }
  }
}
