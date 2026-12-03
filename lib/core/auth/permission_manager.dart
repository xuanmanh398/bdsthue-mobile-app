import 'package:flutter/material.dart';
import '../../utils/app_config.dart';

/// Quản lý tập trung Phân quyền động (Server-Driven Permissions),
/// Danh sách phân hệ động (Dynamic Modules) và Thông tin cập nhật phiên bản.
class PermissionManager extends ChangeNotifier {
  PermissionManager._();
  static final PermissionManager instance = PermissionManager._();

  Map<String, bool> _permissions = {};
  List<AdminModuleItem> _dynamicModules = [];
  bool _bootstrapped = false;
  String _latestVersion = AppConfig.version;
  bool _forceUpdate = false;

  bool get isBootstrapped => _bootstrapped;
  String get latestVersion => _latestVersion;
  bool get forceUpdate => _forceUpdate;
  bool get hasUpdate => _compareSemver(_latestVersion, AppConfig.version) > 0;

  bool can(String permissionKey, {bool fallback = false}) {
    if (_permissions.containsKey(permissionKey)) {
      return _permissions[permissionKey] == true;
    }
    if (_bootstrapped) return false;
    return fallback;
  }

  List<AdminModuleItem> getModules({required bool isAdminFallback}) {
    if (_bootstrapped) return _dynamicModules;
    if (isAdminFallback) return kAllAdminModules;
    return const [];
  }

  void applyBootstrap(Map<String, dynamic> data) {
    final perms = data['permissions'];
    if (perms is Map) {
      _permissions = perms.map((k, v) => MapEntry(k.toString(), v == true));
    } else {
      _permissions = {};
    }

    final appCfg = data['appConfig'];
    if (appCfg is Map) {
      _latestVersion = (appCfg['latestVersion'] ?? AppConfig.version).toString();
      _forceUpdate = appCfg['forceUpdate'] == true;
    }

    final rawMods = data['modules'];
    final parsed = <AdminModuleItem>[];
    if (rawMods is List) {
      for (final item in rawMods) {
        if (item is! Map) continue;
        if (item['enabled'] == false) continue;
        final key = (item['key'] ?? '').toString();
        if (key.isEmpty) continue;
        parsed.add(AdminModuleItem(
          key: key,
          title: (item['title'] ?? key).toString(),
          path: (item['path'] ?? '/$key').toString(),
          icon: _resolveIcon((item['icon'] ?? '').toString()),
          color: _resolveColor((item['color'] ?? '#2563EB').toString()),
        ));
      }
    }
    _dynamicModules = parsed;
    _bootstrapped = true;

    notifyListeners();
  }

  void clear() {
    _permissions = {};
    _dynamicModules = [];
    _bootstrapped = false;
    _latestVersion = AppConfig.version;
    _forceUpdate = false;
    notifyListeners();
  }

  static IconData _resolveIcon(String name) {
    switch (name) {
      case 'home':
        return Icons.home_outlined;
      case 'assignment':
        return Icons.assignment_turned_in_outlined;
      case 'map':
        return Icons.map_outlined;
      case 'bolt':
        return Icons.bolt_outlined;
      case 'chart':
        return Icons.show_chart_rounded;
      case 'people':
        return Icons.people_outline_rounded;
      case 'work':
        return Icons.work_outline_rounded;
      case 'time':
        return Icons.access_time_rounded;
      case 'apartment':
        return Icons.apartment_rounded;
      case 'payments':
        return Icons.payments_outlined;
      case 'money':
        return Icons.monetization_on_outlined;
      case 'bar_chart':
        return Icons.bar_chart_rounded;
      case 'document':
        return Icons.description_outlined;
      case 'upload':
        return Icons.upload_file_outlined;
      case 'groups':
        return Icons.groups_outlined;
      case 'tag':
        return Icons.tag_rounded;
      case 'account':
        return Icons.person_outline_rounded;
      default:
        return Icons.widgets_outlined;
    }
  }

  static Color _resolveColor(String hex) {
    final cleaned = hex.replaceAll('#', '').trim();
    if (cleaned.length == 6) {
      final val = int.tryParse('FF$cleaned', radix: 16);
      if (val != null) return Color(val);
    }
    return const Color(0xFF2563EB);
  }

  static int _compareSemver(String a, String b) {
    final pa = a.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final pb = b.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    for (int i = 0; i < 3; i++) {
      final va = i < pa.length ? pa[i] : 0;
      final vb = i < pb.length ? pb[i] : 0;
      if (va != vb) return va.compareTo(vb);
    }
    return 0;
  }
}
