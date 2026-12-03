# Protocole du test final PTB-XL

Défini avant le calcul des scores du pli 10. Les 8 000 patients et les lots sont ceux de la dernière courbe d’apprentissage, dans les plis 1 à 8. Le pli 9 a servi à développer le protocole. Pour le pli 10, garder tous les patients ayant au moins un ECG avec une annotation diagnostique parmi les cinq classes. Tirer un de leurs ECG admissibles avec la graine 2034. Vérifier l’absence de chevauchement des patients.

Réentraîner le CNN avec les paramètres de l’essai à 8 000 patients, 12 époques et les graines 2027, 2028 et 2029. Pour la ridge, utiliser les mêmes 11 caractéristiques par dérivation et la même sélection de pénalisation sur cinq plis internes d’entraînement. Garder les configurations II seule et 12 dérivations.

Pour l’hypertrophie, estimer deux contrastes de précision moyenne (AP) : CNN 12 dérivations moins CNN II, et CNN 12 dérivations moins ridge 12 dérivations. Pour le CNN, moyenner les AP des trois entraînements. Estimer des intervalles percentiles ponctuels à 95 % avec 2 000 tirages bootstrap appariés de patients (graine 2035). Présenter les quatre autres catégories et la moyenne macro à titre descriptif. Aucun seuil de décision à choisir. L’incertitude estimée concerne les patients du test pour ces entraînements.

Depuis la racine du projet, lancer via Rscript, dans cet ordre, les commandes suivantes (les deux premières peuvent s’exécuter en parallèle).

```text
Rscript scripts/comparer_derivations.R --replication --patients=8000 --test-final
Rscript scripts/comparer_logistique.R --patients=8000 --test-final
Rscript scripts/resumer_test_final.R
```
