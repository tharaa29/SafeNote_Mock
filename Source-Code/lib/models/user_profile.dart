/// Local user profile information for SafeNote.
class UserProfile {
  const UserProfile({
    required this.fullName,
    required this.username,
    required this.email,
    this.phone = '',
  });

  final String fullName;
  final String username;
  final String email;
  final String phone;

  String get displayName {
    final trimmed = fullName.trim();
    return trimmed.isNotEmpty ? trimmed : email;
  }

  String get firstName {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return '';
    return trimmed.split(RegExp(r'\s+')).first;
  }
}
