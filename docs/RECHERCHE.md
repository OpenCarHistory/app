# Chercher une version

Dans « Marque et modèle », rechercher par exemple `Mégane dCi`. Dans « CNIT (D.2.1) », saisir tout ou partie du code de type. Les égalités passent avant les correspondances partielles et toutes les lignes restent disponibles. Un code partagé peut couvrir plusieurs variantes. Ne pas saisir de plaque ni de VIN dans la recherche.

Le bouton « Filtres » à droite de la saisie permet de combiner énergie, code de boîte, plage de puissance en kW (bornes incluses) et édition. Les codes inconnus restent bruts. Un critère actif écarte les versions où la valeur manque. L’édition de mars 2015 est la seule chargée. La date d’édition ne date ni la fabrication ni l’immatriculation.

Changer de mode vide la saisie. Les filtres restent actifs. Réinitialiser les filtres conserve le texte saisi et les fiches cochées. « Vider » retire les sélections. Une recherche infructueuse ne prouve pas qu’un modèle n’existe pas.

Chaque fiche et le comparatif donnent la provenance, la licence déclarée et la notice publique disponible pour leur édition. L’ouverture du site nécessite une confirmation. Aucun texte de recherche ne figure dans le lien.

## Carte grise ou plaque seule ?

Ouvrir le guide depuis la recherche vide, la recherche sans résultat, une fiche ou le comparatif. Avec la seule plaque, demander la marque et le modèle, puis éventuellement le code D.2.1. Ne pas demander de photo du certificat. Le guide n’a aucun champ de saisie et ne fait aucune requête.

L’encadré fictif reprend uniquement le repère « D.2.1 · CNIT » déjà utilisé dans la recherche. Les autres indications du comparatif décrivent les colonnes du [catalogue](CATALOGUE.md). Avant d’étendre le schéma, vérifier les définitions et l’applicabilité des rubriques dans l’[arrêté du 9 février 2009](https://www.legifrance.gouv.fr/loda/id/JORFTEXT000020237165/) et la [directive 1999/37/CE](https://eur-lex.europa.eu/legal-content/FR/TXT/?uri=CELEX:31999L0037). Ces deux références restent à consulter, leur accès a été refusé dans l’environnement de préparation.

**Essai avec le catalogue de mars 2015.** Rechercher le CNIT de type public `M10LEXVP000Y688`, cocher les deux lignes et ouvrir « Comparer les 2 ». La virgule et le point dans les variantes ne prouvent pas une différence mécanique. Inverser les colonnes, ouvrir et fermer le guide. Les deux lignes restent dans l’ordre choisi et le statut reste « Version à confirmer ».

Le comparatif propose une vérification à la fois, en privilégiant le CNIT puis les caractères du type, de la variante et de la version. Les valeurs manquantes ne départagent jamais les candidats. Parmi les 61 paires de CNIT partagés de cette édition, le [test du guide](../test/registration_guide_test.dart) distingue trois cas.

- 57 paires présentent les mêmes codes d’énergie dans un ordre différent. Pour 18 d’entre elles la puissance diffère également. Demander à quelle énergie correspond chaque puissance, sans conclure sur le seul ordre des codes.
- Trois paires diffèrent par la ponctuation du type, de la variante et de la version.
- Une paire présente des caractères alphanumériques distincts dans ce champ. Relire ces caractères avec le vendeur.

## Lire le comparatif

Les écarts suivent l’ordre des colonnes, droite moins gauche. « Inverser les colonnes » modifie cet ordre dans le comparatif ouvert, sans modifier la sélection. La puissance en kW, la masse minimale en kg et le rapport ch/t se comparent quand les deux valeurs sont disponibles. La consommation et les émissions restent visibles séparément puisque le schéma v1 ne donne pas les cycles de mesure. Les conversions sont effectuées avant arrondi à l’affichage.

Pour préparer les questions au constructeur, consulter le [guide de vérification des rappels](RAPPELS.md).
