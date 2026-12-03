dossier_ptbxl <- function() {
  cache <- Sys.getenv("LOCALAPPDATA", unset = path.expand("~/.cache"))
  Sys.getenv("PTBXL_DIR", unset = file.path(cache, "neural-network-project", "ptb-xl-1.0.3"))
}

lire_ecg <- function(chemin_lr, dossier = dossier_ptbxl()) {
  # Format WFDB utilisé par PTB-XL v1.0.3, signaux à 100 Hz.
  base <- file.path(dossier, chemin_lr)
  header <- readLines(paste0(base, ".hea"), warn = FALSE)
  champs <- strsplit(trimws(header), "[[:space:]]+")
  config <- champs[[1]]
  n_leads <- as.integer(config[2])
  n_samples <- as.integer(config[4])
  signaux <- champs[1L + seq_len(n_leads)]
  champ <- function(i) vapply(signaux, "[", character(1), i)
  calibration <- strcapture("^([0-9.]+)\\((-?[0-9]+)\\)/mV$", champ(3),
                            list(gain = double(), zero = integer()))
  stopifnot(as.numeric(config[3]) == 100, n_samples == 1000, n_leads == 12,
            all(champ(2) == "16"), all(calibration$gain > 0),
            !anyNA(calibration), length(unique(champ(1))) == 1)
  brut <- readBin(paste0(base, ".dat"), "integer", n = n_leads * n_samples,
                  size = 2, signed = TRUE, endian = "little")
  stopifnot(length(brut) == n_leads * n_samples)
  brut[brut == -32768L] <- NA_integer_
  matrice <- matrix(brut, nrow = n_leads,
                    dimnames = list(champ(9), NULL))
  sweep(sweep(matrice, 1, calibration$zero, "-"), 1, calibration$gain, "/")
}
