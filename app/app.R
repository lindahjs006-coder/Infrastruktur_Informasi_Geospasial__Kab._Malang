# =====================================================================
# Geoportal Kebencanaan Kabupaten Malang (Minggu 12-13)
# R Shiny + Leaflet + PostGIS (database geoportal_malang)
#   Tab Peta              -> ST_Intersects + ST_Intersection/ST_Area (mv_lahan_terpapar_kecamatan)
#   Tab Klik Peta         -> ST_Intersects (fn_info_titik) + ST_DWithin (fn_lahan_dalam_radius)
#   Tab Lahan Terpapar    -> ST_Intersection + ST_Area (fn_lahan_terpapar)
#   Tab Tabel Ringkasan   -> v/mv ringkasan per kecamatan
#   Tab Katalog Metadata  -> dataset_metadata
#   Setiap hasil analisis dapat diunduh sebagai CSV dan GeoJSON (EPSG:4326).
# Jalankan: buka app.R di RStudio -> klik tombol "Run App"
# =====================================================================
library(shiny); library(leaflet); library(sf)
source("db.R")

con <- koneksi()
onStop(function() DBI::dbDisconnect(con))          # tutup koneksi saat aplikasi berhenti
kec_list <- daftar_kecamatan(con)
kec_dasar <- ambil_kecamatan(con, "")             # batas 33 kecamatan untuk peta dasar tab lain

kelas_lahan <- c("Permukiman", "Perumahan", "Sawah", "Ladang", "Perkebunan", "Tanaman Campuran")
warna_lahan <- colorFactor(c("#d73027", "#f46d43", "#1a9850", "#d9b365", "#66a61e", "#a6d96a"),
                           levels = kelas_lahan)
# Skema warna berbeda per jenis bahaya: longsor = coklat, banjir = biru, banjir bandang = ungu
palet_bahaya <- c("Tanah Longsor" = "YlOrBr", "Banjir" = "Blues", "Banjir Bandang" = "Purples")
warna_kelas_bahaya <- list(
  "Tanah Longsor"  = c("#fee391", "#ec7014", "#8c2d04"),
  "Banjir"         = c("#c6dbef", "#4292c6", "#08306b"),
  "Banjir Bandang" = c("#dadaeb", "#807dba", "#3f007d"))
# Satu baris tabel sumber data: "Label : isi"
baris_sumber <- function(label, isi) {
  tags$tr(tags$td(class = "lbl", label), tags$td(class = "titik", ":"), tags$td(isi))
}
# Komponen unduh: CSV atribut + GeoJSON (EPSG:4326)
unduh_csv <- function(f, nama) downloadHandler(function() paste0(nama, ".csv"),
                                               function(file) write.csv(sf::st_drop_geometry(f()), file, row.names = FALSE, fileEncoding = "UTF-8"))
unduh_geojson <- function(f, nama) downloadHandler(function() paste0(nama, ".geojson"),
                                                   function(file) sf::st_write(f(), file, driver = "GeoJSON", quiet = TRUE, delete_dsn = TRUE))
peta_dasar <- function() {
  leaflet() |>
    addTiles(group = "OpenStreetMap") |>
    addTiles(urlTemplate = "https://mt1.google.com/vt/lyrs=s&x={x}&y={y}&z={z}",
             attribution = "Citra &copy; Google", group = "Google Satelit") |>
    addPolygons(data = kec_dasar, color = "#444", weight = 1, fillOpacity = 0,
                label = ~nama_kec, group = "Kecamatan") |>
    addLayersControl(baseGroups = c("OpenStreetMap", "Google Satelit"),
                     options = layersControlOptions(collapsed = TRUE))
}
fmt <- function(x, d = 0) format(round(x, d), big.mark = ".", decimal.mark = ",", nsmall = d)

ui <- fluidPage(title = "Geoportal Kebencanaan Kab. Malang",
                tags$head(tags$style(HTML("
    body, h1, h2, h3, h4, h5, h6, .form-control, .btn, .leaflet-container, .nav-tabs, table {
      font-family: 'Times New Roman', Times, serif !important;}
    body {font-size: 15px;}
    .judul {font-weight: bold; font-size: 32px; margin: 14px 0 2px 0;}
    .subjudul {color: #555; font-size: 16px; margin-bottom: 14px;}
    .angka h5 {margin: 0; color: #555; font-size: 14px;}
    .angka h3 {margin: 2px 0 8px 0; font-size: 24px; font-weight: bold;}
    /* ---- sidebar: jarak seragam (!important agar menimpa aturan bawaan Bootstrap) ---- */
    .well {padding: 16px;}
    .well .form-group, .well .shiny-input-container {margin: 0 0 14px 0 !important;}
    .well label.control-label, .well .judul-blok {display: block; font-weight: bold; font-size: 16px;
                                                  margin: 0 0 4px 0 !important; line-height: 1.25;}
    .well .radio, .well .checkbox, .well .radio + .radio, .well .checkbox + .checkbox {
      margin: 0 !important; padding: 3px 0 !important;}
    .well .radio label, .well .checkbox label {font-size: 15px; line-height: 20px; min-height: 20px;
                                               margin: 0 !important; padding-left: 22px;}
    .well .radio input, .well .checkbox input {margin-top: 3px !important;}
    .well .shiny-options-group {margin: 0 !important;}
    .well hr {margin: 4px 0 14px 0; border-top: 1px solid #ddd;}
    #kelas {margin-bottom: 0 !important;}   /* centang 'Tampilkan zona bahaya' menyambung rapat dengan daftar kelas */
    .ket-kecil {display: block; font-size: 13px; color: #666; margin: -2px 0 4px 0; line-height: 1.3;}
    .sumber {font-size: 13px; color: #333;}
    .sumber table {width: 100%; margin: 4px 0;}
    .sumber td {padding: 2px 0; vertical-align: top;}
    .sumber td.lbl {width: 46%; padding-right: 4px;}
    .sumber td.titik {width: 4%;}
    .ket-alat {color: #555; font-size: 14px; margin: 8px 0;}
    .baris-alat {margin-top: 8px;}
    .btn {margin: 6px 6px 6px 0;}
  "))),
                tags$div(class = "judul", "Geoportal Kebencanaan Kabupaten Malang"),
                tags$div(class = "subjudul", "Keterpaparan permukiman dan lahan produktif terhadap tanah longsor, banjir, dan banjir bandang"),
                sidebarLayout(
                  sidebarPanel(width = 3,
                               selectInput("kec", "Kecamatan", c("(Semua kecamatan)" = "", setNames(kec_list$kode_kec, kec_list$nama_kec))),
                               radioButtons("jenis", "Jenis bahaya", c("Tanah Longsor", "Banjir", "Banjir Bandang")),
                               radioButtons("kategori", "Objek terpapar", c("Permukiman", "Lahan Produktif")),
                               hr(),
                               tags$span(class = "judul-blok", "Lapisan detail"),
                               tags$span(class = "ket-kecil", "Aktif saat satu kecamatan dipilih"),
                               checkboxGroupInput("kelas", NULL, kelas_lahan, selected = kelas_lahan),
                               checkboxInput("tampil_zona", "Tampilkan zona bahaya", TRUE),
                               selectInput("skor", "Kelas zona minimum", c("Rendah" = 1, "Sedang" = 2, "Tinggi" = 3), selected = 2),
                               hr(),
                               tags$div(class = "sumber",
                                        tags$span(class = "judul-blok", "Sumber data"),
                                        tags$table(
                                          baris_sumber("Batas kecamatan", "BIG"),
                                          baris_sumber("Indeks bahaya",   "InaRISK BNPB"),
                                          baris_sumber("Tutupan lahan",   "RBI 1:25.000 BIG"),
                                          baris_sumber("Penduduk",        "BPS Kab. Malang 2026")),
                                        tags$i("Diolah di PostgreSQL/PostGIS"))
                  ),
                  mainPanel(width = 9,
                            fluidRow(class = "angka",
                                     column(3, h5("Kecamatan"), h3(textOutput("n_kec"))),
                                     column(3, h5("Penduduk 2026 (jiwa)"), h3(textOutput("n_pend"))),
                                     column(3, h5(textOutput("judul_luas")), h3(textOutput("n_luas"))),
                                     column(3, h5("Terpapar kelas Sedang+Tinggi"), h3(textOutput("n_papar")))),
                            tabsetPanel(
                              tabPanel("Peta",
                                       leafletOutput("peta", height = "calc(100vh - 230px)"),
                                       tags$small(textOutput("catatan"))),
                              tabPanel("Klik Peta",
                                       fluidRow(class = "baris-alat",
                                                column(5, sliderInput("radius", "Radius dari titik klik (meter)", 250, 3000, 1000, step = 250,
                                                                      sep = ".", post = " m", ticks = FALSE)),
                                                column(7, tags$p(class = "ket-alat",
                                                                 "Klik di peta untuk memilih titik. Aplikasi menampilkan kecamatan, tutupan lahan, dan kelas",
                                                                 "tiap bahaya di titik itu, serta permukiman dan lahan produktif dalam radius."))),
                                       leafletOutput("peta2", height = "calc(100vh - 360px)"),
                                       h4("Info titik"), tableOutput("tab_titik"),
                                       h4(textOutput("judul_radius")), tableOutput("tab_radius"),
                                       tags$p(class = "ket-alat", "* Jumlah poligon yang bersinggungan dengan zona bahaya kelas Sedang atau Tinggi.",
                                              "Luas = luas poligon utuh yang tersentuh radius."),
                                       downloadButton("dl_rad_csv", "Unduh CSV"), downloadButton("dl_rad_gj", "Unduh GeoJSON")),
                              tabPanel("Lahan Terpapar",
                                       tags$p(class = "ket-alat", textOutput("ket_papar", inline = TRUE)),
                                       leafletOutput("peta3", height = "calc(100vh - 330px)"),
                                       h4("Luas terpapar per jenis lahan"), tableOutput("tab_papar"),
                                       downloadButton("dl_pap_csv", "Unduh CSV"), downloadButton("dl_pap_gj", "Unduh GeoJSON")),
                              tabPanel("Tabel ringkasan", br(),
                                       downloadButton("dl_ring_csv", "Unduh CSV"), downloadButton("dl_ring_gj", "Unduh GeoJSON"),
                                       br(), br(), tableOutput("tabel")),
                              tabPanel("Katalog Metadata", br(),
                                       tableOutput("tab_meta"),
                                       selectInput("ds", "Detail dataset", choices = NULL, width = "100%"),
                                       tableOutput("detail_meta"),
                                       downloadButton("dl_meta_csv", "Unduh katalog (CSV)"))
                            )
                  )
                )
)

server <- function(input, output, session) {
  # Setiap reactive menjalankan query PostGIS -> semua angka & peta BERASAL DARI DATABASE
  g_kec <- reactive(ambil_kecamatan(con, input$kec, input$kategori, input$jenis))
  g_lahan <- reactive({
    req(input$kec != "")
    ambil_lahan(con, input$kec, input$kelas)
  })
  g_zona <- reactive({
    req(input$kec != "", input$tampil_zona)
    ambil_zona(con, input$kec, input$jenis, input$skor)
  })
  
  output$n_kec      <- renderText(nrow(g_kec()))
  output$n_pend     <- renderText(fmt(sum(g_kec()$jumlah_penduduk, na.rm = TRUE)))
  output$judul_luas <- renderText(paste("Luas", tolower(input$kategori), "(ha)"))
  output$n_luas     <- renderText(fmt(sum(g_kec()$luas_lahan_ha, na.rm = TRUE), 0))
  output$n_papar    <- renderText({
    tot <- sum(g_kec()$luas_lahan_ha, na.rm = TRUE)
    pap <- sum(g_kec()$luas_terpapar_ha, na.rm = TRUE)
    paste0(fmt(pap, 0), " ha (", fmt(100 * pap / max(tot, 1e-9), 1), "%)")
  })
  output$catatan <- renderText(
    if (input$kec == "") "Warna kecamatan = persentase objek terpapar kelas Sedang+Tinggi. Pilih satu kecamatan untuk melihat poligon tutupan lahan dan zona bahaya."
    else "Poligon tutupan lahan dan zona bahaya dipotong mengikuti batas kecamatan terpilih.")
  
  output$peta <- renderLeaflet({
    k  <- g_kec()
    bb <- st_bbox(k)
    # Legenda dibuat bertingkat (kelas 0-10, 10-20, dst.) agar ringkas dan tidak menutupi kontrol layer
    p_max <- max(k$persen_terpapar, 1, na.rm = TRUE)
    langkah <- if (p_max > 50) 20 else 10
    batas_max <- ceiling(p_max / langkah) * langkah
    pal <- colorBin(palet_bahaya[[input$jenis]], domain = c(0, batas_max),
                    bins = seq(0, batas_max, by = langkah), na.color = "#eeeeee")
    warna_bahaya <- colorFactor(warna_kelas_bahaya[[input$jenis]], levels = c("Rendah", "Sedang", "Tinggi"))
    m <- leaflet() |>
      addTiles(group = "OpenStreetMap") |>
      # Catatan lisensi: tile Google dipakai untuk demo akademik lokal; tulis atribusinya di laporan
      addTiles(urlTemplate = "https://mt1.google.com/vt/lyrs=s&x={x}&y={y}&z={z}",
               attribution = "Citra &copy; Google", group = "Google Satelit") |>
      fitBounds(bb[["xmin"]], bb[["ymin"]], bb[["xmax"]], bb[["ymax"]]) |>
      addPolygons(data = k, color = "#444", weight = 1,
                  fillColor = ~pal(persen_terpapar),
                  fillOpacity = if (input$kec == "") 0.75 else 0.05,
                  label = ~paste0(nama_kec, ": ", persen_terpapar, "% terpapar"),
                  popup = ~paste0("<b>Kec. ", nama_kec, "</b><br>",
                                  "Penduduk 2026: ", fmt(jumlah_penduduk), " jiwa<br>",
                                  "Kepadatan: ", fmt(kepadatan, 1), " jiwa/km²<br>",
                                  input$kategori, ": ", fmt(luas_lahan_ha, 1), " ha<br>",
                                  "Terpapar ", input$jenis, ": ", fmt(luas_terpapar_ha, 1),
                                  " ha (", persen_terpapar, "%)"),
                  group = "Kecamatan")
    # Label nama kecamatan (bisa dinyalakan/dimatikan dari kotak lapisan)
    m <- addLabelOnlyMarkers(m, data = st_drop_geometry(k), lng = ~lon_label, lat = ~lat_label,
                             label = ~nama_kec, group = "Nama kecamatan",
                             labelOptions = labelOptions(noHide = TRUE, textOnly = TRUE, direction = "center",
                                                         style = list("font-size" = "12px", "font-weight" = "bold", "color" = "#222",
                                                                      "font-family" = "'Times New Roman', Times, serif",
                                                                      "text-shadow" = "0 0 3px #fff, 0 0 3px #fff, 0 0 3px #fff")))
    grup <- c("Kecamatan", "Nama kecamatan")
    if (input$kec == "") {
      m <- addLegend(m, pal = pal, values = k$persen_terpapar, position = "bottomleft", opacity = 0.9,
                     title = paste0("% ", tolower(input$kategori), "<br>terpapar ", tolower(input$jenis)),
                     labFormat = labelFormat(suffix = "%"))
    } else {
      # tryCatch: kecamatan tanpa zona/tutupan terpilih menghasilkan 0 baris -> lapisan dilewati
      z <- if (isTRUE(input$tampil_zona)) tryCatch(g_zona(), error = function(e) NULL) else NULL
      if (!is.null(z) && nrow(z) > 0) {
        m <- addPolygons(m, data = z, fillColor = ~warna_bahaya(kelas), fillOpacity = 0.45,
                         color = ~warna_bahaya(kelas), weight = 0.5,
                         label = ~paste("Bahaya", input$jenis, kelas), group = "Zona bahaya")
        m <- addLegend(m, pal = warna_bahaya, values = c("Rendah", "Sedang", "Tinggi"),
                       title = paste("Kelas", tolower(input$jenis)), position = "bottomleft", opacity = 0.9)
        grup <- c(grup, "Zona bahaya")
      }
      l <- if (length(input$kelas) > 0) tryCatch(g_lahan(), error = function(e) NULL) else NULL
      if (!is.null(l) && nrow(l) > 0) {
        m <- addPolygons(m, data = l, fillColor = ~warna_lahan(kelas), fillOpacity = 0.75,
                         color = ~warna_lahan(kelas), weight = 0.5,
                         label = ~paste0(kelas, " (", luas_ha, " ha)"), group = "Tutupan lahan")
        m <- addLegend(m, pal = warna_lahan, values = kelas_lahan, title = "Tutupan lahan",
                       position = "bottomright", opacity = 0.9)
        grup <- c(grup, "Tutupan lahan")
      }
    }
    addLayersControl(m, baseGroups = c("OpenStreetMap", "Google Satelit"), overlayGroups = grup,
                     options = layersControlOptions(collapsed = FALSE))
  })
  
  output$tabel <- renderTable({
    x <- st_drop_geometry(g_kec())[, c("nama_kec", "jumlah_penduduk", "kepadatan",
                                       "luas_lahan_ha", "luas_terpapar_ha", "persen_terpapar")]
    names(x) <- c("Kecamatan", "Penduduk", "Kepadatan (jiwa/km²)",
                  paste(input$kategori, "(ha)"), "Terpapar (ha)", "Terpapar (%)")
    x[order(-x[["Terpapar (%)"]]), ]
  }, digits = 1)
  output$dl_ring_csv <- unduh_csv(g_kec, "ringkasan_kecamatan")
  output$dl_ring_gj  <- unduh_geojson(g_kec, "ringkasan_kecamatan")
  
  # ---------------- Klik Peta: info titik (ST_Intersects) + radius (ST_DWithin)
  titik <- reactiveVal(c(lng = 112.57, lat = -8.13))          # awal: sekitar Kepanjen
  observeEvent(input$peta2_click, titik(c(lng = input$peta2_click$lng, lat = input$peta2_click$lat)))
  g_info <- reactive(info_titik(con, titik()[["lng"]], titik()[["lat"]]))
  g_rad  <- reactive(lahan_radius(con, titik()[["lng"]], titik()[["lat"]], input$radius))
  
  output$peta2 <- renderLeaflet(peta_dasar() |> setView(112.62, -8.15, 10))
  outputOptions(output, "peta2", suspendWhenHidden = FALSE)   # peta siap walau tab belum dibuka
  observe({                                   # perbarui lapisan tanpa menggambar ulang peta
    h <- g_rad(); p <- titik()
    m <- leafletProxy("peta2") |> clearGroup("hasil") |>
      addCircles(lng = p[["lng"]], lat = p[["lat"]], radius = input$radius, group = "hasil",
                 color = "#d62728", weight = 2, fill = FALSE) |>
      addCircleMarkers(lng = p[["lng"]], lat = p[["lat"]], radius = 6, color = "#d62728",
                       fillOpacity = 1, stroke = FALSE, group = "hasil")
    if (nrow(h) > 0) m <- addPolygons(m, data = h, group = "hasil", weight = 0.5,
                                      color = ~warna_lahan(kelas), fillColor = ~warna_lahan(kelas), fillOpacity = 0.7,
                                      popup = ~paste0("<b>", kelas, "</b><br>Jarak: ", jarak_m, " m<br>Luas poligon: ", luas_ha, " ha<br>",
                                                      "Skor banjir/banjir bandang/longsor: ", skor_banjir, "/", skor_banjir_bandang, "/", skor_longsor))
  })
  output$tab_titik <- renderTable({
    x <- g_info()
    names(x) <- c("Kecamatan", "Tutupan lahan", "Banjir", "Banjir bandang", "Tanah longsor")
    x
  })
  output$judul_radius <- renderText(paste0("Lahan dalam radius ", fmt(input$radius), " m: ",
                                           nrow(g_rad()), " poligon"))
  output$tab_radius <- renderTable({
    h <- st_drop_geometry(g_rad())
    if (nrow(h) == 0) return(data.frame(Keterangan = "Tidak ada permukiman/lahan produktif dalam radius"))
    agg <- aggregate(luas_ha ~ kategori + kelas, data = h, FUN = sum)
    n   <- aggregate(luas_ha ~ kategori + kelas, data = h, FUN = length)
    terpapar <- aggregate(cbind(banjir = skor_banjir >= 2, banjir_bandang = skor_banjir_bandang >= 2,
                                longsor = skor_longsor >= 2) ~ kategori + kelas, data = h, FUN = sum)
    x <- merge(merge(n, agg, by = c("kategori", "kelas")), terpapar, by = c("kategori", "kelas"))
    names(x) <- c("Kategori", "Jenis lahan", "Jumlah poligon", "Luas poligon (ha)",
                  "Di zona banjir*", "Di zona banjir bandang*", "Di zona longsor*")
    x
  }, digits = 1)
  output$dl_rad_csv <- unduh_csv(g_rad, "lahan_dalam_radius")
  output$dl_rad_gj  <- unduh_geojson(g_rad, "lahan_dalam_radius")
  
  # ---------------- Lahan Terpapar (ST_Intersection + ST_Area)
  g_papar <- reactive({
    req(input$kec != "")
    lahan_terpapar(con, input$jenis, input$skor, input$kategori, input$kec)
  })
  output$ket_papar <- renderText(
    if (input$kec == "") "Pilih satu kecamatan di panel kiri untuk menghitung lahan yang masuk zona bahaya."
    else paste0(input$kategori, " yang masuk zona ", tolower(input$jenis), " mulai kelas ",
                c("Rendah", "Sedang", "Tinggi")[as.integer(input$skor)],
                ". Poligon sudah dipotong mengikuti batas zona bahaya."))
  output$peta3 <- renderLeaflet({
    k <- kec_dasar[kec_dasar$kode_kec == input$kec, ]
    m <- peta_dasar()
    if (nrow(k) == 0) return(m |> setView(112.62, -8.15, 10))
    bb <- st_bbox(k)
    m <- m |> fitBounds(bb[["xmin"]], bb[["ymin"]], bb[["xmax"]], bb[["ymax"]]) |>
      addPolygons(data = k, color = "#000", weight = 2.5, fill = FALSE)
    p <- tryCatch(g_papar(), error = function(e) NULL)
    if (!is.null(p) && nrow(p) > 0) {
      wb <- colorFactor(warna_kelas_bahaya[[input$jenis]], levels = c("Rendah", "Sedang", "Tinggi"))
      m <- m |> addPolygons(data = p, weight = 0.5, color = ~wb(kelas_bahaya), fillColor = ~wb(kelas_bahaya),
                            fillOpacity = 0.8,
                            popup = ~paste0("<b>", kelas, "</b><br>Kelas bahaya: ", kelas_bahaya,
                                            "<br>Luas terpapar: ", luas_ha, " ha")) |>
        addLegend(pal = wb, values = c("Rendah", "Sedang", "Tinggi"), position = "bottomleft", opacity = 0.9,
                  title = paste("Kelas", tolower(input$jenis)))
    }
    m
  })
  output$tab_papar <- renderTable({
    p <- tryCatch(st_drop_geometry(g_papar()), error = function(e) NULL)
    if (is.null(p) || nrow(p) == 0) return(data.frame(Keterangan = "Belum ada hasil (pilih kecamatan) atau tidak ada lahan terpapar"))
    x <- aggregate(luas_ha ~ kelas + kelas_bahaya, data = p, FUN = sum)
    names(x) <- c("Jenis lahan", "Kelas bahaya", "Luas terpapar (ha)")
    x[order(-x[["Luas terpapar (ha)"]]), ]
  }, digits = 1)
  output$dl_pap_csv <- unduh_csv(g_papar, "lahan_terpapar")
  output$dl_pap_gj  <- unduh_geojson(g_papar, "lahan_terpapar")
  
  # ---------------- Katalog Metadata
  meta <- katalog(con)
  updateSelectInput(session, "ds", choices = setNames(meta$dataset_id, paste(meta$dataset_id, "-", meta$judul)))
  output$tab_meta <- renderTable({
    x <- meta[, c("dataset_id", "judul", "produsen", "tahun_data", "crs_epsg", "jumlah_fitur", "lisensi")]
    names(x) <- c("ID", "Judul", "Produsen", "Tahun", "EPSG", "Jumlah fitur", "Lisensi")
    x
  })
  output$detail_meta <- renderTable({
    req(input$ds)
    x <- meta[meta$dataset_id == input$ds, ]
    data.frame(Elemen = names(x), Isi = vapply(x, function(v) ifelse(is.na(v), "-", as.character(v)), ""),
               row.names = NULL)
  })
  output$dl_meta_csv <- downloadHandler("katalog_metadata_geoportal_malang.csv",
                                        function(file) write.csv(meta, file, row.names = FALSE, fileEncoding = "UTF-8"))
}

shinyApp(ui, server)
