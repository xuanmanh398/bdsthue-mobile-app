import 'package:flutter/material.dart';
import '../../screens/account_screen.dart';
import '../../screens/appointments_screen.dart';
import '../../screens/demands_screen.dart';
import '../../screens/generic_module_screen.dart';
import '../../screens/properties_screen.dart';
import '../../utils/app_config.dart';

typedef ModuleScreenBuilder = Widget Function(AdminModuleItem module);

/// Registry kiến trúc plugin cho các phân hệ quản trị.
/// Khi mở rộng thêm phân hệ Native mới (VD: FinanceScreen, ContractScreen...),
/// chỉ cần đăng ký 1 dòng vào [_builders] mà không cần sửa MainShell.
class ModuleRegistry {
  ModuleRegistry._();

  static final Map<String, ModuleScreenBuilder> _builders = {
    'properties': (_) => const PropertiesScreen(),
    'demands': (_) => const DemandsScreen(),
    'appointments': (_) => const AppointmentsScreen(),
    'users': (_) => const AccountScreen(),
  };

  /// Đăng ký thêm màn hình Native chuyên sâu cho bất kỳ moduleKey nào.
  static void register(String moduleKey, ModuleScreenBuilder builder) {
    _builders[moduleKey] = builder;
  }

  /// Tự động trả về màn hình Native chuyên sâu nếu đã đăng ký,
  /// ngược lại tự fallback sang GenericModuleScreen đọc dữ liệu động từ API.
  static Widget buildScreen(AdminModuleItem module) {
    final builder = _builders[module.key];
    if (builder != null) return builder(module);
    return GenericModuleScreen(module: module);
  }
}
