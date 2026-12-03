source("R/lire_ecg.R")
stopifnot(requireNamespace("glmnet", quietly = TRUE),
          requireNamespace("languageserver", quietly = TRUE),
          requireNamespace("torch", quietly = TRUE))
meta <- read.csv(file.path(dossier_ptbxl(), "ptbxl_database.csv"))
stopifnot(!anyDuplicated(meta$ecg_id), !anyNA(meta$patient_id),
          !anyNA(meta$strat_fold), setequal(meta$strat_fold, 1:10),
          !anyDuplicated(unique(meta[c("patient_id", "strat_fold")])$patient_id))
ecg <- lire_ecg(meta$filename_lr[1])
stopifnot(identical(dim(ecg), c(12L, 1000L)), "II" %in% rownames(ecg))
device <- if (torch::cuda_is_available()) "cuda" else "cpu"
x <- torch::torch_tensor(ecg, dtype = torch::torch_float(), device = device)
stopifnot(is.finite(as.numeric(x$abs()$mean()$cpu())))
cat(sprintf("%d ECG, %d patients, 10 plis sans chevauchement.\n",
            nrow(meta), length(unique(meta$patient_id))))
cat(sprintf("ECG lu : %d dérivations x %d points. Calcul torch : %s.\n",
            nrow(ecg), ncol(ecg), device))
