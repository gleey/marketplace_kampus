import 'package:firebase_database/firebase_database.dart';
import 'package:uuid/uuid.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import '../models/chat_model.dart';

class ChatService {
  final DatabaseReference _database = FirebaseDatabase.instance.ref();

  // Generate chat room ID yang aman untuk Firebase path
  String generateChatRoomId(String buyerId, String sellerId, String itemId) {
    // Gabungkan dan sort agar konsisten
    final List<String> ids = [buyerId, sellerId, itemId];
    ids.sort();
    
    // Gabungkan dengan underscore
    final combined = ids.join('_');
    
    // GUNAKAN HASH untuk memastikan 100% aman
    // Hash akan menghasilkan string hexadecimal yang pasti aman untuk Firebase
    final bytes = utf8.encode(combined);
    final hash = sha256.convert(bytes);
    final chatRoomId = hash.toString();
    
    print('DEBUG: Combined IDs: $combined');
    print('DEBUG: Hash result: $chatRoomId');
    
    return chatRoomId;
  }

  // Buat atau dapatkan chat room
  Future<String> createOrGetChatRoom({
    required String buyerId,
    required String sellerId,
    required String itemId,
    required String itemTitle,
  }) async {
    try {
      final chatRoomId = generateChatRoomId(buyerId, sellerId, itemId);
      print('DEBUG: Generated chatRoomId: $chatRoomId');
      print('DEBUG: BuyerId: $buyerId');
      print('DEBUG: SellerId: $sellerId');
      print('DEBUG: ItemId: $itemId');
      
      // Cek apakah chat room sudah ada
      print('DEBUG: Checking if chat room exists at path: chatRooms/$chatRoomId');
      final snapshot = await _database
          .child('chatRooms')
          .child(chatRoomId)
          .get()
          .timeout(const Duration(seconds: 10));
      
      print('DEBUG: Snapshot exists: ${snapshot.exists}');
      
      if (!snapshot.exists) {
        print('DEBUG: Creating new chat room...');
        // Buat chat room baru
        final chatRoom = ChatRoom(
          id: chatRoomId,
          buyerId: buyerId,
          sellerId: sellerId,
          itemId: itemId,
          itemTitle: itemTitle,
          lastMessage: '',
          lastMessageTime: DateTime.now().millisecondsSinceEpoch,
        );
        
        await _database
            .child('chatRooms')
            .child(chatRoomId)
            .set(chatRoom.toMap())
            .timeout(const Duration(seconds: 10));
        
        print('DEBUG: Chat room created successfully');
      } else {
        print('DEBUG: Chat room already exists');
      }
      
      return chatRoomId;
    } catch (e, stackTrace) {
      print('ERROR di createOrGetChatRoom: $e');
      print('StackTrace: $stackTrace');
      rethrow;
    }
  }

  // Kirim pesan
  Future<void> sendMessage({
    required String chatRoomId,
    required String senderId,
    required String receiverId,
    required String message,
  }) async {
    try {
      print('DEBUG sendMessage: chatRoomId=$chatRoomId, sender=$senderId, receiver=$receiverId');
      
      final messageId = const Uuid().v4();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      
      final chatMessage = ChatMessage(
        id: messageId,
        senderId: senderId,
        receiverId: receiverId,
        message: message,
        timestamp: timestamp,
        isRead: false,
      );
      
      // Simpan pesan
      await _database
          .child('messages')
          .child(chatRoomId)
          .child(messageId)
          .set(chatMessage.toMap());
      
      print('DEBUG: Message saved successfully');
      
      // Update last message di chat room
      await _database.child('chatRooms').child(chatRoomId).update({
        'lastMessage': message,
        'lastMessageTime': timestamp,
      });
      
      print('DEBUG: Chat room updated with last message');
    } catch (e) {
      print('ERROR di sendMessage: $e');
      rethrow;
    }
  }

  // Stream pesan real-time
  Stream<List<ChatMessage>> getMessages(String chatRoomId) {
    return _database
        .child('messages')
        .child(chatRoomId)
        .orderByChild('timestamp')
        .onValue
        .map((event) {
      final List<ChatMessage> messages = [];
      
      if (event.snapshot.value != null) {
        final data = event.snapshot.value as Map<dynamic, dynamic>;
        data.forEach((key, value) {
          final messageData = Map<String, dynamic>.from(value as Map);
          messages.add(ChatMessage.fromMap(messageData));
        });
      }
      
      // Sort berdasarkan timestamp (terlama ke terbaru)
      messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
      
      return messages;
    });
  }

  // Dapatkan semua chat rooms untuk user tertentu
  Stream<List<ChatRoom>> getChatRooms(String userId) {
    print('DEBUG getChatRooms: Listening for userId=$userId');
    
    return _database.child('chatRooms').onValue.map((event) {
      final List<ChatRoom> chatRooms = [];
      
      print('DEBUG getChatRooms: Event received');
      
      if (event.snapshot.value != null) {
        final data = event.snapshot.value as Map<dynamic, dynamic>;
        print('DEBUG getChatRooms: Total rooms in database: ${data.length}');
        
        data.forEach((key, value) {
          final roomData = Map<String, dynamic>.from(value as Map);
          final chatRoom = ChatRoom.fromMap(roomData);
          
          print('DEBUG: Room $key - buyerId=${chatRoom.buyerId}, sellerId=${chatRoom.sellerId}');
          
          // Filter hanya chat room yang melibatkan user ini
          if (chatRoom.buyerId == userId || chatRoom.sellerId == userId) {
            print('DEBUG: ✓ Room $key matches user $userId');
            chatRooms.add(chatRoom);
          } else {
            print('DEBUG: ✗ Room $key does NOT match user $userId');
          }
        });
        
        print('DEBUG getChatRooms: Found ${chatRooms.length} rooms for user');
      } else {
        print('DEBUG getChatRooms: No chat rooms in database');
      }
      
      // Sort berdasarkan last message time (terbaru ke terlama)
      chatRooms.sort((a, b) => b.lastMessageTime.compareTo(a.lastMessageTime));
      
      return chatRooms;
    });
  }

  // Mark messages as read
  Future<void> markMessagesAsRead(String chatRoomId, String userId) async {
    try {
      final snapshot = await _database.child('messages').child(chatRoomId).get();
      
      if (snapshot.exists) {
        final data = snapshot.value as Map<dynamic, dynamic>;
        data.forEach((key, value) async {
          final messageData = Map<String, dynamic>.from(value as Map);
          if (messageData['receiverId'] == userId && messageData['isRead'] == false) {
            await _database
                .child('messages')
                .child(chatRoomId)
                .child(key)
                .update({'isRead': true});
          }
        });
      }
    } catch (e) {
      print('ERROR di markMessagesAsRead: $e');
      // Don't rethrow, this is not critical
    }
  }
}