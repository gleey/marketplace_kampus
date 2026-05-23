import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/item_model.dart';
import '../screens/home/item_detail_screen.dart';

class ItemCard extends StatelessWidget {
  final ItemModel item;
  const ItemCard({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(8),
      elevation: 3,
      child: ListTile(
        leading: _buildImage(),
        title: Text(item.title),
        subtitle: Text('Rp ${item.price.toStringAsFixed(0)}'),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ItemDetailScreen(item: item),
            ),
          );
        },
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
        return Image.memory(
          bytes,
          width: 60,
          height: 60,
          fit: BoxFit.cover,
        );
      } else if (item.imageUrl.startsWith('http')) {
        // Jika masih URL (untuk backward compatibility)
        return Image.network(
          item.imageUrl,
          width: 60,
          height: 60,
          fit: BoxFit.cover,
        );
      } else {
        // Default placeholder
        return Container(
          width: 60,
          height: 60,
          color: Colors.grey[300],
          child: const Icon(Icons.image),
        );
      }
    } catch (e) {
      print('Error loading image: $e');
      return Container(
        width: 60,
        height: 60,
        color: Colors.grey[300],
        child: const Icon(Icons.broken_image),
      );
    }
  }
}
