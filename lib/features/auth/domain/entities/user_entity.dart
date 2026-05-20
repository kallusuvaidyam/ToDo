import 'package:equatable/equatable.dart';

class UserEntity extends Equatable {
  final String id;
  final String? email;
  final String? displayName;
  final String? photoUrl;
  final bool isGuest;
  final bool isAnonymous;
  final DateTime createdAt;

  const UserEntity({
    required this.id,
    this.email,
    this.displayName,
    this.photoUrl,
    this.isGuest = false,
    this.isAnonymous = false,
    required this.createdAt,
  });

  String get initials {
    if (displayName != null && displayName!.trim().isNotEmpty) {
      final parts = displayName!.trim().split(' ');
      if (parts.length >= 2) {
        return (parts.first[0] + parts.last[0]).toUpperCase();
      }
      return parts.first.substring(0, 1).toUpperCase();
    }
    if (email != null && email!.isNotEmpty) {
      return email![0].toUpperCase();
    }
    return 'U';
  }

  UserEntity copyWith({
    String? displayName,
    String? photoUrl,
  }) {
    return UserEntity(
      id: id,
      email: email,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      isGuest: isGuest,
      isAnonymous: isAnonymous,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props =>
      [id, email, displayName, photoUrl, isGuest, isAnonymous, createdAt];
}
