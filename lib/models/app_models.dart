class AuthUser {
  final int userId;
  final String username;
  final String displayName;
  final String email;
  final bool isAdmin;
  final bool isSuperUser;
  final List<String> roles;

  const AuthUser({
    required this.userId,
    required this.username,
    required this.displayName,
    required this.email,
    required this.isAdmin,
    this.isSuperUser = false,
    this.roles = const [],
  });

  factory AuthUser.fromJson(Map<String, dynamic> j) => AuthUser(
        userId: (j['userId'] as num?)?.toInt() ?? 0,
        username: (j['username'] ?? '').toString(),
        displayName: (j['displayName'] ?? j['username'] ?? '').toString(),
        email: (j['email'] ?? '').toString(),
        isAdmin: j['isAdmin'] == true,
        isSuperUser: j['isSuperUser'] == true,
        roles: (j['roles'] as List? ?? []).map((e) => e.toString()).toList(),
      );

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'username': username,
        'displayName': displayName,
        'email': email,
        'isAdmin': isAdmin,
        'isSuperUser': isSuperUser,
        'roles': roles,
      };
}

class PortalRole {
  final int roleId;
  final String roleName;
  final String description;
  final bool isSystemRole;

  const PortalRole({
    required this.roleId,
    required this.roleName,
    required this.description,
    required this.isSystemRole,
  });

  factory PortalRole.fromJson(Map<String, dynamic> j) => PortalRole(
        roleId: (j['roleId'] as num?)?.toInt() ?? 0,
        roleName: (j['roleName'] ?? '').toString(),
        description: (j['description'] ?? '').toString(),
        isSystemRole: j['isSystemRole'] == true,
      );
}

class DashboardStats {
  final int totalProperties;
  final int approvedProperties;
  final int pendingProperties;
  final int totalDemands;
  final int totalAppointments;
  final int upcomingAppointments;
  final int totalUsers;

  const DashboardStats({
    required this.totalProperties,
    required this.approvedProperties,
    required this.pendingProperties,
    required this.totalDemands,
    required this.totalAppointments,
    required this.upcomingAppointments,
    required this.totalUsers,
  });

  factory DashboardStats.fromJson(Map<String, dynamic> j) => DashboardStats(
        totalProperties: (j['totalProperties'] as num?)?.toInt() ?? 0,
        approvedProperties: (j['approvedProperties'] as num?)?.toInt() ?? 0,
        pendingProperties: (j['pendingProperties'] as num?)?.toInt() ?? 0,
        totalDemands: (j['totalDemands'] as num?)?.toInt() ?? 0,
        totalAppointments: (j['totalAppointments'] as num?)?.toInt() ?? 0,
        upcomingAppointments: (j['upcomingAppointments'] as num?)?.toInt() ?? 0,
        totalUsers: (j['totalUsers'] as num?)?.toInt() ?? 0,
      );
}

class PropertyTypeOption {
  final int id;
  final String name;
  const PropertyTypeOption({required this.id, required this.name});

  factory PropertyTypeOption.fromJson(Map<String, dynamic> j) => PropertyTypeOption(
        id: (j['id'] as num?)?.toInt() ?? 0,
        name: (j['name'] ?? '').toString(),
      );
}

class PropertyItem {
  final int propertyId;
  final String propertyCode;
  final int propertyTypeId;
  final String typeName;
  final String title;
  final String summary;
  final String descriptionHtml;
  final double referencePrice;
  final String currencyCode;
  final String priceNote;
  final double? commissionRate;
  final double? landArea;
  final double? usableArea;
  final double? floors;
  final double? frontageWidth;
  final double? depthLength;
  final double? rearWidth;
  final int? bedrooms;
  final int? bathrooms;
  final String direction;
  final double? roadWidth;
  final String legalStatus;
  final String provinceName;
  final String districtName;
  final String wardName;
  final String streetAddress;
  final String formattedAddress;
  final String projectName;
  final String ownerName;
  final String ownerPhone;
  final String ownerEmail;
  final String ownerIdentityNo;
  final String ownerAddress;
  final String currentStatus;
  final bool isPublic;
  final String thumbnailUrl;
  final int mediaCount;
  final String updatedAtUtc;

  const PropertyItem({
    required this.propertyId,
    required this.propertyCode,
    this.propertyTypeId = 11,
    this.typeName = '',
    required this.title,
    this.summary = '',
    this.descriptionHtml = '',
    required this.referencePrice,
    this.currencyCode = 'VND',
    this.priceNote = '',
    this.commissionRate,
    this.landArea,
    this.usableArea,
    this.floors,
    this.frontageWidth,
    this.depthLength,
    this.rearWidth,
    this.bedrooms,
    this.bathrooms,
    this.direction = '',
    this.roadWidth,
    this.legalStatus = 'SO_HONG_RIENG',
    this.provinceName = 'Hà Nội',
    this.districtName = '',
    this.wardName = '',
    this.streetAddress = '',
    this.formattedAddress = '',
    this.projectName = '',
    this.ownerName = '',
    this.ownerPhone = '',
    this.ownerEmail = '',
    this.ownerIdentityNo = '',
    this.ownerAddress = '',
    this.currentStatus = 'Approved',
    this.isPublic = true,
    this.thumbnailUrl = '',
    this.mediaCount = 0,
    this.updatedAtUtc = '',
  });

  factory PropertyItem.fromJson(Map<String, dynamic> j) => PropertyItem(
        propertyId: (j['propertyId'] as num?)?.toInt() ?? 0,
        propertyCode: (j['propertyCode'] ?? '').toString(),
        propertyTypeId: (j['propertyTypeId'] as num?)?.toInt() ?? 11,
        typeName: (j['typeName'] ?? '').toString(),
        title: (j['title'] ?? '').toString(),
        summary: (j['summary'] ?? '').toString(),
        descriptionHtml: (j['descriptionHtml'] ?? '').toString(),
        referencePrice: (j['referencePrice'] as num?)?.toDouble() ?? 0,
        currencyCode: (j['currencyCode'] ?? 'VND').toString(),
        priceNote: (j['priceNote'] ?? '').toString(),
        commissionRate: (j['commissionRate'] as num?)?.toDouble(),
        landArea: (j['landArea'] as num?)?.toDouble(),
        usableArea: (j['usableArea'] as num?)?.toDouble(),
        floors: (j['floors'] as num?)?.toDouble(),
        frontageWidth: (j['frontageWidth'] as num?)?.toDouble(),
        depthLength: (j['depthLength'] as num?)?.toDouble(),
        rearWidth: (j['rearWidth'] as num?)?.toDouble(),
        bedrooms: (j['bedrooms'] as num?)?.toInt(),
        bathrooms: (j['bathrooms'] as num?)?.toInt(),
        direction: (j['direction'] ?? '').toString(),
        roadWidth: (j['roadWidth'] as num?)?.toDouble(),
        legalStatus: (j['legalStatus'] ?? 'SO_HONG_RIENG').toString(),
        provinceName: (j['provinceName'] ?? 'Hà Nội').toString(),
        districtName: (j['districtName'] ?? '').toString(),
        wardName: (j['wardName'] ?? '').toString(),
        streetAddress: (j['streetAddress'] ?? '').toString(),
        formattedAddress: (j['formattedAddress'] ?? '').toString(),
        projectName: (j['projectName'] ?? '').toString(),
        ownerName: (j['ownerName'] ?? '').toString(),
        ownerPhone: (j['ownerPhone'] ?? '').toString(),
        ownerEmail: (j['ownerEmail'] ?? '').toString(),
        ownerIdentityNo: (j['ownerIdentityNo'] ?? '').toString(),
        ownerAddress: (j['ownerAddress'] ?? '').toString(),
        currentStatus: (j['currentStatus'] ?? 'Approved').toString(),
        isPublic: j['isPublic'] != false,
        thumbnailUrl: (j['thumbnailUrl'] ?? '').toString(),
        mediaCount: (j['mediaCount'] as num?)?.toInt() ?? 0,
        updatedAtUtc: (j['updatedAtUtc'] ?? '').toString(),
      );
}

class PropertyMedia {
  final int mediaId;
  final String thumbnailUrl;
  final String fullUrl;
  final String caption;
  final bool isPrimary;

  const PropertyMedia({
    required this.mediaId,
    required this.thumbnailUrl,
    required this.fullUrl,
    required this.caption,
    required this.isPrimary,
  });

  factory PropertyMedia.fromJson(Map<String, dynamic> j) => PropertyMedia(
        mediaId: (j['mediaId'] as num?)?.toInt() ?? 0,
        thumbnailUrl: (j['thumbnailUrl'] ?? '').toString(),
        fullUrl: (j['fullUrl'] ?? j['thumbnailUrl'] ?? '').toString(),
        caption: (j['caption'] ?? '').toString(),
        isPrimary: j['isPrimary'] == true,
      );
}

class PropertyLegalDoc {
  final int documentId;
  final String documentType;
  final String documentTitle;
  final String fileName;
  final String fileUrl;
  final String mimeType;
  final int fileSizeBytes;
  final String createdAtUtc;

  const PropertyLegalDoc({
    required this.documentId,
    required this.documentType,
    required this.documentTitle,
    required this.fileName,
    required this.fileUrl,
    required this.mimeType,
    required this.fileSizeBytes,
    required this.createdAtUtc,
  });

  factory PropertyLegalDoc.fromJson(Map<String, dynamic> j) => PropertyLegalDoc(
        documentId: (j['documentId'] as num?)?.toInt() ?? 0,
        documentType: (j['documentType'] ?? '').toString(),
        documentTitle: (j['documentTitle'] ?? '').toString(),
        fileName: (j['fileName'] ?? '').toString(),
        fileUrl: (j['fileUrl'] ?? '').toString(),
        mimeType: (j['mimeType'] ?? '').toString(),
        fileSizeBytes: (j['fileSizeBytes'] as num?)?.toInt() ?? 0,
        createdAtUtc: (j['createdAtUtc'] ?? '').toString(),
      );
}

class MemberDevice {
  final String deviceId;
  final int userId;
  final String username;
  final String displayName;
  final String deviceName;
  final String deviceType;
  final String browserName;
  final String osName;
  final String osVersion;
  final String lastIpAddress;
  final bool isTrusted;
  final bool isRevoked;
  final int approvalStatus; // 0: Chờ duyệt, 1: Đã duyệt, 2: Từ chối/Khóa
  final String approvalReason;
  final String lastSeenAtUtc;

  const MemberDevice({
    required this.deviceId,
    required this.userId,
    required this.username,
    required this.displayName,
    required this.deviceName,
    required this.deviceType,
    required this.browserName,
    required this.osName,
    required this.osVersion,
    required this.lastIpAddress,
    required this.isTrusted,
    required this.isRevoked,
    required this.approvalStatus,
    required this.approvalReason,
    required this.lastSeenAtUtc,
  });

  factory MemberDevice.fromJson(Map<String, dynamic> j) => MemberDevice(
        deviceId: (j['deviceId'] ?? '').toString(),
        userId: (j['userId'] as num?)?.toInt() ?? 0,
        username: (j['username'] ?? '').toString(),
        displayName: (j['displayName'] ?? '').toString(),
        deviceName: (j['deviceName'] ?? 'Thiết bị').toString(),
        deviceType: (j['deviceType'] ?? '').toString(),
        browserName: (j['browserName'] ?? '').toString(),
        osName: (j['osName'] ?? '').toString(),
        osVersion: (j['osVersion'] ?? '').toString(),
        lastIpAddress: (j['lastIpAddress'] ?? '').toString(),
        isTrusted: j['isTrusted'] == true,
        isRevoked: j['isRevoked'] == true,
        approvalStatus: (j['approvalStatus'] as num?)?.toInt() ?? 0,
        approvalReason: (j['approvalReason'] ?? '').toString(),
        lastSeenAtUtc: (j['lastSeenAtUtc'] ?? '').toString(),
      );
}

class DemandItem {
  final int demandId;
  final String demandCode;
  final String demandType;
  final String customerId;
  final String currentStatus;
  final String urgencyLevel;
  final double? budgetMin;
  final double? budgetMax;
  final double? areaMin;
  final double? areaMax;
  final String title;
  final String description;
  final String notes;
  final String agentName;
  final String updatedAtUtc;

  const DemandItem({
    required this.demandId,
    required this.demandCode,
    required this.demandType,
    required this.customerId,
    required this.currentStatus,
    required this.urgencyLevel,
    this.budgetMin,
    this.budgetMax,
    this.areaMin,
    this.areaMax,
    required this.title,
    required this.description,
    required this.notes,
    required this.agentName,
    required this.updatedAtUtc,
  });

  factory DemandItem.fromJson(Map<String, dynamic> j) => DemandItem(
        demandId: (j['demandId'] as num?)?.toInt() ?? 0,
        demandCode: (j['demandCode'] ?? '').toString(),
        demandType: (j['demandType'] ?? 'RENT').toString(),
        customerId: (j['customerId'] ?? '').toString(),
        currentStatus: (j['currentStatus'] ?? 'Open').toString(),
        urgencyLevel: (j['urgencyLevel'] ?? 'Normal').toString(),
        budgetMin: (j['budgetMin'] as num?)?.toDouble(),
        budgetMax: (j['budgetMax'] as num?)?.toDouble(),
        areaMin: (j['areaMin'] as num?)?.toDouble(),
        areaMax: (j['areaMax'] as num?)?.toDouble(),
        title: (j['title'] ?? '').toString(),
        description: (j['description'] ?? '').toString(),
        notes: (j['notes'] ?? '').toString(),
        agentName: (j['agentName'] ?? '').toString(),
        updatedAtUtc: (j['updatedAtUtc'] ?? '').toString(),
      );
}

class AppointmentItem {
  final int appointmentId;
  final String appointmentCode;
  final int? propertyId;
  final String propertyTitle;
  final String customerId;
  final String scheduledStartUtc;
  final String scheduledEndUtc;
  final String meetingLocation;
  final String note;
  final String currentStatus;
  final String agentName;

  const AppointmentItem({
    required this.appointmentId,
    required this.appointmentCode,
    this.propertyId,
    required this.propertyTitle,
    required this.customerId,
    required this.scheduledStartUtc,
    required this.scheduledEndUtc,
    required this.meetingLocation,
    required this.note,
    required this.currentStatus,
    required this.agentName,
  });

  factory AppointmentItem.fromJson(Map<String, dynamic> j) => AppointmentItem(
        appointmentId: (j['appointmentId'] as num?)?.toInt() ?? 0,
        appointmentCode: (j['appointmentCode'] ?? '').toString(),
        propertyId: (j['propertyId'] as num?)?.toInt(),
        propertyTitle: (j['propertyTitle'] ?? '').toString(),
        customerId: (j['customerId'] ?? '').toString(),
        scheduledStartUtc: (j['scheduledStartUtc'] ?? '').toString(),
        scheduledEndUtc: (j['scheduledEndUtc'] ?? '').toString(),
        meetingLocation: (j['meetingLocation'] ?? '').toString(),
        note: (j['note'] ?? '').toString(),
        currentStatus: (j['currentStatus'] ?? 'Scheduled').toString(),
        agentName: (j['agentName'] ?? '').toString(),
      );
}

class PortalUser {
  final int userId;
  final String username;
  final String displayName;
  final String email;
  final bool authorised;
  final bool isAdmin;
  final bool isSuperUser;
  final String createdDate;
  final int deviceCount;
  final int pendingDeviceCount;
  final List<String> roles;
  final List<int> roleIds;

  const PortalUser({
    required this.userId,
    required this.username,
    required this.displayName,
    required this.email,
    required this.authorised,
    required this.isAdmin,
    required this.isSuperUser,
    required this.createdDate,
    this.deviceCount = 0,
    this.pendingDeviceCount = 0,
    this.roles = const [],
    this.roleIds = const [],
  });

  factory PortalUser.fromJson(Map<String, dynamic> j) => PortalUser(
        userId: (j['userId'] as num?)?.toInt() ?? 0,
        username: (j['username'] ?? '').toString(),
        displayName: (j['displayName'] ?? j['username'] ?? '').toString(),
        email: (j['email'] ?? '').toString(),
        authorised: j['authorised'] == true,
        isAdmin: j['isAdmin'] == true,
        isSuperUser: j['isSuperUser'] == true,
        createdDate: (j['createdDate'] ?? '').toString(),
        deviceCount: (j['deviceCount'] as num?)?.toInt() ?? 0,
        pendingDeviceCount: (j['pendingDeviceCount'] as num?)?.toInt() ?? 0,
        roles: (j['roles'] as List? ?? []).map((e) => e.toString()).toList(),
        roleIds: (j['roleIds'] as List? ?? []).map((e) => (e as num).toInt()).toList(),
      );
}
