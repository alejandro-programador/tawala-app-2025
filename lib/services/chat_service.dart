import 'package:firebase_database/firebase_database.dart';

/// Gestión de chats 1:1 en Realtime Database con índice por usuario.
class ChatService {
  ChatService._();

  static final DatabaseReference _db = FirebaseDatabase.instance.ref();

  static DatabaseReference get messagesRef => _db.child('messages');

  static DatabaseReference userChatsRef(String userId) =>
      _db.child('userChats').child(userId);

  /// ID determinista para un chat entre dos usuarios.
  static String chatIdFor(String uid1, String uid2) {
    final sorted = [uid1, uid2]..sort();
    return '${sorted[0]}-${sorted[1]}';
  }

  static DatabaseReference chatRef(String chatId) => messagesRef.child(chatId);

  static Future<bool> isParticipant(String chatId, String userId) async {
    try {
      final snapshot =
          await chatRef(chatId).child('users').child(userId).get();
      return snapshot.exists && snapshot.value == true;
    } catch (_) {
      return false;
    }
  }

  /// Crea el chat si no existe y actualiza el índice de ambos participantes.
  static Future<void> ensureChat({
    required String currentUserId,
    required String otherUserId,
  }) async {
    if (currentUserId == otherUserId) {
      throw ArgumentError('No puedes chatear contigo mismo');
    }

    final chatId = chatIdFor(currentUserId, otherUserId);
    final ref = chatRef(chatId);

    final lastMessage = {
      'text': '',
      'timestamp': ServerValue.timestamp,
      'senderId': currentUserId,
    };

    final hasSelf = await isParticipant(chatId, currentUserId);
    final hasOther = await isParticipant(chatId, otherUserId);
    final isNewChat = !hasSelf && !hasOther;

    if (!hasSelf) {
      await ref.child('users').child(currentUserId).set(true);
    }
    if (!hasOther) {
      await ref.child('users').child(otherUserId).set(true);
    }

    if (isNewChat) {
      await ref.child('lastMessage').set(lastMessage);
      await ref.child('createdAt').set(ServerValue.timestamp);
    } else {
      try {
        final lastMsgSnap = await ref.child('lastMessage').get();
        if (!lastMsgSnap.exists) {
          await ref.child('lastMessage').set(lastMessage);
        }
      } catch (_) {
        await ref.child('lastMessage').set(lastMessage);
      }
    }

    await _upsertUserChatIndex(
      chatId: chatId,
      userId: currentUserId,
      otherUserId: otherUserId,
      lastMessage: lastMessage,
    );
    await _upsertUserChatIndex(
      chatId: chatId,
      userId: otherUserId,
      otherUserId: currentUserId,
      lastMessage: lastMessage,
    );
  }

  static Future<void> updateLastMessage({
    required String chatId,
    required String currentUserId,
    required String otherUserId,
    required Map<String, dynamic> lastMessage,
  }) async {
    if (!await isParticipant(chatId, currentUserId)) {
      throw StateError('No tienes acceso a esta conversación');
    }

    await chatRef(chatId).child('lastMessage').set(lastMessage);

    await _upsertUserChatIndex(
      chatId: chatId,
      userId: currentUserId,
      otherUserId: otherUserId,
      lastMessage: lastMessage,
    );
    await _upsertUserChatIndex(
      chatId: chatId,
      userId: otherUserId,
      otherUserId: currentUserId,
      lastMessage: lastMessage,
    );
  }

  static Future<void> setUserGroup({
    required String chatId,
    required String userId,
    required String? group,
  }) async {
    if (!await isParticipant(chatId, userId)) {
      throw StateError('No tienes acceso a esta conversación');
    }

    await chatRef(chatId).child('userGroups').child(userId).set(group);

    final indexRef = userChatsRef(userId).child(chatId);
    if (group == null) {
      await indexRef.child('group').remove();
    } else {
      await indexRef.update({'group': group});
    }
  }

  static Future<void> _upsertUserChatIndex({
    required String chatId,
    required String userId,
    required String otherUserId,
    required Map<String, dynamic> lastMessage,
  }) async {
    await userChatsRef(userId).child(chatId).set({
      'otherUserId': otherUserId,
      'lastMessage': lastMessage,
      'updatedAt': ServerValue.timestamp,
    });
  }
}
