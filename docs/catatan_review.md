# Catatan reproduksibilitas

- Backup database asli dibuat dengan PostgreSQL 18.1; gunakan PostgreSQL/pg_restore versi kompatibel dan PostGIS terpasang.
- QA kelompok melaporkan 32 pemeriksaan database OK setelah restore. Ini adalah berkas bukti historis, bukan hasil uji PostgreSQL baru pada saat penataan repositori.
- Kode antarmuka aplikasi utama dipertahankan; klien WMS hanya disesuaikan agar URL GeoServer bisa dibaca dari variabel lingkungan.
- DDL di create_tables.sql diambil dari TOC backup, untuk referensi skema. Restorasi resmi tetap menggunakan backup.dump.
- Fungsi asli fn_lahan_terpapar membatasi objek yang berpotongan dengan kecamatan, tetapi operasi union/intersection tidak memotong seluruh hasil lagi oleh batas kecamatan. Jadi klaim pada tab Lahan Terpapar perlu diperiksa sebelum menggunakan angka sebagai luas administratif eksak. Logika asli tidak diubah tanpa validasi kelompok.
- Katalog metadata mencatat kontak placeholder; isi hanya kontak institusional yang memang disetujui sebelum publikasi. Jangan mempublikasikan password, data pribadi, atau file sumber yang lisensinya belum mengizinkan distribusi.
- Basemap Google berasal dari implementasi akademik asli. Gunakan sesuai ketentuan penyedia atau pilih OpenStreetMap. Tidak ada kunci API dalam skrip.
- Restore PostgreSQL, startup R Shiny, dan respons HTTP GeoServer belum diuji live pada lingkungan penyusunan ZIP. Jalankan langkah pada README dan panduan layanan untuk memverifikasinya kembali.
