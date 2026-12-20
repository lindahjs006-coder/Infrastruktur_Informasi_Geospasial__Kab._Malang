# =====================================================================
# M14 Klien 2: Membaca layanan WMS & WFS GeoServer dari R (Shiny + Leaflet)
# Jalankan: shiny::runApp("wms_malang.R")   (GeoServer harus menyala)
# =====================================================================
library(shiny); library(leaflet); library(sf)

GEOSERVER_URL <- sub("/+$", "", Sys.getenv("GEOSERVER_URL", "http://localhost:8080/geoserver"))
# Workspace iig wajib sesuai layer yang dipublikasikan.
OWS <- paste0(GEOSERVER_URL, "/iig/ows")
WMS <- paste0(GEOSERVER_URL, "/iig/wms")

# WFS GetFeature (GeoJSON, EPSG:4326) dibaca langsung oleh sf
url_wfs <- paste0(OWS, "?service=WFS&version=2.0.0&request=GetFeature",
                  "&typeNames=iig:batas_kecamatan&outputFormat=application/json&srsName=EPSG:4326")
kec_wfs <- st_read(url_wfs, quiet = TRUE)

# Pop-up dan label nama kecamatan dari atribut hasil WFS
fmt <- function(x, d = 0) formatC(as.numeric(x), format = "f", digits = d, big.mark = ".", decimal.mark = ",")
popup_kec <- sprintf(paste0("<div style='font-family:Times New Roman;font-size:14px'>",
                            "<b style='font-size:15px'>Kecamatan %s</b><br>",
                            "Kode : %s<br>Ibu kota : %s<br>Luas : %s km&sup2;<br>",
                            "Penduduk : %s jiwa<br>Kepadatan : %s jiwa/km&sup2;</div>"),
                     kec_wfs$nama_kec, kec_wfs$kode_kec, kec_wfs$ibukota_kec, fmt(kec_wfs$luas_km2, 2),
                     fmt(kec_wfs$jumlah_penduduk), fmt(kec_wfs$kepadatan_jiwa_km2, 1))
titik_label <- suppressWarnings(st_point_on_surface(st_make_valid(kec_wfs)))

legenda <- function(layer, rule = NULL) paste0(WMS, "?service=WMS&version=1.1.1&request=GetLegendGraphic",
                                               "&format=image/png&layer=", layer,
                                               if (!is.null(rule)) paste0("&rule=", utils::URLencode(rule, reserved = TRUE)),
                                               "&legend_options=fontName:Times%20New%20Roman;fontSize:13;fontAntiAliasing:true")

ui <- fluidPage(
  tags$style(HTML("
    body, h2, h4, label, .form-control, table { font-family: 'Times New Roman', serif; }
    h4 { font-weight: bold; margin: 18px 0 8px 0; }
    .wfs { width: 100%; table-layout: auto; }
    .wfs td { padding: 3px 0; vertical-align: top; font-size: 14px; }
    .wfs td.isi { overflow-wrap: break-word; }
    .wfs ul.atribut { margin: 2px 0 0 0; padding-left: 18px; font-size: 14px; }
    .leg-baris { display: flex; align-items: center; margin: 4px 0; font-size: 14px; }
    .well { overflow: hidden; overflow-wrap: break-word; }
    .leg-baris img { margin-right: 8px; }
    .ket { font-size: 13px; color: #555; margin-top: 4px; }
    .wfs td.lbl { white-space: nowrap; font-weight: bold; }
    .wfs td.titik { padding: 3px 6px; }
    .wfs ul { margin: 0; padding-left: 18px; }")),
  titlePanel("Uji Klien 2: Layanan WMS/WFS GeoServer Kabupaten Malang"),
  sidebarLayout(
    sidebarPanel(width = 4,
                 radioButtons("jenis", "Jenis bahaya (SQL View, viewparams)",
                              c("Tanah Longsor", "Banjir", "Banjir Bandang")),
                 h4("Hasil WFS"),
                 uiOutput("info_wfs"),
                 h4("Legenda zona bahaya"),
                 uiOutput("leg"),
                 tags$p(class = "ket", "Gambar legenda diambil dari GeoServer (WMS GetLegendGraphic), sesuai SLD.")),
    mainPanel(width = 8, leafletOutput("peta", height = 650))))

server <- function(input, output, session) {
  output$info_wfs <- renderUI({
    baris <- function(label, isi) tags$tr(tags$td(class = "lbl", label), tags$td(class = "titik", ":"), tags$td(class = "isi", isi))
    kolom <- setdiff(names(kec_wfs), c("geometry", "geom"))
    tags$table(class = "wfs",
               baris("Operasi", "WFS GetFeature"),
               baris("Layer", "iig:batas_kecamatan"),
               baris("Format", "GeoJSON"),
               baris("CRS", "EPSG:4326"),
               baris("Jumlah fitur", paste(nrow(kec_wfs), "kecamatan")),
               tags$tr(tags$td(class = "lbl", "Atribut"), tags$td(class = "titik", ":"), tags$td("")),
               tags$tr(tags$td(colspan = 3, tags$ul(class = "atribut", lapply(kolom, tags$li)))))
  })
  
  # Hanya 3 kelas untuk jenis bahaya yang dipilih
  # Kotak warna dari GeoServer (GetLegendGraphic per aturan SLD) + nama kelas
  output$leg <- renderUI(tagList(lapply(c("Rendah", "Sedang", "Tinggi"), function(k)
    tags$div(class = "leg-baris",
             tags$img(src = legenda("iig:zona_bahaya", paste(input$jenis, "-", k))),
             paste(input$jenis, "-", k)))))
  
  output$peta <- renderLeaflet({
    leaflet() |>
      addProviderTiles("OpenStreetMap", group = "OpenStreetMap") |>
      addTiles("https://mt1.google.com/vt/lyrs=s&x={x}&y={y}&z={z}",
               attribution = "Citra &copy; Google", group = "Google Satelit") |>
      setView(112.63, -8.12, 10) |>
      addWMSTiles(WMS, layers = "iig:lahan_produktif", group = "Lahan produktif (WMS)",
                  options = WMSTileOptions(format = "image/png", transparent = TRUE, opacity = 0.8)) |>
      addWMSTiles(WMS, layers = "iig:permukiman", group = "Permukiman (WMS)",
                  options = WMSTileOptions(format = "image/png", transparent = TRUE)) |>
      addWMSTiles(WMS, layers = "iig:zona_per_jenis", group = "Zona bahaya (WMS)", layerId = "zona",
                  options = WMSTileOptions(format = "image/png", transparent = TRUE, opacity = 0.75,
                                           viewparams = "jenis:Tanah Longsor")) |>
      addPolygons(data = kec_wfs, group = "Batas kecamatan (WFS)", color = "#222222", weight = 1.5,
                  fill = TRUE, fillOpacity = 0, label = ~nama_kec, popup = popup_kec,
                  highlightOptions = highlightOptions(weight = 3, color = "#d62728", bringToFront = FALSE)) |>
      addLabelOnlyMarkers(data = titik_label, label = ~nama_kec, group = "Nama kecamatan (WFS)",
                          labelOptions = labelOptions(noHide = TRUE, direction = "center", textOnly = TRUE,
                                                      style = list("font-family" = "Times New Roman", "font-weight" = "bold",
                                                                   "font-size" = "12px", "color" = "#222",
                                                                   "text-shadow" = "0 0 3px #fff, 0 0 3px #fff"))) |>
      addLayersControl(baseGroups = c("OpenStreetMap", "Google Satelit"),
                       overlayGroups = c("Zona bahaya (WMS)", "Permukiman (WMS)",
                                         "Lahan produktif (WMS)", "Batas kecamatan (WFS)",
                                         "Nama kecamatan (WFS)"),
                       options = layersControlOptions(collapsed = FALSE)) |>
      hideGroup(c("Permukiman (WMS)", "Lahan produktif (WMS)"))
  })
  
  # Ganti jenis bahaya tanpa menggambar ulang seluruh peta
  observeEvent(input$jenis, ignoreInit = TRUE, {
    leafletProxy("peta") |>
      removeTiles("zona") |>
      addWMSTiles(WMS, layers = "iig:zona_per_jenis", group = "Zona bahaya (WMS)", layerId = "zona",
                  options = WMSTileOptions(format = "image/png", transparent = TRUE, opacity = 0.75,
                                           viewparams = paste0("jenis:", input$jenis)))
  })
}

shinyApp(ui, server)
