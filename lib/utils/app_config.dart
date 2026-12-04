import 'package:flutter/material.dart';

class AppConfig {
  static const String appName = 'BdsThue';
  static const String version = '2.3.4';
  static const int buildNumber = 19;
  static const String versionDisplay = 'v$version (build $buildNumber)';
  static const String webBaseUrl = 'http://bdsthue.com';
  static const String mobileApiUrl =
      'http://bdsthue.com/Portals/bdsthue/Skins/bdsthue/MobileApi.ashx';
}

class AdminModuleItem {
  final String key;
  final String title;
  final String path;
  final IconData icon;
  final Color color;
  final bool adminOnly;

  const AdminModuleItem({
    required this.key,
    required this.title,
    required this.path,
    required this.icon,
    required this.color,
    this.adminOnly = false,
  });
}

/// Đầy đủ 17 phân hệ giống hệt trang Quản trị web (/quan-ly - admin.ascx)
const List<AdminModuleItem> kAllAdminModules = [
  AdminModuleItem(
    key: 'properties',
    title: 'Bất động sản',
    path: '/bat-dong-san',
    icon: Icons.home_outlined,
    color: Color(0xFF2563EB),
  ),
  AdminModuleItem(
    key: 'demands',
    title: 'Nhu cầu Bất động sản',
    path: '/nhu-cau-bds',
    icon: Icons.assignment_turned_in_outlined,
    color: Color(0xFF0284C7),
  ),
  AdminModuleItem(
    key: 'map',
    title: 'Bản đồ Bất động sản',
    path: '/ban-do-bds',
    icon: Icons.map_outlined,
    color: Color(0xFF0284C7),
  ),
  AdminModuleItem(
    key: 'matching',
    title: 'Khớp nối Cung - Cầu',
    path: '/khop-noi-cung-cau',
    icon: Icons.bolt_outlined,
    color: Color(0xFFD97706),
  ),
  AdminModuleItem(
    key: 'valuation',
    title: 'Định giá Bất động sản',
    path: '/dinh-gia-bds',
    icon: Icons.show_chart_rounded,
    color: Color(0xFF059669),
  ),
  AdminModuleItem(
    key: 'contacts',
    title: 'Danh bạ Chủ & Khách',
    path: '/danh-ba',
    icon: Icons.people_outline_rounded,
    color: Color(0xFFDC2626),
  ),
  AdminModuleItem(
    key: 'transactions',
    title: 'Giao dịch & Hợp đồng',
    path: '/giao-dich',
    icon: Icons.work_outline_rounded,
    color: Color(0xFF854D0E),
  ),
  AdminModuleItem(
    key: 'appointments',
    title: 'Hoạt động & Lịch hẹn',
    path: '/hoat-dong',
    icon: Icons.access_time_rounded,
    color: Color(0xFF16A34A),
  ),
  AdminModuleItem(
    key: 'projects',
    title: 'Dự án Bất động sản',
    path: '/du-an',
    icon: Icons.apartment_rounded,
    color: Color(0xFF1D4ED8),
  ),
  AdminModuleItem(
    key: 'finance',
    title: 'Tài chính Thu - Chi',
    path: '/tai-chinh',
    icon: Icons.payments_outlined,
    color: Color(0xFF0284C7),
  ),
  AdminModuleItem(
    key: 'commissions',
    title: 'Hoa hồng Môi giới',
    path: '/hoa-hong',
    icon: Icons.monetization_on_outlined,
    color: Color(0xFFE11D48),
  ),
  AdminModuleItem(
    key: 'reports',
    title: 'Thống kê & Báo cáo',
    path: '/thong-ke',
    icon: Icons.bar_chart_rounded,
    color: Color(0xFF0284C7),
  ),
  AdminModuleItem(
    key: 'documents',
    title: 'Văn bản & Tài liệu',
    path: '/tai-lieu',
    icon: Icons.description_outlined,
    color: Color(0xFF4338CA),
  ),
  AdminModuleItem(
    key: 'import_export',
    title: 'Nhập / Xuất Excel',
    path: '/nhap-xuat',
    icon: Icons.upload_file_outlined,
    color: Color(0xFF16A34A),
  ),
  AdminModuleItem(
    key: 'networks',
    title: 'Mạng lưới & Thành viên',
    path: '/mang-luoi',
    icon: Icons.groups_outlined,
    color: Color(0xFF854D0E),
  ),
  AdminModuleItem(
    key: 'tags',
    title: 'Hashtag & Đường phố',
    path: '/hashtag',
    icon: Icons.tag_rounded,
    color: Color(0xFF16A34A),
  ),
  AdminModuleItem(
    key: 'users',
    title: 'Quản lý tài khoản',
    path: '/quan-ly-tai-khoan',
    icon: Icons.person_outline_rounded,
    color: Color(0xFF2563EB),
    adminOnly: true,
  ),
];
