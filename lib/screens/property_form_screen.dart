import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/app_models.dart';
import '../services/api_service.dart';

class PropertyFormScreen extends StatefulWidget {
  final PropertyItem? existing;
  final List<PropertyTypeOption> types;
  final List<PropertyMedia> existingMedia;
  final List<PropertyLegalDoc> existingDocs;
  const PropertyFormScreen({
    super.key,
    this.existing,
    this.types = const [],
    this.existingMedia = const [],
    this.existingDocs = const [],
  });

  @override
  State<PropertyFormScreen> createState() => _PropertyFormScreenState();
}

class _PropertyFormScreenState extends State<PropertyFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _codeCtrl;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _commRateCtrl;
  late final TextEditingController _priceNoteCtrl;
  late final TextEditingController _landAreaCtrl;
  late final TextEditingController _usableAreaCtrl;
  late final TextEditingController _frontageCtrl;
  late final TextEditingController _depthCtrl;
  late final TextEditingController _rearWidthCtrl;
  late final TextEditingController _floorsCtrl;
  late final TextEditingController _bedroomsCtrl;
  late final TextEditingController _bathroomsCtrl;
  late final TextEditingController _roadWidthCtrl;
  late final TextEditingController _provinceCtrl;
  late final TextEditingController _districtCtrl;
  late final TextEditingController _wardCtrl;
  late final TextEditingController _streetCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _projectCtrl;
  late final TextEditingController _ownerNameCtrl;
  late final TextEditingController _ownerPhoneCtrl;
  late final TextEditingController _ownerEmailCtrl;
  late final TextEditingController _ownerIdNoCtrl;
  late final TextEditingController _ownerAddrCtrl;
  late final TextEditingController _summaryCtrl;
  late final TextEditingController _descCtrl;

  int _typeId = 11;
  String _status = 'Approved';
  String _legalStatus = 'SO_HONG_RIENG';
  String _direction = '';
  bool _isPublic = true;
  bool _saving = false;

  final _picker = ImagePicker();
  late List<PropertyMedia> _serverMedia;
  late List<PropertyLegalDoc> _serverDocs;
  final List<int> _deletedMediaIds = [];
  final List<int> _deletedDocIds = [];
  final List<XFile> _pendingImages = [];
  final List<({XFile file, String docType, String title})> _pendingDocs = [];

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    _codeCtrl = TextEditingController(text: p?.propertyCode ?? '');
    _titleCtrl = TextEditingController(text: p?.title ?? '');
    _priceCtrl = TextEditingController(
        text: p != null && p.referencePrice > 0 ? p.referencePrice.toStringAsFixed(0) : '');
    _commRateCtrl = TextEditingController(text: p?.commissionRate?.toString() ?? '');
    _priceNoteCtrl = TextEditingController(text: p?.priceNote ?? '');
    _landAreaCtrl = TextEditingController(text: p?.landArea?.toString() ?? '');
    _usableAreaCtrl = TextEditingController(text: p?.usableArea?.toString() ?? '');
    _frontageCtrl = TextEditingController(text: p?.frontageWidth?.toString() ?? '');
    _depthCtrl = TextEditingController(text: p?.depthLength?.toString() ?? '');
    _rearWidthCtrl = TextEditingController(text: p?.rearWidth?.toString() ?? '');
    _floorsCtrl = TextEditingController(text: p?.floors?.toString() ?? '');
    _bedroomsCtrl = TextEditingController(text: p?.bedrooms?.toString() ?? '');
    _bathroomsCtrl = TextEditingController(text: p?.bathrooms?.toString() ?? '');
    _roadWidthCtrl = TextEditingController(text: p?.roadWidth?.toString() ?? '');
    _provinceCtrl = TextEditingController(text: p?.provinceName ?? 'Hà Nội');
    _districtCtrl = TextEditingController(text: p?.districtName ?? '');
    _wardCtrl = TextEditingController(text: p?.wardName ?? '');
    _streetCtrl = TextEditingController(text: p?.streetAddress ?? '');
    _addressCtrl = TextEditingController(text: p?.formattedAddress ?? '');
    _projectCtrl = TextEditingController(text: p?.projectName ?? '');
    _ownerNameCtrl = TextEditingController(text: p?.ownerName ?? '');
    _ownerPhoneCtrl = TextEditingController(text: p?.ownerPhone ?? '');
    _ownerEmailCtrl = TextEditingController(text: p?.ownerEmail ?? '');
    _ownerIdNoCtrl = TextEditingController(text: p?.ownerIdentityNo ?? '');
    _ownerAddrCtrl = TextEditingController(text: p?.ownerAddress ?? '');
    _summaryCtrl = TextEditingController(text: p?.summary ?? '');
    _descCtrl = TextEditingController(text: p?.descriptionHtml ?? '');

    _typeId = p?.propertyTypeId ?? (widget.types.isNotEmpty ? widget.types.first.id : 11);
    _status = p?.currentStatus ?? 'Approved';
    _legalStatus = p?.legalStatus.isNotEmpty == true ? p!.legalStatus : 'SO_HONG_RIENG';
    _direction = p?.direction ?? '';
    _isPublic = p?.isPublic ?? true;
    _serverMedia = List<PropertyMedia>.from(widget.existingMedia);
    _serverDocs = List<PropertyLegalDoc>.from(widget.existingDocs);
  }

  @override
  void dispose() {
    for (final c in [
      _codeCtrl,
      _titleCtrl,
      _priceCtrl,
      _commRateCtrl,
      _priceNoteCtrl,
      _landAreaCtrl,
      _usableAreaCtrl,
      _frontageCtrl,
      _depthCtrl,
      _rearWidthCtrl,
      _floorsCtrl,
      _bedroomsCtrl,
      _bathroomsCtrl,
      _roadWidthCtrl,
      _provinceCtrl,
      _districtCtrl,
      _wardCtrl,
      _streetCtrl,
      _addressCtrl,
      _projectCtrl,
      _ownerNameCtrl,
      _ownerPhoneCtrl,
      _ownerEmailCtrl,
      _ownerIdNoCtrl,
      _ownerAddrCtrl,
      _summaryCtrl,
      _descCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickImages(ImageSource source) async {
    final files = source == ImageSource.gallery
        ? await _picker.pickMultiImage(imageQuality: 80, maxWidth: 1600)
        : [await _picker.pickImage(source: ImageSource.camera, imageQuality: 80, maxWidth: 1600)]
            .whereType<XFile>()
            .toList();
    if (files.isNotEmpty) {
      setState(() => _pendingImages.addAll(files));
    }
  }

  Future<void> _pickLegalDoc(ImageSource source) async {
    final file = await _picker.pickImage(source: source, imageQuality: 82, maxWidth: 1800);
    if (file == null || !mounted) return;
    final titleC = TextEditingController();
    String dType = 'SO_DO';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Thông tin giấy tờ pháp lý'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: dType,
                decoration: const InputDecoration(labelText: 'Loại giấy tờ', isDense: true),
                items: const [
                  DropdownMenuItem(value: 'SO_DO', child: Text('Sổ đỏ / Sổ hồng')),
                  DropdownMenuItem(value: 'HDMB', child: Text('Hợp đồng mua bán')),
                  DropdownMenuItem(value: 'HD_THUE', child: Text('Hợp đồng thuê')),
                  DropdownMenuItem(value: 'CCCD', child: Text('CCCD Chủ nhà')),
                  DropdownMenuItem(value: 'KHAC', child: Text('Giấy tờ khác')),
                ],
                onChanged: (v) => setDlg(() => dType = v ?? 'SO_DO'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: titleC,
                decoration: const InputDecoration(labelText: 'Tên / Ghi chú giấy tờ', isDense: true),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Thêm vào form')),
          ],
        ),
      ),
    );
    if (ok == true) {
      setState(() {
        _pendingDocs.add((
          file: file,
          docType: dType,
          title: titleC.text.trim().isEmpty ? file.name : titleC.text.trim(),
        ));
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final res = await ApiService.instance.saveProperty({
        'propertyId': widget.existing?.propertyId ?? 0,
        'propertyCode': _codeCtrl.text.trim(),
        'propertyTypeId': _typeId,
        'title': _titleCtrl.text.trim(),
        'referencePrice': double.tryParse(_priceCtrl.text.trim()) ?? 0,
        'currencyCode': 'VND',
        'commissionRate': double.tryParse(_commRateCtrl.text.trim()),
        'priceNote': _priceNoteCtrl.text.trim(),
        'landArea': double.tryParse(_landAreaCtrl.text.trim()),
        'usableArea': double.tryParse(_usableAreaCtrl.text.trim()),
        'frontageWidth': double.tryParse(_frontageCtrl.text.trim()),
        'depthLength': double.tryParse(_depthCtrl.text.trim()),
        'rearWidth': double.tryParse(_rearWidthCtrl.text.trim()),
        'floors': double.tryParse(_floorsCtrl.text.trim()),
        'bedrooms': int.tryParse(_bedroomsCtrl.text.trim()),
        'bathrooms': int.tryParse(_bathroomsCtrl.text.trim()),
        'direction': _direction,
        'roadWidth': double.tryParse(_roadWidthCtrl.text.trim()),
        'legalStatus': _legalStatus,
        'provinceName': _provinceCtrl.text.trim(),
        'districtName': _districtCtrl.text.trim(),
        'wardName': _wardCtrl.text.trim(),
        'streetAddress': _streetCtrl.text.trim(),
        'formattedAddress': _addressCtrl.text.trim(),
        'projectName': _projectCtrl.text.trim(),
        'ownerName': _ownerNameCtrl.text.trim(),
        'ownerPhone': _ownerPhoneCtrl.text.trim(),
        'ownerEmail': _ownerEmailCtrl.text.trim(),
        'ownerIdentityNo': _ownerIdNoCtrl.text.trim(),
        'ownerAddress': _ownerAddrCtrl.text.trim(),
        'summary': _summaryCtrl.text.trim(),
        'descriptionHtml': _descCtrl.text.trim(),
        'currentStatus': _status,
        'isPublic': _isPublic,
      });

      final targetId = res.propertyId > 0 ? res.propertyId : (widget.existing?.propertyId ?? 0);
      if (targetId > 0) {
        for (final mid in _deletedMediaIds) {
          await ApiService.instance.deletePropertyMedia(targetId, mid);
        }
        for (final did in _deletedDocIds) {
          await ApiService.instance.deletePropertyDoc(targetId, did);
        }
        for (int i = 0; i < _pendingImages.length; i++) {
          final bytes = await _pendingImages[i].readAsBytes();
          await ApiService.instance.uploadPropertyMedia(
            propertyId: targetId,
            fileName: _pendingImages[i].name,
            base64Data: base64Encode(bytes),
            isPrimary: _serverMedia.isEmpty && i == 0,
          );
        }
        for (final doc in _pendingDocs) {
          final bytes = await doc.file.readAsBytes();
          await ApiService.instance.uploadPropertyDoc(
            propertyId: targetId,
            documentType: doc.docType,
            documentTitle: doc.title,
            fileName: doc.file.name,
            base64Data: base64Encode(bytes),
          );
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res.message)));
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _section(String title, List<Widget> children) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF2563EB),
              ),
            ),
            const Divider(height: 18),
            ...children,
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final directions = ['', 'Đông', 'Tây', 'Nam', 'Bắc', 'Đông Bắc', 'Đông Nam', 'Tây Bắc', 'Tây Nam'];
    final legals = {
      'SO_HONG_RIENG': 'Sổ hồng riêng',
      'SO_DO': 'Sổ đỏ',
      'HDMB': 'Hợp đồng mua bán',
      'HD_THUE': 'Hợp đồng thuê',
      'VI_BANG': 'Vi bằng / Giấy tay',
      'KHAC': 'Khác',
    };

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Chỉnh sửa BĐS' : 'Thêm mới BĐS')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            _section('1. Thông tin cơ bản & Phân loại', [
              TextFormField(
                controller: _titleCtrl,
                decoration: const InputDecoration(labelText: 'Tiêu đề / Địa chỉ ngắn *', isDense: true),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Bắt buộc nhập tiêu đề' : null,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _codeCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Mã BĐS (tự sinh nếu trống)',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: ['Approved', 'Pending', 'Draft', 'Rented', 'Sold'].contains(_status)
                          ? _status
                          : 'Approved',
                      decoration: const InputDecoration(labelText: 'Trạng thái', isDense: true),
                      items: const [
                        DropdownMenuItem(value: 'Approved', child: Text('Còn hàng')),
                        DropdownMenuItem(value: 'Pending', child: Text('Chờ duyệt')),
                        DropdownMenuItem(value: 'Draft', child: Text('Nháp')),
                        DropdownMenuItem(value: 'Rented', child: Text('Đã thuê')),
                        DropdownMenuItem(value: 'Sold', child: Text('Đã bán')),
                      ],
                      onChanged: (v) => setState(() => _status = v ?? 'Approved'),
                    ),
                  ),
                ],
              ),
              if (widget.types.isNotEmpty) ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  initialValue: widget.types.any((t) => t.id == _typeId)
                      ? _typeId
                      : widget.types.first.id,
                  decoration: const InputDecoration(labelText: 'Loại hình BĐS', isDense: true),
                  items: widget.types
                      .map((t) => DropdownMenuItem(value: t.id, child: Text(t.name)))
                      .toList(),
                  onChanged: (v) => setState(() => _typeId = v ?? _typeId),
                ),
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Hiển thị công khai', style: TextStyle(fontSize: 13.5)),
                value: _isPublic,
                onChanged: (v) => setState(() => _isPublic = v),
              ),
            ]),
            _section('2. Giá & Hoa hồng', [
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _priceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Giá (VNĐ)', isDense: true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _commRateCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Hoa hồng %', isDense: true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _priceNoteCtrl,
                decoration: const InputDecoration(
                    labelText: 'Ghi chú giá / Hoa hồng (VD: 50% tháng đầu)', isDense: true),
              ),
            ]),
            _section('3. Thông số kỹ thuật & Pháp lý', [
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _landAreaCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Diện tích đất (m²)', isDense: true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _usableAreaCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'DT sử dụng (m²)', isDense: true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _frontageCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Mặt tiền (m)', isDense: true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _depthCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Chiều sâu (m)', isDense: true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _rearWidthCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Nở hậu (m)', isDense: true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _floorsCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Số tầng', isDense: true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _bedroomsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Phòng ngủ', isDense: true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _bathroomsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Phòng WC', isDense: true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: directions.contains(_direction) ? _direction : '',
                      decoration: const InputDecoration(labelText: 'Hướng nhà', isDense: true),
                      items: directions
                          .map((d) => DropdownMenuItem(value: d, child: Text(d.isEmpty ? '- Chọn -' : d)))
                          .toList(),
                      onChanged: (v) => setState(() => _direction = v ?? ''),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _roadWidthCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Đường rộng (m)', isDense: true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: legals.containsKey(_legalStatus) ? _legalStatus : 'SO_HONG_RIENG',
                decoration: const InputDecoration(labelText: 'Pháp lý', isDense: true),
                items: legals.entries
                    .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                    .toList(),
                onChanged: (v) => setState(() => _legalStatus = v ?? 'SO_HONG_RIENG'),
              ),
            ]),
            _section('4. Vị trí & Nguồn hàng', [
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _provinceCtrl,
                      decoration: const InputDecoration(labelText: 'Tỉnh / Thành phố', isDense: true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _districtCtrl,
                      decoration: const InputDecoration(labelText: 'Quận / Huyện', isDense: true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _wardCtrl,
                      decoration: const InputDecoration(labelText: 'Phường / Xã', isDense: true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _projectCtrl,
                      decoration: const InputDecoration(labelText: 'Nguồn hàng / Dự án', isDense: true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _streetCtrl,
                decoration: const InputDecoration(labelText: 'Số nhà / Đường phố', isDense: true),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _addressCtrl,
                decoration: const InputDecoration(labelText: 'Địa chỉ đầy đủ', isDense: true),
              ),
            ]),
            _section('5. Thông tin Chủ nhà & Mô tả', [
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _ownerNameCtrl,
                      decoration: const InputDecoration(labelText: 'Tên chủ nhà', isDense: true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _ownerPhoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'SĐT chủ nhà', isDense: true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _ownerEmailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Email chủ nhà', isDense: true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _ownerIdNoCtrl,
                      decoration: const InputDecoration(labelText: 'CCCD / CMND', isDense: true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _ownerAddrCtrl,
                decoration: const InputDecoration(labelText: 'Địa chỉ chủ nhà', isDense: true),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _summaryCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Tóm tắt ngắn', isDense: true),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _descCtrl,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Mô tả chi tiết', isDense: true),
              ),
            ]),
            _section('6. Hình ảnh BĐS & Hồ sơ Pháp lý', [
              Row(
                children: [
                  const Expanded(
                    child: Text('Ảnh BĐS', style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                  TextButton.icon(
                    onPressed: () => _pickImages(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined, size: 17),
                    label: const Text('Chụp ảnh'),
                  ),
                  TextButton.icon(
                    onPressed: () => _pickImages(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined, size: 17),
                    label: const Text('Thư viện'),
                  ),
                ],
              ),
              if (_serverMedia.isNotEmpty || _pendingImages.isNotEmpty)
                SizedBox(
                  height: 84,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      ..._serverMedia.asMap().entries.map((e) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.network(
                                    e.value.thumbnailUrl.isNotEmpty
                                        ? e.value.thumbnailUrl
                                        : e.value.fullUrl,
                                    width: 84,
                                    height: 84,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                Positioned(
                                  top: 2,
                                  right: 2,
                                  child: GestureDetector(
                                    onTap: () => setState(() {
                                      _deletedMediaIds.add(e.value.mediaId);
                                      _serverMedia.removeAt(e.key);
                                    }),
                                    child: Container(
                                      padding: const EdgeInsets.all(2),
                                      decoration: const BoxDecoration(
                                          color: Colors.red, shape: BoxShape.circle),
                                      child: const Icon(Icons.close, size: 14, color: Colors.white),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )),
                      ..._pendingImages.asMap().entries.map((e) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.file(
                                    File(e.value.path),
                                    width: 84,
                                    height: 84,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                Positioned(
                                  top: 2,
                                  right: 2,
                                  child: GestureDetector(
                                    onTap: () => setState(() => _pendingImages.removeAt(e.key)),
                                    child: Container(
                                      padding: const EdgeInsets.all(2),
                                      decoration: const BoxDecoration(
                                          color: Colors.black54, shape: BoxShape.circle),
                                      child: const Icon(Icons.close, size: 14, color: Colors.white),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )),
                    ],
                  ),
                )
              else
                const Text('Chưa chọn ảnh BĐS nào.',
                    style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B))),
              const Divider(height: 22),
              Row(
                children: [
                  const Expanded(
                    child: Text('Hồ sơ Pháp lý (Sổ đỏ / HĐ)',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                  TextButton.icon(
                    onPressed: () => _pickLegalDoc(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined, size: 17, color: Color(0xFF059669)),
                    label: const Text('Chụp', style: TextStyle(color: Color(0xFF059669))),
                  ),
                  TextButton.icon(
                    onPressed: () => _pickLegalDoc(ImageSource.gallery),
                    icon: const Icon(Icons.upload_file_outlined, size: 17, color: Color(0xFF059669)),
                    label: const Text('Chọn ảnh', style: TextStyle(color: Color(0xFF059669))),
                  ),
                ],
              ),
              if (_serverDocs.isNotEmpty)
                ..._serverDocs.asMap().entries.map((e) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.verified_outlined, color: Color(0xFF059669)),
                      title: Text(e.value.documentTitle, style: const TextStyle(fontSize: 13)),
                      subtitle: Text(e.value.documentType, style: const TextStyle(fontSize: 11.5)),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red, size: 18),
                        onPressed: () => setState(() {
                          _deletedDocIds.add(e.value.documentId);
                          _serverDocs.removeAt(e.key);
                        }),
                      ),
                    )),
              if (_pendingDocs.isNotEmpty)
                ..._pendingDocs.asMap().entries.map((e) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: Image.file(File(e.value.file.path),
                            width: 36, height: 36, fit: BoxFit.cover),
                      ),
                      title: Text(e.value.title, style: const TextStyle(fontSize: 13)),
                      subtitle: Text('${e.value.docType} (chờ tải lên)',
                          style: const TextStyle(fontSize: 11.5, color: Color(0xFF2563EB))),
                      trailing: IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () => setState(() => _pendingDocs.removeAt(e.key)),
                      ),
                    )),
              if (_serverDocs.isEmpty && _pendingDocs.isEmpty)
                const Text('Chưa đính kèm giấy tờ pháp lý.',
                    style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B))),
            ]),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Text(isEdit ? 'LƯU THAY ĐỔI BĐS' : 'TẠO MỚI BẤT ĐỘNG SẢN',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
