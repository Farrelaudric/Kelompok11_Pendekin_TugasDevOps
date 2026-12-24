# Pendekin — Aplikasi URL Shortener (Tugas Besar DevOps)

**Pendekin** adalah aplikasi pemendek tautan (*URL Shortener*) berbasis **Laravel 11** yang dikemas menggunakan arsitektur *multi-container* **Docker** (Aplikasi PHP/Laravel, MySQL 8.0, dan Redis 7 Alpine) serta terintegrasi dengan *pipeline* CI/CD **Jenkins** dan **Docker Hub**.

---

## Anggota Kelompok 11

* **Farrel Audric Pranaja Prasya** — Kontainerisasi Docker, Docker Hub Registry, & Manajemen Repositori
* **Bernard** — Dokumentasi Proyek, Panduan Instalasi, & Dokumentasi Konfigurasi Environment
* **[Nama Anggota 3]** — Konfigurasi CI/CD Jenkins & Webhook Integration
* **[Nama Anggota 4]** — Pengembangan Fitur & Pengujian Aplikasi

---

## Arsitektur Layanan (Docker Compose)

* **`pendekin-app`**: Container utama aplikasi Laravel 11 (berjalan pada port `8000`).
* **`pendekin-db`**: Container basis data relasional MySQL 8.0 (port internal `3306`, port eksternal `3307`).
* **`pendekin-redis`**: Container *in-memory cache* menggunakan Redis 7 Alpine (menggunakan database cache `1` dengan prefix `pendekin-cache-`).

---

## Langkah Menjalankan Proyek dengan Docker Compose

1. **Clone repositori ini ke lokal:**
   ```bash
   git clone [https://github.com/Farrelaudric/Kelompok11_Pendekin_TugasDevOps.git](https://github.com/Farrelaudric/Kelompok11_Pendekin_TugasDevOps.git)
   cd Kelompok11_Pendekin_TugasDevOps

<!-- Trigger CI/CD Jenkins -->
