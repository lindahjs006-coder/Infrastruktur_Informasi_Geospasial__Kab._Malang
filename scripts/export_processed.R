# Ekspor ulang data olahan dari PostGIS setelah restore (jalankan dari root).
if (file.exists(".Renviron")) readRenviron(".Renviron")
source("app/db.R")
# names tetap konstan untuk keamanan identifier SQL.
local({
  con <- koneksi()
  on.exit(DBI::dbDisconnect(con), add=TRUE)
  dir.create("data/processed",recursive=TRUE,showWarnings=FALSE)
  for (tbl in c("kecamatan","permukiman","lahan_produktif","zona_bahaya")) {
    g <- sf::st_read(con, query=paste("SELECT * FROM public.", tbl, sep=""),
                     geometry_column="geom", quiet=TRUE)
    sf::st_write(g, file.path("data/processed",paste0(tbl,".gpkg")),
                 layer=tbl, driver="GPKG", delete_dsn=TRUE, quiet=TRUE)
  }
  write.csv(DBI::dbGetQuery(con,"SELECT * FROM public.penduduk_kecamatan"),
            "data/processed/penduduk_kecamatan.csv", row.names=FALSE, na="")
  write.csv(DBI::dbGetQuery(con,"SELECT * FROM public.dataset_metadata ORDER BY dataset_id"),
            "data/metadata.csv", row.names=FALSE, na="")
})
