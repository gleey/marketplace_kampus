import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import '../../models/item_model.dart';
import '../../services/auth_service.dart'; // TAMBAHKAN IMPORT INI

class PostItemScreen extends StatefulWidget {
  const PostItemScreen({super.key});

  @override
  State<PostItemScreen> createState() => _PostItemScreenState();
}

class _PostItemScreenState extends State<PostItemScreen> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _priceController = TextEditingController();
  final _authService = AuthService(); // TAMBAHKAN INI
  String _category = 'Elektronik';
  File? _imageFile;
  bool _loading = false;

  final List<String> categories = [
    'Elektronik',
    'Buku',
    'Pakaian',
    'Peralatan',
    'Lainnya',
  ];

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
      );
      
      if (picked == null) return;

      print('=== MULAI KOMPRESI ===');
      
      // Load image original
      final bytes = await picked.readAsBytes();
      print('1. Original size: ${bytes.length} bytes (${(bytes.length / 1024).toStringAsFixed(2)} KB)');
      
      // Decode image
      final image = img.decodeImage(bytes);
      if (image == null) {
        print('ERROR: Gagal decode image!');
        return;
      }
      
      print('2. Image dimensions: ${image.width}x${image.height}');
      
      // Resize ke maksimal 400x400 (lebih kecil lagi)
      final resized = img.copyResize(
        image,
        width: image.width > image.height ? 400 : null,
        height: image.height > image.width ? 400 : null,
      );
      print('3. Resized dimensions: ${resized.width}x${resized.height}');
      
      // Compress dengan quality 40 (sangat agresif untuk pastikan < 700KB)
      final compressed = img.encodeJpg(resized, quality: 40);
      print('4. Compressed size: ${compressed.length} bytes (${(compressed.length / 1024).toStringAsFixed(2)} KB)');
      
      // Validasi ukuran
      if (compressed.length > 700000) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Gagal kompresi! Ukuran masih ${(compressed.length / 1024).toStringAsFixed(0)} KB.\n'
                'Silakan pilih gambar yang lebih kecil.'
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }
      
      // Save ke temporary file
      final tempDir = await Directory.systemTemp.createTemp();
      final tempFile = File('${tempDir.path}/compressed_image.jpg');
      await tempFile.writeAsBytes(compressed);
      
      print('5. File saved: ${tempFile.path}');
      print('=== KOMPRESI BERHASIL ===');
      
      setState(() {
        _imageFile = tempFile;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Gambar berhasil dikompres: ${(bytes.length / 1024).toStringAsFixed(0)} KB → ${(compressed.length / 1024).toStringAsFixed(0)} KB'
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e, stackTrace) {
      print('ERROR saat kompresi: $e');
      print('StackTrace: $stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _postItem() async {
    // VALIDASI USER LOGIN
    final currentUser = _authService.currentUser;
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Anda harus login terlebih dahulu!')),
      );
      return;
    }

    if (_imageFile == null ||
        _titleController.text.isEmpty ||
        _descController.text.isEmpty ||
        _priceController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lengkapi semua data dan pilih gambar!')),
      );
      return;
    }

    setState(() => _loading = true);

    try {
      final id = const Uuid().v4();
      
      // Convert gambar ke Base64
      final bytes = await _imageFile!.readAsBytes();
      
      // Validasi ukuran file (max 700KB untuk Base64 agar < 1MB)
      if (bytes.length > 700000) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Gambar terlalu besar (${(bytes.length / 1024).toStringAsFixed(0)} KB).\n'
                'Maksimal 700 KB. Silakan pilih gambar yang lebih kecil atau ambil foto baru.'
              ),
              duration: const Duration(seconds: 5),
            ),
          );
        }
        setState(() => _loading = false);
        return;
      }
      
      final base64Image = base64Encode(bytes);
      
      // Simpan dengan prefix data URI untuk kemudahan display
      final imageBase64 = 'data:image/jpeg;base64,$base64Image';
      
      print('Image size: ${bytes.length} bytes (${(bytes.length / 1024).toStringAsFixed(1)} KB)');
      print('Base64 length: ${base64Image.length} characters');
      print('Owner ID: ${currentUser.uid}'); // DEBUG

      final item = ItemModel(
        id: id,
        title: _titleController.text,
        description: _descController.text,
        imageUrl: imageBase64,
        price: double.tryParse(_priceController.text) ?? 0,
        category: _category,
        ownerId: currentUser.uid, // GUNAKAN UID DARI USER YANG LOGIN
      );

      await FirebaseFirestore.instance
          .collection('items')
          .doc(id)
          .set(item.toMap());

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Barang berhasil diposting!')),
        );
        Navigator.pop(context);
      }
    } on FirebaseException catch (e) {
      print('FirebaseException: ${e.code} - ${e.message}');
      
      String errorMsg = 'Error: ${e.message}';
      if (e.code == 'invalid-argument' && e.message!.contains('longer than')) {
        errorMsg = 'Gambar terlalu besar untuk disimpan.\n'
                   'Gunakan gambar yang lebih kecil (< 500KB).';
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMsg),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      print('General error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Posting Barang Bekas')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                height: 150,
                width: double.infinity,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(8),
                  image: _imageFile != null
                      ? DecorationImage(
                          image: FileImage(_imageFile!),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: _imageFile == null
                    ? const Center(child: Text('Pilih Gambar'))
                    : null,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Nama Barang'),
            ),
            TextField(
              controller: _descController,
              decoration: const InputDecoration(labelText: 'Deskripsi'),
              maxLines: 3,
            ),
            TextField(
              controller: _priceController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Harga'),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _category,
              items: categories
                  .map((cat) => DropdownMenuItem(
                        value: cat,
                        child: Text(cat),
                      ))
                  .toList(),
              onChanged: (val) => setState(() => _category = val!),
              decoration: const InputDecoration(labelText: 'Kategori'),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _loading ? null : _postItem,
              icon: const Icon(Icons.cloud_upload),
              label: _loading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Posting Barang'),
            ),
          ],
        ),
      ),
    );
  }
}