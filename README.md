# Pendekin – URL Shortener

Pendekin merupakan aplikasi pemendek URL yang memungkinkan pengguna mengubah tautan panjang menjadi tautan singkat yang lebih mudah dibagikan. Aplikasi ini dikembangkan menggunakan Laravel dengan dukungan MySQL dan Redis serta proses deployment berbasis Docker dan Jenkins.

## Fitur Utama

- **Membuat Short URL:** Mengubah URL panjang menjadi tautan singkat dengan kode acak 6 karakter.
- **Custom Alias:** Pengguna dapat menentukan alias sendiri.
- **URL Redirect:** Mengarahkan pengguna ke URL tujuan melalui kode pendek.
- **Link Management:** Menampilkan daftar tautan yang telah dibuat.
- **Click Statistics:** Mencatat dan menampilkan statistik klik berdasarkan hari.
- **Disable Link:** Menonaktifkan tautan yang sudah tidak digunakan.

## Aturan Bisnis

1. Custom alias harus unik dan hanya boleh menggunakan huruf, angka, serta tanda hubung (`-`).
2. URL tujuan harus menggunakan protokol HTTP atau HTTPS.
3. Tautan yang sudah tidak aktif atau kedaluwarsa akan mengembalikan HTTP 410 (Gone).
4. Kode pendek yang dibuat secara otomatis menggunakan 6 karakter.

## Teknologi yang Digunakan

| Teknologi | Fungsi |
|---|---|
| Laravel | Framework aplikasi backend |
| PHP | Bahasa pemrograman |
| MySQL 8 | Penyimpanan data aplikasi |
| Redis 7 | Cache kode pendek dan URL tujuan |
| Docker | Menjalankan aplikasi dalam container |
| Docker Compose | Mengelola layanan aplikasi |
| Jenkins | Otomatisasi CI/CD |
| Docker Hub | Penyimpanan image Docker |

## Arsitektur Layanan

Aplikasi Pendekin menggunakan tiga layanan utama:

- **App:** Menjalankan aplikasi Laravel pada port 8000.
- **MySQL:** Menyimpan data aplikasi pada port 3307 di host.
- **Redis:** Menyediakan layanan cache internal pada port 6379.

Ketiga layanan terhubung melalui jaringan internal Docker bernama `pendekin-net`. Data MySQL dan Redis disimpan menggunakan Docker volume agar tetap tersedia ketika container dibuat ulang.

## Cara Menjalankan Aplikasi

### 1. Clone Repository

```bash
git clone https://github.com/Farrelaudric/Kelompok11_Pendekin_TugasDevOps.git
cd Kelompok11_Pendekin_TugasDevOps
```

### 2. Jalankan Docker Compose

Pastikan Docker Desktop sudah berjalan, kemudian jalankan:

```bash
docker compose -f compose.yaml up -d --build
```

### 3. Periksa Container

```bash
docker compose -f compose.yaml ps
```

### 4. Akses Aplikasi

Buka alamat berikut melalui browser:

- Aplikasi: http://localhost:8000
- Health Check: http://localhost:8000/health

## Pengujian

Pengujian aplikasi dilakukan menggunakan automated test Laravel:

```bash
php artisan test
```

Health check dapat diperiksa menggunakan:

```bash
curl http://localhost:8000/health
```

Endpoint health check digunakan untuk memeriksa status aplikasi dan koneksi database.

## CI/CD Pipeline

Proses CI/CD Pendekin menggunakan Jenkins untuk mengotomatisasi tahapan pengembangan dan deployment aplikasi.

Tahapan pipeline meliputi:

1. **Checkout:** Mengambil source code dari GitHub.
2. **Test:** Menjalankan automated test.
3. **Build Image:** Membuat Docker image aplikasi.
4. **Push Image:** Mengirim image ke Docker Hub.
5. **Deploy:** Menjalankan aplikasi menggunakan Docker Compose.
6. **Smoke Test:** Memastikan aplikasi dapat diakses dan proses redirect berjalan sesuai harapan.

## Repository

- GitHub: https://github.com/Farrelaudric/Kelompok11_Pendekin_TugasDevOps
- Docker Hub: revanphs710

## Catatan

Konfigurasi kredensial pada `compose.yaml` ditujukan untuk kebutuhan pengembangan dan pengujian lokal. Untuk penggunaan produksi, kredensial dan konfigurasi sensitif perlu dikelola melalui environment variable atau secret management.

---

Dikembangkan sebagai bagian dari tugas mata kuliah DevOps.
