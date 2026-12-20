# Jalankan dari root repository: Rscript run_geoportal.R
if (file.exists(".Renviron")) readRenviron(".Renviron")
shiny::runApp("app", host = "127.0.0.1", port = 3838)
