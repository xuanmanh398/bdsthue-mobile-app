import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';
import 'property_detail_screen.dart';
import 'property_form_screen.dart';

class DashboardScreen extends StatefulWidget {
  final ValueChanged<int> onSwitchTab;
  const DashboardScreen({super.key, required this.onSwitchTab});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DashboardStats? _stats;
  List<PropertyItem> _recent = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiService.instance.getDashboard();
      if (!mounted) return;
      setState(() {
        _stats = res.stats;
        _recent = res.recent;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ApiService.instance.currentUser;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('BdsThue Quản trị',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            Text(
              'Xin chào, ${user?.displayName ?? ""}',
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Thêm BĐS mới',
            icon: const Icon(Icons.add_home_work_outlined),
            onPressed: () async {
              final changed = await Navigator.push<bool>(
                context,
                MaterialPageRoute(builder: (_) => const PropertyFormScreen()),
              );
              if (changed == true) _load();
            },
          ),
          IconButton(
            tooltip: 'Làm mới',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _load,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading && _stats == null
            ? const Center(child: CircularProgressIndicator())
            : _error != null && _stats == null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.cloud_off, size: 48, color: Colors.grey),
                          const SizedBox(height: 12),
                          Text(_error!, textAlign: TextAlign.center),
                          const SizedBox(height: 12),
                          FilledButton(onPressed: _load, child: const Text('Thử lại')),
                        ],
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1.45,
                        children: [
                          _KpiCard(
                            title: 'Tổng kho BĐS',
                            value: '${_stats?.totalProperties ?? 0}',
                            subtitle: 'Còn hàng: ${_stats?.approvedProperties ?? 0}',
                            icon: Icons.apartment_rounded,
                            color: const Color(0xFF2563EB),
                            onTap: () => widget.onSwitchTab(1),
                          ),
                          _KpiCard(
                            title: 'Khách & Nhu cầu',
                            value: '${_stats?.totalDemands ?? 0}',
                            subtitle: 'Hồ sơ đang quản lý',
                            icon: Icons.shopping_bag_outlined,
                            color: const Color(0xFF059669),
                            onTap: () => widget.onSwitchTab(2),
                          ),
                          _KpiCard(
                            title: 'Lịch hẹn dẫn khách',
                            value: '${_stats?.totalAppointments ?? 0}',
                            subtitle: 'Sắp tới: ${_stats?.upcomingAppointments ?? 0}',
                            icon: Icons.calendar_month_rounded,
                            color: const Color(0xFFD97706),
                            onTap: () => widget.onSwitchTab(3),
                          ),
                          _KpiCard(
                            title: user?.isAdmin == true ? 'Tài khoản hệ thống' : 'BĐS chờ duyệt',
                            value: user?.isAdmin == true
                                ? '${_stats?.totalUsers ?? 0}'
                                : '${_stats?.pendingProperties ?? 0}',
                            subtitle: user?.isAdmin == true ? 'Quản lý thành viên' : 'Cần xử lý',
                            icon: user?.isAdmin == true
                                ? Icons.manage_accounts_rounded
                                : Icons.pending_actions_rounded,
                            color: const Color(0xFF7C3AED),
                            onTap: () => widget.onSwitchTab(user?.isAdmin == true ? 4 : 1),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'BĐS cập nhật gần nhất',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                          TextButton(
                            onPressed: () => widget.onSwitchTab(1),
                            child: const Text('Xem tất cả'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      if (_recent.isEmpty)
                        const Card(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Center(child: Text('Chưa có dữ liệu bất động sản.')),
                          ),
                        )
                      else
                        ..._recent.map((p) => Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: ListTile(
                                contentPadding:
                                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                leading: Container(
                                  width: 52,
                                  height: 52,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEFF6FF),
                                    borderRadius: BorderRadius.circular(10),
                                    image: p.thumbnailUrl.isNotEmpty
                                        ? DecorationImage(
                                            image: NetworkImage(p.thumbnailUrl),
                                            fit: BoxFit.cover,
                                          )
                                        : null,
                                  ),
                                  child: p.thumbnailUrl.isEmpty
                                      ? const Icon(Icons.home_work_rounded,
                                          color: Color(0xFF2563EB))
                                      : null,
                                ),
                                title: Text(
                                  p.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 3),
                                    Text(
                                      '${AppFormatters.formatPrice(p.referencePrice)}  •  ${p.landArea != null ? "${p.landArea!.toStringAsFixed(0)} m²" : "--"}  •  ${p.districtName}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          color: Color(0xFF059669),
                                          fontWeight: FontWeight.w600,
                                          fontSize: 12.5),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Mã: ${p.propertyCode} • Cập nhật ${AppFormatters.formatDate(p.updatedAtUtc)}',
                                      style: const TextStyle(
                                          fontSize: 11.5, color: Color(0xFF64748B)),
                                    ),
                                  ],
                                ),
                                trailing: const Icon(Icons.chevron_right_rounded),
                                onTap: () async {
                                  final changed = await Navigator.push<bool>(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          PropertyDetailScreen(propertyId: p.propertyId),
                                    ),
                                  );
                                  if (changed == true) _load();
                                },
                              ),
                            )),
                    ],
                  ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _KpiCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 18, color: color),
                ),
              ],
            ),
            Text(
              value,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: color),
            ),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
            ),
          ],
        ),
      ),
    );
  }
}
