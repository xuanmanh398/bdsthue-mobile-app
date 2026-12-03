# Kiến trúc nền tảng BdsThue Mobile App (v2.0.0+)

Tài liệu mô tả kiến trúc nền tảng có khả năng mở rộng lâu dài cho hệ thống **BdsThue Mobile (Flutter / Dart)** kết nối **Backend C# (DotNetNuke / SQL Server)**.

## 1. Tổng quan kiến trúc (Server-Driven & Modular Registry)

```
[ Flutter Native App ]
  ├── lib/core/
  │     ├── auth/permission_manager.dart   # Phân quyền động & danh sách phân hệ từ Server (bootstrap)
  │     └── navigation/module_registry.dart # Đăng ký phân hệ dạng Plugin (không sửa MainShell)
  ├── lib/services/api_service.dart         # Giao tiếp REST JSON + Bearer Token + DeviceInfo thật
  ├── lib/models/app_models.dart            # Domain models
  └── lib/screens/                          # Màn hình các phân hệ
           │
           ▼  JSON + HMAC-SHA256 Bearer Token
[ Backend API C# (MobileApi.ashx & SyncThueNhanh.ashx) ]
           │
           ▼
[ SQL Server + DotNetNuke Portal 18 ]
```

## 2. Cách mở rộng khi Web thêm tính năng mới

### A. Thêm phân hệ quản trị mới (không cần sửa `MainShell`)
1. **Backend (`MobileApi.ashx`):**
   - Thêm 1 mục mới vào danh sách `modules` trong `HandleBootstrap`.
   - Thêm nhánh `case "<module_key>":` trong `HandleModuleItems` (hoặc tạo endpoint riêng nếu có CRUD phức tạp).
2. **Flutter App:**
   - Nếu chỉ cần xem/tìm kiếm danh sách: **App tự động hiển thị ngay** nhờ `GenericModuleScreen`, không cần build lại App!
   - Nếu muốn viết màn hình Native chuyên sâu (VD: `FinanceScreen`):
     - Tạo file `lib/screens/finance_screen.dart`.
     - Đăng ký 1 dòng duy nhất trong `ModuleRegistry`:
       ```dart
       ModuleRegistry.register('finance', (_) => const FinanceScreen());
       ```

### B. Thêm quyền mới (Dynamic Permission)
1. **Backend:** Khai báo key quyền trong dictionary `permissions` của `HandleBootstrap` (tính từ `Roles` của DNN).
2. **Flutter:** Kiểm tra ở bất kỳ widget nào bằng:
   ```dart
   PermissionManager.instance.can('ten_phan_he.hanh_dong')
   ```

### C. Bảo mật thiết bị
- Mọi thiết bị đăng nhập được định danh bằng tên thật (`device_info_plus`) và lưu vào `StartAi_MemberDevices`.
- Chỉ thiết bị đã được Admin phê duyệt (`ApprovalStatus = 1` và `IsRevoked = 0`) mới được đăng nhập.
