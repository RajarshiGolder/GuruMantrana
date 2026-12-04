import '../data/live_query_cache.dart';

/// Holds the identity and tenant (university) of the signed-in user.
///
/// Every university-level read and write goes through [requireUniversityId],
/// so data from one university is never mixed with another's.
class AppSession {
  static final AppSession _instance = AppSession._internal();
  factory AppSession() => _instance;
  AppSession._internal();

  /// Tenant used by the built-in demo logins until real authentication lands.
  static const String demoUniversityId = 'demo-university';

  static const String masterAdminRole = 'Master Admin';

  /// `universityId` value for platform-wide records (e.g. Master Admin
  /// notifications) that belong to no single university.
  static const String platformScopeId = 'platform';

  String? _userId;
  String? _role;
  String? _universityId;
  String? _fullName;
  String? _departmentId;
  String? _departmentName;
  String? _studentDocId;

  /// For student accounts: the ID of their record in `students`.
  String? get studentDocId => _studentDocId;

  /// The department the user belongs to (record ID and display name), used
  /// to limit department-scoped roles such as Department Coordinator.
  String? get departmentId => _departmentId;
  String? get departmentName => _departmentName;

  String? get userId => _userId;
  String? get role => _role;
  String? get universityId => _universityId;
  String get fullName => _fullName ?? 'User';

  /// The university's name, read at sign-in (null for the Master Admin).
  String? universityName;

  bool get isSignedIn => _role != null;

  /// Master Admin works across all universities and has no tenant.
  bool get isPlatformLevel => _role == masterAdminRole;

  void start({
    required String role,
    String? userId,
    String? universityId,
    String? fullName,
    String? departmentId,
    String? departmentName,
    String? studentDocId,
  }) {
    if (role != masterAdminRole && (universityId == null || universityId.isEmpty)) {
      throw StateError('A $role account must belong to a university.');
    }
    // A new session starts with no shared queries from a previous user.
    LiveQueryCache().clear();
    _role = role;
    _userId = userId;
    _universityId = role == masterAdminRole ? null : universityId;
    _fullName = fullName;
    _departmentId = departmentId;
    _departmentName = departmentName;
    _studentDocId = studentDocId;
  }

  void clear() {
    // Close every shared live query: the next user must not see this
    // user's data, and closed queries stop costing reads.
    LiveQueryCache().clear();
    _userId = null;
    _role = null;
    _universityId = null;
    universityName = null;
    _fullName = null;
    _departmentId = null;
    _departmentName = null;
    _studentDocId = null;
  }

  /// The current user's university. Throws if there is none, so a query can
  /// never silently run without a tenant filter.
  String get requireUniversityId {
    final id = _universityId;
    if (id == null || id.isEmpty) {
      throw StateError('No university in the current session.');
    }
    return id;
  }
}
