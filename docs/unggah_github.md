# Cara mengumpulkan repository di GitHub

1. Ekstrak arsip paket. Buka folder **WebgisKabupatenMalang**; pastikan README.md dan folder app, data, database, geoserver, scripts, evaluation terlihat langsung di dalamnya.
2. Buka GitHub, pilih **New repository**. Nama yang disarankan: **WebgisKabupatenMalang**. Pilih Private atau Public sesuai ketentuan dosen dan izin redistribusi data. Jangan mencentang Initialize README karena README sudah ada.
3. Masuk terminal Git dari folder yang diekstrak; jalankan:

```bash
git init
git add .
git commit -m "Initial commit - Geoportal Kebencanaan Kabupaten Malang"
git branch -M main
git remote add origin https://github.com/USERNAME/WebgisKabupatenMalang.git
git push -u origin main
```

Ganti USERNAME dengan username GitHub milik sendiri. Login saat diperlukan lewat Git Credential Manager/GitHub Desktop, jangan menulis token di repository.

**Alternatif GitHub Desktop:** File > Add Local Repository, pilih folder WebgisKabupatenMalang. Jika belum menjadi repo, buat repo lokal dalam folder ini, commit semua file, lalu Publish repository. Periksa pengaturan visibilitas sebelum Publish.

Jangan mengunggah ZIP sebagai satu-satunya isi repo. Ekstrak, lalu push **isi** folder. Karena backup database dan satu GPKG sumber lebih besar dari 25 MB, unggah lewat Git atau GitHub Desktop, bukan unggah file satu per satu melalui browser. Tidak ada file di paket yang mencapai 100 MB; DEM terpisah di Drive.

Setelah push, buka halaman repositori untuk memeriksa README, folder, dan file. Salin URL repository seperti `https://github.com/USERNAME/WebgisKabupatenMalang` untuk pengumpulan tugas. URL tersebut baru menjadi tautan nyata setelah push berhasil. Bila Private, berikan akses kepada dosen sesuai ketentuan kelas.

**Sebelum memilih Public:** periksa izin publikasi kode/data kelompok, hak redistribusi data sumber, atribusi yang tersimpan dalam backup dan metadata, serta hilangkan kredensial atau informasi personal yang tidak dimaksudkan untuk publik. Gunakan koneksi lokal pada .Renviron (tidak ikut commit). 
