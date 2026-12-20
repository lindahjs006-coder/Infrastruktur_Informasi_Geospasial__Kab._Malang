# =====================================================================
# Geoportal Kebencanaan Kabupaten Malang — fungsi koneksi & query PostGIS
# (diadaptasi dari db.R praktikum M12-M13)
# Paket   : install.packages(c("DBI", "RPostgres", "sf"))
# Kredensial dibaca dari variabel lingkungan di file .Renviron (JANGAN di-commit):
#   PGHOST=localhost  PGPORT=5432  PGUSER=postgres  PGPASSWORD=...  PGDATABASE=geoportal_malang
# =====================================================================
suppressPackageStartupMessages({ library(DBI); library(sf) })

koneksi <- function() {
  drv <- if (requireNamespace("RPostgres", quietly = TRUE)) RPostgres::Postgres() else RPostgreSQL::PostgreSQL()
  dbConnect(drv,
            host     = Sys.getenv("PGHOST", "localhost"),
            port     = as.integer(Sys.getenv("PGPORT", "5432")),
            user     = Sys.getenv("PGUSER", "postgres"),
            password = Sys.getenv("PGPASSWORD"),
            dbname   = Sys.getenv("PGDATABASE", "geoportal_malang"))
}

# sqlInterpolate() memasukkan nilai sebagai literal yang sudah di-escape -> aman dari SQL injection
q_sf <- function(.con, .sql, ...) {
  st_read(.con, query = sqlInterpolate(.con, .sql, .dots = list(...)), geometry_column = "geom", quiet = TRUE)
}
q_df <- function(.con, .sql, ...) dbGetQuery(.con, sqlInterpolate(.con, .sql, .dots = list(...)))

# Vektor R -> literal array SQL, mis. c("Sawah","Ladang") -> ARRAY['Sawah','Ladang']::text[]
sql_array <- function(con, x) {
  if (length(x) == 0) return(SQL("ARRAY[]::text[]"))
  SQL(paste0("ARRAY[", paste(dbQuoteString(con, x), collapse = ","), "]::text[]"))
}

daftar_kecamatan <- function(con) {
  q_df(con, "SELECT kode_kec, nama_kec FROM kecamatan ORDER BY nama_kec")
}

# Kecamatan + indikator keterpaparan (Sedang+Tinggi) untuk satu kategori lahan & satu jenis bahaya
# Sumber angka: materialized view mv_lahan_terpapar_kecamatan (ST_Intersection + ST_Area di PostGIS)
ambil_kecamatan <- function(con, kode = "", kategori = "Permukiman", jenis = "Tanah Longsor") {
  q_sf(con,
    "SELECT k.kode_kec, k.nama_kec, k.luas_km2,
            p.jumlah_penduduk, p.laju_pertumbuhan_pct,
            round(p.jumlah_penduduk / k.luas_km2, 1)                          AS kepadatan,
            m.luas_lahan_ha, m.luas_terpapar_ha,
            round(100 * m.luas_terpapar_ha / nullif(m.luas_lahan_ha, 0), 1)   AS persen_terpapar,
            ST_X(ST_Transform(ST_PointOnSurface(k.geom), 4326))               AS lon_label,
            ST_Y(ST_Transform(ST_PointOnSurface(k.geom), 4326))               AS lat_label,
            ST_Transform(ST_SimplifyPreserveTopology(k.geom, 20), 4326)       AS geom
     FROM kecamatan k
     LEFT JOIN penduduk_kecamatan p ON p.kode_kec = k.kode_kec AND p.tahun = 2026
     LEFT JOIN mv_lahan_terpapar_kecamatan m
            ON m.kode_kec = k.kode_kec AND m.kategori = ?kat AND m.jenis_bahaya = ?jenis
     WHERE (?kode = '' OR k.kode_kec = ?kode)
     ORDER BY k.nama_kec",
    kode = kode, kat = kategori, jenis = jenis)
}

# Poligon tutupan lahan yang dipotong batas satu kecamatan (ST_Intersects + ST_Intersection)
ambil_lahan <- function(con, kode, kelas = character()) {
  q_sf(con,
    "SELECT t.kategori, t.kelas,
            round((ST_Area(ST_Intersection(t.geom, k.geom)) / 10000)::numeric, 2) AS luas_ha,
            ST_Transform(ST_SimplifyPreserveTopology(
              ST_CollectionExtract(ST_Intersection(t.geom, k.geom), 3), 5), 4326) AS geom
     FROM tutupan_lahan t
     JOIN kecamatan k ON ST_Intersects(k.geom, t.geom)
     WHERE k.kode_kec = ?kode AND t.kelas = ANY(?kelas)",
    kode = kode, kelas = sql_array(con, kelas))
}

# ---------------------------------------------------------------------
# Fungsi M13 (memanggil fungsi SQL dari 04_views_functions_malang.sql)
# ---------------------------------------------------------------------
# [ST_Intersects] info satu titik klik: kecamatan, tutupan lahan, kelas tiap bahaya
info_titik <- function(con, lon, lat) {
  q_df(con, "SELECT * FROM fn_info_titik(?lon, ?lat)", lon = lon, lat = lat)
}

# [ST_DWithin] poligon lahan dalam radius dari titik klik + skor bahaya tiap poligon
lahan_radius <- function(con, lon, lat, radius) {
  q_sf(con,
    "SELECT kategori, kelas, jarak_m, luas_ha, skor_banjir, skor_banjir_bandang, skor_longsor,
            ST_Transform(ST_SimplifyPreserveTopology(geom, 5), 4326) AS geom
     FROM fn_lahan_dalam_radius(?lon, ?lat, ?r)",
    lon = lon, lat = lat, r = radius)
}

# [ST_Intersection + ST_Area] bagian lahan yang masuk zona bahaya di satu kecamatan
lahan_terpapar <- function(con, jenis, skor_min, kategori, kode) {
  q_sf(con,
    "SELECT kategori, kelas, kelas_bahaya, luas_ha,
            ST_Transform(ST_SimplifyPreserveTopology(geom, 5), 4326) AS geom
     FROM fn_lahan_terpapar(?j, ?s, ?kat, NULLIF(?kode, ''))",
    j = jenis, s = as.integer(skor_min), kat = kategori, kode = kode)
}

# Katalog metadata (tabel dataset_metadata)
katalog <- function(con) {
  q_df(con, "SELECT * FROM dataset_metadata ORDER BY dataset_id")
}

# Zona bahaya satu jenis & kelas minimum, dipotong batas satu kecamatan
ambil_zona <- function(con, kode, jenis, skor_min = 2) {
  q_sf(con,
    "SELECT z.kelas, z.skor,
            ST_Transform(ST_SimplifyPreserveTopology(
              ST_CollectionExtract(ST_Intersection(z.geom, k.geom), 3), 10), 4326) AS geom
     FROM zona_bahaya z
     JOIN kecamatan k ON ST_Intersects(k.geom, z.geom)
     WHERE k.kode_kec = ?kode AND z.jenis_bahaya = ?jenis AND z.skor >= ?skor",
    kode = kode, jenis = jenis, skor = as.integer(skor_min))
}
