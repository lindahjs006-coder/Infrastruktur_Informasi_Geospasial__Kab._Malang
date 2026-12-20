# Verifikasi penataan paket

Pemeriksaan dilakukan pada salinan file yang tersedia; bukan pengujian live server.

| Tabel hasil ekspor arsip | Jumlah fitur | EPSG | Kosong | Tidak valid |
|---|---:|---:|---:|---:|
| kecamatan | 33 | 32749 | 0 | 0 |
| permukiman | 4286 | 32749 | 0 | 0 |
| lahan_produktif | 3907 | 32749 | 0 | 0 |
| zona_bahaya | 17425 | 32749 | 0 | 0 |

- Seluruh GeoPackage lulus SQLite integrity_check.
- XML konfigurasi dan SLD berhasil dibaca sebagai XML.
- Backup dump memiliki header PGDMP; 112 entri TOC terbaca; data tabel dan DDL diekstrak dari arsip tersebut.
- Script Python lulus pemeriksaan sintaks dan kedua script evaluasi dijalankan ulang.
- Koneksi langsung PostgreSQL, aplikasi R Shiny, dan layanan GeoServer belum dijalankan ulang pada lingkungan ini.
