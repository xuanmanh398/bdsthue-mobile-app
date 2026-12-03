import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AppFormatters {
  static String formatPrice(double? price) {
    if (price == null || price <= 0) return 'Thỏa thuận';
    if (price >= 1000000000) {
      final ty = price / 1000000000;
      return '${_trimZero(ty)} tỷ';
    }
    if (price >= 1000000) {
      final tr = price / 1000000;
      return '${_trimZero(tr)} triệu';
    }
    return '${NumberFormat('#,###', 'vi_VN').format(price)} đ';
  }

  static String _trimZero(double v) {
    final s = v.toStringAsFixed(2);
    if (s.endsWith('.00')) return s.substring(0, s.length - 3);
    if (s.endsWith('0')) return s.substring(0, s.length - 1);
    return s;
  }

  static String formatDate(String iso) {
    if (iso.isEmpty) return '--';
    try {
      final dt = DateTime.parse(iso).toLocal();
      return DateFormat('dd/MM/yyyy').format(dt);
    } catch (_) {
      return iso;
    }
  }

  static String formatDateTime(String iso) {
    if (iso.isEmpty) return '--';
    try {
      final dt = DateTime.parse(iso).toLocal();
      return DateFormat('HH:mm - dd/MM/yyyy').format(dt);
    } catch (_) {
      return iso;
    }
  }

  static String statusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return 'Còn hàng';
      case 'pending':
      case 'submitted':
        return 'Chờ duyệt';
      case 'draft':
        return 'Nháp';
      case 'rented':
        return 'Đã thuê';
      case 'sold':
        return 'Đã bán';
      case 'open':
        return 'Đang mở';
      case 'inprogress':
        return 'Đang xử lý';
      case 'closed':
        return 'Đã đóng';
      case 'scheduled':
        return 'Đã lên lịch';
      case 'confirmed':
        return 'Đã xác nhận';
      case 'completed':
        return 'Hoàn thành';
      case 'cancelled':
        return 'Đã hủy';
      default:
        return status.isEmpty ? 'Chưa xử lý' : status;
    }
  }

  static Color statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
      case 'completed':
      case 'confirmed':
        return const Color(0xFF059669);
      case 'pending':
      case 'submitted':
      case 'scheduled':
      case 'inprogress':
        return const Color(0xFFD97706);
      case 'open':
        return const Color(0xFF2563EB);
      case 'cancelled':
      case 'closed':
        return const Color(0xFFDC2626);
      default:
        return const Color(0xFF64748B);
    }
  }

  static String demandTypeLabel(String type) {
    switch (type.toUpperCase()) {
      case 'BUY':
        return 'Mua';
      case 'SELL':
      case 'CONSIGN':
        return 'Bán / Ký gửi';
      case 'RENT':
      case 'LEASE':
        return 'Thuê & Cho thuê';
      default:
        return type;
    }
  }
}
