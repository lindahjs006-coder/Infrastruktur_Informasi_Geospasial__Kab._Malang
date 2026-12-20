# Jalankan dari root repository: Rscript run_wms.R
if (file.exists(".Renviron")) readRenviron(".Renviron")
shiny::runApp("app/wms_malang.R", host = "127.0.0.1", port = 3839)
