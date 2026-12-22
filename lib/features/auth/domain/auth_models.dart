class AuthSession {
  const AuthSession({required this.accessToken, this.refreshToken});
  final String accessToken;
  final String? refreshToken;
}

class MobileAdminAccessException implements Exception {
  const MobileAdminAccessException();
}

class SessionRevokedException implements Exception {
  const SessionRevokedException();
}

class UserSessionInfo {
  const UserSessionInfo({required this.id, this.deviceName, this.platform, this.clientName = 'TMDealer', this.ipAddress, required this.createdAt, required this.lastActivityAt, this.current = false});
  final String id;
  final String? deviceName;
  final String? platform;
  final String clientName;
  final String? ipAddress;
  final DateTime? createdAt;
  final DateTime? lastActivityAt;
  final bool current;

  factory UserSessionInfo.fromJson(Map<String, dynamic> json) => UserSessionInfo(
    id: json['session_id'] as String? ?? '',
    deviceName: json['device_name'] as String?,
    platform: json['platform'] as String?,
    clientName: json['client_name'] as String? ?? 'TMDealer',
    ipAddress: json['ip_address'] as String?,
    createdAt: DateTime.tryParse('${json['created_at'] ?? ''}'),
    lastActivityAt: DateTime.tryParse('${json['last_activity_at'] ?? ''}'),
    current: json['current'] == true,
  );
}

class OrganizationSummary {
  const OrganizationSummary({required this.id, required this.name, this.kind, this.role});
  final int id;
  final String name;
  final String? kind;
  final String? role;
  String? get organizationType => kind;

  factory OrganizationSummary.fromJson(Map<String, dynamic> json) {
    final nested = json['organization'] is Map<String, dynamic> ? json['organization'] as Map<String, dynamic> : const <String, dynamic>{};
    final organizationType = json['organization_type'] as String? ??
        json['organization_role'] as String? ??
        nested['organization_type'] as String? ??
        nested['organization_role'] as String? ??
        json['type'] as String? ??
        nested['type'] as String? ??
        json['kind'] as String?;
    return OrganizationSummary(
      id: (json['id'] as num?)?.toInt() ?? (nested['id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? nested['name'] as String? ?? '',
      kind: organizationType,
      role: json['role'] as String? ?? json['membership_role'] as String?,
    );
  }
}

class CurrentUser {
  const CurrentUser({required this.id, required this.phone, this.firstName, this.lastName, this.email, this.pendingEmail, this.emailVerified = false, this.emailStatus, this.avatarData, this.address = const {}, this.preferences = const {}, this.dateJoined, this.lastLogin, this.isSuperuser = false, this.role, this.organizationRole, this.organizations = const []});
  final int id;
  final String phone;
  final String? firstName;
  final String? lastName;
  final String? email;
  final String? pendingEmail;
  final bool emailVerified;
  final String? emailStatus;
  final String? avatarData;
  final Map<String, dynamic> address;
  final Map<String, dynamic> preferences;
  final DateTime? dateJoined;
  final DateTime? lastLogin;
  final bool isSuperuser;
  final String? role;
  final String? organizationRole;
  final List<OrganizationSummary> organizations;

  int get completionPercent {
    var value = 0;
    if ((firstName ?? '').trim().isNotEmpty) value += 15;
    if ((lastName ?? '').trim().isNotEmpty) value += 15;
    if (phone.trim().isNotEmpty) value += 20;
    if ((avatarData ?? '').isNotEmpty) value += 15;
    if (emailVerified) value += 20;
    if ((address['country'] ?? '').toString().trim().isNotEmpty) value += 5;
    if ((address['city'] ?? '').toString().trim().isNotEmpty) value += 5;
    if ((address['line'] ?? '').toString().trim().isNotEmpty) value += 5;
    return value;
  }

  String get displayName {
    final value = [firstName, lastName].whereType<String>().where((part) => part.isNotEmpty).join(' ');
    return value.isEmpty ? phone : value;
  }

  factory CurrentUser.fromJson(Map<String, dynamic> json) {
    final organizationsValue = json['organizations'];
    final rawOrganizations = organizationsValue is List
        ? organizationsValue
        : organizationsValue is Map<String, dynamic>
            ? [organizationsValue]
            : const <dynamic>[];
    final membershipsValue = json['memberships'];
    final memberships = membershipsValue is List
        ? membershipsValue
        : membershipsValue is Map<String, dynamic>
            ? [membershipsValue]
            : const <dynamic>[];
    final organizationObjects = <Map<String, dynamic>>[
      ...rawOrganizations.whereType<Map<String, dynamic>>(),
    ];
    String? membershipRole;
    String? membershipPermissionRole;
    for (final membership in memberships.whereType<Map<String, dynamic>>()) {
      final organization = membership['organization'] is Map<String, dynamic> ? membership['organization'] as Map<String, dynamic> : const <String, dynamic>{};
      if (organization.isNotEmpty && !organizationObjects.any((item) => item['id'] == organization['id'])) {
        organizationObjects.add({
          ...organization,
          if (membership['organization_type'] != null) 'organization_type': membership['organization_type'],
          if (membership['organization_role'] != null) 'organization_role': membership['organization_role'],
        });
      }
      final permission = membership['role'] ?? membership['membership_role'];
      if (membershipPermissionRole == null && permission is String && permission.trim().isNotEmpty) {
        membershipPermissionRole = permission;
      }
      final candidate = membership['organization_type'] ??
          membership['organization_role'] ??
          organization['organization_type'] ??
          organization['organization_role'] ??
          organization['type'] ??
          membership['role'];
      if (candidate is String && candidate.isNotEmpty) {
        final normalized = candidate.trim().toLowerCase();
        if (_isCommercialRole(normalized)) {
          membershipRole = candidate;
          break;
        }
      }
    }
    if (membershipRole == null) {
      for (final organization in organizationObjects) {
        final nested = organization['organization'] is Map<String, dynamic> ? organization['organization'] as Map<String, dynamic> : const <String, dynamic>{};
        final permission = organization['role'] ?? organization['membership_role'];
        if (membershipPermissionRole == null && permission is String && permission.trim().isNotEmpty) {
          membershipPermissionRole = permission;
        }
        final candidate = organization['organization_type'] ??
            organization['organization_role'] ??
            nested['organization_type'] ??
            nested['organization_role'] ??
            nested['type'] ??
            organization['type'] ??
            organization['role'];
        if (candidate is String && candidate.isNotEmpty) {
          final normalized = candidate.trim().toLowerCase();
          if (_isCommercialRole(normalized)) {
            membershipRole = candidate;
            break;
          }
        }
      }
    }
    if (membershipPermissionRole == null) {
      for (final organization in organizationObjects) {
        final permission = organization['role'] ?? organization['membership_role'];
        if (permission is String && permission.trim().isNotEmpty) {
          membershipPermissionRole = permission;
          break;
        }
      }
    }
    return CurrentUser(
      id: (json['id'] as num?)?.toInt() ?? 0,
      phone: json['phone'] as String? ?? '',
      firstName: json['first_name'] as String?,
      lastName: json['last_name'] as String?,
      email: json['email'] as String?,
      pendingEmail: json['pending_email'] as String?,
      emailVerified: json['email_verified'] == true,
      emailStatus: json['email_status'] as String? ?? (json['email_verified'] == true && json['email'] != null ? 'verified' : json['pending_email'] != null ? 'pending' : json['email'] != null ? 'unverified' : 'missing'),
      avatarData: json['avatar_data'] as String?,
      address: json['address'] is Map ? Map<String, dynamic>.from(json['address'] as Map) : const {},
      preferences: json['preferences'] is Map ? Map<String, dynamic>.from(json['preferences'] as Map) : const {},
      dateJoined: DateTime.tryParse('${json['date_joined'] ?? ''}'),
      lastLogin: DateTime.tryParse('${json['last_login'] ?? ''}'),
      isSuperuser: json['is_superuser'] == true,
      role: json['role'] as String? ?? json['user_type'] as String? ?? json['account_type'] as String? ?? membershipPermissionRole ?? json['organization_type'] as String?,
      organizationRole: membershipRole,
      organizations: organizationObjects.map(OrganizationSummary.fromJson).toList(growable: false),
    );
  }
}

bool _isCommercialRole(String value) => value.contains('manufacturer') ||
    value.contains('dealer') ||
    value.contains('retail') ||
    value.contains('buyer') ||
    value.contains('производ') ||
    value.contains('дилер') ||
    value.contains('рознич') ||
    value.contains('покуп');
