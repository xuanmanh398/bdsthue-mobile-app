import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../utils/app_config.dart';
import '../utils/formatters.dart';

class GenericModuleScreen extends StatefulWidget {
  final AdminModuleItem module;
  const GenericModuleScreen({super.key, required this.module});

  @override
  State<GenericModuleScreen> createState() => _GenericModuleScreenState();
}

class _GenericModuleScreenState extends State<GenericModuleScreen> {
  final _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant GenericModuleScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.module.key != widget.module.key) {
      _searchCtrl.clear();
      _load();
    }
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
      final list = await ApiService.instance
          .getModuleItems(widget.module.key, q: _searchCtrl.text.trim());
      if (mounted) setState(() => _items = list);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  onSubmitted: (_) => _load(),
                  decoration: InputDecoration(
                    hintText: 'Tìm trong ${widget.module.title}...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              _load();
                            },
                          )
                        : null,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Làm mới',
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded, color: Color(0xFF2B7DBC)),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text(_error!))
                    : _items.isEmpty
                        ? ListView(
                            children: [
                              const SizedBox(height: 80),
                              Icon(widget.module.icon,
                                  size: 52, color: widget.module.color.withValues(alpha: 0.4)),
                              const SizedBox(height: 12),
                              Center(
                                child: Text(
                                  'Chưa có dữ liệu trong ${widget.module.title}',
                                  style: const TextStyle(color: Color(0xFF64748B)),
                                ),
                              ),
                            ],
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: _items.length,
                            itemBuilder: (_, i) {
                              final it = _items[i];
                              final code = (it['code'] ?? '').toString();
                              final title = (it['title'] ?? '').toString();
                              final subtitle = (it['subtitle'] ?? '').toString();
                              final status = (it['status'] ?? '').toString();
                              final badge = (it['badge'] ?? '').toString();
                              final stColor = AppFormatters.statusColor(status);

                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  contentPadding:
                                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                  leading: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: widget.module.color.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(widget.module.icon,
                                        color: widget.module.color, size: 22),
                                  ),
                                  title: Text(
                                    title.isEmpty ? code : title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700, fontSize: 14),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      if (subtitle.isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(top: 3),
                                          child: Text(
                                            subtitle,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                fontSize: 12.5, color: Color(0xFF475569)),
                                          ),
                                        ),
                                      if (code.isNotEmpty && code != title)
                                        Padding(
                                          padding: const EdgeInsets.only(top: 2),
                                          child: Text(
                                            'Mã: $code',
                                            style: const TextStyle(
                                                fontSize: 11.5, color: Color(0xFF2B7DBC)),
                                          ),
                                        ),
                                    ],
                                  ),
                                  trailing: badge.isNotEmpty
                                      ? Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: stColor.withValues(alpha: 0.12),
                                            borderRadius: BorderRadius.circular(14),
                                          ),
                                          child: Text(
                                            badge,
                                            style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w700,
                                                color: stColor),
                                          ),
                                        )
                                      : null,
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
