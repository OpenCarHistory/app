# Fiches du catalogue · schéma v1

Une édition correspond à une ressource figée, dans son ordre d’origine. Le fichier [ADEME](../assets/ademe.json) reste un tableau JSON sans en-tête. Le descripteur `march2015` dans [le lecteur](../lib/car.dart) associe explicitement le fichier, le libellé et la version du schéma. La version décrit la structure, indépendamment de la date des données.

| Identifiant | Règle | Exemple |
|---|---|---|
| Source | Code stable du fournisseur, sans barre oblique | `ademe` |
| Édition | Code unique dans la source, sans barre oblique | `2015-03` (édition 40) |
| Ligne | Source, édition et rang dans le tableau **avant** recherche ou tri, à partir de 1 | `ademe/2015-03/1` |

Conserver le rang même si deux lignes sont identiques. Un CNIT ou un TVV sert à rechercher des candidats. L’identité de ligne ne prouve aucune identité de véhicule. La date d’édition ne date ni la fabrication ni l’immatriculation.

## Contrat des onze positions

Le [convertisseur](../tools/catalog.py) sélectionne les colonnes CSV par nom dans l’ordre de `FIELDS`, enlève les espaces de bord et ne dédoublonne rien. `Car.raw` conserve intégralement ces onze **chaînes** dans une liste non modifiable, y compris les codes et les séparateurs décimaux. Le CSV original n’est pas reconstitué.

| Index JSON | Colonne CSV | Accesseur Dart | Interprétation |
|---|---|---|---|
| 0 | lib_mrq_doss | make | Marque, texte obligatoire |
| 1 | dscom | name | Désignation commerciale, texte obligatoire |
| 2 | cnit | cnit | CNIT, texte obligatoire |
| 3 | energ | energyCode | Code énergie, texte. Un code inconnu reste affiché tel quel |
| 4 | puiss_max | kw | Puissance maximale en kW, décimal |
| 5 | masse_ordma_min | mass | Masse minimale en ordre de marche en kg, décimal positif |
| 6 | masse_ordma_max | maxMass | Masse maximale en ordre de marche en kg, décimal positif |
| 7 | conso_mixte | consumption | Consommation mixte homologuée en L/100 km, décimal |
| 8 | co2_mixte | co2 | CO₂ mixte en g/km, décimal |
| 9 | typ_boite_nb_rapp | gearbox | Code de boîte et rapports, texte |
| 10 | tvv | tvv | Type, variante, version, texte |

- **Structure** — une racine autre qu’un tableau non vide, une ligne courte ou longue, une cellule non textuelle (même `null`) ou un texte obligatoire vide invalident le lot. Aucun résultat partiel. L’interface indique que le catalogue est indisponible. Une colonne CSV hors sélection est ignorée à la conversion. Une colonne JSON supplémentaire n’a pas de signification définie en v1 et entraîne un refus.
- **Absence** — chaîne vide en position facultative. Une chaîne non vide sans interprétation numérique valide reste identifiable dans `raw`. Dans les deux cas, la mesure vaut `null` et l’interface affiche « Non renseigné ». Le lot ne permet pas de distinguer systématiquement « sans objet » et « inconnu ».
- **Décimaux** — chiffres, suivis éventuellement d’un point ou d’une virgule et de chiffres. Rejeter les valeurs négatives ou non finies et les masses nulles. Un zéro de consommation ou d’émissions reste zéro. Aucune conversion implicite d’unité ou de cycle.
- **Calculs** — chevaux métriques = kW × 1,3596216173. Rapport ch/t = ch × 1 000 / masse minimale en kg, sans arrondi intermédiaire. La borne supérieure ne remplace jamais une borne minimale absente. Afficher la masse minimale seule si la borne supérieure est absente ou identique. Ne pas afficher un intervalle inversé. Pour un hybride, ne pas déduire une puissance cumulée.

## Compatibilité et révision

Le contrôle local vérifie les effectifs de mars 2015 (20 880 lignes, 20 819 CNIT distincts) et l’empreinte du JSON figé, distincte de celle du ZIP. Un échange de colonnes textuelles ou un tri peut être invisible au lecteur positionnel. L’empreinte en préparation protège contre cette dérive. La lecture dans le navigateur vérifie la structure, sans recalculer l’empreinte.

- **#4** — attribuer un autre descripteur et un fichier distinct à chaque nouvelle édition, y compris une correction qui modifie les lignes ou leur ordre. Figer les empreintes, droits, unités et correspondances. Décoder séparément avant de réunir les candidats. Une structure incompatible demande un nouveau lecteur et une nouvelle version explicite. Rejeter une version inconnue.
- **#5** — contrôler par édition les colonnes originales, valeurs invalides ou absentes, codes inconnus, bornes incohérentes et collisions. Les deux valeurs de masse restent accessibles indépendamment. Les contrôles statistiques ne doivent pas renuméroter les lignes.
- **#7** — lire la provenance sur chaque fiche via `car.edition`. Compléter les descripteurs avec les références publiques et mentions vérifiées avant d’exposer plusieurs éditions ensemble.

Rejouer les tests locaux et la compilation avec `CI=true GITHUB_REPOSITORY=OpenCarHistory/app bash tools/check.sh` après la [préparation](../README.md). Les tests utilisent le lot inclus et deux éditions fictives, sans accès à un catalogue distant.

## Qualité par édition

`python3 tools/catalog.py` produit un rapport JSON agrégé hors ligne, également exécuté par `tools/check.sh` avec les tests synthétiques. Pour mars 2015, 20 880 lignes, 20 819 CNIT distincts et 61 codes partagés. La puissance, la consommation mixte et le CO₂ manquent chacun sur 56 lignes (0,2682 %). Les huit autres champs sont renseignés sur tout le lot.

- **Blocage** — structure, clé obligatoire absente, valeur numérique illisible ou non finie, suffixe d’unité, masse nulle ou bornes inversées, effectif ou empreinte inattendus. Le message indique l’édition, la règle et le compte sans recopier une ligne.
- **À examiner** — les collisions et absences facultatives sont quantifiées, sans suppression. Un code énergie extérieur aux treize codes observés dans cette édition déclenche une alerte. Les codes recensés ne constituent pas une nomenclature universelle.
- **Limite** — les nombres doivent être fournis sans suffixe dans les unités du schéma v1. Le contrôle repère un suffixe inattendu, mais un nombre seul ne permet pas de détecter un changement d’unité implicite. Vérifier la notice avant tout ajout d’édition.

Pour une nouvelle source compatible, appeler `audit` séparément avec son identifiant et ses codes connus, puis contrôler ses propres effectifs et empreintes. Ne jamais agréger les collisions entre éditions.
