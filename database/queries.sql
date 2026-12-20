-- Contoh operasi yang digunakan aplikasi R; jalankan setelah restore.
SET search_path = public;

-- 1. Jumlah fitur zona bahaya menurut jenis dan kelas.
SELECT jenis_bahaya, kelas, COUNT(*) AS jumlah_fitur
FROM zona_bahaya GROUP BY jenis_bahaya, kelas ORDER BY jenis_bahaya, kelas;

-- 2. ST_Intersects: objek yang berpotongan dengan satu kecamatan.
SELECT k.nama_kec, COUNT(*) AS jumlah_poligon
FROM kecamatan k JOIN permukiman p ON ST_Intersects(k.geom, p.geom)
WHERE k.nama_kec = 'Kepanjen' GROUP BY k.nama_kec;

-- 3. ST_Intersects: informasi satu titik (longitude, latitude, WGS84).
SELECT * FROM fn_info_titik(112.57, -8.13);

-- 4. ST_DWithin: lahan dalam radius 1.000 meter.
SELECT kategori, kelas, jarak_m, luas_ha, skor_banjir, skor_banjir_bandang, skor_longsor
FROM fn_lahan_dalam_radius(112.57, -8.13, 1000);

-- 5. ST_Intersection dan ST_Area: luas perpotongan tutupan dengan batas.
-- Satuan luas geometri EPSG:32749 adalah m²; dibagi 10.000 menjadi hektare.
SELECT k.nama_kec, t.kategori,
       ROUND((SUM(ST_Area(ST_Intersection(t.geom, k.geom))) / 10000)::numeric, 2) AS luas_ha
FROM kecamatan k JOIN tutupan_lahan t ON ST_Intersects(k.geom,t.geom)
WHERE k.nama_kec = 'Kepanjen'
GROUP BY k.nama_kec, t.kategori;

-- 6. Ringkasan persentase keterpaparan yang dipakai peta utama.
SELECT kode_kec, kategori, jenis_bahaya, luas_lahan_ha, luas_terpapar_ha,
       ROUND(100 * luas_terpapar_ha / NULLIF(luas_lahan_ha,0),1) AS persen_terpapar
FROM mv_lahan_terpapar_kecamatan
WHERE kategori = 'Permukiman' AND jenis_bahaya = 'Tanah Longsor'
ORDER BY persen_terpapar DESC NULLS LAST;

-- 7. Fungsi analisis lahan terpapar dari database asli.
-- Kode kecamatan dibaca dari tabel, bukan diasumsikan.
SELECT kategori, kelas, kelas_bahaya, luas_ha
FROM fn_lahan_terpapar('Banjir',2,'Permukiman',
 (SELECT kode_kec FROM kecamatan WHERE nama_kec='Kepanjen' LIMIT 1));

-- 8. Katalog metadata.
SELECT dataset_id, judul, produsen, tahun_data, crs_epsg, jumlah_fitur, lisensi
FROM dataset_metadata ORDER BY dataset_id;
