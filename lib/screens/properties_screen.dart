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

  Future<void> _openSyncModal() async {
    int pages = 1;
    int checkedPages = 0;
    bool busy = false;
    bool syncingItems = false;
    bool cancelled = false;
    int totalTasks = 0;
    int processedTasks = 0;
    int insertedCount = 0;
    int updatedCount = 0;
    int syncedImages = 0;
    int failedCount = 0;
    String statusText = 'Đang kết nối và quét dữ liệu Thuê Nhanh...';
    Map<String, dynamic>? result;
    String? errorMsg;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) {
          final newCount = (result?['newCount'] as num?)?.toInt() ?? 0;
          final changedCount = (result?['changedCount'] as num?)?.toInt() ?? 0;
          final isCheckResult = result?['action'] == 'check';
          final double progress =
              totalTasks > 0 ? (processedTasks / totalTasks).clamp(0.0, 1.0) : 0.0;
          final int pct = (progress * 100).round();

          Future<void> runCheck() async {
            setModal(() {
              busy = true;
              syncingItems = false;
              errorMsg = null;
              statusText = 'Đang kết nối và quét $pages trang mới nhất trên Thuê Nhanh...';
            });
            try {
              final res = await ApiService.instance.syncThueNhanh(mode: 'check', pages: pages);
              if (!ctx.mounted) return;
              setModal(() {
                result = res;
                checkedPages = pages;
              });
            } catch (e) {
              if (!ctx.mounted) return;
              setModal(() => errorMsg = e.toString());
            } finally {
              if (ctx.mounted) {
                setModal(() => busy = false);
              }
            }
          }

          Future<void> runSync() async {
            setModal(() {
              busy = true;
              syncingItems = false;
              cancelled = false;
              errorMsg = null;
              totalTasks = 0;
              processedTasks = 0;
              insertedCount = 0;
              updatedCount = 0;
              syncedImages = 0;
              failedCount = 0;
              statusText = 'Đang quét danh sách BĐS cần đồng bộ...';
            });
            try {
              Map<String, dynamic> checkRes;
              if (result != null && result!['action'] == 'check' && checkedPages == pages) {
                checkRes = result!;
              } else {
                checkRes = await ApiService.instance.syncThueNhanh(mode: 'check', pages: pages);
                checkedPages = pages;
              }

              final List<Map<String, dynamic>> queue = [];
              final rawNew = checkRes['newItems'];
              if (rawNew is List) {
                for (final it in rawNew) {
                  if (it is Map) {
                    queue.add({
                      'mode': 'insert',
                      'propertyId': 0,
                      'item': Map<String, dynamic>.from(it),
                    });
                  }
                }
              }
              final rawChanged = checkRes['changedItems'];
              if (rawChanged is List) {
                for (final ch in rawChanged) {
                  if (ch is Map && ch['Source'] is Map) {
                    queue.add({
                      'mode': 'update',
                      'propertyId': (ch['PropertyId'] as num?)?.toInt() ?? 0,
                      'item': Map<String, dynamic>.from(ch['Source'] as Map),
                    });
                  }
                }
              }

              if (queue.isEmpty) {
                if (!ctx.mounted) return;
                setModal(() {
                  result = checkRes;
                  busy = false;
                });
                return;
              }

              if (!ctx.mounted) return;
              setModal(() {
                syncingItems = true;
                totalTasks = queue.length;
              });

              for (int i = 0; i < queue.length; i++) {
                if (cancelled || !ctx.mounted) break;
                final task = queue[i];
                final itemMap = task['item'] as Map<String, dynamic>;
                final code = (itemMap['Code'] ?? '#${i + 1}').toString();
                setModal(() {
                  statusText = 'Đang đồng bộ mã #$code (${i + 1}/$totalTasks)...';
                });
                try {
                  final oneRes = await ApiService.instance.syncThueNhanhOne(
                    mode: task['mode'] as String,
                    propertyId: task['propertyId'] as int,
                    item: itemMap,
                  );
                  if (oneRes['success'] == true) {
                    if (oneRes['mode'] == 'insert') {
                      insertedCount++;
                    } else {
                      updatedCount++;
                    }
                    syncedImages += (oneRes['syncedImages'] as num?)?.toInt() ?? 0;
                  } else {
                    failedCount++;
                  }
                } catch (_) {
                  failedCount++;
                }
                processedTasks = i + 1;
                if (ctx.mounted) {
                  setModal(() {});
                }
              }

              final summaryMsg =
                  '${cancelled ? 'Đã dừng giữa chừng' : 'Đồng bộ hoàn tất'}: '
                  'Thêm mới $insertedCount căn, cập nhật $updatedCount căn, nạp $syncedImages ảnh'
                  '${failedCount > 0 ? ' ($failedCount căn lỗi)' : ''}!';

              if (ctx.mounted) {
                setModal(() {
                  result = {
                    'action': 'sync',
                    'success': true,
                    'message': summaryMsg,
                  };
                  checkedPages = 0;
                });
              }
              _load(reset: true);
            } catch (e) {
              if (ctx.mounted) {
                setModal(() => errorMsg = e.toString());
              }
            } finally {
              if (ctx.mounted) {
                setModal(() {
                  busy = false;
                  syncingItems = false;
                });
              }
            }
          }

          return Padding(
            padding: EdgeInsets.fromLTRB(
                16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.sync_rounded, color: Color(0xFF059669)),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Đồng bộ dữ liệu Thuê Nhanh',
                        style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: busy ? null : () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const Divider(),
                Row(
                  children: [
                    const Text('Số trang quét mới nhất:', style: TextStyle(fontSize: 13.5)),
                    const SizedBox(width: 12),
                    DropdownButton<int>(
                      value: pages,
                      items: const [1, 2, 3, 4, 5]
                          .map((p) => DropdownMenuItem(value: p, child: Text('$p trang')))
                          .toList(),
                      onChanged: busy
                          ? null
                          : (v) => setModal(() {
                                pages = v ?? 1;
                                checkedPages = 0;
                              }),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (busy && !syncingItems)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Column(
                      children: [
                        const CircularProgressIndicator(color: Color(0xFF059669)),
                        const SizedBox(height: 10),
                        Text(statusText,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Color(0xFF475569), fontSize: 13)),
                      ],
                    ),
                  ),
                if (busy && syncingItems)
                  Container(
                    padding: const EdgeInsets.all(14),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                statusText,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                            ),
                            Text(
                              '$pct%',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                color: Color(0xFF059669),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 10,
                            backgroundColor: const Color(0xFFE2E8F0),
                            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF059669)),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Tiến độ: $processedTasks/$totalTasks BĐS • Mới: $insertedCount • Cập nhật: $updatedCount • Ảnh: $syncedImages'
                          '${failedCount > 0 ? ' • Lỗi: $failedCount' : ''}',
                          style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
                        ),
                      ],
                    ),
                  ),
                if (errorMsg != null)
                  Container(
                    padding: const EdgeInsets.all(10),
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(errorMsg!, style: const TextStyle(color: Colors.red, fontSize: 13)),
                  ),
                if (result != null && !busy)
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFBBF7D0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (result!['message'] ?? '').toString(),
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, color: Color(0xFF166534)),
                        ),
                        if (isCheckResult) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Đã quét: ${result!['totalSourceChecked'] ?? 0} căn • Mới: $newCount • Cập nhật: $changedCount',
                            style: const TextStyle(fontSize: 12.5, color: Color(0xFF15803D)),
                          ),
                        ],
                      ],
                    ),
                  ),
                if (busy && syncingItems)
                  OutlinedButton.icon(
                    onPressed: cancelled
                        ? null
                        : () => setModal(() {
                              cancelled = true;
                              statusText = 'Đang dừng đồng bộ...';
                            }),
                    icon: const Icon(Icons.stop_circle_outlined, color: Color(0xFFDC2626)),
                    label: Text(cancelled ? 'Đang dừng...' : 'Dừng đồng bộ'),
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: busy ? null : runCheck,
                          icon: const Icon(Icons.search_rounded),
                          label: const Text('Kiểm tra mới'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: const Color(0xFF059669)),
                          onPressed: busy ? null : runSync,
                          icon: const Icon(Icons.sync_rounded),
                          label: const Text('Đồng bộ ngay'),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          );
        },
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
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            ),
                            onPressed: _openSyncModal,
                            icon: const Icon(Icons.sync_rounded, size: 15),
                            label: const Text('Đồng bộ Thuê Nhanh',
                                style: TextStyle(fontSize: 12.5)),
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
