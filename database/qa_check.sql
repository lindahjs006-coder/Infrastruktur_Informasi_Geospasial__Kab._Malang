-- Pemeriksaan ulang setelah restore. Hasil historis kelompok ada di hasil_qa_restore_final.txt.
SET search_path = public;
SELECT 'kecamatan' AS tabel, count(*) AS fitur, count(*) FILTER (WHERE geom IS NULL OR ST_IsEmpty(geom) OR NOT ST_IsValid(geom)) AS invalid,
       min(ST_SRID(geom)) AS srid_min, max(ST_SRID(geom)) AS srid_max FROM kecamatan
UNION ALL SELECT 'permukiman', count(*), count(*) FILTER (WHERE geom IS NULL OR ST_IsEmpty(geom) OR NOT ST_IsValid(geom)), min(ST_SRID(geom)), max(ST_SRID(geom)) FROM permukiman
UNION ALL SELECT 'lahan_produktif', count(*), count(*) FILTER (WHERE geom IS NULL OR ST_IsEmpty(geom) OR NOT ST_IsValid(geom)), min(ST_SRID(geom)), max(ST_SRID(geom)) FROM lahan_produktif
UNION ALL SELECT 'zona_bahaya', count(*), count(*) FILTER (WHERE geom IS NULL OR ST_IsEmpty(geom) OR NOT ST_IsValid(geom)), min(ST_SRID(geom)), max(ST_SRID(geom)) FROM zona_bahaya;
SELECT tablename, indexname, indexdef FROM pg_indexes WHERE schemaname='public' AND indexdef ILIKE '%USING gist%' ORDER BY tablename;
SELECT dataset_id, judul, nama_tabel, jumlah_fitur, crs_epsg FROM dataset_metadata ORDER BY dataset_id;
