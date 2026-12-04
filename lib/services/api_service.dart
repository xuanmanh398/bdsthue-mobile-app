import 'dart:convert';
import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../core/auth/permission_manager.dart';
import '../models/app_models.dart';
import '../utils/app_config.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  static const String baseUrl =
      'http://bdsthue.com/Portals/bdsthue/Skins/bdsthue/MobileApi.ashx';
  static const String syncUrl =
      'http://bdsthue.com/Portals/bdsthue/Skins/bdsthue/SyncThueNhanh.ashx';

  static const String _kTokenKey = 'bdsthue_auth_token';
  static const String _kUserKey = 'bdsthue_auth_user';

  String? _token;
  AuthUser? _currentUser;
  String _cachedFingerprint = '';
  void Function(String reason)? onForceLogout;

  String? get token => _token;
  AuthUser? get currentUser => _currentUser;
  bool get isLoggedIn => _token != null && _token!.isNotEmpty && _currentUser != null;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_kTokenKey);
    final userRaw = prefs.getString(_kUserKey);
    if (userRaw != null && userRaw.isNotEmpty) {
      try {
        _currentUser = AuthUser.fromJson(jsonDecode(userRaw) as Map<String, dynamic>);
      } catch (_) {
        _currentUser = null;
      }
    }
    try {
      final info = await _collectDeviceInfo();
      _cachedFingerprint = info['deviceFingerprint'] ?? '';
    } catch (_) {}
  }

  Future<void> logout() async {
    _token = null;
    _currentUser = null;
    PermissionManager.instance.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kTokenKey);
    await prefs.remove(_kUserKey);
  }

  Future<void> fetchBootstrap() async {
    if (!isLoggedIn) return;
    try {
      final res = await http
          .get(_uri('bootstrap'), headers: _headers())
          .timeout(const Duration(seconds: 15));
      final data = _parseResponse(res);
      if (data['user'] is Map<String, dynamic>) {
        _currentUser = AuthUser.fromJson(data['user'] as Map<String, dynamic>);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_kUserKey, jsonEncode(_currentUser!.toJson()));
      }
      PermissionManager.instance.applyBootstrap(data);
    } catch (_) {
      // Giữ cấu hình fallback nếu mạng chậm
    }
  }

  Map<String, String> _headers({bool auth = true}) {
    final h = <String, String>{
      'Content-Type': 'application/json; charset=utf-8',
      'Accept': 'application/json',
    };
    if (auth && _token != null && _token!.isNotEmpty) {
      h['Authorization'] = 'Bearer $_token';
    }
    if (_cachedFingerprint.isNotEmpty) {
      h['X-Device-Fingerprint'] = _cachedFingerprint;
    }
    return h;
  }

  Uri _uri(String action, [Map<String, String>? params]) {
    final q = <String, String>{'action': action};
    if (params != null) {
      params.forEach((k, v) {
        if (v.isNotEmpty) q[k] = v;
      });
    }
    return Uri.parse(baseUrl).replace(queryParameters: q);
  }

  Map<String, dynamic> _parseResponse(http.Response res) {
    Map<String, dynamic> data;
    try {
      data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException('Phản hồi không hợp lệ từ máy chủ (HTTP ${res.statusCode})',
          statusCode: res.statusCode);
    }
    if (res.statusCode == 401 || data['forceLogout'] == true) {
      final msg = data['message']?.toString() ?? 'Phiên đăng nhập đã bị chấm dứt.';
      onForceLogout?.call(msg);
      throw ApiException(msg, statusCode: 401);
    }
    if (res.statusCode >= 400 || data['success'] == false) {
      throw ApiException(data['message']?.toString() ?? 'Thao tác thất bại.',
          statusCode: res.statusCode);
    }
    return data;
  }

  static const MethodChannel _deviceChannel = MethodChannel('com.bdsthue.app/device');

  Future<Map<String, String>> _collectDeviceInfo() async {
    String deviceName = 'BdsThue Mobile';
    String osName = Platform.operatingSystem;
    String osVersion = Platform.operatingSystemVersion;
    String deviceType = 'Mobile';
    String fingerprint = '';

    try {
      final plugin = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final a = await plugin.androidInfo;
        final brand = a.brand.trim();
        final model = a.model.trim();
        final capBrand = brand.isNotEmpty
            ? '${brand[0].toUpperCase()}${brand.substring(1)}'
            : '';
        deviceName = model.toLowerCase().startsWith(brand.toLowerCase())
            ? model
            : '$capBrand $model'.trim();
        osName = 'Android';
        osVersion = a.version.release;

        // Lấy ANDROID_ID phần cứng cố định (không đổi khi cập nhật hoặc gỡ cài lại App)
        String androidId = '';
        try {
          androidId = (await _deviceChannel.invokeMethod<String>('getAndroidId') ?? '').trim();
        } catch (_) {}
        if (androidId.isNotEmpty) {
          fingerprint = 'android_hw_$androidId';
        } else {
          fingerprint = 'android_dev_${a.brand}_${a.model}_${a.hardware}_${a.device}';
        }
      } else if (Platform.isIOS) {
        final i = await plugin.iosInfo;
        deviceName = i.name.isNotEmpty ? i.name : i.utsname.machine;
        osName = 'iOS';
        osVersion = i.systemVersion;
        fingerprint = 'ios_hw_${i.identifierForVendor ?? i.utsname.machine}';
      }
    } catch (_) {}

    if (fingerprint.isEmpty) {
      final prefs = await SharedPreferences.getInstance();
      fingerprint = prefs.getString('bdsthue_device_install_id') ?? '';
      if (fingerprint.isEmpty) {
        fingerprint = 'app_${DateTime.now().millisecondsSinceEpoch}_${Platform.operatingSystem}';
        await prefs.setString('bdsthue_device_install_id', fingerprint);
      }
    }

    return {
      'deviceFingerprint': fingerprint,
      'deviceName': deviceName,
      'deviceType': deviceType,
      'browserName': 'BdsThue App',
      'browserVersion': AppConfig.version,
      'osName': osName,
      'osVersion': osVersion,
    };
  }

  Future<String?> registerCurrentDevice() async {
    if (!isLoggedIn) return null;
    try {
      final info = await _collectDeviceInfo();
      _cachedFingerprint = info['deviceFingerprint'] ?? _cachedFingerprint;
      final res = await http
          .post(_uri('register_device'), headers: _headers(), body: jsonEncode(info))
          .timeout(const Duration(seconds: 15));
      try {
        final d = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        if (d['forceLogout'] == true || d['success'] == false || res.statusCode == 403 || res.statusCode == 401) {
          return d['message']?.toString() ?? 'Tài khoản hoặc thiết bị đã bị khóa.';
        }
      } catch (_) {
        if (res.statusCode == 403 || res.statusCode == 401) {
          return 'Tài khoản hoặc thiết bị đã bị khóa.';
        }
      }
    } catch (_) {
      // Không làm gián đoạn nếu mất mạng tạm thời
    }
    return null;
  }

  Future<AuthUser> login(String username, String password) async {
    final deviceInfo = await _collectDeviceInfo();
    final res = await http
        .post(
          _uri('login'),
          headers: _headers(auth: false),
          body: jsonEncode({
            'username': username.trim(),
            'password': password,
            ...deviceInfo,
          }),
        )
        .timeout(const Duration(seconds: 20));
    final data = _parseResponse(res);
    final tok = data['token']?.toString() ?? '';
    final user = AuthUser.fromJson(data['user'] as Map<String, dynamic>);

    _token = tok;
    _currentUser = user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTokenKey, tok);
    await prefs.setString(_kUserKey, jsonEncode(user.toJson()));
    return user;
  }

  Future<({DashboardStats stats, List<PropertyItem> recent})> getDashboard() async {
    final res = await http
        .get(_uri('dashboard'), headers: _headers())
        .timeout(const Duration(seconds: 20));
    final data = _parseResponse(res);
    final stats = DashboardStats.fromJson(data['stats'] as Map<String, dynamic>);
    final recent = (data['recentProperties'] as List? ?? [])
        .map((e) => PropertyItem.fromJson(e as Map<String, dynamic>))
        .toList();
    return (stats: stats, recent: recent);
  }

  Future<({
    List<PropertyItem> items,
    int total,
    int totalPages,
    List<String> districts,
    List<PropertyTypeOption> types,
  })> getProperties({
    int page = 1,
    int pageSize = 20,
    String q = '',
    String district = '',
    String status = '',
    int typeId = 0,
    String minPrice = '',
    String maxPrice = '',
    String minArea = '',
    String maxArea = '',
    String minFloors = '',
    String maxFloors = '',
    String minFrontage = '',
    String maxFrontage = '',
    String source = '',
    bool includeMeta = false,
  }) async {
    final res = await http
        .get(
          _uri('properties', {
            'page': '$page',
            'pageSize': '$pageSize',
            'q': q,
            'district': district,
            'status': status,
            if (typeId > 0) 'typeId': '$typeId',
            'minPrice': minPrice,
            'maxPrice': maxPrice,
            'minArea': minArea,
            'maxArea': maxArea,
            'minFloors': minFloors,
            'maxFloors': maxFloors,
            'minFrontage': minFrontage,
            'maxFrontage': maxFrontage,
            'source': source,
            if (includeMeta) 'meta': '1',
          }),
          headers: _headers(),
        )
        .timeout(const Duration(seconds: 25));
    final data = _parseResponse(res);
    final items = (data['items'] as List? ?? [])
        .map((e) => PropertyItem.fromJson(e as Map<String, dynamic>))
        .toList();
    final districts = (data['districts'] as List? ?? []).map((e) => e.toString()).toList();
    final types = (data['types'] as List? ?? [])
        .map((e) => PropertyTypeOption.fromJson(e as Map<String, dynamic>))
        .toList();
    return (
      items: items,
      total: (data['total'] as num?)?.toInt() ?? 0,
      totalPages: (data['totalPages'] as num?)?.toInt() ?? 1,
      districts: districts,
      types: types,
    );
  }

  Future<PropertyTypeOption> addPropertyType(String typeName) async {
    final res = await http
        .post(_uri('property_type_add'), headers: _headers(), body: jsonEncode({'typeName': typeName}))
        .timeout(const Duration(seconds: 20));
    final data = _parseResponse(res);
    return PropertyTypeOption(
      id: (data['id'] as num?)?.toInt() ?? 0,
      name: (data['name'] ?? typeName).toString(),
    );
  }

  Future<Map<String, dynamic>> syncThueNhanh({required String mode, int pages = 1}) async {
    final uri = Uri.parse(syncUrl).replace(queryParameters: {
      'action': mode, // 'check' hoặc 'sync'
      'pages': '$pages',
    });
    final res = await http
        .get(uri, headers: _headers())
        .timeout(const Duration(seconds: 90));
    return _parseResponse(res);
  }

  Future<Map<String, dynamic>> checkThueNhanhPage(int page) async {
    final uri = Uri.parse(syncUrl).replace(queryParameters: {
      'action': 'check_page',
      'page': '$page',
    });
    final res = await http
        .get(uri, headers: _headers())
        .timeout(const Duration(seconds: 35));
    return _parseResponse(res);
  }

  Future<Map<String, dynamic>> syncThueNhanhOne({
    required String mode,
    required int propertyId,
    required Map<String, dynamic> item,
  }) async {
    final uri = Uri.parse(syncUrl).replace(queryParameters: {
      'action': 'sync_one',
    });
    final res = await http
        .post(
          uri,
          headers: _headers(),
          body: jsonEncode({
            'mode': mode,
            'propertyId': propertyId,
            'item': item,
          }),
        )
        .timeout(const Duration(seconds: 60));
    return _parseResponse(res);
  }

  Future<({PropertyItem item, List<PropertyMedia> media, List<PropertyLegalDoc> legalDocs})>
      getPropertyDetail(int id) async {
    final res = await http
        .get(_uri('property_detail', {'id': '$id'}), headers: _headers())
        .timeout(const Duration(seconds: 20));
    final data = _parseResponse(res);
    final item = PropertyItem.fromJson(data['item'] as Map<String, dynamic>);
    final media = (data['media'] as List? ?? [])
        .map((e) => PropertyMedia.fromJson(e as Map<String, dynamic>))
        .toList();
    final legalDocs = (data['legalDocs'] as List? ?? [])
        .map((e) => PropertyLegalDoc.fromJson(e as Map<String, dynamic>))
        .toList();
    return (item: item, media: media, legalDocs: legalDocs);
  }

  Future<({int propertyId, String message})> saveProperty(Map<String, dynamic> payload) async {
    final res = await http
        .post(_uri('property_save'), headers: _headers(), body: jsonEncode(payload))
        .timeout(const Duration(seconds: 20));
    final data = _parseResponse(res);
    return (
      propertyId: (data['propertyId'] as num?)?.toInt() ?? 0,
      message: data['message']?.toString() ?? 'Đã lưu thành công.',
    );
  }

  Future<String> uploadPropertyMedia({
    required int propertyId,
    required String fileName,
    required String base64Data,
    String caption = '',
    bool isPrimary = false,
  }) async {
    final res = await http
        .post(
          _uri('property_media_upload'),
          headers: _headers(),
          body: jsonEncode({
            'propertyId': propertyId,
            'fileName': fileName,
            'base64Data': base64Data,
            'caption': caption,
            'isPrimary': isPrimary,
          }),
        )
        .timeout(const Duration(seconds: 40));
    final data = _parseResponse(res);
    return data['message']?.toString() ?? 'Đã tải ảnh lên.';
  }

  Future<String> deletePropertyMedia(int propertyId, int mediaId) async {
    final res = await http
        .post(
          _uri('property_media_delete'),
          headers: _headers(),
          body: jsonEncode({'propertyId': propertyId, 'mediaId': mediaId}),
        )
        .timeout(const Duration(seconds: 20));
    final data = _parseResponse(res);
    return data['message']?.toString() ?? 'Đã xóa ảnh.';
  }

  Future<String> uploadPropertyDoc({
    required int propertyId,
    required String documentType,
    required String documentTitle,
    required String fileName,
    required String base64Data,
  }) async {
    final res = await http
        .post(
          _uri('property_doc_upload'),
          headers: _headers(),
          body: jsonEncode({
            'propertyId': propertyId,
            'documentType': documentType,
            'documentTitle': documentTitle,
            'fileName': fileName,
            'base64Data': base64Data,
          }),
        )
        .timeout(const Duration(seconds: 40));
    final data = _parseResponse(res);
    return data['message']?.toString() ?? 'Đã tải hồ sơ pháp lý.';
  }

  Future<String> deletePropertyDoc(int propertyId, int documentId) async {
    final res = await http
        .post(
          _uri('property_doc_delete'),
          headers: _headers(),
          body: jsonEncode({'propertyId': propertyId, 'documentId': documentId}),
        )
        .timeout(const Duration(seconds: 20));
    final data = _parseResponse(res);
    return data['message']?.toString() ?? 'Đã xóa hồ sơ pháp lý.';
  }

  Future<String> deleteProperty(int propertyId) async {
    final res = await http
        .post(
          _uri('property_delete'),
          headers: _headers(),
          body: jsonEncode({'propertyId': propertyId}),
        )
        .timeout(const Duration(seconds: 20));
    final data = _parseResponse(res);
    return data['message']?.toString() ?? 'Đã xóa.';
  }

  Future<({
    List<DemandItem> items,
    int total,
    int buyCount,
    int sellCount,
    int rentCount,
  })> getDemands({
    int page = 1,
    String q = '',
    String type = '',
    String status = '',
  }) async {
    final res = await http
        .get(
          _uri('demands', {
            'page': '$page',
            'pageSize': '30',
            'q': q,
            'type': type,
            'status': status,
          }),
          headers: _headers(),
        )
        .timeout(const Duration(seconds: 20));
    final data = _parseResponse(res);
    final summary = data['summary'] as Map<String, dynamic>? ?? {};
    final items = (data['items'] as List? ?? [])
        .map((e) => DemandItem.fromJson(e as Map<String, dynamic>))
        .toList();
    return (
      items: items,
      total: (summary['total'] as num?)?.toInt() ?? items.length,
      buyCount: (summary['buy'] as num?)?.toInt() ?? 0,
      sellCount: (summary['sell'] as num?)?.toInt() ?? 0,
      rentCount: (summary['rent'] as num?)?.toInt() ?? 0,
    );
  }

  Future<String> saveDemand(Map<String, dynamic> payload) async {
    final res = await http
        .post(_uri('demand_save'), headers: _headers(), body: jsonEncode(payload))
        .timeout(const Duration(seconds: 20));
    final data = _parseResponse(res);
    return data['message']?.toString() ?? 'Đã lưu nhu cầu.';
  }

  Future<String> deleteDemand(int demandId) async {
    final res = await http
        .post(_uri('demand_delete'), headers: _headers(), body: jsonEncode({'demandId': demandId}))
        .timeout(const Duration(seconds: 20));
    final data = _parseResponse(res);
    return data['message']?.toString() ?? 'Đã xóa nhu cầu.';
  }

  Future<({List<AppointmentItem> items, int total})> getAppointments({
    int page = 1,
    String q = '',
    String status = '',
  }) async {
    final res = await http
        .get(
          _uri('appointments', {
            'page': '$page',
            'pageSize': '30',
            'q': q,
            'status': status,
          }),
          headers: _headers(),
        )
        .timeout(const Duration(seconds: 20));
    final data = _parseResponse(res);
    final items = (data['items'] as List? ?? [])
        .map((e) => AppointmentItem.fromJson(e as Map<String, dynamic>))
        .toList();
    return (items: items, total: (data['total'] as num?)?.toInt() ?? items.length);
  }

  Future<String> saveAppointment(Map<String, dynamic> payload) async {
    final res = await http
        .post(_uri('appointment_save'), headers: _headers(), body: jsonEncode(payload))
        .timeout(const Duration(seconds: 20));
    final data = _parseResponse(res);
    return data['message']?.toString() ?? 'Đã lưu lịch hẹn.';
  }

  Future<String> updateAppointmentStatus(int appointmentId, String status) async {
    final res = await http
        .post(
          _uri('appointment_status'),
          headers: _headers(),
          body: jsonEncode({'appointmentId': appointmentId, 'currentStatus': status}),
        )
        .timeout(const Duration(seconds: 20));
    final data = _parseResponse(res);
    return data['message']?.toString() ?? 'Đã cập nhật trạng thái.';
  }

  Future<List<PortalUser>> getUsers({String q = ''}) async {
    final res = await http
        .get(_uri('users', {'q': q}), headers: _headers())
        .timeout(const Duration(seconds: 20));
    final data = _parseResponse(res);
    return (data['items'] as List? ?? [])
        .map((e) => PortalUser.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<String> toggleUserAuth(int userId, bool authorised) async {
    final res = await http
        .post(
          _uri('user_toggle_auth'),
          headers: _headers(),
          body: jsonEncode({'userId': userId, 'authorised': authorised}),
        )
        .timeout(const Duration(seconds: 20));
    final data = _parseResponse(res);
    return data['message']?.toString() ?? 'Đã cập nhật tài khoản.';
  }

  Future<String> createUser({
    required String username,
    required String password,
    required String displayName,
    required String email,
    bool isAdmin = false,
    bool authorised = true,
  }) async {
    final res = await http
        .post(
          _uri('user_create'),
          headers: _headers(),
          body: jsonEncode({
            'username': username,
            'password': password,
            'displayName': displayName,
            'email': email,
            'isAdmin': isAdmin,
            'authorised': authorised,
          }),
        )
        .timeout(const Duration(seconds: 20));
    final data = _parseResponse(res);
    return data['message']?.toString() ?? 'Đã tạo tài khoản.';
  }

  Future<String> updateUser({
    required int userId,
    required String displayName,
    required String email,
  }) async {
    final res = await http
        .post(
          _uri('user_update'),
          headers: _headers(),
          body: jsonEncode({'userId': userId, 'displayName': displayName, 'email': email}),
        )
        .timeout(const Duration(seconds: 20));
    final data = _parseResponse(res);
    return data['message']?.toString() ?? 'Đã cập nhật tài khoản.';
  }

  Future<String> resetUserPassword(int userId, String newPassword) async {
    final res = await http
        .post(
          _uri('user_reset_password'),
          headers: _headers(),
          body: jsonEncode({'userId': userId, 'newPassword': newPassword}),
        )
        .timeout(const Duration(seconds: 20));
    final data = _parseResponse(res);
    return data['message']?.toString() ?? 'Đã đặt lại mật khẩu.';
  }

  Future<String> setUserAdmin(int userId, bool isAdmin) async {
    final res = await http
        .post(
          _uri('user_set_admin'),
          headers: _headers(),
          body: jsonEncode({'userId': userId, 'isAdmin': isAdmin}),
        )
        .timeout(const Duration(seconds: 20));
    final data = _parseResponse(res);
    return data['message']?.toString() ?? 'Đã cập nhật quyền.';
  }

  Future<List<PortalRole>> getRoles() async {
    final res = await http
        .get(_uri('roles'), headers: _headers())
        .timeout(const Duration(seconds: 20));
    final data = _parseResponse(res);
    return (data['items'] as List? ?? [])
        .map((e) => PortalRole.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<String> setUserRoles(int userId, List<int> roleIds) async {
    final res = await http
        .post(
          _uri('user_roles_set'),
          headers: _headers(),
          body: jsonEncode({'userId': userId, 'roleIds': roleIds}),
        )
        .timeout(const Duration(seconds: 20));
    final data = _parseResponse(res);
    return data['message']?.toString() ?? 'Đã cập nhật phân quyền.';
  }

  Future<String> deleteUser(int userId) async {
    final res = await http
        .post(
          _uri('user_delete'),
          headers: _headers(),
          body: jsonEncode({'userId': userId}),
        )
        .timeout(const Duration(seconds: 20));
    final data = _parseResponse(res);
    return data['message']?.toString() ?? 'Đã xóa tài khoản.';
  }

  Future<List<MemberDevice>> getDevices({String q = '', String status = '', int? userId}) async {
    final res = await http
        .get(
          _uri('devices', {
            'q': q,
            'status': status,
            if (userId != null && userId > 0) 'userId': '$userId',
          }),
          headers: _headers(),
        )
        .timeout(const Duration(seconds: 20));
    final data = _parseResponse(res);
    return (data['items'] as List? ?? [])
        .map((e) => MemberDevice.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<String> deviceAction(String deviceId, String op, {String reason = ''}) async {
    final res = await http
        .post(
          _uri('device_action'),
          headers: _headers(),
          body: jsonEncode({'deviceId': deviceId, 'op': op, 'reason': reason}),
        )
        .timeout(const Duration(seconds: 20));
    final data = _parseResponse(res);
    return data['message']?.toString() ?? 'Đã cập nhật thiết bị.';
  }

  Future<List<Map<String, dynamic>>> getModuleItems(String moduleKey, {String q = ''}) async {
    final res = await http
        .get(_uri('module_items', {'module': moduleKey, 'q': q}), headers: _headers())
        .timeout(const Duration(seconds: 20));
    final data = _parseResponse(res);
    return (data['items'] as List? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }
}
