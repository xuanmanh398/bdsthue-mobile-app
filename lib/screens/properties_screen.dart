import 'dart:async';
import 'package:flutter/material.dart';
import '../core/auth/permission_manager.dart';
import '../models/app_models.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';
import 'property_detail_screen.dart';
import 'property_form_screen.dart';

class PropertiesScreen extends StatefulWidget {
  const PropertiesScreen({super.key});

  @override
  State<PropertiesScreen> createState() => _PropertiesScreenState();
}

class _PropertiesScreenState extends State<PropertiesScreen> {
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  Timer? _debounce;

  List<PropertyItem> _items = [];
  List<String> _districts = [];
  List<PropertyTypeOption> _types = [];

  String _selectedDistrict = '';
  String _selectedStatus = '';
  int _selectedTypeId = 0;
  String _minPrice = '', _maxPrice = '';
  String _minArea = '', _maxArea = '';
  String _minFloors = '', _maxFloors = '';
  String _minFrontage = '', _maxFrontage = '';
  String _sourceFilter = '';

  int _page = 1;
  int _totalPages = 1;
  int _total = 0;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  bool _isSyncing = false;
  String _syncBtnLabel = 'Đồng bộ Thuê Nhanh';

  bool get _hasAnyFilter =>
      _selectedDistrict.isNotEmpty ||
      _selectedStatus.isNotEmpty ||
      _selectedTypeId > 0 ||
      _minPrice.isNotEmpty ||
      _maxPrice.isNotEmpty ||
      _minArea.isNotEmpty ||
      _maxArea.isNotEmpty ||
      _minFloors.isNotEmpty ||
      _maxFloors.isNotEmpty ||
      _minFrontage.isNotEmpty ||
      _maxFrontage.isNotEmpty ||
      _sourceFilter.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _load(reset: true, includeMeta: true);
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >= _scrollCtrl.position.maxScrollExtent - 250) {
      if (!_loadingMore && !_loading && _page < _totalPages) {
        _load(reset: false);
      }
    }
  }

  Future<void> _load({required bool reset, bool includeMeta = false}) async {
    if (reset) {
      setState(() {
        _loading = true;
        _error = null;
        _page = 1;
      });
    } else {
      setState(() => _loadingMore = true);
    }

    try {
      final targetPage = reset ? 1 : _page + 1;
      final res = await ApiService.instance.getProperties(
        page: targetPage,
        pageSize: 20,
        q: _searchCtrl.text.trim(),
        district: _selectedDistrict,
        status: _selectedStatus,
        typeId: _selectedTypeId,
        minPrice: _minPrice,
        maxPrice: _maxPrice,
        minArea: _minArea,
        maxArea: _maxArea,
        minFloors: _minFloors,
        maxFloors: _maxFloors,
        minFrontage: _minFrontage,
        maxFrontage: _maxFrontage,
        source: _sourceFilter,
        includeMeta: includeMeta,
      );
      if (!mounted) return;
      setState(() {
        _page = targetPage;
        _total = res.total;
        _totalPages = res.totalPages;
        if (reset) {
          _items = res.items;
        } else {
          _items.addAll(res.items);
        }
        if (res.districts.isNotEmpty) _districts = res.districts;
        if (res.types.isNotEmpty) _types = res.types;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () => _load(reset: true));
  }

  void _resetFilters() {
    setState(() {
      _selectedDistrict = '';
      _selectedStatus = '';
      _selectedTypeId = 0;
      _minPrice = '';
      _maxPrice = '';
      _minArea = '';
      _maxArea = '';
      _minFloors = '';
      _maxFloors = '';
      _minFrontage = '';
      _maxFrontage = '';
      _sourceFilter = '';
    });
    _load(reset: true);
  }

  Future<void> _openAddTypeDialog() async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Thêm Loại hình BĐS'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Tên loại hình (VD: Nhà mặt phố)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
          FilledButton(
            onPressed: () async {
              if (ctrl.text.trim().isEmpty) return;
              try {
                final created = await ApiService.instance.addPropertyType(ctrl.text.trim());
                if (ctx.mounted) {
                  setState(() => _types.add(created));
                  Navigator.pop(ctx, true);
                }
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.toString())));
                }
              }
            },
            child: const Text('Thêm'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Đã thêm loại hình BĐS mới.')));
    }
  }

  Future<void> _runBackgroundSync() async {
    if (_isSyncing) return;
    setState(() {
      _isSyncing = true;
      _syncBtnLabel = 'Quét T.1...';
    });

    try {
      final List<Map<String, dynamic>> allNew = [];
      final List<Map<String, dynamic>> allChanged = [];
      final List<Map<String, dynamic>> allNoMedia = [];
      final Set<String> seenCodes = <String>{};

      int page = 1;
      int scanTotalPages = 0;
      int scannedTotal = 0;

      while (mounted && page <= 100) {
        setState(() {
          if (scanTotalPages > 0) {
            final sp = ((page / scanTotalPages) * 100).round().clamp(1, 99);
            _syncBtnLabel = 'Quét $sp%';
          } else {
            _syncBtnLabel = 'Quét T.$page...';
          }
        });

        final res = await ApiService.instance.checkThueNhanhPage(page);
        if (!mounted) return;

        final tp = (res['totalPages'] as num?)?.toInt() ?? 0;
        if (tp > scanTotalPages) scanTotalPages = tp;

        final rawCodes = res['codes'] as List? ?? const [];
        int freshInPage = 0;
        for (final c in rawCodes) {
          if (seenCodes.add(c.toString())) freshInPage++;
        }
        if (freshInPage == 0) break;

        scannedTotal += freshInPage;
        for (final it in (res['newItems'] as List? ?? const [])) {
          if (it is Map) allNew.add(Map<String, dynamic>.from(it));
        }
        for (final it in (res['changedItems'] as List? ?? const [])) {
          if (it is Map) allChanged.add(Map<String, dynamic>.from(it));
        }
        for (final it in (res['noMediaItems'] as List? ?? const [])) {
          if (it is Map) allNoMedia.add(Map<String, dynamic>.from(it));
        }

        if (res['hasMore'] != true) break;
        page++;
      }

      final List<Map<String, dynamic>> queue = [];
      for (final it in allNew) {
        queue.add({'mode': 'insert', 'propertyId': 0, 'item': it});
      }
      for (final ch in allChanged) {
        if (ch['Source'] is Map) {
          queue.add({
            'mode': 'update',
            'propertyId': (ch['PropertyId'] as num?)?.toInt() ?? 0,
            'item': Map<String, dynamic>.from(ch['Source'] as Map),
          });
        }
      }
      for (final nm in allNoMedia) {
        if (nm['Source'] is Map) {
          queue.add({
            'mode': 'media_only',
            'propertyId': (nm['PropertyId'] as num?)?.toInt() ?? 0,
            'item': Map<String, dynamic>.from(nm['Source'] as Map),
          });
        }
      }

      if (queue.isEmpty) {
        _showSyncResultDialog(
          title: 'Hệ thống đã mới nhất',
          message: 'Không phát hiện bất động sản mới, thay đổi hay thiếu ảnh nào trên Thuê Nhanh.',
          isError: false,
          scanned: scannedTotal,
          inserted: 0,
          updated: 0,
          images: 0,
          failed: 0,
        );
        return;
      }

      int insertedCount = 0;
      int updatedCount = 0;
      int syncedImages = 0;
      int failedCount = 0;
      final total = queue.length;

      if (mounted) {
        setState(() => _syncBtnLabel = 'Đồng bộ 0%');
      }

      for (int i = 0; i < total; i++) {
        if (!mounted) return;
        final task = queue[i];
        try {
          final oneRes = await ApiService.instance.syncThueNhanhOne(
            mode: task['mode'] as String,
            propertyId: task['propertyId'] as int,
            item: task['item'] as Map<String, dynamic>,
          );
          if (oneRes['success'] == true) {
            if (oneRes['mode'] == 'insert') {
              insertedCount++;
            } else if (oneRes['mode'] == 'update') {
              updatedCount++;
            }
            syncedImages += (oneRes['syncedImages'] as num?)?.toInt() ?? 0;
          } else {
            failedCount++;
          }
        } catch (_) {
          failedCount++;
        }

        final pct = (((i + 1) / total) * 100).round().clamp(0, 100);
        if (mounted) {
          setState(() => _syncBtnLabel = 'Đồng bộ $pct%');
        }
      }

      if (mounted) {
        _load(reset: true);
        _showSyncResultDialog(
          title: 'Đồng bộ hoàn tất',
          message: 'Quá trình đồng bộ dữ liệu và hình ảnh từ Thuê Nhanh đã hoàn tất.',
          isError: false,
          scanned: scannedTotal,
          inserted: insertedCount,
          updated: updatedCount,
          images: syncedImages,
          failed: failedCount,
        );
      }
    } catch (e) {
      if (mounted) {
        _showSyncResultDialog(
          title: 'Lỗi đồng bộ',
          message: 'Không thể hoàn tất đồng bộ Thuê Nhanh: $e',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSyncing = false;
          _syncBtnLabel = 'Đồng bộ Thuê Nhanh';
        });
      }
    }
  }

  void _showSyncResultDialog({
    required String title,
    required String message,
    required bool isError,
    int? scanned,
    int inserted = 0,
    int updated = 0,
    int images = 0,
    int failed = 0,
  }) {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
        contentPadding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
        title: Row(
          children: [
            Icon(
              isError ? Icons.error_rounded : Icons.check_circle_rounded,
              color: isError ? const Color(0xFFDC2626) : const Color(0xFF059669),
              size: 24,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              message,
              style: TextStyle(
                fontSize: 13.5,
                color: isError ? const Color(0xFFDC2626) : const Color(0xFF334155),
              ),
            ),
            if (!isError && scanned != null) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _syncStatBox(
                      value: '$inserted',
                      label: 'Thêm mới',
                      bg: const Color(0xFFECFDF5),
                      border: const Color(0xFFA7F3D0),
                      fg: const Color(0xFF059669),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _syncStatBox(
                      value: '$updated',
                      label: 'Cập nhật',
                      bg: const Color(0xFFEFF6FF),
                      border: const Color(0xFFBFDBFE),
                      fg: const Color(0xFF2563EB),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _syncStatBox(
                      value: '$images',
                      label: 'Ảnh nạp',
                      bg: const Color(0xFFFEFCE8),
                      border: const Color(0xFFFDE68A),
                      fg: const Color(0xFFD97706),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Tổng đã quét trên Thuê Nhanh: $scanned BĐS${failed > 0 ? ' • Lỗi: $failed' : ''}.',
                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
            ],
          ],
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: isError ? const Color(0xFFDC2626) : const Color(0xFF059669),
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Đã hiểu'),
          ),
        ],
      ),
    );
  }

  Widget _syncStatBox({
    required String value,
    required String label,
    required Color bg,
    required Color border,
    required Color fg,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: fg)),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg)),
        ],
      ),
    );
  }

  Future<void> _openAdvancedFilterSheet() async {
    final minPriceC = TextEditingController(text: _minPrice);
    final maxPriceC = TextEditingController(text: _maxPrice);
    final minAreaC = TextEditingController(text: _minArea);
    final maxAreaC = TextEditingController(text: _maxArea);
    final minFlC = TextEditingController(text: _minFloors);
    final maxFlC = TextEditingController(text: _maxFloors);
    final minFrC = TextEditingController(text: _minFrontage);
    final maxFrC = TextEditingController(text: _maxFrontage);
    final srcC = TextEditingController(text: _sourceFilter);
    String dist = _selectedDistrict;
    String status = _selectedStatus;
    int typeId = _selectedTypeId;

    final apply = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(
              16, 14, 16, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Text('Bộ lọc nâng cao (giống bản Web)',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    const Spacer(),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(ctx, false);
                        _resetFilters();
                      },
                      child: const Text('Đặt lại'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _districts.contains(dist) ? dist : '',
                  decoration: const InputDecoration(labelText: 'Quận / Huyện', isDense: true),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('- Tất cả Quận / Huyện -')),
                    ..._districts.map((d) => DropdownMenuItem(value: d, child: Text(d))),
                  ],
                  onChanged: (v) => setModal(() => dist = v ?? ''),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue:
                            ['', 'Approved', 'Pending', 'Draft', 'Rented'].contains(status)
                                ? status
                                : '',
                        decoration: const InputDecoration(labelText: 'Trạng thái', isDense: true),
                        items: const [
                          DropdownMenuItem(value: '', child: Text('- Tất cả -')),
                          DropdownMenuItem(value: 'Approved', child: Text('Còn hàng')),
                          DropdownMenuItem(value: 'Pending', child: Text('Chờ duyệt')),
                          DropdownMenuItem(value: 'Draft', child: Text('Nháp')),
                          DropdownMenuItem(value: 'Rented', child: Text('Đã thuê')),
                        ],
                        onChanged: (v) => setModal(() => status = v ?? ''),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: _types.any((t) => t.id == typeId) ? typeId : 0,
                        decoration: const InputDecoration(labelText: 'Loại hình', isDense: true),
                        items: [
                          const DropdownMenuItem(value: 0, child: Text('- Tất cả -')),
                          ..._types.map((t) => DropdownMenuItem(value: t.id, child: Text(t.name))),
                        ],
                        onChanged: (v) => setModal(() => typeId = v ?? 0),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _RangeRow('Khoảng giá (VNĐ)', minPriceC, maxPriceC, 'Từ', 'Đến'),
                const SizedBox(height: 10),
                _RangeRow('Diện tích (m²)', minAreaC, maxAreaC, 'Từ m²', 'Đến m²'),
                const SizedBox(height: 10),
                _RangeRow('Số tầng', minFlC, maxFlC, 'Từ tầng', 'Đến tầng'),
                const SizedBox(height: 10),
                _RangeRow('Mặt tiền (m)', minFrC, maxFrC, 'Từ m', 'Đến m'),
                const SizedBox(height: 10),
                TextField(
                  controller: srcC,
                  decoration: const InputDecoration(
                    labelText: 'Nguồn hàng / Dự án',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => Navigator.pop(ctx, true),
                  icon: const Icon(Icons.filter_alt_rounded),
                  label: const Text('ÁP DỤNG BỘ LỌC'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (apply == true) {
      setState(() {
        _selectedDistrict = dist;
        _selectedStatus = status;
        _selectedTypeId = typeId;
        _minPrice = minPriceC.text.trim();
        _maxPrice = maxPriceC.text.trim();
        _minArea = minAreaC.text.trim();
        _maxArea = maxAreaC.text.trim();
        _minFloors = minFlC.text.trim();
        _maxFloors = maxFlC.text.trim();
        _minFrontage = minFrC.text.trim();
        _maxFrontage = maxFrC.text.trim();
        _sourceFilter = srcC.text.trim();
      });
      _load(reset: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = ApiService.instance.currentUser?.isAdmin == true;
    final canCreate = PermissionManager.instance.can('properties.create', fallback: isAdmin);
    final canManageTypes =
        PermissionManager.instance.can('properties.manageTypes', fallback: isAdmin);
    final canSync =
        PermissionManager.instance.can('properties.syncThueNhanh', fallback: isAdmin);

    return Scaffold(
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (canCreate || canManageTypes || canSync) ...[
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        if (canCreate)
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            ),
                            onPressed: () async {
                              final ok = await Navigator.push<bool>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PropertyFormScreen(types: _types),
                                ),
                              );
                              if (ok == true) _load(reset: true);
                            },
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text('Thêm mới', style: TextStyle(fontSize: 12.5)),
                          ),
                        if (canManageTypes) ...[
                          const SizedBox(width: 6),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            ),
                            onPressed: _openAddTypeDialog,
                            icon: const Icon(Icons.category_outlined, size: 15),
                            label: const Text('+ Loại hình', style: TextStyle(fontSize: 12.5)),
                          ),
                        ],
                        if (canSync) ...[
                          const SizedBox(width: 6),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF059669),
                              disabledBackgroundColor: const Color(0xFF059669),
                              disabledForegroundColor: Colors.white,
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            ),
                            onPressed: _isSyncing ? null : _runBackgroundSync,
                            icon: _isSyncing
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.sync_rounded, size: 15),
                            label: Text(_syncBtnLabel, style: const TextStyle(fontSize: 12.5)),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: _onSearchChanged,
                        decoration: InputDecoration(
                          hintText: 'Tìm mã BĐS, tiêu đề, địa chỉ, SĐT...',
                          prefixIcon: const Icon(Icons.search, size: 19),
                          suffixIcon: _searchCtrl.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear, size: 18),
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    _load(reset: true);
                                  },
                                )
                              : null,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(vertical: 9),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: _openAdvancedFilterSheet,
                      child: Container(
                        height: 40,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: _hasAnyFilter
                              ? const Color(0xFFEFF6FF)
                              : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: _hasAnyFilter
                                ? const Color(0xFF2563EB)
                                : const Color(0xFFCBD5E1),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.tune_rounded,
                              size: 18,
                              color: _hasAnyFilter
                                  ? const Color(0xFF2563EB)
                                  : const Color(0xFF334155),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Lọc',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: _hasAnyFilter
                                    ? const Color(0xFF2563EB)
                                    : const Color(0xFF334155),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      'Tổng: $_total bất động sản',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                    const Spacer(),
                    if (_hasAnyFilter)
                      GestureDetector(
                        onTap: _resetFilters,
                        child: const Text(
                          'Xóa bộ lọc',
                          style: TextStyle(
                              fontSize: 12, color: Colors.red, fontWeight: FontWeight.w600),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                await ApiService.instance.fetchBootstrap();
                await _load(reset: true);
              },
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null && _items.isEmpty
                      ? Center(child: Text(_error!))
                      : _items.isEmpty
                          ? const Center(child: Text('Không tìm thấy bất động sản nào.'))
                          : ListView.builder(
                              controller: _scrollCtrl,
                              padding: const EdgeInsets.all(10),
                              itemCount: _items.length + (_loadingMore ? 1 : 0),
                              itemBuilder: (ctx, i) {
                                if (i >= _items.length) {
                                  return const Padding(
                                    padding: EdgeInsets.all(16),
                                    child: Center(child: CircularProgressIndicator()),
                                  );
                                }
                                final p = _items[i];
                                final stColor = AppFormatters.statusColor(p.currentStatus);
                                return Card(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(14),
                                    onTap: () async {
                                      final changed = await Navigator.push<bool>(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              PropertyDetailScreen(propertyId: p.propertyId),
                                        ),
                                      );
                                      if (changed == true) _load(reset: true);
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  p.title,
                                                  style: const TextStyle(
                                                      fontWeight: FontWeight.w700, fontSize: 14.5),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                    horizontal: 8, vertical: 3),
                                                decoration: BoxDecoration(
                                                  color: stColor.withValues(alpha: 0.12),
                                                  borderRadius: BorderRadius.circular(20),
                                                ),
                                                child: Text(
                                                  AppFormatters.statusLabel(p.currentStatus),
                                                  style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight: FontWeight.w700,
                                                      color: stColor),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          Wrap(
                                            spacing: 12,
                                            runSpacing: 4,
                                            children: [
                                              Text(
                                                AppFormatters.formatPrice(p.referencePrice),
                                                style: const TextStyle(
                                                    color: Color(0xFF059669),
                                                    fontWeight: FontWeight.w800,
                                                    fontSize: 14),
                                              ),
                                              if (p.landArea != null)
                                                Text('DT: ${p.landArea!.toStringAsFixed(0)} m²',
                                                    style: const TextStyle(fontSize: 13)),
                                              if (p.floors != null)
                                                Text('${p.floors!.toStringAsFixed(0)} tầng',
                                                    style: const TextStyle(fontSize: 13)),
                                              if (p.frontageWidth != null)
                                                Text('MT: ${p.frontageWidth} m',
                                                    style: const TextStyle(fontSize: 13)),
                                            ],
                                          ),
                                          const SizedBox(height: 5),
                                          Row(
                                            children: [
                                              const Icon(Icons.location_on_outlined,
                                                  size: 14, color: Color(0xFF64748B)),
                                              const SizedBox(width: 4),
                                              Expanded(
                                                child: Text(
                                                  p.districtName.isNotEmpty
                                                      ? p.districtName
                                                      : p.formattedAddress,
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                      fontSize: 12.5, color: Color(0xFF475569)),
                                                ),
                                              ),
                                              Text(
                                                p.propertyCode,
                                                style: const TextStyle(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w600,
                                                    color: Color(0xFF2563EB)),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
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

class _RangeRow extends StatelessWidget {
  final String label;
  final TextEditingController minC;
  final TextEditingController maxC;
  final String minHint;
  final String maxHint;

  const _RangeRow(this.label, this.minC, this.maxC, this.minHint, this.maxHint);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: minC,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(hintText: minHint, isDense: true),
              ),
            ),
            const Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Text('~')),
            Expanded(
              child: TextField(
                controller: maxC,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(hintText: maxHint, isDense: true),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
