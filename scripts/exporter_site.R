# Depuis la racine du projet : Rscript scripts/exporter_site.R
source("R/lire_ecg.R", encoding = "UTF-8")
scores <- read.csv("resultats/test_final/scores_finaux.csv")
intervalles <- read.csv("resultats/test_final/contrastes_HYP.csv")
courbe <- read.csv("resultats/courbe_apprentissage.csv")
meta <- read.csv(file.path(dossier_ptbxl(), "ptbxl_database.csv"))
exemple <- meta[meta$ecg_id == 1, ]
stopifnot(nrow(exemple) == 1L, exemple$strat_fold %in% 1:8)
ecg <- lire_ecg(exemple$filename_lr)
leads <- setNames(lapply(seq_len(nrow(ecg)), function(i) unname(ecg[i, ])), rownames(ecg))
stopifnot(identical(dim(ecg), c(12L, 1000L)), all(is.finite(ecg)),
          nrow(scores) == 5L, nrow(intervalles) == 2L, nrow(courbe) == 18L)
dir.create("site/donnees", recursive = TRUE, showWarnings = FALSE)
jsonlite::write_json(list(record = 1L, hz = 100L, leads = leads,
  scores = scores, intervals = intervalles, learning = courbe),
  "site/donnees/atlas.json", digits = 6, auto_unbox = TRUE)
