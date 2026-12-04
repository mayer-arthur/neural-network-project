# neural-network-project

Expérience en biostatistique sur le jeu PTB-XL v1.0.3. La question est de comparer cinq catégories diagnostiques à partir de la dérivation II seule ou des douze dérivations d’un ECG. Ce dépôt prépare la lecture des signaux et l’environnement de calcul.

## Site interactif bilingue

[Ouvrir Atlas ECG en français](https://mayer-arthur.github.io/neural-network-project/) · [Open Atlas ECG in English](https://mayer-arthur.github.io/neural-network-project/en/)

Le bouton FR/EN conserve la page en cours. L’explorateur de signal affiche un extrait réel d’entraînement sous douze dérivations. La carte du réseau décrit les opérations des deux configurations testées. Les graphiques de résultats lisent les scores agrégés du projet.

| Dossier | Contenu |
| --- | --- |
| `R/` | Fonctions de lecture des ECG, cohortes et métriques |
| `scripts/` | Préparation, entraînement, évaluation et export des données du site |
| `resultats/` | Tableaux et figures de validation et de test |
| `rapports/` | [Rapport Quarto](rapports/rapport-ecg.qmd), [HTML autonome](rapports/rapport-ecg.html) et [protocole du test final](rapports/protocole-test-final.md) |
| `site/` | Configuration Quarto et [accueil français](site/index.qmd) |
| `site/fr/` et `site/en/` | Pages du signal, du réseau et des résultats dans chaque langue ; l’accueil anglais se trouve dans `en/index.qmd` |
| `site/assets/` | Feuille de style, composants JavaScript, icône et polices avec licences |
| `site/donnees/` | Données de présentation exportées par R pour les visualisations |
| `site/_site/` | Rendu HTML généré localement ; la branche `gh-pages` sert ce contenu |

Depuis la racine du dépôt, `quarto render site` construit le site avec les données versionnées. Pour actualiser ces données après une nouvelle analyse, lancer d’abord `Rscript scripts/exporter_site.R`. Pour régénérer le rapport autonome, utiliser `quarto render rapports/rapport-ecg.qmd`.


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

## Reproduire la courbe d’apprentissage

Les cohortes de 500, 2 000 et 8 000 patients sont emboîtées. Chaque patient fournit un ECG annoté. Les deux modèles utilisent les plis 1 à 8 pour l’entraînement et les mêmes 1 667 patients du pli 9 pour la validation, après exclusion des 250 patients du premier pilote. Le pli 10 est réservé au test final.

Pour chaque taille, les deux réseaux (dérivation II ou douze dérivations) suivent douze époques avec trois initialisations. La pénalisation de chaque régression ridge est choisie par validation croisée interne à cinq plis. La comparaison repose sur la précision moyenne par catégorie.

Depuis PowerShell, à la racine du projet :

```powershell
$rscript = 'C:/Program Files/R/R-4.4.3/bin/Rscript.exe'
foreach ($n in 500, 2000, 8000) {
    & $rscript scripts/comparer_derivations.R --replication "--patients=$n"
    if ($LASTEXITCODE -ne 0) { throw "Échec de l’entraînement du réseau" }
    & $rscript scripts/comparer_logistique.R "--patients=$n"
    if ($LASTEXITCODE -ne 0) { throw "Échec de la régression ridge" }
}
& $rscript scripts/resumer_courbe.R
```

Les [scores par catégorie](resultats/courbe_apprentissage.csv) et la [courbe à douze dérivations](resultats/courbe_apprentissage.png) rassemblent les trois tailles.

Source : [Wagner et coll., PTB-XL v1.0.3, PhysioNet](https://doi.org/10.13026/kfzx-aw45).

## Ateliers du site

Les pages de contexte, de comparaison par ECG, de seuils et de galerie existent en français et en anglais. Depuis la racine, la commande suivante reproduit les deux entraînements de la graine 2027 et exporte leurs activations et les effectifs par seuil pour les 1 667 patients de validation.

```sh
Rscript scripts/comparer_derivations.R --replication --patients=8000 --laboratoire
quarto render site
```

La fonction d’export se trouve dans `R/exporter_laboratoire.R`. Les pages chargent le résumé `site/donnees/laboratoire.json`, puis uniquement le fichier de l’ECG ouvert dans `site/donnees/cas/`. Les résultats du test final suivent le protocole dans `rapports/`.
