# Chargement mobile avant extension du catalogue

Sur le build de référence `57a71cd` du 24 décembre 2026, la première recherche « Mégane dCi » aboutit en **9,14 s à froid** et **2,61 s à chaud** en médiane sur le profil ci-dessous. Le moteur CanvasKit représente 64,9 % du poids initial compressé, le catalogue 8,4 %. Réduire le catalogue seul aura un effet limité sur le volume initial. Mesurer aussi le coût de son décodage avant d’ajouter des lots.

## Ce qui est mesuré

Les deux durées partent du début de navigation. La première s’arrête à l’événement Flutter `flutter-first-frame`, qui peut encore montrer le chargement. La seconde inclut l’affichage du catalogue, un clic automatisé sur la suggestion « Mégane dCi » et l’apparition du compteur de 20 résultats dans l’arbre d’accessibilité. Elle comprend l’attente de Playwright. **Ce n’est pas le temps de calcul isolé du filtre.**

| Paire | Premier rendu à froid (ms) | Résultat à froid (ms) | Premier rendu à chaud (ms) | Résultat à chaud (ms) |
|---|---:|---:|---:|---:|
| 1 | 8 110 | 10 077 | 1 249 | 2 731 |
| 2 | 7 529 | 9 200 | 1 255 | 2 571 |
| 3 | 7 399 | 9 104 | 1 203 | 2 617 |
| 4 | 7 439 | 9 014 | 1 164 | 2 534 |
| 5 | 7 498 | 9 137 | 1 092 | 2 614 |
| **Médiane** | **7 498** | **9 137** | **1 203** | **2 614** |

Chaque paire commence par un contexte Chromium vierge. La seconde navigation revient à la même adresse dans ce contexte après une page blanche. Les cinq mesures à froid comptent chacune neuf transferts HTTP de taille positive et les cinq à chaud zéro. La page et ses données sont reconstruites à chaque fois. Le cache chaud ne garantit pas un fonctionnement hors connexion.

## Ressources demandées au démarrage

Octets de contenu, sans en-têtes HTTP. Une entrée par chemin demandé, gzip niveau 6 appliqué indépendamment. Les autres variantes de moteur, symboles et fichiers du répertoire de compilation ne participent pas à cette navigation.

| Ressource | Brut | Gzip |
|---|---:|---:|
| index.html | 695 | 433 |
| flutter_bootstrap.js | 14 055 | 5 544 |
| main.dart.js | 2 604 666 | 768 579 |
| canvaskit/chromium/canvaskit.js | 86 270 | 27 336 |
| canvaskit/chromium/canvaskit.wasm | 5 463 539 | 2 076 847 |
| assets/FontManifest.json | 158 | 115 |
| assets/fonts/MaterialIcons-Regular.otf | 1 552 | 966 |
| assets/fonts/fallback/Roboto-Regular.ttf | 171 676 | 90 416 |
| assets/assets/ademe.json | 2 754 744 | 271 737 |
| **Total** | **11 097 355** | **3 241 973** |

## Reproduire sans télémétrie

Depuis la [racine préparée](../README.md), utiliser Chromium et le paquet Python Playwright installés dans l’environnement de test. La variable `CHROMIUM` peut indiquer l’exécutable. Aucun service externe ni modification des dépendances Flutter ne sont nécessaires pour la mesure.

```bash
CI=true GITHUB_REPOSITORY=OpenCarHistory/app bash tools/check.sh
python3 tools/measure_mobile.py
```

[Le script](../tools/measure_mobile.py) sert le build de production sur un port éphémère de la boucle locale sous `/app/`. Il ne journalise pas les requêtes. Il s’arrête à la fin de la mesure. Seules les données publiques du catalogue interviennent.

- Profil de référence sous Linux x86_64, limite de deux processeurs et 8 Gio, Flutter 3.50.4, Python 3.12, Playwright 1.62.0, Chromium 156.0.8078.79 sans interface.
- Fenêtre mobile de 360 × 800 pixels CSS, densité 2, tactile, langue française, accessibilité Flutter activée, workers de service désactivés et cache HTTP local d’une heure.
- Connexion lente simulée via Chromium, débit de 4 Mbit/s dans chaque sens, latence configurée de 100 ms. Aucun ralentissement artificiel du processeur. La compression initiale du serveur et les effets de chauffe du moteur peuvent influencer la première paire.
- Le serveur local n’émule ni TLS, ni le cache de GitHub Pages, ni le matériel d’un iPhone ou d’un Android. Ne pas extrapoler ces temps à un appareil physique. Si le catalogue ou le texte du compteur change, contrôler la nouvelle recherche et adapter explicitement le résultat attendu avant de comparer.

## Seuils de revue proposés

1. Au-delà de **+20 % de poids initial gzip** par rapport à cette référence (à partir de 3 890 368 octets), demander une justification dans la PR et étudier le chargement différé des éditions.
2. Si une médiane de rendu ou de premier résultat augmente de plus de **20 %**, rejouer cinq paires sur la base et la branche sur la même machine libre, avec les mêmes versions et réglages. Si l’écart se confirme, expliquer ou corriger la régression avant validation. Conserver les valeurs individuelles. Ne pas déduire un percentile fiable de cinq essais.
3. Pour évaluer une future optimisation du filtre, mesurer séparément au moins 30 recherches après chargement. L’objectif proposé de 300 ms au 95e percentile ne s’applique pas au chronomètre de navigation ci-dessus.
