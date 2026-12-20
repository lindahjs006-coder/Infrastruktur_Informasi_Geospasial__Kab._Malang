# Data sumber dan data hasil pengolahan

- `raw/`: salinan data sumber dari folder Drive kelompok (empat GeoPackage, satu CSV, satu arsip batas administrasi).
- `processed/`: empat GeoPackage EPSG:32749 dan satu CSV penduduk, diekspor dari salinan backup database kelompok. Data berisi atribut dari tabel asli; field FID GeoPackage adalah pengenal penyimpanan hasil ekspor, sedangkan kolom id asli tetap dipertahankan.
- `metadata.csv`: enam entri katalog asli tabel `dataset_metadata`.
- `sumber_data.csv`: indeks file dan produsen yang disusun berdasarkan metadata asli.

Batas kecamatan sumber berupa shapefile dalam ZIP tanpa file .prj. Jangan menetapkan CRS mentah tanpa memeriksa sumbernya; versi olahan di sini sudah memakai EPSG:32749 sesuai database. `dem_malang_32749.tif` tersedia di [folder sumber Drive](https://drive.google.com/drive/folders/1kVEK5wM4rvjNdtPAH3zcY3TYAav4GkPF) (158,4 MB), tidak dimasukkan karena bukan bagian dari layanan yang digunakan kode R dan ukurannya besar. Bila diperlukan untuk analisis lanjutan, unduh dan simpan di raw/ secara lokal. Seluruh data yang diperlukan app R berasal dari backup PostGIS atau GeoServer, bukan langsung raw/.

Untuk ekspor ulang dari database setelah restore, jalankan `Rscript scripts/export_processed.R` dari root repository. Jangan menggunakan data olahan untuk penetapan zona risiko resmi; ini prototipe akademik dengan batasan sesuai metadata.
