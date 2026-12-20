import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'api_config.dart';

class RuvexiApiException implements Exception {
  final String message;
  final int? statusCode;

  RuvexiApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class RuvexiApiClient {
  static const String _tokenStorageKey = 'ruvexi_jwt_token';
  static const String _userNameKey = 'ruvexi_user_name';
  static const String _userEmailKey = 'ruvexi_user_email';
  static const String _sessionProfileKey = 'ruvexi_session_profile';
  static const Duration _storageTimeout = Duration(seconds: 6);
  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  final http.Client _http;

  RuvexiApiClient({http.Client? httpClient}) : _http = httpClient ?? http.Client();

  String? _cachedToken;
  VoidCallbackLike? onUnauthorized;

  bool _isPermanentKeystoreError(Object error) {
    if (error is! PlatformException) return false;
    final details = '${error.code} ${error.message ?? ''} ${error.details ?? ''}'.toLowerCase();
    return details.contains('badpadding') ||
        details.contains('aeadbadtag') ||
        details.contains('keypermanentlyinvalidated') ||
        details.contains('invalidkeyexception') ||
        (details.contains('decryption') && details.contains('fail'));
  }

  Future<String?> _safeRead(String key, {bool isToken = false}) async {
    for (int attempt = 0; attempt < 2; attempt++) {
      try {
        return await _storage.read(key: key).timeout(_storageTimeout);
      } on TimeoutException {
        // Never delete stored credentials on slow Android Keystore init / cold start.
        return null;
      } on MissingPluginException {
        return null;
      } catch (e) {
        if (_isPermanentKeystoreError(e)) {
          if (isToken) {
            try {
              await _storage.delete(key: key).timeout(_storageTimeout);
            } catch (_) {}
          }
          return null;
        }
        if (attempt == 1) return null;
      }
    }
    return null;
  }

  Future<String?> getToken() async {
    if (_cachedToken != null && _cachedToken!.isNotEmpty) return _cachedToken;
    final stored = await _safeRead(_tokenStorageKey, isToken: true);
    if (stored != null && stored.isNotEmpty) {
      _cachedToken = stored;
    }
    return _cachedToken;
  }

  Future<void> setToken(String token) async {
    _cachedToken = token;
    try {
      await _storage.write(key: _tokenStorageKey, value: token).timeout(_storageTimeout);
    } catch (_) {}
  }

  Future<String?> getUserName() async => _safeRead(_userNameKey);

  Future<void> setUserName(String name) async {
    try {
      await _storage.write(key: _userNameKey, value: name).timeout(_storageTimeout);
    } catch (_) {}
  }

  Future<String?> getUserEmail() async => _safeRead(_userEmailKey);

  Future<void> setUserEmail(String email) async {
    try {
      await _storage.write(key: _userEmailKey, value: email).timeout(_storageTimeout);
    } catch (_) {}
  }

  Future<Map<String, dynamic>?> getCachedSessionProfile() async {
    final raw = await _safeRead(_sessionProfileKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {}
    return null;
  }

  Future<void> setCachedSessionProfile(Map<String, dynamic> profile) async {
    try {
      await _storage
          .write(key: _sessionProfileKey, value: jsonEncode(profile))
          .timeout(_storageTimeout);
    } catch (_) {}
  }

  Future<void> clearToken() async {
    _cachedToken = null;
    for (final key in [_tokenStorageKey, _userNameKey, _userEmailKey, _sessionProfileKey]) {
      try {
        await _storage.delete(key: key).timeout(_storageTimeout);
      } catch (_) {}
    }
  }

  Uri _buildUri(String path) {
    final base = RuvexiApiConfig.apiBaseUrl.replaceAll(RegExp(r'/+$'), '');
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$base$normalizedPath');
  }

  Future<dynamic> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool requireAuth = true,
  }) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    String? sentToken;
    if (requireAuth) {
      sentToken = await getToken();
      if (sentToken != null && sentToken.isNotEmpty) {
        headers['Authorization'] = 'Bearer $sentToken';
      }
    }

    final uri = _buildUri(path);
    late http.Response res;

    try {
      const timeout = Duration(seconds: 20);
      final encodedBody = body != null ? jsonEncode(body) : null;
      switch (method) {
        case 'GET':
          res = await _http.get(uri, headers: headers).timeout(timeout);
          break;
        case 'POST':
          res = await _http.post(uri, headers: headers, body: encodedBody).timeout(timeout);
          break;
        case 'PUT':
          res = await _http.put(uri, headers: headers, body: encodedBody).timeout(timeout);
          break;
        case 'DELETE':
          res = await _http.delete(uri, headers: headers, body: encodedBody).timeout(timeout);
          break;
        default:
          throw RuvexiApiException('Unsupported HTTP method: $method');
      }
    } on TimeoutException {
      throw RuvexiApiException('Connection timed out. Please check your internet connection.');
    } catch (e) {
      if (e is RuvexiApiException) rethrow;
      throw RuvexiApiException('Unable to reach Ruvexi server. Please check your internet connection.');
    }

    dynamic decoded;
    if (res.body.isNotEmpty) {
      try {
        decoded = jsonDecode(res.body);
      } catch (_) {
        decoded = res.body;
      }
    }

    if (res.statusCode == 401 && requireAuth) {
      // Only clear/logout if the rejected token is still the active session token
      // (prevents stale in-flight 401s from wiping a freshly renewed login).
      if (sentToken != null && sentToken.isNotEmpty && _cachedToken == sentToken) {
        await clearToken();
        onUnauthorized?.call();
      }
    }

    if (res.statusCode >= 200 && res.statusCode < 300) {
      return decoded;
    }

    String msg = 'Request failed (${res.statusCode})';
    if (decoded is Map<String, dynamic>) {
      final detail = decoded['detail'] ?? decoded['message'] ?? decoded['error'];
      if (detail is String && detail.trim().isNotEmpty) {
        msg = detail.trim();
      } else if (detail is List && detail.isNotEmpty) {
        final firstErr = detail.first;
        if (firstErr is Map && firstErr['msg'] != null) {
          msg = firstErr['msg'].toString();
        } else {
          msg = detail.toString();
        }
      }
    }
    throw RuvexiApiException(msg, statusCode: res.statusCode);
  }

  // ── Auth ────────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> login({
    required String identifier,
    required String password,
  }) async {
    final res = await _request(
      'POST',
      '/auth/login',
      body: {'identifier': identifier, 'email': identifier, 'password': password},
      requireAuth: false,
    );
    final map = Map<String, dynamic>.from(res as Map);
    final token = map['token'] as String?;
    if (token == null || token.isEmpty) {
      throw RuvexiApiException('Server did not return an authentication token.');
    }
    await setToken(token);
    return map;
  }

  Future<Map<String, dynamic>> signup({
    required String ownerName,
    required String salonName,
    required String email,
    required String password,
    String phone = '',
    String city = 'Bengaluru',
  }) async {
    final res = await _request(
      'POST',
      '/auth/signup',
      body: {
        'user': {
          'name': ownerName,
          'email': email,
          'password': password,
          'phone': phone,
        },
        'salon': {
          'name': salonName,
          'city': city,
          'branch': '$city Flagship',
        },
      },
      requireAuth: false,
    );
    final map = Map<String, dynamic>.from(res as Map);
    final token = map['token'] as String?;
    if (token != null && token.isNotEmpty) {
      await setToken(token);
    }
    return map;
  }

  Future<Map<String, dynamic>> createPublicBooking(
    String salonSlug,
    Map<String, dynamic> data,
  ) async {
    final res = await _request(
      'POST',
      '/public/salons/${Uri.encodeComponent(salonSlug)}/book',
      body: data,
      requireAuth: false,
    );
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> requestOtp(String emailOrPhone) async {
    final res = await _request(
      'POST',
      '/auth/otp/request',
      body: {
        'email': emailOrPhone,
        'phone': emailOrPhone,
      },
      requireAuth: false,
    );
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> verifyOtp({
    String emailOrPhone = '',
    String? phone,
    required String otp,
  }) async {
    final identifier = emailOrPhone.isNotEmpty ? emailOrPhone : (phone ?? '');
    final res = await _request(
      'POST',
      '/auth/otp/verify',
      body: {
        'email': identifier,
        'phone': identifier,
        'otp': otp,
      },
      requireAuth: false,
    );
    final map = Map<String, dynamic>.from(res as Map);
    final token = map['token'] as String?;
    if (token == null || token.isEmpty) {
      throw RuvexiApiException('Server did not return an authentication token.');
    }
    await setToken(token);
    return map;
  }

  Future<Map<String, dynamic>> googleAuth({
    String? idToken,
    String? accessToken,
  }) async {
    final res = await _request(
      'POST',
      '/auth/google',
      body: {
        if (idToken != null && idToken.isNotEmpty) 'credential': idToken,
        if (accessToken != null && accessToken.isNotEmpty) 'access_token': accessToken,
      },
      requireAuth: false,
    );
    final map = Map<String, dynamic>.from(res as Map);
    final token = map['token'] as String?;
    if (token == null || token.isEmpty) {
      throw RuvexiApiException('Google login did not return a session token.');
    }
    await setToken(token);
    return map;
  }

  Future<Map<String, dynamic>> fetchPublicConfig() async {
    final res = await _request('GET', '/auth/public-config', requireAuth: false);
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> fetchMe() async {
    final res = await _request('GET', '/auth/me');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> refreshSession() async {
    final res = await _request('POST', '/auth/refresh');
    final map = Map<String, dynamic>.from(res as Map);
    final token = map['token'] as String?;
    if (token != null && token.isNotEmpty) {
      await setToken(token);
    }
    return map;
  }

  Future<Map<String, dynamic>> requestPasswordReset(String email) async {
    final res = await _request(
      'POST',
      '/auth/forgot-password',
      body: {'email': email},
      requireAuth: false,
    );
    return Map<String, dynamic>.from(res as Map);
  }

  // ── Bootstrap & Workspace ───────────────────────────────────────────────
  Future<Map<String, dynamic>> fetchBootstrap() async {
    final res = await _request('GET', '/bootstrap');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> fetchSubscriptionPlans() async {
    final res = await _request('GET', '/subscription/plans', requireAuth: false);
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> fetchSubscriptionStatus() async {
    final res = await _request('GET', '/subscription/status');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> fetchReportsSummary({
    String range = 'month',
    String? branchId,
  }) async {
    final query = <String>['range=${Uri.encodeQueryComponent(range)}'];
    if (branchId != null && branchId.trim().isNotEmpty) {
      query.add('branch_id=${Uri.encodeQueryComponent(branchId.trim())}');
    }
    final res = await _request('GET', '/reports/summary?${query.join('&')}');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<List<dynamic>> fetchExpenses({String? branchId}) async {
    final path = (branchId != null && branchId.trim().isNotEmpty)
        ? '/expenses?branch_id=${Uri.encodeQueryComponent(branchId.trim())}'
        : '/expenses';
    final res = await _request('GET', path);
    return List<dynamic>.from(res as List);
  }

  Future<Map<String, dynamic>> updateSalonSettings(Map<String, dynamic> data) async {
    final res = await _request('PUT', '/salon', body: data);
    return Map<String, dynamic>.from(res as Map);
  }

  // ── Operational Mutations ───────────────────────────────────────────────
  Future<Map<String, dynamic>> createAppointment(Map<String, dynamic> data) async {
    final res = await _request('POST', '/appointments', body: data);
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> updateAppointment(String id, Map<String, dynamic> data) async {
    final res = await _request('PUT', '/appointments/$id', body: data);
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> appendAppointmentService(String id, Map<String, dynamic> data) async {
    final res = await _request('POST', '/appointments/$id/services', body: data);
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> updateAppointmentStatus(String id, String status) async {
    final res = await _request('PUT', '/appointments/$id/status', body: {'status': status});
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> createCustomer(Map<String, dynamic> data) async {
    final res = await _request('POST', '/customers', body: data);
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> updateCustomer(String customerId, Map<String, dynamic> data) async {
    final res = await _request('PUT', '/customers/$customerId', body: data);
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> importCustomers(
    List<Map<String, dynamic>> customers, {
    String duplicateStrategy = 'merge',
    String? branchId,
  }) async {
    final res = await _request('POST', '/customers/import', body: {
      'customers': customers,
      'duplicateStrategy': duplicateStrategy,
      if (branchId != null && branchId.trim().isNotEmpty) 'branchId': branchId.trim(),
    });
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> createStaff(Map<String, dynamic> data) async {
    final res = await _request('POST', '/staff', body: data);
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> updateStaff(String id, Map<String, dynamic> data) async {
    final res = await _request('PUT', '/staff/$id', body: data);
    return Map<String, dynamic>.from(res as Map);
  }

  Future<void> deleteStaff(String id) async {
    await _request('DELETE', '/staff/$id');
  }

  Future<Map<String, dynamic>> toggleStaffClock(
    String id, {
    double? latitude,
    double? longitude,
    double? accuracyMeters,
  }) async {
    final body = <String, dynamic>{
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (accuracyMeters != null) 'accuracyMeters': accuracyMeters,
    };
    final res = await _request(
      'POST',
      '/staff/$id/toggle-clock',
      body: body.isNotEmpty ? body : null,
    );
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> fetchStaffPresence({String? branchId}) async {
    final path = (branchId != null && branchId.trim().isNotEmpty)
        ? '/staff/presence?branchId=${Uri.encodeQueryComponent(branchId.trim())}'
        : '/staff/presence';
    final res = await _request('GET', path);
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> fetchMyGeofenceStatus() async {
    final res = await _request('GET', '/staff/me/geofence-status');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> staffCheckIn({
    double? latitude,
    double? longitude,
    double? accuracyMeters,
  }) async {
    final res = await _request('POST', '/staff/me/check-in', body: {
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (accuracyMeters != null) 'accuracyMeters': accuracyMeters,
    });
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> staffLocationPing({
    required double latitude,
    required double longitude,
    double? accuracyMeters,
  }) async {
    final res = await _request('POST', '/staff/me/location-ping', body: {
      'latitude': latitude,
      'longitude': longitude,
      if (accuracyMeters != null) 'accuracyMeters': accuracyMeters,
    });
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> staffCheckOut({
    double? latitude,
    double? longitude,
    double? accuracyMeters,
  }) async {
    final res = await _request('POST', '/staff/me/check-out', body: {
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (accuracyMeters != null) 'accuracyMeters': accuracyMeters,
    });
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> createService(Map<String, dynamic> data) async {
    final res = await _request('POST', '/services', body: data);
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> updateService(String serviceId, Map<String, dynamic> data) async {
    final res = await _request('PUT', '/services/$serviceId', body: data);
    return Map<String, dynamic>.from(res as Map);
  }

  Future<void> deleteService(String serviceId) async {
    await _request('DELETE', '/services/$serviceId');
  }

  Future<Map<String, dynamic>> createInventoryItem(Map<String, dynamic> data) async {
    final res = await _request('POST', '/inventory', body: data);
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> adjustInventoryStock(
    String itemId,
    int change, {
    String reason = 'manual_adjustment',
  }) async {
    final res = await _request('POST', '/inventory/$itemId/adjust-stock', body: {
      'change': change,
      'reason': reason,
    });
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> createExpense(Map<String, dynamic> data) async {
    final res = await _request('POST', '/expenses', body: data);
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> createInvoice(Map<String, dynamic> data) async {
    final res = await _request('POST', '/invoices', body: data);
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> updateInvoice(String invoiceId, Map<String, dynamic> data) async {
    final res = await _request('PUT', '/invoices/${Uri.encodeComponent(invoiceId)}', body: data);
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> refundInvoice(
    String invoiceId, {
    double? amount,
    String reason = '',
    bool restockInventory = true,
  }) async {
    final body = <String, dynamic>{
      'restockInventory': restockInventory,
      if (amount != null) 'amount': amount,
      if (reason.trim().isNotEmpty) 'reason': reason.trim(),
    };
    final res = await _request(
      'POST',
      '/invoices/${Uri.encodeComponent(invoiceId)}/refund',
      body: body,
    );
    return Map<String, dynamic>.from(res as Map);
  }

  // ── Memberships & Loyalty Card ───────────────────────────────────────────
  Future<List<dynamic>> fetchMembershipPlans({String? branchId, bool includeInactive = false}) async {
    final params = <String>[];
    if (branchId != null && branchId.isNotEmpty) {
      params.add('branch_id=${Uri.encodeQueryComponent(branchId)}');
    }
    if (includeInactive) params.add('include_inactive=true');
    final qs = params.isNotEmpty ? '?${params.join('&')}' : '';
    final res = await _request('GET', '/memberships/plans$qs');
    return res is List ? res : [];
  }

  Future<Map<String, dynamic>> createMembershipPlan(Map<String, dynamic> data) async {
    final res = await _request('POST', '/memberships/plans', body: data);
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> updateMembershipPlan(String planId, Map<String, dynamic> data) async {
    final res = await _request('PUT', '/memberships/plans/${Uri.encodeComponent(planId)}', body: data);
    return Map<String, dynamic>.from(res as Map);
  }

  Future<void> deleteMembershipPlan(String planId) async {
    await _request('DELETE', '/memberships/plans/${Uri.encodeComponent(planId)}');
  }

  Future<List<dynamic>> fetchMemberships({String? customerId, String? status, String? branchId}) async {
    final params = <String>[];
    if (customerId != null && customerId.isNotEmpty) {
      params.add('customer_id=${Uri.encodeQueryComponent(customerId)}');
    }
    if (status != null && status.isNotEmpty) {
      params.add('status=${Uri.encodeQueryComponent(status)}');
    }
    if (branchId != null && branchId.isNotEmpty) {
      params.add('branch_id=${Uri.encodeQueryComponent(branchId)}');
    }
    final qs = params.isNotEmpty ? '?${params.join('&')}' : '';
    final res = await _request('GET', '/memberships$qs');
    return res is List ? res : [];
  }

  Future<Map<String, dynamic>> fetchCustomerMembership(String customerId) async {
    final res = await _request('GET', '/memberships/customers/${Uri.encodeComponent(customerId)}');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> enrollMembership(Map<String, dynamic> data) async {
    final res = await _request('POST', '/memberships/enroll', body: data);
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> cancelMembership(String membershipId) async {
    final res = await _request('POST', '/memberships/${Uri.encodeComponent(membershipId)}/cancel', body: {});
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> fetchLoyaltyConfig() async {
    final res = await _request('GET', '/loyalty/config');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> updateLoyaltyConfig(Map<String, dynamic> data) async {
    final res = await _request('PUT', '/loyalty/config', body: data);
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> fetchCustomerLoyaltyCard(String customerId) async {
    final res = await _request('GET', '/loyalty/customers/${Uri.encodeComponent(customerId)}/card');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> lookupLoyaltyCard(String code) async {
    final res = await _request('GET', '/loyalty/lookup?code=${Uri.encodeQueryComponent(code)}');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> adjustCustomerLoyalty(
    String customerId, {
    int pointsDelta = 0,
    int stampsDelta = 0,
    String reason = '',
  }) async {
    final res = await _request(
      'POST',
      '/loyalty/customers/${Uri.encodeComponent(customerId)}/adjust',
      body: {
        'pointsDelta': pointsDelta,
        'stampsDelta': stampsDelta,
        if (reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
    );
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> redeemLoyaltyStamp(String customerId, {String notes = ''}) async {
    final res = await _request(
      'POST',
      '/loyalty/customers/${Uri.encodeComponent(customerId)}/redeem-stamp',
      body: {'notes': notes},
    );
    return Map<String, dynamic>.from(res as Map);
  }

  // ── Staff Payroll & Attendance Muster Roll ─────────────────────────────────
  Future<Map<String, dynamic>> fetchPayrollSummary({String? month, String? branchId}) async {
    final params = <String>[];
    if (month != null && month.isNotEmpty) params.add('month=${Uri.encodeQueryComponent(month)}');
    if (branchId != null && branchId.isNotEmpty) params.add('branch_id=${Uri.encodeQueryComponent(branchId)}');
    final qs = params.isNotEmpty ? '?${params.join('&')}' : '';
    final res = await _request('GET', '/payroll/summary$qs');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> fetchMyPayrollSummary({String? month}) async {
    final qs = (month != null && month.isNotEmpty) ? '?month=${Uri.encodeQueryComponent(month)}' : '';
    final res = await _request('GET', '/payroll/my-summary$qs');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> fetchPayrollAttendance({
    String? month,
    String? staffId,
    String? branchId,
  }) async {
    final params = <String>[];
    if (month != null && month.isNotEmpty) params.add('month=${Uri.encodeQueryComponent(month)}');
    if (staffId != null && staffId.isNotEmpty) params.add('staff_id=${Uri.encodeQueryComponent(staffId)}');
    if (branchId != null && branchId.isNotEmpty) params.add('branch_id=${Uri.encodeQueryComponent(branchId)}');
    final qs = params.isNotEmpty ? '?${params.join('&')}' : '';
    final res = await _request('GET', '/payroll/attendance$qs');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> upsertPayrollAttendance(Map<String, dynamic> data) async {
    final res = await _request('POST', '/payroll/attendance', body: data);
    return Map<String, dynamic>.from(res as Map);
  }

  Future<List<dynamic>> fetchPayrollPayouts({String? month, String? staffId, String? branchId}) async {
    final params = <String>[];
    if (month != null && month.isNotEmpty) params.add('month=${Uri.encodeQueryComponent(month)}');
    if (staffId != null && staffId.isNotEmpty) params.add('staff_id=${Uri.encodeQueryComponent(staffId)}');
    if (branchId != null && branchId.isNotEmpty) params.add('branch_id=${Uri.encodeQueryComponent(branchId)}');
    final qs = params.isNotEmpty ? '?${params.join('&')}' : '';
    final res = await _request('GET', '/payroll/payouts$qs');
    return res is List ? res : [];
  }

  Future<Map<String, dynamic>> createPayrollPayout(Map<String, dynamic> data) async {
    final res = await _request('POST', '/payroll/payouts', body: data);
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> updatePayrollPayout(String payoutId, Map<String, dynamic> data) async {
    final res = await _request('PUT', '/payroll/payouts/${Uri.encodeComponent(payoutId)}', body: data);
    return Map<String, dynamic>.from(res as Map);
  }

  // ── Branches ─────────────────────────────────────────────────────────────
  Future<List<dynamic>> fetchBranches() async {
    final res = await _request('GET', '/branches');
    if (res is List) return res;
    return [];
  }

  Future<Map<String, dynamic>> createBranch(Map<String, dynamic> data) async {
    final res = await _request('POST', '/branches', body: data);
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> updateBranch(String branchId, Map<String, dynamic> data) async {
    final res = await _request('PUT', '/branches/$branchId', body: data);
    return Map<String, dynamic>.from(res as Map);
  }

  // ── Dual WhatsApp Business API (Owner RUVEXI + Salon Tenant) ─────────────
  Future<Map<String, dynamic>> getOwnerWhatsAppPreferences() async {
    final res = await _request('GET', '/whatsapp/owner/preferences');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> updateOwnerWhatsAppPreferences(List<Map<String, dynamic>> preferences) async {
    final res = await _request('PUT', '/whatsapp/owner/preferences', body: {'preferences': preferences});
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> sendOwnerWhatsAppReport({String period = 'daily', String? recipientNumber}) async {
    final res = await _request('POST', '/whatsapp/owner/send-report', body: {
      'period': period,
      if (recipientNumber != null && recipientNumber.isNotEmpty) 'recipientNumber': recipientNumber,
    });
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> getSalonWhatsAppStatus() async {
    final res = await _request('GET', '/whatsapp/salon/status');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> deleteBranch(String branchId) async {
    final res = await _request('DELETE', '/branches/$branchId');
    return Map<String, dynamic>.from(res as Map);
  }

  // ── Invitations ──────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> createReceptionistInvitation({
    required String email,
    String? branchId,
    String role = 'SALON_RECEPTIONIST',
  }) async {
    final payload = <String, dynamic>{
      'email': email.trim().toLowerCase(),
      'role': role,
    };
    if (branchId != null && branchId.trim().isNotEmpty) {
      payload['branchId'] = branchId.trim();
    }
    final res = await _request('POST', '/invitations', body: payload);
    return Map<String, dynamic>.from(res as Map);
  }

  // ── S2-02 AI Business Insights ───────────────────────────────────────────
  String _insightsQuery({
    required String period,
    String? startDate,
    String? endDate,
    String? branchId,
  }) {
    final params = <String>['period=${Uri.encodeQueryComponent(period)}'];
    if (startDate != null && startDate.isNotEmpty) {
      params.add('startDate=${Uri.encodeQueryComponent(startDate)}');
    }
    if (endDate != null && endDate.isNotEmpty) {
      params.add('endDate=${Uri.encodeQueryComponent(endDate)}');
    }
    if (branchId != null && branchId.isNotEmpty) {
      params.add('branchId=${Uri.encodeQueryComponent(branchId)}');
    }
    return params.join('&');
  }

  Future<Map<String, dynamic>> fetchBusinessInsightsOverview({
    String period = 'this_month',
    String? startDate,
    String? endDate,
    String? branchId,
  }) async {
    final q = _insightsQuery(period: period, startDate: startDate, endDate: endDate, branchId: branchId);
    final res = await _request('GET', '/ai/insights/overview?$q');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> fetchBusinessInsightsTrends({
    String period = 'this_month',
    String? startDate,
    String? endDate,
    String? branchId,
  }) async {
    final q = _insightsQuery(period: period, startDate: startDate, endDate: endDate, branchId: branchId);
    final res = await _request('GET', '/ai/insights/trends?$q');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> fetchBusinessInsightsServices({
    String period = 'this_month',
    String? startDate,
    String? endDate,
    String? branchId,
  }) async {
    final q = _insightsQuery(period: period, startDate: startDate, endDate: endDate, branchId: branchId);
    final res = await _request('GET', '/ai/insights/services?$q');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> fetchBusinessInsightsBranches({
    String period = 'this_month',
    String? startDate,
    String? endDate,
    String? branchId,
  }) async {
    final q = _insightsQuery(period: period, startDate: startDate, endDate: endDate, branchId: branchId);
    final res = await _request('GET', '/ai/insights/branches?$q');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> generateBusinessInsights({
    String period = 'this_month',
    String? startDate,
    String? endDate,
    String? branchId,
    bool forceRefresh = false,
  }) async {
    final body = <String, dynamic>{
      'period': period,
      'forceRefresh': forceRefresh,
      if (startDate != null && startDate.isNotEmpty) 'startDate': startDate,
      if (endDate != null && endDate.isNotEmpty) 'endDate': endDate,
      if (branchId != null && branchId.isNotEmpty) 'branchId': branchId,
    };
    final res = await _request('POST', '/ai/insights/generate', body: body);
    return Map<String, dynamic>.from(res as Map);
  }

  // ── S2-03 Customer Intelligence ──────────────────────────────────────────

  String _customerQuery({
    String? periodStart,
    String? periodEnd,
    String? branchId,
  }) {
    final parts = <String>[];
    if (periodStart != null && periodStart.isNotEmpty) parts.add('periodStart=$periodStart');
    if (periodEnd != null && periodEnd.isNotEmpty) parts.add('periodEnd=$periodEnd');
    if (branchId != null && branchId.isNotEmpty) parts.add('branchId=$branchId');
    return parts.join('&');
  }

  Future<Map<String, dynamic>> fetchCustomerOverview({
    String? periodStart,
    String? periodEnd,
    String? branchId,
  }) async {
    final q = _customerQuery(periodStart: periodStart, periodEnd: periodEnd, branchId: branchId);
    final res = await _request('GET', '/ai/customers/overview${q.isNotEmpty ? '?$q' : ''}');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> fetchCustomerSegments({
    String? periodStart,
    String? periodEnd,
    String? branchId,
  }) async {
    final q = _customerQuery(periodStart: periodStart, periodEnd: periodEnd, branchId: branchId);
    final res = await _request('GET', '/ai/customers/segments${q.isNotEmpty ? '?$q' : ''}');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> fetchCustomerRetention({
    String? periodStart,
    String? periodEnd,
    String? branchId,
  }) async {
    final q = _customerQuery(periodStart: periodStart, periodEnd: periodEnd, branchId: branchId);
    final res = await _request('GET', '/ai/customers/retention${q.isNotEmpty ? '?$q' : ''}');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> generateCustomerIntelligence({
    String? periodStart,
    String? periodEnd,
    String? branchId,
    bool forceRefresh = false,
  }) async {
    final q = _customerQuery(periodStart: periodStart, periodEnd: periodEnd, branchId: branchId);
    final base = '/ai/customers/generate${q.isNotEmpty ? '?$q' : ''}';
    final sep = q.isNotEmpty ? '&' : '?';
    final url = '$base${forceRefresh ? '${sep}forceRefresh=true' : ''}';
    final res = await _request('POST', url);
    return Map<String, dynamic>.from(res as Map);
  }

  // ── S2-04 Appointment Intelligence ───────────────────────────────────────

  Future<Map<String, dynamic>> fetchAppointmentOverview({
    String period = 'this_month',
    String? startDate,
    String? endDate,
    String? branchId,
  }) async {
    final q = _insightsQuery(period: period, startDate: startDate, endDate: endDate, branchId: branchId);
    final res = await _request('GET', '/ai/appointments/overview?$q');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> fetchAppointmentForecast({
    int horizonDays = 7,
    String? branchId,
  }) async {
    final branchPart = (branchId != null && branchId.isNotEmpty) ? '&branchId=$branchId' : '';
    final res = await _request('GET', '/ai/appointments/forecast?horizonDays=$horizonDays$branchPart');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> generateAppointmentIntelligence({
    String period = 'this_month',
    String? startDate,
    String? endDate,
    String? branchId,
    int horizonDays = 7,
    bool forceRefresh = false,
  }) async {
    final body = <String, dynamic>{
      'period': period,
      'horizonDays': horizonDays,
      'forceRefresh': forceRefresh,
      if (startDate != null && startDate.isNotEmpty) 'startDate': startDate,
      if (endDate != null && endDate.isNotEmpty) 'endDate': endDate,
      if (branchId != null && branchId.isNotEmpty) 'branchId': branchId,
    };
    final res = await _request('POST', '/ai/appointments/generate', body: body);
    return Map<String, dynamic>.from(res as Map);
  }

  // ── S2-05 Inventory Intelligence ─────────────────────────────────────────

  Future<Map<String, dynamic>> fetchInventoryOverview({
    String period = 'this_month',
    String? startDate,
    String? endDate,
    String? branchId,
  }) async {
    final q = _insightsQuery(period: period, startDate: startDate, endDate: endDate, branchId: branchId);
    final res = await _request('GET', '/ai/inventory/overview?$q');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> fetchInventoryForecast({
    int horizonDays = 14,
    String? branchId,
  }) async {
    final branchPart = (branchId != null && branchId.isNotEmpty) ? '&branchId=$branchId' : '';
    final res = await _request('GET', '/ai/inventory/forecast?horizonDays=$horizonDays$branchPart');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> generateInventoryIntelligence({
    String period = 'this_month',
    String? startDate,
    String? endDate,
    String? branchId,
    int horizonDays = 14,
    bool forceRefresh = false,
  }) async {
    final body = <String, dynamic>{
      'period': period,
      'horizonDays': horizonDays,
      'forceRefresh': forceRefresh,
      if (startDate != null && startDate.isNotEmpty) 'startDate': startDate,
      if (endDate != null && endDate.isNotEmpty) 'endDate': endDate,
      if (branchId != null && branchId.isNotEmpty) 'branchId': branchId,
    };
    final res = await _request('POST', '/ai/inventory/generate', body: body);
    return Map<String, dynamic>.from(res as Map);
  }

  // ── S2-06 RUVEXI AI Assistant ────────────────────────────────────────────

  Future<Map<String, dynamic>> fetchAssistantCapabilities({String? branchId}) async {
    final q = (branchId != null && branchId.isNotEmpty) ? '?branchId=$branchId' : '';
    final res = await _request('GET', '/ai/assistant/capabilities$q');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> sendAssistantChatMessage({
    required String message,
    String? conversationId,
    String? branchId,
  }) async {
    final body = <String, dynamic>{
      'message': message,
      if (conversationId != null && conversationId.isNotEmpty) 'conversationId': conversationId,
      if (branchId != null && branchId.isNotEmpty) 'branchId': branchId,
    };
    final res = await _request('POST', '/ai/assistant/chat', body: body);
    return Map<String, dynamic>.from(res as Map);
  }

  Future<void> deleteAssistantConversation(String conversationId) async {
    await _request('DELETE', '/ai/assistant/conversations/$conversationId');
  }

  // ── S2-07 AI Receptionist Staff Inbox ───────────────────────────────────

  Future<Map<String, dynamic>> fetchReceptionistConversations({String? branchId, String? controlMode}) async {
    final params = <String>[];
    if (branchId != null && branchId.isNotEmpty) params.add('branchId=$branchId');
    if (controlMode != null && controlMode.isNotEmpty) params.add('controlMode=$controlMode');
    final q = params.isEmpty ? '' : '?${params.join('&')}';
    final res = await _request('GET', '/ai-receptionist/conversations$q');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> fetchReceptionistConversationDetail(String conversationId) async {
    final res = await _request('GET', '/ai-receptionist/conversations/$conversationId');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> takeoverReceptionistConversation(String conversationId) async {
    final res = await _request('POST', '/ai-receptionist/conversations/$conversationId/takeover', body: {});
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> resumeAiReceptionistConversation(String conversationId) async {
    final res = await _request('POST', '/ai-receptionist/conversations/$conversationId/resume-ai', body: {});
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> sendReceptionistStaffReply(String conversationId, String message) async {
    final res = await _request('POST', '/ai-receptionist/conversations/$conversationId/reply', body: {'message': message});
    return Map<String, dynamic>.from(res as Map);
  }

  // ── S2-08 AI Automated Marketing Campaigns ───────────────────────────────

  Future<Map<String, dynamic>> fetchMarketingOverview({String? branchId}) async {
    final q = (branchId != null && branchId.isNotEmpty) ? '?branchId=$branchId' : '';
    final res = await _request('GET', '/ai/marketing/analytics/overview$q');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> fetchMarketingCampaigns({String? branchId}) async {
    final q = (branchId != null && branchId.isNotEmpty) ? '?branchId=$branchId' : '';
    final res = await _request('GET', '/ai/marketing/campaigns$q');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> createMarketingCampaign(Map<String, dynamic> body) async {
    final res = await _request('POST', '/ai/marketing/campaigns', body: body);
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> previewCampaignAudience(String campaignId) async {
    final res = await _request('POST', '/ai/marketing/campaigns/$campaignId/preview-audience', body: {});
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> generateCampaignContent(String campaignId, {String prompt = '', String language = 'en_US'}) async {
    final res = await _request('POST', '/ai/marketing/campaigns/$campaignId/generate-content', body: {'prompt': prompt, 'language': language});
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> approveMarketingCampaign(String campaignId) async {
    final res = await _request('POST', '/ai/marketing/campaigns/$campaignId/approve', body: {});
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> scheduleOrRunMarketingCampaign(String campaignId, {bool executeNow = false, String? scheduledAt}) async {
    final res = await _request('POST', '/ai/marketing/campaigns/$campaignId/schedule', body: {
      'executeNow': executeNow,
      if (scheduledAt != null) 'scheduledAt': scheduledAt,
    });
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> pauseMarketingCampaign(String campaignId) async {
    final res = await _request('POST', '/ai/marketing/campaigns/$campaignId/pause', body: {});
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> cancelMarketingCampaign(String campaignId) async {
    final res = await _request('POST', '/ai/marketing/campaigns/$campaignId/cancel', body: {});
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> fetchMarketingCampaignAnalytics(String campaignId) async {
    final res = await _request('GET', '/ai/marketing/campaigns/$campaignId/analytics');
    return Map<String, dynamic>.from(res as Map);
  }
}

typedef VoidCallbackLike = void Function();

