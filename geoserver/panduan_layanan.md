# Publikasi dan pengujian GeoServer Kabupaten Malang

## Persiapan

1. Pulihkan database `geoportal_malang` dari `database/backup.dump`.
2. Jalankan GeoServer lokal dan akses `http://localhost:8080/geoserver`.
3. Buat workspace bernama **iig**, URI **http://iig.its.ac.id**.
4. Buat PostGIS store **pg_malang** (host localhost, port 5432 atau port aktual, database geoportal_malang, schema public). Isi user/password lokal sendiri.
5. Publikasikan layer sesuai tabel berikut. Hitung bounding box dari data dan dari bounds native; native CRS EPSG:32749. Untuk permintaan web, WMS/WFS dapat menggunakan EPSG:4326.

| Nama publik | Sumber PostGIS | SLD default |
|---|---|---|
| iig:batas_kecamatan | kecamatan | batas_kecamatan |
| iig:permukiman | permukiman | permukiman |
| iig:lahan_produktif | lahan_produktif | lahan_produktif |
| iig:zona_bahaya | zona_bahaya | zona_bahaya |
| iig:zona_per_jenis | SQL View zona_per_jenis | zona_bahaya |

Buat empat style dengan mengunggah masing-masing file di `styles/` dan pilih sebagai default style. Untuk SQL View `zona_per_jenis`, gunakan definisi asli:

```sql
SELECT id, jenis_bahaya, kelas, skor, luas_ha, geom
FROM zona_bahaya
WHERE jenis_bahaya = '%jenis%'
```

Parameter `jenis`: default `Tanah Longsor`; validator asli `^[A-Za-z ]+$`. Untuk instalasi baru, validator dapat diperketat menjadi `^(Tanah Longsor|Banjir|Banjir Bandang)$`. Tetapkan `id` sebagai identifier, geometri `Polygon`, SRID 32749. Simpan dan publikasikan.

## Cadangan konfigurasi

`config-backup/workspace_iig/` berisi XML katalog asli (detail namespace, feature type, layer dan SQL View). Kredensial datastore diganti placeholder pada `datastore.example.xml`. Folder ini **bukan** paket GeoServer data_dir lengkap: registrasi style/XML global tidak tersedia dan ID internal tidak boleh dianggap cocok dengan instalasi baru. Pakai langkah publikasi manual di atas; jangan timpa data_dir yang sedang dipakai.

## Endpoint dan contoh uji

| Layanan | Endpoint lokal |
|---|---|
| WMS GetCapabilities 1.3.0 | [Buka WMS](http://localhost:8080/geoserver/iig/wms?service=WMS&version=1.3.0&request=GetCapabilities) |
| WFS GetCapabilities 2.0.0 | [Buka WFS](http://localhost:8080/geoserver/iig/ows?service=WFS&version=2.0.0&request=GetCapabilities) |
| WFS GetFeature GeoJSON | [Batas kecamatan](http://localhost:8080/geoserver/iig/ows?service=WFS&version=2.0.0&request=GetFeature&typeNames=iig:batas_kecamatan&outputFormat=application/json&srsName=EPSG:4326) |
| WMS GetMap zona bahaya (axis order longitude,latitude menggunakan WMS 1.1.1) | [Uji peta](http://localhost:8080/geoserver/iig/wms?service=WMS&version=1.1.1&request=GetMap&layers=iig:zona_per_jenis&styles=&srs=EPSG:4326&bbox=112.287,-8.466,112.951,-7.759&width=800&height=800&format=image/png&transparent=true&viewparams=jenis:Banjir) |

Di QGIS: Layer > Add Layer > Add WMS/WMTS Layer, isi URL WMS tanpa query; kemudian Add WFS Layer dengan URL OWS tanpa query. Connect, pilih layer, Add. Periksa batas study area, warna SLD dan atribut. Untuk SQL View, gunakan parameter `jenis` di permintaan WMS seperti contoh.

Klien R kedua: setelah GeoServer aktif, jalankan `Rscript run_wms.R`. Ganti jenis bahaya pada panel, cek legenda, klik poligon batas kecamatan untuk melihat atribut WFS.

Layanan WMTS belum didokumentasikan dalam script/cadangan kelompok, sehingga tidak diklaim sebagai capaian. Jika diwajibkan dosen, aktifkan GeoWebCache dan uji GetCapabilities WMTS tersendiri.

**Status pengujian:** bukti QA database disertakan. Uji HTTP aktual GeoServer/QGIS harus diulang di komputer dengan GeoServer aktif menggunakan checklist ini atau script uji. Tidak ada tangkapan layar/uji HTTP baru yang direkayasa.
