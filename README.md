# OpenCarHistory

Préparer une visite et comparer deux voitures d’occasion depuis un téléphone ou un ordinateur, sans compte, publicité ni service payant. Le catalogue français de mars 2015 reste facultatif. La saisie manuelle fonctionne aussi pour une voiture absente du catalogue.

[Spécification du parcours acheteur](docs/SPEC.md) · [Plan de développement et issues](docs/ROADMAP.md)

## Essayer

[Confidentialité, effacement et signalement privé](docs/CONFIDENTIALITE.md)

1. [Rechercher](docs/RECHERCHE.md) une marque, une motorisation ou un CNIT (case D.2.1). Essayer `Mégane dCi` ou `M10ALFVP000G340`.
2. Cocher une version pour ouvrir sa fiche. Conserver cette sélection et effectuer une deuxième recherche pour comparer deux voitures.
3. Vérifier la puissance en kW, la masse en ordre de marche et les données d’homologation. Le rapport ch/t utilise la masse minimale. Les valeurs d’homologation ne prédisent pas la consommation réelle.
4. Ouvrir « Mes dossiers » pour noter séparément la version et le kilométrage annoncés des voitures A et B. Indiquer l’origine de la déclaration. La consultation du catalogue reste indépendante et les données de l’annonce ne remplacent jamais une fiche technique.
5. Dans chaque dossier, choisir « Ajouter un contrôle ». Pour une simple mention « CT passé », conserver « Déclaration » et « Non renseigné ». Choisir « PV consulté » seulement après lecture du procès-verbal. Relever le résultat indiqué, la contre-visite éventuelle, la date du contrôle et le compteur avec son unité. Les valeurs inconnues peuvent rester vides.
6. Dans « Préparer ma visite », ouvrir la [chronologie, les écarts de compteur et les questions au vendeur](docs/VISITE.md).
7. Associer une fiche si la variante paraît plausible, puis [relire la synthèse et préparer une impression locale](docs/SYNTHESE.md). La version reste à confirmer sur les pièces.
8. Avant une visite sans réseau, [préparer la copie publique](docs/HORS_LIGNE.md) et essayer une réouverture avant toute saisie. [Ajouter une icône à l’écran d’accueil](docs/INSTALLATION_WEB.md) reste facultatif.

**Critère facultatif « CT favorable documenté avant déplacement ».** Seul un résultat favorable sur le dernier PV daté peut satisfaire ce critère personnel. Une contre-visite à effectuer ou un résultat manquant reste en attente. Un PV sans date, des résultats contradictoires le même jour ou une déclaration de contrôle plus récente demandent une clarification. L’ordre de saisie ne décide pas du dernier contrôle. Modifier ou supprimer un relevé recalcule ce statut. Le kilométrage est indépendant de ce critère. Aucune conclusion sur la validité juridique du CT.

**Relevés HistoVec.** Dans un dossier, recopier seulement les mentions visibles sur le rapport consulté. Conserver la date du fait et celle de consultation séparément, sans inventer de date. Chaque saisie reste à vérifier tant que sa transcription n’est pas confirmée. Une correction retire la confirmation. Le nombre de propriétaires doit être explicitement indiqué. Il ne se déduit pas des changements de titulaire. Un rapport partiel ne permet pas d’exclure un accident.

Changer de dossier ou revenir au catalogue conserve la saisie en mémoire. Un rechargement complet réinitialise les dossiers. Les commandes d’effacement demandent confirmation et laissent les sélections publiques intactes. Ne pas saisir de coordonnées ni de lien de partage. Réserver le VIN ou la plaque à la [comparaison locale facultative](docs/IDENTIFIANTS.md).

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

Les [notes de version et la procédure de retour arrière](docs/LIVRAISON.md) décrivent le périmètre en revue. La cible v1.0 reste à valider. La licence des données ne s’applique pas au code.

Pistes à évaluer selon les droits et la fiabilité des sources

- Ajouter les autres millésimes ouverts en indiquant la date de chaque source et les ambiguïtés de correspondance.
- Privilégier la transcription guidée des justificatifs. La [lecture locale de PDF](docs/LECTURE_PDF.md) reste expérimentale et désactivée.
- Croiser les relevés kilométriques et afficher les rappels potentiels avec un lien vers la vérification constructeur.
- Compléter les essais sur iPhone et Android physiques, y compris au lecteur d’écran.
