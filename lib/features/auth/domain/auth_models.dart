class AuthSession {
  const AuthSession({required this.accessToken, this.refreshToken});
  final String accessToken;
  final String? refreshToken;
}

class OrganizationSummary {
  const OrganizationSummary({required this.id, required this.name, this.kind, this.role});
  final int id;
  final String name;
  final String? kind;
  final String? role;

  factory OrganizationSummary.fromJson(Map<String, dynamic> json) => OrganizationSummary(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: json['name'] as String? ?? '',
        kind: json['type'] as String? ?? json['kind'] as String?,
        role: json['role'] as String? ?? json['organization_role'] as String?,
      );
}

class CurrentUser {
  const CurrentUser({required this.id, required this.phone, this.firstName, this.lastName, this.email, this.role, this.organizationRole, this.organizations = const []});
  final int id;
  final String phone;
  final String? firstName;
  final String? lastName;
  final String? email;
  final String? role;
  final String? organizationRole;
  final List<OrganizationSummary> organizations;

  String get displayName {
    final value = [firstName, lastName].whereType<String>().where((part) => part.isNotEmpty).join(' ');
    return value.isEmpty ? phone : value;
  }

  factory CurrentUser.fromJson(Map<String, dynamic> json) {
    final rawOrganizations = json['organizations'] as List<dynamic>? ?? const [];
    final memberships = json['memberships'] as List<dynamic>? ?? const [];
    String? membershipRole;
    for (final membership in memberships.whereType<Map<String, dynamic>>()) {
      final candidate = membership['role'] ?? membership['organization_type'] ?? membership['type'];
      if (candidate is String && candidate.isNotEmpty) {
        membershipRole = candidate;
        break;
      }
    }
    if (membershipRole == null) {
      for (final organization in rawOrganizations.whereType<Map<String, dynamic>>()) {
        final candidate = organization['role'] ?? organization['organization_type'] ?? organization['type'];
        if (candidate is String && candidate.isNotEmpty) {
          membershipRole = candidate;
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
      role: json['role'] as String? ?? json['user_type'] as String? ?? json['account_type'] as String? ?? json['organization_type'] as String? ?? membershipRole,
      organizationRole: membershipRole,
      organizations: rawOrganizations.whereType<Map<String, dynamic>>().map(OrganizationSummary.fromJson).toList(growable: false),
    );
  }
}
