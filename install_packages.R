# Jalankan sekali di RStudio atau Rscript dari root repository.
packages <- c("shiny", "leaflet", "sf", "DBI", "RPostgres")
missing <- packages[!vapply(packages, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing)) install.packages(missing, repos = "https://cloud.r-project.org")
message("Paket R: ", paste(packages, collapse = ", "))
