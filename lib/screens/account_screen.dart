import 'package:flutter/material.dart';
import '../core/auth/permission_manager.dart';
import '../models/app_models.dart';
import '../services/api_service.dart';
import '../utils/app_config.dart';
import '../utils/formatters.dart';
import 'login_screen.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _userSearchCtrl = TextEditingController();
  final _devSearchCtrl = TextEditingController();

  List<PortalUser> _users = [];
  List<PortalRole> _allRoles = [];
  List<MemberDevice> _devices = [];
  String _deviceStatusFilter = '';
  bool _loadingUsers = false;
  bool _loadingDevices = false;
  String? _userError;
  String? _devError;

  @override
  void initState() {
    super.initState();
    final isAdmin = ApiService.instance.currentUser?.isAdmin == true;
    if (PermissionManager.instance.can('users.view', fallback: isAdmin)) {
      _loadUsers();
    }
    if (PermissionManager.instance.can('users.manageRoles', fallback: isAdmin)) {
      _loadRoles();
    }
  }

  Future<void> _loadRoles() async {
    try {
      final r = await ApiService.instance.getRoles();
      if (mounted) setState(() => _allRoles = r);
    } catch (_) {}
  }

  @override
  void dispose() {
    _userSearchCtrl.dispose();
    _devSearchCtrl.dispose();
    super.dispose();
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _loadUsers() async {
    setState(() {
      _loadingUsers = true;
      _userError = null;
    });
    try {
      final list = await ApiService.instance.getUsers(q: _userSearchCtrl.text.trim());
      if (mounted) setState(() => _users = list);
    } catch (e) {
      if (mounted) setState(() => _userError = e.toString());
    } finally {
      if (mounted) setState(() => _loadingUsers = false);
    }
  }

  Future<void> _loadDevices() async {
    setState(() {
      _loadingDevices = true;
      _devError = null;
    });
    try {
      final list = await ApiService.instance.getDevices(
        q: _devSearchCtrl.text.trim(),
        status: _deviceStatusFilter,
      );
      if (mounted) setState(() => _devices = list);
    } catch (e) {
      if (mounted) setState(() => _devError = e.toString());
    } finally {
      if (mounted) setState(() => _loadingDevices = false);
    }
  }

  Future<void> _openCreateUserModal() async {
    final userC = TextEditingController();
    final passC = TextEditingController();
    final nameC = TextEditingController();
    final emailC = TextEditingController();
    bool isAdmin = false;
    bool authorised = true;

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(
              16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Tạo Tài Khoản Mới',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                TextField(
                  controller: userC,
                  decoration: const InputDecoration(labelText: 'Tên đăng nhập *', isDense: true),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: passC,
                  obscureText: true,
                  decoration: const InputDecoration(
                      labelText: 'Mật khẩu * (tối thiểu 7 ký tự)', isDense: true),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameC,
                  decoration: const InputDecoration(labelText: 'Họ và tên hiển thị', isDense: true),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailC,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email', isDense: true),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Cấp quyền Quản trị viên (Admin)',
                      style: TextStyle(fontSize: 13.5)),
                  value: isAdmin,
                  onChanged: (v) => setModal(() => isAdmin = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Kích hoạt tài khoản ngay', style: TextStyle(fontSize: 13.5)),
                  value: authorised,
                  onChanged: (v) => setModal(() => authorised = v),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: () async {
                    try {
                      final msg = await ApiService.instance.createUser(
                        username: userC.text.trim(),
                        password: passC.text,
                        displayName: nameC.text.trim(),
                        email: emailC.text.trim(),
                        isAdmin: isAdmin,
                        authorised: authorised,
                      );
                      if (ctx.mounted) {
                        Navigator.pop(ctx, true);
                        _snack(msg);
                      }
                    } catch (e) {
                      if (ctx.mounted) _snack(e.toString());
                    }
                  },
                  child: const Text('TẠO TÀI KHOẢN'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (ok == true) _loadUsers();
  }

  Future<void> _openEditUserDialog(PortalUser u) async {
    final nameC = TextEditingController(text: u.displayName);
    final emailC = TextEditingController(text: u.email);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Sửa tài khoản @${u.username}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameC,
              decoration: const InputDecoration(labelText: 'Họ tên hiển thị'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: emailC,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
          FilledButton(
            onPressed: () async {
              try {
                final msg = await ApiService.instance.updateUser(
                  userId: u.userId,
                  displayName: nameC.text.trim(),
                  email: emailC.text.trim(),
                );
                if (ctx.mounted) {
                  Navigator.pop(ctx, true);
                  _snack(msg);
                }
              } catch (e) {
                if (ctx.mounted) _snack(e.toString());
              }
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    if (ok == true) _loadUsers();
  }

  Future<void> _openResetPassDialog(PortalUser u) async {
    final passC = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Đặt lại mật khẩu @${u.username}'),
        content: TextField(
          controller: passC,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Mật khẩu mới (>= 7 ký tự)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
          FilledButton(
            onPressed: () async {
              try {
                final msg = await ApiService.instance.resetUserPassword(u.userId, passC.text);
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  _snack(msg);
                }
              } catch (e) {
                if (ctx.mounted) _snack(e.toString());
              }
            },
            child: const Text('Đổi mật khẩu'),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleUser(PortalUser u) async {
    try {
      final msg = await ApiService.instance.toggleUserAuth(u.userId, !u.authorised);
      _snack(msg);
      _loadUsers();
    } catch (e) {
      _snack(e.toString());
    }
  }

  Future<void> _openUserRolesDialog(PortalUser u) async {
    if (_allRoles.isEmpty) {
      await _loadRoles();
    }
    if (!mounted) return;
    final selected = Set<int>.from(u.roleIds);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text('Phân quyền @${u.username}'),
          content: SizedBox(
            width: double.maxFinite,
            child: _allRoles.isEmpty
                ? const Text('Không tải được danh sách nhóm quyền.')
                : ListView(
                    shrinkWrap: true,
                    children: _allRoles.map((r) {
                      final checked = selected.contains(r.roleId);
                      return CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        value: checked,
                        title: Text(r.roleName,
                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                        subtitle: r.description.isNotEmpty
                            ? Text(r.description, style: const TextStyle(fontSize: 11.5))
                            : null,
                        onChanged: (v) {
                          setDlg(() {
                            if (v == true) {
                              selected.add(r.roleId);
                            } else {
                              selected.remove(r.roleId);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
            FilledButton(
              onPressed: () async {
                try {
                  final msg = await ApiService.instance.setUserRoles(u.userId, selected.toList());
                  if (ctx.mounted) {
                    Navigator.pop(ctx, true);
                    _snack(msg);
                  }
                } catch (e) {
                  if (ctx.mounted) _snack(e.toString());
                }
              },
              child: const Text('Lưu phân quyền'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) _loadUsers();
  }

  Future<void> _toggleAdmin(PortalUser u) async {
    try {
      final msg = await ApiService.instance.setUserAdmin(u.userId, !u.isAdmin);
      _snack(msg);
      _loadUsers();
    } catch (e) {
      _snack(e.toString());
    }
  }

  Future<void> _deleteUser(PortalUser u) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa tài khoản?'),
        content: Text('Bạn có chắc muốn xóa tài khoản @${u.username} khỏi hệ thống?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      final msg = await ApiService.instance.deleteUser(u.userId);
      _snack(msg);
      _loadUsers();
    } catch (e) {
      _snack(e.toString());
    }
  }

  Future<void> _runDeviceAction(MemberDevice d, String op) async {
    if (op == 'delete') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Xóa thiết bị?'),
          content: Text('Xóa thiết bị "${d.deviceName}" khỏi danh sách?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Xóa'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    try {
      final msg = await ApiService.instance.deviceAction(d.deviceId, op);
      _snack(msg);
      _loadDevices();
    } catch (e) {
      _snack(e.toString());
    }
  }

  Future<void> _openUserDevicesSheet(PortalUser u) async {
    List<MemberDevice> userDevices = [];
    bool loading = true;
    String? err;
    String statusFilter = '';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) {
          Future<void> fetch() async {
            setModal(() {
              loading = true;
              err = null;
            });
            try {
              final list = await ApiService.instance
                  .getDevices(userId: u.userId, status: statusFilter);
              if (ctx.mounted) setModal(() => userDevices = list);
            } catch (e) {
              if (ctx.mounted) setModal(() => err = e.toString());
            } finally {
              if (ctx.mounted) setModal(() => loading = false);
            }
          }

          if (loading && userDevices.isEmpty && err == null) {
            Future.microtask(fetch);
          }

          Future<void> act(MemberDevice d, String op) async {
            try {
              final msg = await ApiService.instance.deviceAction(d.deviceId, op);
              _snack(msg);
              await fetch();
              _loadUsers();
              _loadDevices();
            } catch (e) {
              _snack(e.toString());
            }
          }

          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.78,
            minChildSize: 0.5,
            maxChildSize: 0.94,
            builder: (ctx, scrollCtrl) => Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                  child: Row(
                    children: [
                      const Icon(Icons.devices_rounded, color: Color(0xFF2563EB)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Thiết bị của ${u.displayName}',
                              style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                            ),
                            Text('@${u.username} • ${userDevices.length} thiết bị',
                                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                          ],
                        ),
                      ),
                      IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: fetch),
                      IconButton(
                          icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  child: Row(
                    children: [
                      for (final entry in const {
                        '': 'Tất cả',
                        'pending': 'Chờ duyệt',
                        'approved': 'Đã duyệt',
                        'revoked': 'Đã khóa',
                      }.entries)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(entry.value, style: const TextStyle(fontSize: 12)),
                            selected: statusFilter == entry.key,
                            onSelected: (_) {
                              statusFilter = entry.key;
                              fetch();
                            },
                          ),
                        ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: loading
                      ? const Center(child: CircularProgressIndicator())
                      : err != null
                          ? Center(child: Text(err!))
                          : userDevices.isEmpty
                              ? const Center(
                                  child: Text('Tài khoản này chưa có thiết bị nào đăng nhập.',
                                      style: TextStyle(color: Color(0xFF64748B))),
                                )
                              : ListView.builder(
                                  controller: scrollCtrl,
                                  padding: const EdgeInsets.all(12),
                                  itemCount: userDevices.length,
                                  itemBuilder: (_, i) {
                                    final d = userDevices[i];
                                    final isLocked = d.isRevoked || d.approvalStatus == 2;
                                    final isPending = !isLocked && d.approvalStatus == 0;
                                    final statusText = isLocked
                                        ? 'Đã khóa'
                                        : (isPending ? 'Chờ duyệt' : 'Đã duyệt');
                                    final statusColor = isLocked
                                        ? Colors.red
                                        : (isPending
                                            ? const Color(0xFFD97706)
                                            : const Color(0xFF059669));
                                    return Card(
                                      margin: const EdgeInsets.only(bottom: 10),
                                      child: Padding(
                                        padding: const EdgeInsets.all(12),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                const Icon(Icons.smartphone_rounded,
                                                    size: 20, color: Color(0xFF2563EB)),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Text(d.deviceName,
                                                      style: const TextStyle(
                                                          fontWeight: FontWeight.w700,
                                                          fontSize: 14)),
                                                ),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(
                                                      horizontal: 8, vertical: 3),
                                                  decoration: BoxDecoration(
                                                    color: statusColor.withValues(alpha: 0.12),
                                                    borderRadius: BorderRadius.circular(14),
                                                  ),
                                                  child: Text(statusText,
                                                      style: TextStyle(
                                                          fontSize: 11,
                                                          fontWeight: FontWeight.w700,
                                                          color: statusColor)),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 5),
                                            Text(
                                              '${d.osName} ${d.osVersion}${d.browserName.isNotEmpty ? " • ${d.browserName}" : ""}${d.lastIpAddress.isNotEmpty ? " • IP: ${d.lastIpAddress}" : ""}',
                                              style: const TextStyle(
                                                  fontSize: 12, color: Color(0xFF64748B)),
                                            ),
                                            if (d.lastSeenAtUtc.isNotEmpty)
                                              Text(
                                                'Hoạt động: ${AppFormatters.formatDateTime(d.lastSeenAtUtc)}${d.isTrusted ? " • ★ Tin cậy" : ""}',
                                                style: const TextStyle(
                                                    fontSize: 11.5, color: Color(0xFF64748B)),
                                              ),
                                            const Divider(height: 14),
                                            Wrap(
                                              spacing: 6,
                                              runSpacing: 4,
                                              children: [
                                                if (isPending || isLocked)
                                                  FilledButton.icon(
                                                    style: FilledButton.styleFrom(
                                                      backgroundColor: const Color(0xFF059669),
                                                      visualDensity: VisualDensity.compact,
                                                    ),
                                                    onPressed: () =>
                                                        act(d, isLocked ? 'restore' : 'approve'),
                                                    icon: const Icon(Icons.check_circle_outline,
                                                        size: 15),
                                                    label: Text(isLocked ? 'Mở khóa' : 'Duyệt',
                                                        style: const TextStyle(fontSize: 12)),
                                                  ),
                                                if (!isLocked)
                                                  OutlinedButton.icon(
                                                    style: OutlinedButton.styleFrom(
                                                      foregroundColor: Colors.red,
                                                      side: const BorderSide(color: Colors.red),
                                                      visualDensity: VisualDensity.compact,
                                                    ),
                                                    onPressed: () => act(d, 'revoke'),
                                                    icon: const Icon(Icons.lock_outline, size: 15),
                                                    label: const Text('Khóa',
                                                        style: TextStyle(fontSize: 12)),
                                                  ),
                                                OutlinedButton.icon(
                                                  style: OutlinedButton.styleFrom(
                                                      visualDensity: VisualDensity.compact),
                                                  onPressed: () =>
                                                      act(d, d.isTrusted ? 'untrust' : 'trust'),
                                                  icon: Icon(
                                                      d.isTrusted
                                                          ? Icons.star_rounded
                                                          : Icons.star_outline_rounded,
                                                      size: 15,
                                                      color: const Color(0xFFD97706)),
                                                  label: Text(
                                                      d.isTrusted ? 'Bỏ tin cậy' : 'Tin cậy',
                                                      style: const TextStyle(fontSize: 12)),
                                                ),
                                                IconButton(
                                                  tooltip: 'Xóa thiết bị',
                                                  icon: const Icon(Icons.delete_outline,
                                                      color: Colors.red, size: 20),
                                                  onPressed: () => act(d, 'delete'),
                                                ),
                                              ],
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
          );
        },
      ),
    );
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
    final canViewUsers =
        PermissionManager.instance.can('users.view', fallback: user?.isAdmin == true);

    if (!canViewUsers) {
      return ListView(
        padding: const EdgeInsets.all(14),
        children: [_buildProfileCard(user)],
      );
    }

    return _buildUsersTab(user);
  }

  Widget _buildProfileCard(AuthUser? user) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: const Color(0xFF2563EB),
              child: Text(
                (user?.displayName.isNotEmpty == true ? user!.displayName[0] : 'U').toUpperCase(),
                style:
                    const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user?.displayName ?? 'Người dùng',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  Text('@${user?.username ?? ""} • ${AppConfig.versionDisplay}',
                      style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Đăng xuất',
              onPressed: _logout,
              icon: const Icon(Icons.logout_rounded, color: Colors.red),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUsersTab(AuthUser? user) {
    return RefreshIndicator(
      onRefresh: _loadUsers,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          _buildProfileCard(user),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _userSearchCtrl,
                  onSubmitted: (_) => _loadUsers(),
                  decoration: InputDecoration(
                    hintText: 'Tìm username, họ tên, email...',
                    prefixIcon: const Icon(Icons.search, size: 19),
                    isDense: true,
                    suffixIcon: IconButton(
                        icon: const Icon(Icons.send, size: 17), onPressed: _loadUsers),
                  ),
                ),
              ),
              if (PermissionManager.instance
                  .can('users.manage', fallback: user?.isAdmin == true)) ...[
                const SizedBox(width: 8),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  ),
                  onPressed: _openCreateUserModal,
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
                  label: const Text('Thêm', style: TextStyle(fontSize: 12.5)),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          if (_loadingUsers)
            const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
          else if (_userError != null)
            Text(_userError!, style: const TextStyle(color: Colors.red))
          else
            ..._users.map((u) {
              final isMe = u.userId == user?.userId;
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  leading: CircleAvatar(
                    backgroundColor:
                        u.isAdmin ? const Color(0xFF2563EB) : const Color(0xFF64748B),
                    child: Icon(
                      u.isAdmin ? Icons.admin_panel_settings : Icons.person,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(u.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                      ),
                      if (!u.authorised)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEE2E2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text('Đã khóa',
                              style: TextStyle(
                                  fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.red)),
                        ),
                    ],
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '@${u.username}${u.email.isNotEmpty ? " • ${u.email}" : ""}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
                      ),
                      if (u.roles.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: u.roles
                              .map((r) => Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                    decoration: BoxDecoration(
                                      color: r == 'Administrators'
                                          ? const Color(0xFFDBEAFE)
                                          : const Color(0xFFF1F5F9),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      r,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: r == 'Administrators'
                                            ? const Color(0xFF1D4ED8)
                                            : const Color(0xFF475569),
                                      ),
                                    ),
                                  ))
                              .toList(),
                        ),
                      ],
                      const SizedBox(height: 5),
                      InkWell(
                        onTap: () => _openUserDevicesSheet(u),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: const Color(0xFFBFDBFE)),
                              ),
                              child: Text(
                                '📱 ${u.deviceCount} thiết bị',
                                style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF1D4ED8)),
                              ),
                            ),
                            if (u.pendingDeviceCount > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF3C7),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${u.pendingDeviceCount} chờ duyệt',
                                  style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFFB45309)),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  onTap: () => _openUserDevicesSheet(u),
                  trailing: (isMe ||
                          !PermissionManager.instance
                              .can('users.manage', fallback: user?.isAdmin == true))
                      ? IconButton(
                          tooltip: 'Quản lý thiết bị',
                          icon: const Icon(Icons.devices_rounded, color: Color(0xFF2563EB)),
                          onPressed: () => _openUserDevicesSheet(u),
                        )
                      : PopupMenuButton<String>(
                          onSelected: (v) {
                            switch (v) {
                              case 'devices':
                                _openUserDevicesSheet(u);
                                break;
                              case 'edit':
                                _openEditUserDialog(u);
                                break;
                              case 'pass':
                                _openResetPassDialog(u);
                                break;
                              case 'roles':
                                _openUserRolesDialog(u);
                                break;
                              case 'admin':
                                _toggleAdmin(u);
                                break;
                              case 'lock':
                                _toggleUser(u);
                                break;
                              case 'delete':
                                _deleteUser(u);
                                break;
                            }
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(
                              value: 'devices',
                              child: Row(children: [
                                Icon(Icons.devices_rounded, size: 18, color: Color(0xFF2563EB)),
                                SizedBox(width: 8),
                                Text('Quản lý thiết bị'),
                              ]),
                            ),
                            const PopupMenuItem(
                              value: 'edit',
                              child: Row(children: [
                                Icon(Icons.edit_outlined, size: 18),
                                SizedBox(width: 8),
                                Text('Sửa thông tin'),
                              ]),
                            ),
                            const PopupMenuItem(
                              value: 'pass',
                              child: Row(children: [
                                Icon(Icons.key_outlined, size: 18),
                                SizedBox(width: 8),
                                Text('Đặt lại mật khẩu'),
                              ]),
                            ),
                            const PopupMenuItem(
                              value: 'roles',
                              child: Row(children: [
                                Icon(Icons.verified_user_outlined, size: 18, color: Color(0xFF7C3AED)),
                                SizedBox(width: 8),
                                Text('Phân quyền (Roles)'),
                              ]),
                            ),
                            PopupMenuItem(
                              value: 'admin',
                              child: Row(children: [
                                const Icon(Icons.admin_panel_settings_outlined, size: 18),
                                const SizedBox(width: 8),
                                Text(u.isAdmin ? 'Gỡ quyền Admin' : 'Cấp quyền Admin'),
                              ]),
                            ),
                            PopupMenuItem(
                              value: 'lock',
                              child: Row(children: [
                                Icon(u.authorised ? Icons.lock_outline : Icons.lock_open, size: 18),
                                const SizedBox(width: 8),
                                Text(u.authorised ? 'Khóa tài khoản' : 'Mở khóa tài khoản'),
                              ]),
                            ),
                            const PopupMenuDivider(),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Row(children: [
                                Icon(Icons.delete_outline, size: 18, color: Colors.red),
                                SizedBox(width: 8),
                                Text('Xóa tài khoản', style: TextStyle(color: Colors.red)),
                              ]),
                            ),
                          ],
                        ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildDevicesTab() {
    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
          child: Column(
            children: [
              TextField(
                controller: _devSearchCtrl,
                onSubmitted: (_) => _loadDevices(),
                decoration: InputDecoration(
                  hintText: 'Tìm thiết bị, tài khoản, IP, hệ điều hành...',
                  prefixIcon: const Icon(Icons.search, size: 19),
                  suffixIcon:
                      IconButton(icon: const Icon(Icons.send, size: 17), onPressed: _loadDevices),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final entry in const {
                      '': 'Tất cả',
                      'pending': 'Chờ duyệt',
                      'approved': 'Đã duyệt',
                      'revoked': 'Đã khóa',
                    }.entries)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(entry.value, style: const TextStyle(fontSize: 12)),
                          selected: _deviceStatusFilter == entry.key,
                          onSelected: (_) {
                            setState(() => _deviceStatusFilter = entry.key);
                            _loadDevices();
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadDevices,
            child: _loadingDevices
                ? const Center(child: CircularProgressIndicator())
                : _devError != null
                    ? Center(child: Text(_devError!))
                    : _devices.isEmpty
                        ? const Center(child: Text('Chưa có thiết bị nào trong danh sách.'))
                        : ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: _devices.length,
                            itemBuilder: (_, i) {
                              final d = _devices[i];
                              final isLocked = d.isRevoked || d.approvalStatus == 2;
                              final isPending = !isLocked && d.approvalStatus == 0;
                              final statusText = isLocked
                                  ? 'Đã khóa'
                                  : (isPending ? 'Chờ duyệt' : 'Đã duyệt');
                              final statusColor = isLocked
                                  ? Colors.red
                                  : (isPending ? const Color(0xFFD97706) : const Color(0xFF059669));

                              return Card(
                                margin: const EdgeInsets.only(bottom: 10),
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            d.deviceType.toLowerCase().contains('mobile')
                                                ? Icons.smartphone_rounded
                                                : Icons.devices_rounded,
                                            color: const Color(0xFF2563EB),
                                            size: 22,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              d.deviceName,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w700, fontSize: 14),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: statusColor.withValues(alpha: 0.12),
                                              borderRadius: BorderRadius.circular(14),
                                            ),
                                            child: Text(
                                              statusText,
                                              style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: statusColor),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Tài khoản: ${d.displayName} (@${d.username})',
                                        style: const TextStyle(
                                            fontSize: 12.5, fontWeight: FontWeight.w600),
                                      ),
                                      Text(
                                        '${d.osName} ${d.osVersion}${d.browserName.isNotEmpty ? " • ${d.browserName}" : ""}${d.lastIpAddress.isNotEmpty ? " • IP: ${d.lastIpAddress}" : ""}',
                                        style: const TextStyle(
                                            fontSize: 12, color: Color(0xFF64748B)),
                                      ),
                                      if (d.lastSeenAtUtc.isNotEmpty)
                                        Text(
                                          'Hoạt động gần nhất: ${AppFormatters.formatDateTime(d.lastSeenAtUtc)}${d.isTrusted ? " • ★ Tin cậy" : ""}',
                                          style: const TextStyle(
                                              fontSize: 11.5, color: Color(0xFF64748B)),
                                        ),
                                      const Divider(height: 16),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        children: [
                                          if (isPending || isLocked)
                                            FilledButton.icon(
                                              style: FilledButton.styleFrom(
                                                backgroundColor: const Color(0xFF059669),
                                                visualDensity: VisualDensity.compact,
                                              ),
                                              onPressed: () => _runDeviceAction(
                                                  d, isLocked ? 'restore' : 'approve'),
                                              icon: const Icon(Icons.check_circle_outline,
                                                  size: 15),
                                              label: Text(isLocked ? 'Mở khóa' : 'Duyệt',
                                                  style: const TextStyle(fontSize: 12)),
                                            ),
                                          if (!isLocked)
                                            OutlinedButton.icon(
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor: Colors.red,
                                                side: const BorderSide(color: Colors.red),
                                                visualDensity: VisualDensity.compact,
                                              ),
                                              onPressed: () => _runDeviceAction(d, 'revoke'),
                                              icon: const Icon(Icons.lock_outline, size: 15),
                                              label: const Text('Khóa',
                                                  style: TextStyle(fontSize: 12)),
                                            ),
                                          OutlinedButton.icon(
                                            style: OutlinedButton.styleFrom(
                                                visualDensity: VisualDensity.compact),
                                            onPressed: () => _runDeviceAction(
                                                d, d.isTrusted ? 'untrust' : 'trust'),
                                            icon: Icon(
                                                d.isTrusted
                                                    ? Icons.star_rounded
                                                    : Icons.star_outline_rounded,
                                                size: 15,
                                                color: const Color(0xFFD97706)),
                                            label: Text(d.isTrusted ? 'Bỏ tin cậy' : 'Tin cậy',
                                                style: const TextStyle(fontSize: 12)),
                                          ),
                                          IconButton(
                                            tooltip: 'Xóa thiết bị',
                                            icon: const Icon(Icons.delete_outline,
                                                color: Colors.red, size: 20),
                                            onPressed: () => _runDeviceAction(d, 'delete'),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
          ),
        ),
      ],
    );
  }
}
