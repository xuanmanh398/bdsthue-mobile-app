import 'package:flutter/material.dart';
import '../core/auth/permission_manager.dart';
import '../models/app_models.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';

class DemandsScreen extends StatefulWidget {
  const DemandsScreen({super.key});

  @override
  State<DemandsScreen> createState() => _DemandsScreenState();
}

class _DemandsScreenState extends State<DemandsScreen> {
  final _searchCtrl = TextEditingController();
  List<DemandItem> _items = [];
  int _total = 0, _buy = 0, _sell = 0, _rent = 0;
  String _selectedType = '';
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiService.instance.getDemands(
        q: _searchCtrl.text.trim(),
        type: _selectedType,
      );
      if (!mounted) return;
      setState(() {
        _items = res.items;
        _total = res.total;
        _buy = res.buyCount;
        _sell = res.sellCount;
        _rent = res.rentCount;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openForm({DemandItem? existing}) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final custCtrl = TextEditingController(text: existing?.customerId ?? '');
    final bMinCtrl = TextEditingController(text: existing?.budgetMin?.toStringAsFixed(0) ?? '');
    final bMaxCtrl = TextEditingController(text: existing?.budgetMax?.toStringAsFixed(0) ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    String type = existing?.demandType ?? 'RENT';
    String status = existing?.currentStatus ?? 'Open';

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
                Text(
                  existing == null ? 'Tạo Hồ sơ Nhu cầu Mới' : 'Cập nhật Hồ sơ Nhu cầu',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Tiêu đề nhu cầu *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: custCtrl,
                  decoration: const InputDecoration(labelText: 'Khách hàng / SĐT'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: ['RENT', 'BUY', 'SELL'].contains(type) ? type : 'RENT',
                        decoration: const InputDecoration(labelText: 'Loại nhu cầu'),
                        items: const [
                          DropdownMenuItem(value: 'RENT', child: Text('Thuê & Cho thuê')),
                          DropdownMenuItem(value: 'BUY', child: Text('Mua')),
                          DropdownMenuItem(value: 'SELL', child: Text('Bán / Ký gửi')),
                        ],
                        onChanged: (v) => setModalState(() => type = v ?? 'RENT'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue:
                            ['Open', 'InProgress', 'Closed'].contains(status) ? status : 'Open',
                        decoration: const InputDecoration(labelText: 'Trạng thái'),
                        items: const [
                          DropdownMenuItem(value: 'Open', child: Text('Đang mở')),
                          DropdownMenuItem(value: 'InProgress', child: Text('Đang xử lý')),
                          DropdownMenuItem(value: 'Closed', child: Text('Đã đóng')),
                        ],
                        onChanged: (v) => setModalState(() => status = v ?? 'Open'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: bMinCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Ngân sách từ (VNĐ)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: bMaxCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Đến (VNĐ)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Yêu cầu chi tiết / Khu vực'),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    if (titleCtrl.text.trim().isEmpty) return;
                    try {
                      await ApiService.instance.saveDemand({
                        'demandId': existing?.demandId ?? 0,
                        'title': titleCtrl.text.trim(),
                        'customerId': custCtrl.text.trim(),
                        'demandType': type,
                        'currentStatus': status,
                        'budgetMin': double.tryParse(bMinCtrl.text.trim()),
                        'budgetMax': double.tryParse(bMaxCtrl.text.trim()),
                        'description': descCtrl.text.trim(),
                      });
                      if (ctx.mounted) Navigator.pop(ctx, true);
                    } catch (e) {
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx)
                            .showSnackBar(SnackBar(content: Text(e.toString())));
                      }
                    }
                  },
                  child: const Text('LƯU HỒ SƠ NHU CẦU'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (ok == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = ApiService.instance.currentUser?.isAdmin == true;
    final canCreate = PermissionManager.instance.can('demands.create', fallback: isAdmin);
    final canEdit = PermissionManager.instance.can('demands.edit', fallback: isAdmin);
    return Scaffold(
      floatingActionButton: canCreate
          ? FloatingActionButton.small(
              tooltip: 'Tạo hồ sơ nhu cầu mới',
              onPressed: () => _openForm(),
              child: const Icon(Icons.add),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            Row(
              children: [
                _MiniStat('Tổng', '$_total', const Color(0xFF0F172A)),
                const SizedBox(width: 8),
                _MiniStat('Thuê', '$_rent', const Color(0xFF059669)),
                const SizedBox(width: 8),
                _MiniStat('Mua', '$_buy', const Color(0xFF2563EB)),
                const SizedBox(width: 8),
                _MiniStat('Bán', '$_sell', const Color(0xFFD97706)),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _searchCtrl,
              onSubmitted: (_) => _load(),
              decoration: InputDecoration(
                hintText: 'Tìm theo tiêu đề, mã nhu cầu, khách hàng...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(icon: const Icon(Icons.send), onPressed: _load),
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Tất cả'),
                  selected: _selectedType.isEmpty,
                  onSelected: (_) {
                    setState(() => _selectedType = '');
                    _load();
                  },
                ),
                ChoiceChip(
                  label: const Text('Thuê'),
                  selected: _selectedType == 'RENT',
                  onSelected: (_) {
                    setState(() => _selectedType = 'RENT');
                    _load();
                  },
                ),
                ChoiceChip(
                  label: const Text('Mua'),
                  selected: _selectedType == 'BUY',
                  onSelected: (_) {
                    setState(() => _selectedType = 'BUY');
                    _load();
                  },
                ),
                ChoiceChip(
                  label: const Text('Bán / Ký gửi'),
                  selected: _selectedType == 'SELL',
                  onSelected: (_) {
                    setState(() => _selectedType = 'SELL');
                    _load();
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Center(child: Text(_error!))
            else if (_items.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(28),
                  child: Center(
                    child: Text('Chưa có hồ sơ nhu cầu nào. Bấm dấu + góc trên để tạo mới.'),
                  ),
                ),
              )
            else
              ..._items.map((d) {
                final stColor = AppFormatters.statusColor(d.currentStatus);
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(12),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(d.title,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: stColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            AppFormatters.statusLabel(d.currentStatus),
                            style: TextStyle(
                                fontSize: 11, fontWeight: FontWeight.w700, color: stColor),
                          ),
                        ),
                      ],
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(
                          '${d.demandCode} • ${AppFormatters.demandTypeLabel(d.demandType)}${d.customerId.isNotEmpty ? " • KH: ${d.customerId}" : ""}',
                          style: const TextStyle(fontSize: 12.5, color: Color(0xFF2563EB)),
                        ),
                        if (d.budgetMin != null || d.budgetMax != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Text(
                              'Ngân sách: ${AppFormatters.formatPrice(d.budgetMin)} - ${AppFormatters.formatPrice(d.budgetMax)}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, color: Color(0xFF059669)),
                            ),
                          ),
                        if (d.description.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Text(d.description, maxLines: 2, overflow: TextOverflow.ellipsis),
                          ),
                      ],
                    ),
                    onTap: canEdit ? () => _openForm(existing: d) : null,
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _MiniStat(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          children: [
            Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
          ],
        ),
      ),
    );
  }
}
