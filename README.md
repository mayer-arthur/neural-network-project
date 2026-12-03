# neural-network-project

Expérience en biostatistique sur le jeu PTB-XL v1.0.3. La question est de comparer cinq catégories diagnostiques à partir de la dérivation II seule ou des douze dérivations d’un ECG. Ce dépôt prépare la lecture des signaux et l’environnement de calcul.

## Environnement vérifié

R 4.4.3, torch 0.17.0 (CUDA 12.8), glmnet 4.1-10, languageserver 0.3.17 et Quarto 1.5.57. La RTX 3070 de 8 Gio est activée par le fichier local `.Renviron`. Les données et les réglages propres à ce PC restent en dehors du suivi Git.

## Commencer sur ce PC

Ouvrir ce dossier dans VS Code, puis choisir **R: Create R terminal** dans la palette de commandes. Depuis la racine du projet, exécuter dans R :

```r
source("scripts/verifier.R", encoding = "UTF-8")
```

Pour afficher le premier ECG en millivolts :

```r
source("R/lire_ecg.R", encoding = "UTF-8")
meta <- read.csv(file.path(dossier_ptbxl(), "ptbxl_database.csv"))
ecg <- lire_ecg(meta$filename_lr[1])
plot((seq_len(ncol(ecg)) - 1) / 100, ecg["II", ], type = "l",
     xlab = "Temps (s)", ylab = "Dérivation II (mV)")
```

## Installation et données

Sur Windows, les dépendances R sont `torch`, `glmnet` et `languageserver`. Le script de préparation des données utilise Python 3 et curl. Depuis la racine du projet :

```powershell
Rscript scripts/installer.R
py -3 scripts/preparer_donnees.py
Rscript scripts/verifier.R
```

Le premier script installe les paquets manquants et le moteur CPU. Pour reproduire le moteur Windows de cette machine avec R torch 0.17.0 et un pilote NVIDIA compatible, lancer `Rscript --vanilla scripts/installer.R --gpu`, puis définir `TORCH_HOME` sur le dossier `%LOCALAPPDATA%/neural-network-project/torch-0.17.0-cu128` dans une nouvelle session. Si `Rscript` est absent du PATH Windows, utiliser l’exécutable `bin/Rscript.exe` de son installation R.

Les données résident par défaut dans `%LOCALAPPDATA%/neural-network-project/ptb-xl-1.0.3`. La variable `PTBXL_DIR` permet de choisir un autre dossier. Le script conserve l’archive officielle, extrait les signaux à 100 Hz, les métadonnées et la licence, puis vérifie les fichiers extraits avec les empreintes SHA-256 de PhysioNet.

## Protocole prévu

Utiliser les plis 1 à 8 pour l’entraînement, le pli 9 pour la validation et réserver le pli 10 à l’évaluation finale. L’installation vérifie que chaque patient appartient à un seul pli. La comparaison des modèles commencera lors de la prochaine séance.

Source : [Wagner et coll., PTB-XL v1.0.3, PhysioNet](https://doi.org/10.13026/kfzx-aw45).
