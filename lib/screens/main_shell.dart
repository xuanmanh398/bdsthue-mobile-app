import 'dart:async';
import 'package:flutter/material.dart';
import '../core/auth/permission_manager.dart';
import '../core/navigation/module_registry.dart';
import '../models/app_models.dart';
import '../services/api_service.dart';
import '../utils/app_config.dart';
import 'login_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  String _activeKey = 'home'; // 'home' = Trang quản trị (/quan-ly)
  bool _mobileMenuOpen = false;
  final _menuSearchCtrl = TextEditingController();
  final _gridSearchCtrl = TextEditingController();

  DashboardStats? _stats;
  bool _loadingStats = false;
  Timer? _sessionGuardTimer;
  bool _kickingOut = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    PermissionManager.instance.addListener(_onPermissionsChanged);
    ApiService.instance.onForceLogout = _handleForceLogout;
    _loadStats();
    _bootstrapAndCheckDevice();
    // Kiểm tra trạng thái tài khoản & thiết bị định kỳ mỗi 15 giây để kick ngay khi bị khóa
    _sessionGuardTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted && !_kickingOut) {
        ApiService.instance.fetchBootstrap();
      }
    });
  }

  Future<void> _handleForceLogout(String reason) async {
    if (_kickingOut || !mounted) return;
    _kickingOut = true;
    _sessionGuardTimer?.cancel();
    await ApiService.instance.logout();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(reason),
        backgroundColor: const Color(0xFFB91C1C),
        duration: const Duration(seconds: 6),
      ),
    );
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Tự động đồng bộ lại phân quyền & trạng thái thiết bị mỗi khi quay lại App
    if (state == AppLifecycleState.resumed) {
      _bootstrapAndCheckDevice();
    }
  }

  void _onPermissionsChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _bootstrapAndCheckDevice() async {
    final blockedMsg = await ApiService.instance.registerCurrentDevice();
    if (blockedMsg != null && mounted) {
      await _handleForceLogout(blockedMsg);
      return;
    }
    await ApiService.instance.fetchBootstrap();
    await _loadStats();
  }

  @override
  void dispose() {
    _sessionGuardTimer?.cancel();
    if (ApiService.instance.onForceLogout == _handleForceLogout) {
      ApiService.instance.onForceLogout = null;
    }
    WidgetsBinding.instance.removeObserver(this);
    PermissionManager.instance.removeListener(_onPermissionsChanged);
    _menuSearchCtrl.dispose();
    _gridSearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadStats() async {
    setState(() => _loadingStats = true);
    try {
      final res = await ApiService.instance.getDashboard();
      if (mounted) setState(() => _stats = res.stats);
    } catch (_) {
      // Không chặn hiển thị lưới phân hệ nếu mạng chậm
    } finally {
      if (mounted) setState(() => _loadingStats = false);
    }
  }

  List<AdminModuleItem> get _visibleModules {
    final isAdmin = ApiService.instance.currentUser?.isAdmin == true;
    return PermissionManager.instance.getModules(isAdminFallback: isAdmin);
  }

  String get _activeTitle {
    if (_activeKey == 'home') return 'Hệ thống';
    for (final m in _visibleModules) {
      if (m.key == _activeKey) return m.title;
    }
    return 'Phân hệ';
  }

  AdminModuleItem? get _activeModule {
    for (final m in _visibleModules) {
      if (m.key == _activeKey) return m;
    }
    return null;
  }

  void _selectModule(String key) {
    setState(() {
      _activeKey = key;
      _mobileMenuOpen = false;
    });
    // Tự động đồng bộ lại phân quyền mới nhất từ server mỗi lần chuyển phân hệ
    ApiService.instance.fetchBootstrap();
  }

  Future<void> _logout() async {
    await ApiService.instance.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ApiService.instance.currentUser;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (_mobileMenuOpen) {
          setState(() => _mobileMenuOpen = false);
          return;
        }
        if (_activeKey != 'home') {
          setState(() => _activeKey = 'home');
          return;
        }
        final exit = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Thoát ứng dụng?'),
            content: const Text('Bạn có muốn đóng ứng dụng BdsThue không?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Ở lại')),
              FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Thoát')),
            ],
          ),
        );
        if (exit == true && context.mounted) {
          Navigator.of(context).maybePop();
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        body: SafeArea(
          child: Column(
            children: [
              // ================= TOPBAR GIỐNG HỆT WEB MOBILE (50px) =================
              Container(
                height: 50,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(bottom: BorderSide(color: Color(0xFFE5E7EB))),
                ),
                child: Row(
                  children: [
                    // Nút ☰ bds-adm-mobile-menu-btn
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => setState(() => _mobileMenuOpen = !_mobileMenuOpen),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: _mobileMenuOpen ? const Color(0xFFF1F5F9) : Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Icon(
                          _mobileMenuOpen ? Icons.close_rounded : Icons.menu_rounded,
                          size: 20,
                          color: const Color(0xFF334155),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Breadcrumb: Quản trị / <Tên phân hệ>
                    Expanded(
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => _selectModule('home'),
                            child: const Text(
                              'Quản trị',
                              style: TextStyle(
                                color: Color(0xFF2B7DBC),
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 5),
                            child: Text('/', style: TextStyle(color: Color(0xFF94A3B8))),
                          ),
                          Expanded(
                            child: Text(
                              _activeTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF0F172A),
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // User Dropdown giống hệt web (bds-adm-user-btn)
                    PopupMenuButton<String>(
                      offset: const Offset(0, 42),
                      onSelected: (val) {
                        if (val == 'home') _selectModule('home');
                        if (val == 'users') _selectModule('users');
                        if (val == 'logout') _logout();
                      },
                      itemBuilder: (ctx) => [
                        const PopupMenuItem(
                          value: 'home',
                          child: Row(
                            children: [
                              Icon(Icons.grid_view_rounded, size: 18, color: Color(0xFF2B7DBC)),
                              SizedBox(width: 10),
                              Text('Trang quản trị'),
                            ],
                          ),
                        ),
                        if (PermissionManager.instance
                            .can('users.view', fallback: user?.isAdmin == true))
                          const PopupMenuItem(
                            value: 'users',
                            child: Row(
                              children: [
                                Icon(Icons.manage_accounts_rounded,
                                    size: 18, color: Color(0xFF2B7DBC)),
                                SizedBox(width: 10),
                                Text('Quản lý tài khoản'),
                              ],
                            ),
                          ),
                        PopupMenuItem(
                          enabled: false,
                          child: Text(
                            'Phiên bản ${AppConfig.versionDisplay}',
                            style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                          ),
                        ),
                        const PopupMenuDivider(),
                        const PopupMenuItem(
                          value: 'logout',
                          child: Row(
                            children: [
                              Icon(Icons.logout_rounded, size: 18, color: Colors.red),
                              SizedBox(width: 10),
                              Text('Đăng xuất', style: TextStyle(color: Colors.red)),
                            ],
                          ),
                        ),
                      ],
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.person, size: 16, color: Color(0xFF2B7DBC)),
                            const SizedBox(width: 4),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 105),
                              child: Text(
                                user?.displayName ?? 'Tài khoản',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF2B7DBC),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const Icon(Icons.keyboard_arrow_down_rounded,
                                size: 16, color: Color(0xFF2B7DBC)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ================= NỘI DUNG CHÍNH + MENU DROPDOWN MOBILE =================
              Expanded(
                child: Stack(
                  children: [
                    _buildActiveBody(),
                    if (_mobileMenuOpen) _buildMobileDropdownMenu(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActiveBody() {
    if (_activeKey == 'home') return _buildAdminHomeGrid();
    final mod = _activeModule;
    if (mod != null) return ModuleRegistry.buildScreen(mod);
    return _buildAdminHomeGrid();
  }

  /// Giao diện Trang Quản Trị giống hệt admin.ascx ở chế độ điện thoại:
  /// Khối Hệ thống + ô Tìm phân hệ + Lưới 4 cột đầy đủ toàn bộ 17 phân hệ
  Widget _buildAdminHomeGrid() {
    final user = ApiService.instance.currentUser;
    final canViewSystem =
        PermissionManager.instance.can('system.view', fallback: user?.isAdmin == true);

    if (!PermissionManager.instance.isBootstrapped && user?.isAdmin != true) {
      return const Center(child: CircularProgressIndicator());
    }

    if (!canViewSystem || _visibleModules.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.lock_person_outlined, size: 54, color: Color(0xFFD97706)),
                  const SizedBox(height: 12),
                  const Text(
                    'Chưa được cấp quyền truy cập hệ thống',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tài khoản @${user?.username ?? ""} chưa có quyền xem dữ liệu hệ thống (cần vai trò thietbi hoặc Administrators). Vui lòng liên hệ Quản trị viên để phân quyền.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13, color: Color(0xFF475569), height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _bootstrapAndCheckDevice,
                        icon: const Icon(Icons.refresh_rounded, size: 17),
                        label: const Text('Kiểm tra lại'),
                      ),
                      const SizedBox(width: 10),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: Colors.red),
                        onPressed: _logout,
                        icon: const Icon(Icons.logout_rounded, size: 17),
                        label: const Text('Đăng xuất'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final q = _gridSearchCtrl.text.trim().toLowerCase();
    final modules = _visibleModules.where((m) {
      if (q.isEmpty) return true;
      return m.title.toLowerCase().contains(q) || m.path.toLowerCase().contains(q);
    }).toList();

    return RefreshIndicator(
      onRefresh: _bootstrapAndCheckDevice,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(8, 10, 8, 24),
        children: [
          // Panel Hệ thống giống bds-adm-panel
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                // Heading: Hệ thống + Tìm phân hệ...
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: const BoxDecoration(
                    color: Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
                    border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
                  ),
                  child: Row(
                    children: [
                      const Text(
                        'Hệ thống',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const Spacer(),
                      SizedBox(
                        width: 175,
                        height: 32,
                        child: TextField(
                          controller: _gridSearchCtrl,
                          onChanged: (_) => setState(() {}),
                          style: const TextStyle(fontSize: 12.5),
                          decoration: InputDecoration(
                            hintText: 'Tìm phân hệ...',
                            hintStyle: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                            prefixIcon: const Icon(Icons.search, size: 16, color: Color(0xFF64748B)),
                            prefixIconConstraints: const BoxConstraints(minWidth: 30),
                            contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 8),
                            fillColor: Colors.white,
                            filled: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(6),
                              borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(6),
                              borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Lưới 4 cột đầy đủ 17 phân hệ giống bds-adm-grid mobile
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 14, 6, 14),
                  child: modules.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(24),
                          child: Text('Không tìm thấy phân hệ phù hợp.',
                              style: TextStyle(color: Color(0xFF64748B))),
                        )
                      : GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: modules.length,
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            crossAxisSpacing: 4,
                            mainAxisSpacing: 14,
                            childAspectRatio: 0.86,
                          ),
                          itemBuilder: (_, i) {
                            final m = modules[i];
                            return InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => _selectModule(m.key),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  children: [
                                    Icon(m.icon, size: 30, color: m.color),
                                    const SizedBox(height: 6),
                                    Text(
                                      m.title,
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        height: 1.2,
                                        fontWeight: FontWeight.w500,
                                        color: Color(0xFF1E293B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Thống kê nhanh tổng quan hệ thống
          if (_stats != null || _loadingStats)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Tổng quan dữ liệu',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        AppConfig.versionDisplay,
                        style: const TextStyle(fontSize: 11.5, color: Color(0xFF94A3B8)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_loadingStats && _stats == null)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  else
                    Row(
                      children: [
                        _QuickStatBox(
                          label: 'Kho BĐS',
                          value: '${_stats?.totalProperties ?? 0}',
                          color: const Color(0xFF2563EB),
                          onTap: () => _selectModule('properties'),
                        ),
                        const SizedBox(width: 8),
                        _QuickStatBox(
                          label: 'Nhu cầu',
                          value: '${_stats?.totalDemands ?? 0}',
                          color: const Color(0xFF059669),
                          onTap: () => _selectModule('demands'),
                        ),
                        const SizedBox(width: 8),
                        _QuickStatBox(
                          label: 'Lịch hẹn',
                          value: '${_stats?.totalAppointments ?? 0}',
                          color: const Color(0xFFD97706),
                          onTap: () => _selectModule('appointments'),
                        ),
                        if (ApiService.instance.currentUser?.isAdmin == true) ...[
                          const SizedBox(width: 8),
                          _QuickStatBox(
                            label: 'Tài khoản',
                            value: '${_stats?.totalUsers ?? 0}',
                            color: const Color(0xFF7C3AED),
                            onTap: () => _selectModule('users'),
                          ),
                        ],
                      ],
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// Menu trượt thả xuống giống hệt .bds-adm-sidebar ở chế độ mobile trên web
  Widget _buildMobileDropdownMenu() {
    final q = _menuSearchCtrl.text.trim().toLowerCase();
    final list = _visibleModules.where((m) {
      if (q.isEmpty) return true;
      return m.title.toLowerCase().contains(q);
    }).toList();

    return Positioned.fill(
      child: GestureDetector(
        onTap: () => setState(() => _mobileMenuOpen = false),
        child: Container(
          color: Colors.black.withValues(alpha: 0.25),
          alignment: Alignment.topCenter,
          child: GestureDetector(
            onTap: () {},
            child: Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.78,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x2E0F172A),
                    blurRadius: 18,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Ô tìm phân hệ giống .bds-adm-mobile-search
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: Color(0xFFE5E7EB))),
                    ),
                    child: SizedBox(
                      height: 38,
                      child: TextField(
                        controller: _menuSearchCtrl,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Tìm phân hệ...',
                          suffixIcon: const Icon(Icons.search, size: 18, color: Color(0xFF334155)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                          fillColor: Colors.white,
                          filled: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(4),
                            borderSide: const BorderSide(color: Color(0xFFD1D5DB)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(4),
                            borderSide: const BorderSide(color: Color(0xFFD1D5DB)),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      children: [
                        _buildMenuRow(
                          icon: Icons.speed_rounded,
                          title: 'Quản trị hệ thống',
                          active: _activeKey == 'home',
                          onTap: () => _selectModule('home'),
                        ),
                        ...list.map((m) => _buildMenuRow(
                              icon: m.icon,
                              title: m.title,
                              active: _activeKey == m.key,
                              onTap: () => _selectModule(m.key),
                            )),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMenuRow({
    required IconData icon,
    required String title,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFF5F7FA) : Colors.white,
          border: const Border(bottom: BorderSide(color: Color(0xFFE5E7EB))),
        ),
        child: Row(
          children: [
            Icon(icon, size: 19, color: const Color(0xFF2B7DBC)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  color: const Color(0xFF2B7DBC),
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            if (active)
              const Icon(Icons.check_rounded, size: 16, color: Color(0xFF2B7DBC)),
          ],
        ),
      ),
    );
  }
}

class _QuickStatBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final VoidCallback onTap;

  const _QuickStatBox({
    required this.label,
    required this.value,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withValues(alpha: 0.2)),
          ),
          child: Column(
            children: [
              Text(
                value,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: color),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: Color(0xFF475569)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
