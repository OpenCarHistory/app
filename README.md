# OpenCarHistory

Comparer des versions de voitures d’occasion depuis un téléphone ou un ordinateur. La première version cherche dans une archive publique française, sans compte, sans publicité et sans service payant.

[Spécification du parcours acheteur](docs/SPEC.md) · [Plan de développement et issues](docs/ROADMAP.md)

## Essayer

[Confidentialité, effacement et signalement privé](docs/CONFIDENTIALITE.md)

1. Rechercher une marque, une motorisation ou un CNIT (case D.2.1). Essayer `Mégane dCi` ou `M10ALFVP000G340`.
2. Cocher une version pour ouvrir sa fiche. Conserver cette sélection et effectuer une deuxième recherche pour comparer deux voitures.
3. Vérifier la puissance en kW, la masse en ordre de marche et les données d’homologation. Le rapport ch/t utilise la masse minimale. Les valeurs d’homologation ne prédisent pas la consommation réelle.
4. Ouvrir « Mes dossiers » pour noter séparément la version et le kilométrage annoncés des voitures A et B. Indiquer l’origine de la déclaration. La consultation du catalogue reste indépendante et les données de l’annonce ne remplacent jamais une fiche technique.

Changer de dossier ou revenir au catalogue conserve la saisie en mémoire. Un rechargement complet réinitialise les dossiers. Les commandes d’effacement demandent confirmation et laissent les sélections publiques intactes. N’indiquer ni coordonnées, ni plaque, ni VIN, ni lien de partage.

## Préparer une demande au vendeur

« Demander les documents » ouvre un brouillon modifiable, même sans modèle identifié. Le texte demande HistoVec, le dernier contrôle technique et les justificatifs d’entretien. La copie nécessite une action volontaire. Si elle échoue, sélectionner le texte puis utiliser la copie manuelle. Fermer la page supprime le brouillon de l’application. Une copie déjà effectuée reste dans le presse-papiers de l’appareil.

Le [guide HistoVec acheteur](https://histovec.interieur.gouv.fr/histovec/acheteur) s’ouvre sur demande sans reprendre les valeurs saisies. Ne pas coller de lien de partage dans l’application. Un rapport manquant laisse l’historique à vérifier et un rapport consulté peut être incomplet.

## Couverture

Source [ADEME, données des véhicules commercialisés en France](https://www.data.gouv.fr/datasets/emissions-de-co2-et-de-polluants-des-vehicules-commercialises-en-france), édition de mars 2015, [Licence Ouverte](https://www.etalab.gouv.fr/licence-ouverte-open-licence/). Extraction de 11 champs et suppression des espaces en bordure, sans dédoublonnage. 20 880 lignes, 20 819 CNIT distincts. Un CNIT peut correspondre à plusieurs lignes. Cette date désigne l’édition du catalogue, pas l’année d’immatriculation du véhicule. Les codes d’énergie inconnus restent affichés tels quels.

Aucune consultation du SIV par plaque. Aucun historique nominatif, aucune garantie sur un exemplaire précis. La recherche et les sélections restent en mémoire, dans le navigateur. Les requêtes d’accès au site passent par son hébergeur. Aucune clé API ni service d’IA nécessaire.

Voir le [registre des sources et des vérifications restantes](docs/SOURCES.md).

## Développement

Flutter 3.50.4, Python 3, Git, curl, xz. Sur Linux x86_64, lancer depuis la racine du dépôt.

```bash
bash tools/setup.sh
bash tools/check.sh
```

Avec Flutter déjà installé sur macOS ou Linux, exécuter `flutter pub get` puis `flutter run -d chrome`. La cible initiale est le Web. Les projets Android et iOS restent à générer et tester.

`python3 tools/catalog.py` contrôle la structure du catalogue inclus. Le [schéma v1](docs/CATALOGUE.md) décrit les colonnes, les unités et les identifiants de provenance. Pour reconstruire le fichier depuis l’archive officielle, utiliser `python3 tools/catalog.py --download`. L’empreinte de l’archive est vérifiée avant traitement.

[Mesures de chargement mobile et méthode de comparaison](docs/PERFORMANCES.md)

## Publication et contribution

[Configuration de GitHub et de Codex](docs/SETUP.md) · [Instructions pour les contributions](AGENTS.md)

Prochaines étapes proposées, par ordre de priorité

- Ajouter les autres millésimes ouverts en indiquant la date de chaque source et les ambiguïtés de correspondance.
- Analyser localement les documents fournis par le vendeur, avec validation des champs et distinction entre données absentes et faits établis.
- Croiser les relevés kilométriques et afficher les rappels potentiels avec un lien vers la vérification constructeur.
- Ajouter des essais d’installation et de fonctionnement hors ligne sur iPhone et Android.
