# À exécuter depuis la racine du dépôt, dans une session R fraîche.
options(repos = c(CRAN = "https://cloud.r-project.org"), timeout = 2400)
paquets <- c("torch", "glmnet", "languageserver")
manquants <- setdiff(paquets, rownames(installed.packages()))
if (length(manquants)) install.packages(manquants)
stopifnot(all(paquets %in% rownames(installed.packages())))

gpu <- "--gpu" %in% commandArgs(trailingOnly = TRUE)
if (gpu) {
  stopifnot(.Platform$OS.type == "windows", packageVersion("torch") == "0.17.0")
  chemin <- file.path(Sys.getenv("LOCALAPPDATA"), "neural-network-project",
                      "torch-0.17.0-cu128")
  dir.create(chemin, recursive = TRUE, showWarnings = FALSE)
  Sys.setenv(TORCH_HOME = chemin, CUDA = "12.8")
}
torch::install_torch()
cat("Ouvrir une nouvelle session R pour vérifier le moteur installé.\n")
