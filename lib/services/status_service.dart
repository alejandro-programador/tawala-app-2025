import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:path/path.dart' as path;
import 'package:tawalaapp/services/chat_service.dart';
import 'package:uuid/uuid.dart';

class StatusEntry {
  final String id;
  final String userId;
  final String mediaUrl;
  final String type;
  final DateTime createdAt;
  final DateTime expiresAt;

  StatusEntry({
    required this.id,
    required this.userId,
    required this.mediaUrl,
    required this.type,
    required this.createdAt,
    required this.expiresAt,
  });

  factory StatusEntry.fromDoc(DocumentSnapshot doc) {
    final data = doc.data()! as Map<String, dynamic>;
    return StatusEntry(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      mediaUrl: data['mediaUrl'] as String? ?? data['imageUrl'] as String? ?? '',
      type: data['type'] as String? ?? 'image',
      createdAt: _toDate(data['createdAt']),
      expiresAt: _toDate(data['expiresAt']),
    );
  }

  static DateTime _toDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    return DateTime.now();
  }

  bool get isExpired => expiresAt.isBefore(DateTime.now());
}

class UserStatusGroup {
  final String userId;
  final String name;
  final String profileImageUrl;
  final List<StatusEntry> statuses;

  UserStatusGroup({
    required this.userId,
    required this.name,
    required this.profileImageUrl,
    required this.statuses,
  });

  StatusEntry get latest => statuses.first;
}

class StatusService {
  StatusService._();

  static const _collection = 'status';
  static const _maxVideoSeconds = 10;

  /// IDs de contactos con los que hay (o hubo) chat + el usuario actual.
  static Future<Set<String>> loadContactUserIds(String currentUserId) async {
    final ids = <String>{currentUserId};

    try {
      final snapshot = await ChatService.userChatsRef(currentUserId).get();
      if (!snapshot.exists || snapshot.value == null) return ids;

      final chats = Map<String, dynamic>.from(snapshot.value as Map);
      for (final chat in chats.values) {
        if (chat is Map) {
          final other = chat['otherUserId'];
          if (other is String && other.isNotEmpty) {
            ids.add(other);
          }
        }
      }
    } catch (_) {}

    return ids;
  }

  static Stream<List<StatusEntry>> activeStatusesStream() {
    return FirebaseFirestore.instance.collection(_collection).snapshots().map(
      (snapshot) {
        final now = DateTime.now();
        return snapshot.docs
            .map(StatusEntry.fromDoc)
            .where((s) => !s.expiresAt.isBefore(now) && s.mediaUrl.isNotEmpty)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      },
    );
  }

  static Future<void> deleteExpiredOwnedStatuses(String userId) async {
    try {
      final owned = await FirebaseFirestore.instance
          .collection(_collection)
          .where('userId', isEqualTo: userId)
          .get();

      for (final doc in owned.docs) {
        if (StatusEntry.fromDoc(doc).isExpired) {
          await _deleteStatusDocument(doc);
        }
      }
    } catch (_) {}
  }

  static Future<void> _deleteStatusDocument(DocumentSnapshot doc) async {
    final data = doc.data() as Map<String, dynamic>?;
    final mediaUrl = data?['mediaUrl'] as String? ?? data?['imageUrl'] as String?;

    try {
      if (mediaUrl != null && mediaUrl.isNotEmpty) {
        await FirebaseStorage.instance.refFromURL(mediaUrl).delete();
      }
    } catch (_) {}

    await doc.reference.delete();
  }

  static Future<Map<String, Map<String, dynamic>>> loadUserProfiles(
    Set<String> userIds,
  ) async {
    final profiles = <String, Map<String, dynamic>>{};
    await Future.wait(
      userIds.map((id) async {
        final doc =
            await FirebaseFirestore.instance.collection('users').doc(id).get();
        if (doc.exists && doc.data() != null) {
          profiles[id] = doc.data()!;
        }
      }),
    );
    return profiles;
  }

  static List<UserStatusGroup> buildGroups({
    required List<StatusEntry> statuses,
    required Set<String> allowedUserIds,
    required Map<String, Map<String, dynamic>> profiles,
    required String currentUserId,
  }) {
    final filtered =
        statuses.where((s) => allowedUserIds.contains(s.userId)).toList();

    final byUser = <String, List<StatusEntry>>{};
    for (final status in filtered) {
      byUser.putIfAbsent(status.userId, () => []).add(status);
    }

    final groups = <UserStatusGroup>[];
    byUser.forEach((userId, userStatuses) {
      userStatuses.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      final profile = profiles[userId];
      groups.add(
        UserStatusGroup(
          userId: userId,
          name: profile?['fullName'] as String? ??
              (userId == currentUserId ? 'Mi estado' : 'Usuario'),
          profileImageUrl: profile?['profileImageUrl'] as String? ?? '',
          statuses: userStatuses,
        ),
      );
    });

    groups.sort((a, b) {
      if (a.userId == currentUserId) return -1;
      if (b.userId == currentUserId) return 1;
      return b.latest.createdAt.compareTo(a.latest.createdAt);
    });

    return groups;
  }

  static Future<void> publishMedia({
    required File file,
    required String type,
    Duration? videoDuration,
  }) async {
    if (type == 'video' &&
        videoDuration != null &&
        videoDuration.inSeconds > _maxVideoSeconds) {
      throw Exception('El video debe durar menos de $_maxVideoSeconds segundos');
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('Usuario no autenticado');

    final fileName = '${const Uuid().v4()}${path.extension(file.path)}';
    final ref = FirebaseStorage.instance.ref().child('status').child(fileName);
    await ref.putFile(file);
    final mediaUrl = await ref.getDownloadURL();

    final expiresAt = DateTime.now().add(const Duration(hours: 24));

    await FirebaseFirestore.instance.collection(_collection).add({
      'userId': user.uid,
      'mediaUrl': mediaUrl,
      'imageUrl': mediaUrl,
      'type': type,
      'createdAt': FieldValue.serverTimestamp(),
      'expiresAt': Timestamp.fromDate(expiresAt),
    });
  }
}
