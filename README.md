# Geoportal Kebencanaan Kabupaten Malang

**Tugas Besar Infrastruktur Informasi Geospasial (IIG) — Teknik Geomatika ITS**

Geoportal WebGIS untuk menampilkan keterpaparan permukiman dan lahan produktif terhadap tiga jenis bahaya di Kabupaten Malang: banjir, banjir bandang, dan tanah longsor. Sistem menggunakan **R Shiny**, Leaflet, PostgreSQL/PostGIS, serta GeoServer. Wilayah studi meliputi 33 kecamatan.

> Prototipe akademik yang dijalankan secara lokal. Indeks bahaya dan informasi keterpaparan bukan peta risiko resmi atau dasar keputusan kedaruratan.

## Arsitektur sistem

```mermaid
flowchart LR
  RAW[Data BIG / BNPB / BPS] --> DB[(PostgreSQL + PostGIS)]
  DB --> APP[R Shiny + Leaflet]
  DB --> GS[GeoServer]
  GS --> WMS[WMS - peta dan legenda]
  GS --> WFS[WFS - fitur dan atribut]
  WMS --> CLIENT[Klien R Shiny / QGIS]
  WFS --> CLIENT
  APP --> USER[Pengguna geoportal]
  CLIENT --> USER
```

- **WebGIS analisis spasial:** terhubung langsung ke PostGIS melalui modul koneksi dan query R.
- **Server layanan spasial:** GeoServer memublikasikan WMS dan WFS dari basis data yang sama.
- **Klien kedua:** R Shiny + Leaflet menguji WMS GetMap, GetLegendGraphic, WFS GetFeature, dan filter SQL View.
- **Keluaran analisis:** peta, tabel ringkasan, katalog metadata, CSV, dan GeoJSON.

## Wilayah dan dataset

Seluruh jumlah fitur pada tabel ini berasal dari backup database kelompok dan diperiksa ulang melalui ekspor arsip. Data spasial olahan menggunakan WGS 84 / UTM zone 49S (EPSG:32749), sedangkan peta web dan keluaran GeoJSON menggunakan koordinat geografis EPSG:4326.

| Dataset / tabel | Produsen data (metadata kelompok) | Geometri | Jumlah |
|---|---|---|---:|
| Batas administrasi / `kecamatan` | BIG | MultiPolygon | 33 |
| Permukiman / `permukiman` | BIG RBI 1:25.000 | Polygon | 4.286 |
| Lahan produktif / `lahan_produktif` | BIG RBI 1:25.000 | Polygon | 3.907 |
| Zona bahaya / `zona_bahaya` | BNPB InaRISK | Polygon | 17.425 |
| Penduduk / `penduduk_kecamatan` | BPS Kabupaten Malang | Nonspasial | 33 |
| Katalog / `dataset_metadata` | Dokumentasi proyek | Nonspasial | 6 |

DEMNAS juga tercatat dalam katalog, tetapi raster berukuran 158,4 MB disimpan terpisah pada folder Drive sumber dan tidak dibutuhkan untuk menjalankan dua aplikasi R pada repositori ini.

Lihat [metadata](data/metadata.csv), [sumber data](data/sumber_data.csv), dan [catatan data](data/README.md) untuk metode serta batasan penggunaan. Data sumber: [folder Drive kelompok](https://drive.google.com/drive/folders/1kVEK5wM4rvjNdtPAH3zcY3TYAav4GkPF).

## Struktur repositori

```text
WebgisKabupatenMalang/
├── app/
│   ├── app.R                         # Aplikasi analisis geoportal
│   ├── db.R                          # Koneksi dan query PostGIS
│   ├── wms_malang.R                  # Klien kedua WMS / WFS
│   └── GeoportalMalang.Rproj         # Proyek RStudio
├── data/
│   ├── raw/                          # Dataset sumber (GPKG, CSV, ZIP)
│   ├── processed/                    # Ekspor tabel asli (GPKG, CSV)
│   ├── metadata.csv                  # Katalog metadata dari database
│   ├── sumber_data.csv                # Daftar sumber dan file
│   └── README.md
├── database/
│   ├── backup.dump                   # Backup asli PostgreSQL 18.1
│   ├── create_tables.sql             # Definisi skema dari arsip
│   ├── archive_inventory.csv         # Daftar objek backup
│   ├── queries.sql                    # Contoh operasi spasial
│   ├── qa_check.sql                   # Pemeriksaan ulang kualitas data
│   └── hasil_qa_restore_final.txt     # Bukti QA kelompok
├── geoserver/
│   ├── styles/                       # Empat SLD asli
│   ├── config-backup/                 # XML konfigurasi tanpa password
│   ├── panduan_layanan.md             # Publikasi dan uji WMS/WFS/QGIS
│   └── start_geoserver.bat
├── scripts/
│   ├── export_processed.R             # Ekspor ulang dari PostGIS
│   ├── test_services.py               # Uji HTTP layanan lokal
│   ├── hitung_kesiapan.py
│   └── hitung_sus.py
├── evaluation/                       # CSV dan hasil hitung evaluasi
├── docs/                             # Catatan review dan panduan GitHub
├── .Renviron.example
├── .gitignore
├── install_packages.R
├── run_geoportal.R
├── run_wms.R
└── README.md
```

## Menjalankan dari awal

### 1. Persiapan

Instal R (disarankan versi 4.1 ke atas karena kode asli menggunakan native pipe), RStudio, PostgreSQL 18 atau versi kompatibel dengan arsip 18.1, ekstensi PostGIS, GeoServer, dan QGIS (untuk uji layanan). Python 3 diperlukan hanya untuk script evaluasi dan uji layanan.

Buka terminal atau RStudio dengan **root repository sebagai working directory**. Instal paket:

```r
source("install_packages.R")
```

Paket R: shiny, leaflet, sf, DBI, RPostgres. Pada OS tertentu, instalasi sf memerlukan GDAL, GEOS, dan PROJ.

### 2. Konfigurasi lokal

Salin `.Renviron.example` menjadi `.Renviron` di root. Di RStudio:

```r
file.copy(".Renviron.example", ".Renviron")
file.edit(".Renviron")
```

Sesuaikan PGHOST, PGPORT, PGDATABASE, PGUSER, PGPASSWORD, dan GEOSERVER_URL. Jangan gunakan nilai contoh password sebagai password sebenarnya; file .Renviron tidak boleh di-commit.

### 3. Restore database

Buka terminal dengan PostgreSQL client tools pada PATH. Buat database kosong (pastikan nama target belum berisi data yang dibutuhkan):

```bash
createdb -h localhost -p 5432 -U postgres geoportal_malang
pg_restore --no-owner --no-acl -h localhost -p 5432 -U postgres -d geoportal_malang database/backup.dump
```

PostGIS harus tersedia pada server agar ekstensi dalam arsip dapat dibuat. Gunakan akun yang berwenang membuat ekstensi dan event trigger jika restore membutuhkannya. Masukkan password saat diminta. Alternatif: pgAdmin → buat database baru → Restore → pilih file `database/backup.dump` (format Custom/Tar) → nonaktifkan pemulihan owner dan privileges bila diperlukan.

Skrip `database/create_tables.sql` adalah referensi DDL yang diambil dari arsip, **tidak perlu dijalankan** sebelum restore backup.

Pemeriksaan ulang:

```bash
psql -h localhost -p 5432 -U postgres -d geoportal_malang -f database/qa_check.sql
```

### 4. Jalankan WebGIS analisis

Dari root di RStudio:

```r
source("run_geoportal.R")
```

Buka [http://localhost:3838](http://localhost:3838). Bila menjalankan lewat terminal, gunakan `Rscript run_geoportal.R`.

| Tab | Fungsi |
|---|---|
| Peta | Peta tematik persentase keterpaparan per kecamatan dan detail tutupan lahan/zona bahaya |
| Klik Peta | Informasi titik dan poligon lahan dalam radius 250–3.000 m |
| Lahan Terpapar | Analisis spasial terhadap jenis dan kelas bahaya yang dipilih |
| Tabel Ringkasan | Statistik keterpaparan per kecamatan; unduh CSV/GeoJSON |
| Katalog Metadata | Informasi produsen, tahun, CRS, jumlah fitur, lisensi, dan detail dataset |

### 5. Konfigurasi GeoServer dan klien kedua

Buka GeoServer di [http://localhost:8080/geoserver](http://localhost:8080/geoserver). Workspace `iig`, store `pg_malang`. Ikuti [panduan publikasi lengkap](geoserver/panduan_layanan.md) untuk memublikasikan empat tabel sebagai layer dan SQL View `zona_per_jenis`. Pasang style SLD yang bersesuaian.

| Service | Pemakaian |
|---|---|
| WMS | Visualisasi permukiman, lahan produktif dan zona bahaya |
| WFS | Batas kecamatan dan atribut pada popup |
| GetLegendGraphic | Legenda warna dari GeoServer sesuai aturan SLD |
| SQL View | Filter tiga jenis bahaya dengan parameter `jenis` |

Setelah GeoServer aktif:

```r
source("run_wms.R")
```

Buka [http://localhost:3839](http://localhost:3839). Untuk uji layanan dari terminal:

```bash
python scripts/test_services.py
```

Keluaran JSON dan gambar WMS akan muncul di folder geoserver jika layanan berhasil diuji. Jangan menyatakan uji berhasil apabila server belum aktif atau responsnya masih error.

## Query spasial dan metadata

PostGIS mengerjakan analisis di server basis data. Contoh metode:

| Operasi | Penggunaan |
|---|---|
| ST_Intersects | Identifikasi perpotongan dan informasi titik |
| ST_DWithin | Pencarian lahan berdasarkan radius |
| ST_Intersection | Menghitung bagian geometri yang bertampalan |
| ST_Area | Menghitung luas pada CRS meter; hasil ditampilkan dalam hektare |
| Materialized view | Menyiapkan ringkasan keterpaparan per kecamatan |

Baca [query SQL](database/queries.sql) serta [catatan review](docs/catatan_review.md) untuk keterbatasan perhitungan dan setup.

## Evaluasi dan quality assurance

| Indikator | Hasil |
|---|---:|
| Pemeriksaan QA database setelah restore (bukti kelompok) | 32 OK |
| Indeks kesiapan IIG (penilaian mandiri kelompok) | 81,0 / 100 |
| Rata-rata SUS, tiga penguji | 75,8 / 100 |

Sumber: [QA historis](database/hasil_qa_restore_final.txt), [evaluasi kesiapan](evaluation/hasil_kesiapan.txt), dan [uji SUS](evaluation/hasil_sus.txt). Nama penguji disamarkan pada CSV. Status live GeoServer dan R Shiny harus diperiksa kembali pada instalasi lokal; lihat [catatan verifikasi paket](docs/verifikasi_paket.md).

Reproduksi evaluasi:

```bash
python scripts/hitung_kesiapan.py
python scripts/hitung_sus.py
```

## Atribusi dan distribusi

Data bersumber dari BIG, BNPB/InaRISK, dan BPS Kabupaten Malang sebagaimana tercatat di katalog. Pertahankan atribusi dan periksa ketentuan redistribusi dataset sebelum menjadikan repositori publik. Tidak ada lisensi kode baru yang ditetapkan tanpa persetujuan pemilik. Proyek ini bukan layanan geospasial resmi yang dioperasikan oleh instansi tersebut.

Untuk mengumpulkan tautan GitHub, ikuti [panduan unggah](docs/unggah_github.md).
