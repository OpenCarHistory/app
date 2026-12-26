# Recette mobile et accessibilité

Dans le catalogue, les deux modes de recherche restent accessibles en paysage. Sous 400 px de hauteur disponible ou avec un texte de 16 px agrandi à 24 px ou plus, utiliser le bouton « Mode de recherche » à gauche du champ. Changer de mode efface la requête et garde les fiches cochées. Fermer le clavier pour afficher la barre de comparaison.

## Essais reproductibles

Utiliser uniquement les exemples du catalogue et des valeurs fictives. Exécuter `CI=true GITHUB_REPOSITORY=OpenCarHistory/app bash tools/check.sh`. Pour rejouer les tests ciblés, utiliser `flutter --no-version-check test --no-pub test/accessibility_test.dart`.

- Aux largeurs 320, 360 et 390 px, rechercher une version au libellé long, la cocher, pivoter et passer à la recherche par CNIT. Vérifier que « Voir la fiche » reste accessible. Revenir en portrait, agrandir le texte à 200 % et simuler 310 px occupés par le clavier. Essayer « Effacer », fermer le clavier, ouvrir la fiche et revenir avec Échap.
- Comparer deux versions et inverser les colonnes. Le nom accessible d’une valeur inclut le champ et sa position. Vérifier que la position suit la valeur après inversion. Une comparaison reste lisible sans couleur grâce aux signes des écarts et aux mentions gauche et droite.
- Injecter une ligne incomplète. Le message « Catalogue indisponible » doit être annoncé comme une mise à jour. Ouvrir « Mes dossiers », puis utiliser Tab et Entrée pour revenir au message. Le test contrôle la région dynamique et la navigation, sans évaluer la restitution vocale.

## Effacer un dossier à 200 %

Avant correction, les confirmations d’effacement débordaient aux trois largeurs simulées. À 320 px, le débordement vertical atteignait 360 px. Après rotation, « Annuler » ou « Confirmer l’effacement » pouvait être hors d’atteinte. Le titre, le message et les boutons défilent maintenant ensemble. La même présentation sert à supprimer un contrôle, un relevé HistoVec ou un entretien, et à confirmer un regroupement dans la chronologie.

Rejouer les trois tests avec `flutter --no-version-check test --no-pub test/accessibility_test.dart --plain-name "Confirmer"`. Les tests utilisent deux versions fictives distinctes, aux largeurs de 320, 360 et 390 px avec texte à 200 %.

1. Ouvrir « Effacer ce dossier » dans B. Vérifier que la confirmation désigne bien B. Pivoter en paysage et faire défiler jusqu’à « Annuler ». B doit rester intact.
2. Recommencer et confirmer. B est vide. Revenir en portrait et vérifier que A a gardé sa saisie.
3. Depuis A, choisir « Effacer les deux dossiers ». Fermer avec Échap puis recommencer avec une hauteur de clavier simulée de 310 px. Tab doit atteindre « Annuler » avant le bouton de confirmation. Entrée doit fermer la boîte et conserver A.
4. Vérifier que seul le choix explicite « Confirmer l’effacement » vide les deux dossiers. Les fiches cochées du catalogue restent disponibles.

## Comparer deux documents et confirmer une action

Rejouer les essais avec `flutter --no-version-check test --no-pub test/dialog_test.dart`. L’application adapte le défilement à la hauteur disponible après ouverture du clavier et à la taille du texte. Sur une fenêtre haute avec du texte courant, les boutons restent accessibles au bas de la boîte pendant la lecture d’une adresse longue.

1. Dans « Mes dossiers », ouvrir « Comparer · VIN » et utiliser uniquement les [chaînes fictives de la recette](../tools/check_identifiers.py). À 200 %, pivoter en paysage, laisser le clavier ouvert et faire défiler la boîte. Les deux champs doivent rester accessibles et masqués. Annuler, recommencer et comparer. Seul le résultat de la comparaison reste dans le dossier.
2. Avec la taille de texte habituelle, saisir une plaque fictive. Vérifier que l’ouverture du clavier garde la saisie masquée et le focus sur le même champ. Annuler pour fermer la boîte.
3. À 200 %, réduire la fenêtre pendant la lecture des avertissements de « Notice ADEME », « Enregistrer en PDF » et « Supprimer la copie publique ». Faire défiler jusqu’à « Annuler ». Aucun site ne doit s’ouvrir, aucune impression ne doit démarrer et la copie publique doit rester disponible. Les tests simulent ensuite chaque confirmation et vérifient que seule l’action choisie est exécutée une fois.

Avant correction, à 640 × 320 px avec 180 px de clavier simulé, le premier champ masqué restait hors d’atteinte. À 320 × 260 px, les confirmations d’impression et de lien débordaient de 52 et 12 px respectivement. La suppression de la copie publique est couverte à titre préventif. Les tests de widgets ne valident ni les claviers système ni les dialogues natifs du navigateur.

## Contraste

Rapports de luminance relative sRGB calculés sur les couleurs opaques du catalogue, arrondis au centième. Le seuil de référence pour le texte courant est 4,5 pour 1.

| Premier plan | Fond | Rapport |
|---|---|---|
| Encre #112F35 | Blanc #FFFFFF | 14,17 |
| Encre #112F35 | Menthe #B4F1D5 | 11,12 |
| Vert #006857 | Blanc #FFFFFF | 6,74 |
| Vert #006857 | Papier #F3F5F2 | 6,14 |

Ce relevé couvre les couleurs indiquées. Les thèmes système, états désactivés et contours de focus nécessitent une vérification distincte.

## Corriger un relevé sur petit écran

Dans « Mes dossiers », choisir A et utiliser uniquement les exemples fictifs ci-dessous. Agrandir le texte à 200 % si le système le permet. À chaque enregistrement refusé, vérifier que le formulaire montre le champ à corriger et son message. Après correction, vérifier la valeur enregistrée.

1. Choisir « Ajouter un contrôle » puis « PV consulté ». Sélectionner « Défavorable · critique ». Saisir le 31/02/2024 puis enregistrer. Vérifier le format demandé et corriger au 29/02/2024. Le résultat doit rester lisible et inchangé.
2. Dans les relevés HistoVec, ajouter une « Situation administrative » et sélectionner « Aucun gage ni opposition signalé ». Dater le constat du 05/04/2024 et la consultation du 03/04/2024. Enregistrer, lire l’erreur, corriger la consultation au 08/04/2024 puis confirmer la transcription et enregistrer.
3. Dans « Préparer ma visite », ajouter un entretien. Choisir « Carnet d’entretien », laisser « unité inconnue » et vérifier que les deux libellés sont lisibles. Saisir 03/2024 pour le fait et 01/01/2024 pour la consultation. Enregistrer, puis pivoter en paysage. Corriger la consultation au 03/04/2024 et enregistrer. Le mois du fait doit rester inchangé.
4. Revenir au dossier et vérifier que B reste vide.

Les neuf tests de `flutter --no-version-check test --no-pub test/record_accessibility_test.dart` simulent 320, 360 et 390 px avec texte à 200 %. Ils vérifient la hauteur nécessaire aux valeurs, les messages sans troncature et leur position après validation. Pour l’entretien, ils simulent aussi la rotation avec 150 px de clavier. Les mesures de la police de test ne prédisent pas la hauteur des caractères sur un appareil réel.

## À contrôler sur téléphone

Les tests de widgets simulent la fenêtre, le clavier et la taille du texte. Ils ne reproduisent pas un téléphone physique. La lecture de l’arbre d’accessibilité Web ne valide pas la restitution par un lecteur d’écran.

1. Sur iPhone avec VoiceOver puis sur Android avec TalkBack, atteindre la recherche par balayage, changer de mode, saisir une requête fictive sans résultat et l’effacer.
2. Rechercher « Mégane dCi », sélectionner deux versions, ouvrir le comparatif et inverser. Vérifier à voix haute le champ, la valeur et la position de chaque colonne, puis le retour du focus à la fermeture.
3. Ouvrir « Mes dossiers », renseigner une version fictive, corriger un kilométrage invalide et relire la synthèse à 200 %. Vérifier la portée des messages, la visibilité du focus et l’accès aux actions en portrait et paysage, clavier ouvert puis fermé.
4. Consigner appareil, OS, navigateur, lecteur, étape et écart. Ne joindre ni document, ni identifiant, ni capture de saisie personnelle.

## Résultats locaux

Sur Linux x86-64, Flutter 3.50.4 et Chromium 156 sans interface graphique, les tests de widgets du catalogue et de l’effacement passent. Avec les interactions tactiles simulées et l’arbre d’accessibilité activé, les bascules modèle → CNIT → modèle ont été rejouées à 640 × 320, 720 × 360 et 844 × 390 après rotation. Avant correction, ces trois vues perdaient le sélecteur. L’accueil vide, l’erreur de chargement, une fiche avec des champs absents et deux versions comparées ont aussi été contrôlés à 320 px.

La restitution vocale et le clavier virtuel sur téléphone physique restent à tester. Le retour par Tab et Entrée est couvert sur le trajet dossier → erreur. L’ordre de focus complet sur téléphone reste à parcourir.
