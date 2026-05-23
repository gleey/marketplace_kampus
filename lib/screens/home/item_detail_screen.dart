import 'dart:convert';
import 'package:flutter/material.dart';
import '../../models/item_model.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';
import '../chat/chat_screen.dart';

class ItemDetailScreen extends StatelessWidget {
  final ItemModel item;
  const ItemDetailScreen({super.key, required this.item});

  Future<void> _openChat(BuildContext context) async {
    final authService = AuthService();
    final chatService = ChatService();
    final currentUser = authService.currentUser;

    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan login terlebih dahulu untuk chat dengan penjual'),
        ),
      );
      return;
    }

    // Cek apakah user mencoba chat dengan dirinya sendiri
    if (currentUser.uid == item.ownerId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Anda tidak bisa chat dengan diri sendiri'),
        ),
      );
      return;
    }

    // Show loading dengan BuildContext yang di-capture
    if (!context.mounted) return;
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    try {
      print('DEBUG: Mulai membuat chat room...');
      print('DEBUG: buyerId: ${currentUser.uid}');
      print('DEBUG: sellerId: ${item.ownerId}');
      print('DEBUG: itemId: ${item.id}');
      
      // Buat atau dapatkan chat room dengan timeout
      final chatRoomId = await chatService.createOrGetChatRoom(
        buyerId: currentUser.uid,
        sellerId: item.ownerId,
        itemId: item.id,
        itemTitle: item.title,
      ).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw Exception('Timeout: Koneksi ke database terlalu lama');
        },
      );

      print('DEBUG: Chat room berhasil dibuat: $chatRoomId');

      // Close loading
      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog

        // Navigate ke chat screen
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChatScreen(
              chatRoomId: chatRoomId,
              otherUserId: item.ownerId,
              otherUserName: 'Penjual',
              itemTitle: item.title,
            ),
          ),
        );
      }
    } catch (e, stackTrace) {
      print('ERROR saat membuat chat room: $e');
      print('StackTrace: $stackTrace');
      
      // Close loading
      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal membuka chat: ${e.toString()}\n\nPastikan Firebase Realtime Database rules: {".read": true, ".write": true}'),
            duration: const Duration(seconds: 7),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(item.title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildImage(),
            const SizedBox(height: 16),
            Text(
              item.title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Rp ${item.price.toStringAsFixed(0)}',
              style: const TextStyle(fontSize: 18, color: Colors.blue),
            ),
            const SizedBox(height: 8),
            Chip(label: Text(item.category)),
            const SizedBox(height: 16),
            const Text(
              'Deskripsi:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(item.description),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _openChat(context),
                icon: const Icon(Icons.chat),
                label: const Text('Chat Penjual'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImage() {
    try {
      // Cek apakah imageUrl adalah Base64
      if (item.imageUrl.startsWith('data:image')) {
        // Extract base64 dari data URI
        final base64String = item.imageUrl.split(',')[1];
        final bytes = base64Decode(base64String);
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.memory(
            bytes,
            width: double.infinity,
            height: 250,
            fit: BoxFit.cover,
          ),
        );
      } else if (item.imageUrl.startsWith('http')) {
        // Jika masih URL (untuk backward compatibility)
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.network(
            item.imageUrl,
            width: double.infinity,
            height: 250,
            fit: BoxFit.cover,
          ),
        );
      } else {
        // Default placeholder
        return Container(
          width: double.infinity,
          height: 250,
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.image, size: 64),
        );
      }
    } catch (e) {
      print('Error loading image: $e');
      return Container(
        width: double.infinity,
        height: 250,
        decoration: BoxDecoration(
          color: Colors.grey[300],
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.broken_image, size: 64),
      );
    }
  }
}