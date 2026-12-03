import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/auth/permission_manager.dart';
import '../models/app_models.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';
import 'property_form_screen.dart';

class PropertyDetailScreen extends StatefulWidget {
  final int propertyId;
  const PropertyDetailScreen({super.key, required this.propertyId});

  @override
  State<PropertyDetailScreen> createState() => _PropertyDetailScreenState();
}

class _PropertyDetailScreenState extends State<PropertyDetailScreen> {
  PropertyItem? _item;
  List<PropertyMedia> _media = [];
  List<PropertyLegalDoc> _legalDocs = [];
  bool _loading = true;
  String? _error;
  bool _changed = false;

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
      await ApiService.instance.fetchBootstrap();
      final res = await ApiService.instance.getPropertyDetail(widget.propertyId);
      if (!mounted) return;
      setState(() {
        _item = res.item;
        _media = res.media;
        _legalDocs = res.legalDocs;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<String> _extractPhones(String raw) {
    if (raw.trim().isEmpty) return [];
    final parts = raw.split(RegExp(r'[-/,;|\n]+'));
    final phones = <String>[];
    for (final part in parts) {
      final matches = RegExp(r'(?:\+84|84|0)[0-9.\s]{8,13}').allMatches(part);
      for (final m in matches) {
        final cleaned = m.group(0)!.replaceAll(RegExp(r'[^0-9+]'), '');
        if (cleaned.length >= 9 && cleaned.length <= 12 && !phones.contains(cleaned)) {
          phones.add(cleaned);
        }
      }
    }
    if (phones.isEmpty) {
      final fallback = raw.replaceAll(RegExp(r'[^0-9+]'), '');
      if (fallback.length >= 9 && fallback.length <= 12) phones.add(fallback);
    }
    return phones;
  }

  Future<void> _callPhone(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  void _viewFullImage(String url, {String title = ''}) {
    if (url.isEmpty) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: EdgeInsets.zero,
        child: Stack(
          children: [
            InteractiveViewer(
              minScale: 0.8,
              maxScale: 4.0,
              child: Center(
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) =>
                      const Icon(Icons.broken_image_outlined, color: Colors.white, size: 48),
                ),
              ),
            ),
            Positioned(
              top: 36,
              left: 12,
              right: 12,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _delete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa bất động sản?'),
        content: const Text('Bất động sản này sẽ được chuyển sang trạng thái đã xóa.'),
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
      final msg = await ApiService.instance.deleteProperty(widget.propertyId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _changed);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_item?.propertyCode ?? 'Chi tiết BĐS'),
          actions: [
            if (_item != null) ...[
              if (PermissionManager.instance.can(
                'properties.edit',
                fallback: ApiService.instance.currentUser?.isAdmin == true,
              ))
                IconButton(
                  tooltip: 'Chỉnh sửa hồ sơ',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () async {
                    final ok = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PropertyFormScreen(
                          existing: _item,
                          existingMedia: _media,
                          existingDocs: _legalDocs,
                        ),
                      ),
                    );
                    if (ok == true) {
                      _changed = true;
                      _load();
                    }
                  },
                ),
              if (PermissionManager.instance.can(
                'properties.delete',
                fallback: ApiService.instance.currentUser?.isAdmin == true,
              ))
                IconButton(
                  tooltip: 'Xóa',
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: _delete,
                ),
            ],
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null || _item == null
                ? Center(child: Text(_error ?? 'Không tìm thấy dữ liệu'))
                : _buildBody(_item!),
      ),
    );
  }

  Widget _buildBody(PropertyItem p) {
    final images = _media.isNotEmpty
        ? _media.map((m) => m.fullUrl).where((u) => u.isNotEmpty).toList()
        : (p.thumbnailUrl.isNotEmpty ? [p.thumbnailUrl] : <String>[]);
    final stColor = AppFormatters.statusColor(p.currentStatus);
    final phones = _extractPhones(p.ownerPhone);

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        if (images.isNotEmpty)
          SizedBox(
            height: 230,
            child: PageView.builder(
              itemCount: images.length,
              itemBuilder: (_, i) => GestureDetector(
                onTap: () => _viewFullImage(images[i], title: 'Ảnh ${i + 1}/${images.length}'),
                child: Image.network(
                  images[i],
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: const Color(0xFFE2E8F0),
                    child: const Icon(Icons.broken_image_outlined, size: 48),
                  ),
                ),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: stColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      AppFormatters.statusLabel(p.currentStatus),
                      style: TextStyle(color: stColor, fontWeight: FontWeight.w700, fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (p.typeName.isNotEmpty)
                    Chip(
                      label: Text(p.typeName, style: const TextStyle(fontSize: 12)),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(p.title, style: const TextStyle(fontSize: 18.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(
                AppFormatters.formatPrice(p.referencePrice),
                style: const TextStyle(
                    fontSize: 21, fontWeight: FontWeight.w800, color: Color(0xFF059669)),
              ),
              if (p.priceNote.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('Hoa hồng / Ghi chú giá: ${p.priceNote}',
                      style: const TextStyle(color: Color(0xFF475569))),
                ),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Thông số bất động sản',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      const Divider(),
                      _InfoRow('Mã BĐS', p.propertyCode),
                      _InfoRow('Diện tích đất', p.landArea != null ? '${p.landArea} m²' : '--'),
                      if (p.usableArea != null) _InfoRow('DT sử dụng', '${p.usableArea} m²'),
                      _InfoRow('Số tầng', p.floors != null ? '${p.floors} tầng' : '--'),
                      _InfoRow('Mặt tiền', p.frontageWidth != null ? '${p.frontageWidth} m' : '--'),
                      if (p.depthLength != null) _InfoRow('Chiều sâu', '${p.depthLength} m'),
                      if (p.direction.isNotEmpty) _InfoRow('Hướng nhà', p.direction),
                      if (p.legalStatus.isNotEmpty) _InfoRow('Pháp lý', p.legalStatus),
                      _InfoRow('Quận / Huyện', p.districtName),
                      _InfoRow('Địa chỉ', p.formattedAddress),
                      if (p.projectName.isNotEmpty) _InfoRow('Nguồn hàng / Dự án', p.projectName),
                      _InfoRow('Cập nhật', AppFormatters.formatDateTime(p.updatedAtUtc)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Thông tin chủ nhà / Liên hệ',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      const Divider(),
                      if (!PermissionManager.instance.can(
                        'properties.viewPii',
                        fallback: ApiService.instance.currentUser?.isAdmin == true,
                      ))
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFBEB),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFFDE68A)),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.lock_outline_rounded, size: 18, color: Color(0xFFB45309)),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Thông tin chủ nhà & SĐT đã được ẩn theo phân quyền (cần vai trò PropertyCorePiiViewers).',
                                  style: TextStyle(fontSize: 12.5, color: Color(0xFF92400E)),
                                ),
                              ),
                            ],
                          ),
                        )
                      else ...[
                        _InfoRow('Chủ nhà', p.ownerName.isNotEmpty ? p.ownerName : 'Đang cập nhật'),
                        _InfoRow('Số điện thoại',
                            p.ownerPhone.isNotEmpty ? p.ownerPhone : 'Đang cập nhật'),
                        if (phones.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: phones
                                .map((numStr) => FilledButton.icon(
                                      onPressed: () => _callPhone(numStr),
                                      icon: const Icon(Icons.call_rounded, size: 17),
                                      label: Text('Gọi $numStr'),
                                    ))
                                .toList(),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // Chỉ XEM ảnh BĐS (bấm vào ảnh để phóng to)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Hình ảnh BĐS (${_media.length})',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      const SizedBox(height: 10),
                      if (_media.isEmpty)
                        const Text('Chưa có ảnh BĐS.',
                            style: TextStyle(color: Color(0xFF64748B), fontSize: 13))
                      else
                        SizedBox(
                          height: 92,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: _media.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 8),
                            itemBuilder: (_, i) {
                              final m = _media[i];
                              final url = m.fullUrl.isNotEmpty ? m.fullUrl : m.thumbnailUrl;
                              return GestureDetector(
                                onTap: () => _viewFullImage(url, title: 'Ảnh BĐS ${i + 1}'),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.network(
                                    m.thumbnailUrl.isNotEmpty ? m.thumbnailUrl : m.fullUrl,
                                    width: 92,
                                    height: 92,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Container(
                                      width: 92,
                                      height: 92,
                                      color: const Color(0xFFE2E8F0),
                                      child: const Icon(Icons.image),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // Chỉ XEM Hồ sơ Pháp lý (bấm để xem ảnh)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Hồ sơ Pháp lý (${_legalDocs.length})',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      const SizedBox(height: 8),
                      if (_legalDocs.isEmpty)
                        const Text('Chưa có ảnh sổ đỏ / giấy tờ pháp lý đính kèm.',
                            style: TextStyle(color: Color(0xFF64748B), fontSize: 13))
                      else
                        ..._legalDocs.map((d) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              onTap: () => _viewFullImage(d.fileUrl, title: d.documentTitle),
                              leading: ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: Image.network(
                                  d.fileUrl,
                                  width: 46,
                                  height: 46,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                      const Icon(Icons.description_outlined, size: 32),
                                ),
                              ),
                              title: Text(d.documentTitle,
                                  style: const TextStyle(
                                      fontSize: 13.5, fontWeight: FontWeight.w600)),
                              subtitle: Text(d.documentType,
                                  style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                              trailing: const Icon(Icons.zoom_in_rounded,
                                  size: 20, color: Color(0xFF64748B)),
                            )),
                    ],
                  ),
                ),
              ),
              if (p.summary.isNotEmpty) ...[
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Mô tả chi tiết',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                        const Divider(),
                        Text(p.summary, style: const TextStyle(height: 1.5)),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: const TextStyle(color: Color(0xFF64748B), fontSize: 13.5)),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '--' : value,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
            ),
          ),
        ],
      ),
    );
  }
}
