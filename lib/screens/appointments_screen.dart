import 'package:flutter/material.dart';
import '../core/auth/permission_manager.dart';
import '../models/app_models.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';

class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({super.key});

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  List<AppointmentItem> _items = [];
  String _selectedStatus = '';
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
      final res = await ApiService.instance.getAppointments(status: _selectedStatus);
      if (!mounted) return;
      setState(() => _items = res.items);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openCreateModal() async {
    final custCtrl = TextEditingController();
    final locCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    DateTime pickedDate = DateTime.now().add(const Duration(hours: 2));

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
              16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Tạo Lịch hẹn Dẫn khách',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 14),
                TextField(
                  controller: custCtrl,
                  decoration: const InputDecoration(labelText: 'Khách hàng / SĐT *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: locCtrl,
                  decoration: const InputDecoration(labelText: 'Địa điểm hẹn xem nhà *'),
                ),
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.schedule_rounded, color: Color(0xFF2563EB)),
                  title: const Text('Thời gian hẹn'),
                  subtitle: Text(AppFormatters.formatDateTime(pickedDate.toIso8601String())),
                  trailing: TextButton(
                    child: const Text('Đổi giờ'),
                    onPressed: () async {
                      final d = await showDatePicker(
                        context: ctx,
                        initialDate: pickedDate,
                        firstDate: DateTime.now().subtract(const Duration(days: 1)),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (d == null || !ctx.mounted) return;
                      final t = await showTimePicker(
                        context: ctx,
                        initialTime: TimeOfDay.fromDateTime(pickedDate),
                      );
                      if (t == null) return;
                      setModalState(() {
                        pickedDate = DateTime(d.year, d.month, d.day, t.hour, t.minute);
                      });
                    },
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: noteCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Ghi chú buổi dẫn khách'),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    if (locCtrl.text.trim().isEmpty && custCtrl.text.trim().isEmpty) return;
                    try {
                      await ApiService.instance.saveAppointment({
                        'customerId': custCtrl.text.trim(),
                        'meetingLocation': locCtrl.text.trim(),
                        'note': noteCtrl.text.trim(),
                        'scheduledStartUtc': pickedDate.toUtc().toIso8601String(),
                        'scheduledEndUtc':
                            pickedDate.add(const Duration(hours: 1)).toUtc().toIso8601String(),
                        'currentStatus': 'Scheduled',
                      });
                      if (ctx.mounted) Navigator.pop(ctx, true);
                    } catch (e) {
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx)
                            .showSnackBar(SnackBar(content: Text(e.toString())));
                      }
                    }
                  },
                  child: const Text('TẠO LỊCH HẸN'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (ok == true) _load();
  }

  Future<void> _changeStatus(AppointmentItem a, String newStatus) async {
    try {
      final msg = await ApiService.instance.updateAppointmentStatus(a.appointmentId, newStatus);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = ApiService.instance.currentUser?.isAdmin == true;
    final canCreate = PermissionManager.instance.can('appointments.create', fallback: isAdmin);
    final canEdit = PermissionManager.instance.can('appointments.edit', fallback: isAdmin);
    return Scaffold(
      floatingActionButton: canCreate
          ? FloatingActionButton.small(
              tooltip: 'Tạo lịch hẹn mới',
              onPressed: _openCreateModal,
              child: const Icon(Icons.add),
            )
          : null,
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                for (final s in ['', 'Scheduled', 'Confirmed', 'Completed', 'Cancelled'])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(s.isEmpty ? 'Tất cả' : AppFormatters.statusLabel(s)),
                      selected: _selectedStatus == s,
                      onSelected: (_) {
                        setState(() => _selectedStatus = s);
                        _load();
                      },
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(child: Text(_error!))
                      : _items.isEmpty
                          ? const Center(
                              child: Text('Chưa có lịch hẹn nào. Bấm dấu + để tạo lịch hẹn mới.'),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(14),
                              itemCount: _items.length,
                              itemBuilder: (_, i) {
                                final a = _items[i];
                                final stColor = AppFormatters.statusColor(a.currentStatus);
                                return Card(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(a.appointmentCode,
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    color: Color(0xFF2563EB))),
                                            const Spacer(),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                  horizontal: 8, vertical: 3),
                                              decoration: BoxDecoration(
                                                color: stColor.withValues(alpha: 0.12),
                                                borderRadius: BorderRadius.circular(16),
                                              ),
                                              child: Text(
                                                AppFormatters.statusLabel(a.currentStatus),
                                                style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                    color: stColor),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          a.meetingLocation.isNotEmpty
                                              ? a.meetingLocation
                                              : (a.propertyTitle.isNotEmpty
                                                  ? a.propertyTitle
                                                  : 'Lịch hẹn dẫn khách'),
                                          style: const TextStyle(
                                              fontSize: 15, fontWeight: FontWeight.w700),
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            const Icon(Icons.access_time,
                                                size: 14, color: Color(0xFF64748B)),
                                            const SizedBox(width: 4),
                                            Text(AppFormatters.formatDateTime(a.scheduledStartUtc),
                                                style: const TextStyle(fontSize: 13)),
                                          ],
                                        ),
                                        if (a.customerId.isNotEmpty)
                                          Padding(
                                            padding: const EdgeInsets.only(top: 3),
                                            child: Text('Khách hàng: ${a.customerId}',
                                                style: const TextStyle(fontSize: 13)),
                                          ),
                                        if (a.note.isNotEmpty)
                                          Padding(
                                            padding: const EdgeInsets.only(top: 3),
                                            child: Text('Ghi chú: ${a.note}',
                                                style: const TextStyle(
                                                    fontSize: 12.5, color: Color(0xFF475569))),
                                          ),
                                        if (canEdit) ...[
                                          const Divider(height: 18),
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.end,
                                            children: [
                                              if (a.currentStatus != 'Completed')
                                                TextButton.icon(
                                                  onPressed: () => _changeStatus(a, 'Completed'),
                                                  icon: const Icon(Icons.check_circle_outline,
                                                      size: 17, color: Color(0xFF059669)),
                                                  label: const Text('Hoàn thành',
                                                      style: TextStyle(color: Color(0xFF059669))),
                                                ),
                                              if (a.currentStatus != 'Cancelled')
                                                TextButton.icon(
                                                  onPressed: () => _changeStatus(a, 'Cancelled'),
                                                  icon: const Icon(Icons.cancel_outlined,
                                                      size: 17, color: Colors.red),
                                                  label: const Text('Hủy',
                                                      style: TextStyle(color: Colors.red)),
                                                ),
                                            ],
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
            ),
          ),
        ],
      ),
    );
  }
}
