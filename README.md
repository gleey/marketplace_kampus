# Marketplace Kampus

Aplikasi Marketplace khusus mahasiswa untuk jual beli barang bekas di lingkungan kampus. Dibangun menggunakan Flutter dan terintegrasi dengan Firebase.

## Fitur Utama

*   **Autentikasi Mahasiswa**: Login dan Daftar akun menggunakan email mahasiswa.
*   **Posting Barang**: Unggah barang bekas dengan fitur kompresi gambar otomatis (Base64) untuk efisiensi penyimpanan.
*   **Eksplorasi Barang**: Cari barang berdasarkan judul dan filter berdasarkan kategori (Elektronik, Buku, Pakaian, dll).
*   **Sistem Chat Real-time**: Fitur chat langsung antara pembeli dan penjual menggunakan Firebase Realtime Database.
*   **Status Pesan**: Indikator pesan telah dibaca (Read Receipts).

## Teknologi yang Digunakan

*   **Frontend**: Flutter (Dart)
*   **Backend & Database**: 
    *   Cloud Firestore (Data Barang)
    *   Firebase Realtime Database (Sistem Chat)
    *   Firebase Authentication (Manajemen User)
*   **Image Processing**: `image` & `image_picker` package.

## Konfigurasi Firebase (Penting!)

⚠️ **File Sensitif - Jangan di-commit ke repository:**
- `lib/firebase_options.dart` - Firebase configuration
- `firebase.json` - Firebase project settings
- `android/app/google-services.json` - Google Services (Android)
- `ios/Runner/GoogleService-Info.plist` - Google Services (iOS)

File-file ini sudah ditambahkan ke `.gitignore` untuk keamanan. Setiap developer harus mengkonfigurasi Firebase sendiri.

## Cara Menjalankan Proyek

1.  **Clone repositori ini**:
    ```bash
    git clone <url-repository-anda>
    ```
2.  **Masuk ke direktori proyek**:
    ```bash
    cd marketplace_fix
    ```
3.  **Instal dependensi**:
    ```bash
    flutter pub get
    ```
4.  **Konfigurasi Firebase**:
    Jalankan perintah berikut dan pilih proyek Firebase Anda:
    ```bash
    flutterfire configure
    ```
    Ini akan generate file `lib/firebase_options.dart` dan file konfigurasi platform secara otomatis.
5.  **Jalankan aplikasi**:
    ```bash
    flutter run
    ```