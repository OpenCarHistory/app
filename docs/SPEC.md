# OpenCarHistory · Aider à préparer un achat d’occasion en France

**Spécification produit et technique proposée pour la v1.0** · [Plan par issue](ROADMAP.md) · [Installation](SETUP.md) · [Règles du dépôt](../AGENTS.md)

> Un acheteur doit pouvoir répondre à trois questions avant de prendre la route. Quelle version m’est proposée ? Qu’est-ce que les pièces consultées permettent de confirmer ? Que dois-je encore demander au vendeur ?

## 1. Point de départ et résultat attendu

La version initiale est un comparateur Flutter Web. Elle interroge localement 20 880 lignes de l’édition ADEME de mars 2015, soit 20 819 CNIT distincts. Elle permet de garder deux sélections et d’afficher des données d’homologation. Les fonctions décrites ci-dessous constituent la cible du développement. Leur disponibilité se vérifie dans la version publiée.

| Besoin | Premier résultat utile | Limite à conserver |
|---|---|---|
| Je n’ai que l’annonce | Chercher un modèle, garder plusieurs candidats et préparer des questions | L’année de mise en circulation ne suffit pas pour choisir une version |
| Le vendeur connaît le CNIT | Chercher le code et comparer les variantes | Une même valeur peut conduire à plusieurs lignes |
| Je n’ai que la plaque | Expliquer quels champs et justificatifs demander | Le site ne reconstitue pas la carte grise depuis la plaque |
| Le vendeur partage un rapport | Relever les faits utiles avec leur date et leur origine | Le partage reste volontaire et la couverture peut être partielle |
| J’hésite à me déplacer | Voir les pièces absentes et les écarts à clarifier | L’acheteur conserve la décision finale |

**Périmètre initial.** Voitures particulières d’occasion en France, interface française, téléphone en priorité. Consultation sans compte, sans publicité, sans analyse d’audience et sans paiement. Le fonctionnement courant doit rester possible sans clé payante, serveur applicatif permanent, abonnement ou appel d’IA.

**Hors périmètre.** Identification d’un titulaire, collecte de profils de vendeurs, consultation automatisée d’un espace authentifié, aspiration de liens de partage, diagnostic mécanique, garantie d’absence d’accident, certification du kilométrage ou estimation automatique d’un « bon achat ». Les annonces saisies par l’utilisateur ne sont pas collectées dans une base centrale.

## 2. Un exemple de bout en bout

Un acheteur sélectionne une compacte diesel. Deux variantes correspondent. Il garde « version à confirmer », crée le dossier A et consulte les pièces du vendeur. Les données suivantes sont fictives.

| Date | Origine | Observation |
|---|---|---|
| 12/03/2022 | PV de contrôle technique consulté | 121 400 km |
| 11/03/2024 | PV de contrôle technique consulté | 147 200 km |
| 09/03/2026 | Dernier PV consulté | 143 800 km, résultat favorable |
| Non précisée | Annonce | 144 000 km |

Le dossier indique **−3 400 km entre les deux derniers contrôles**. Il propose de vérifier la lecture du compteur et de demander si une intervention est documentée. Le kilométrage déclaré dans l’annonce reste visible séparément. La date de l’annonce étant inconnue, ce relevé ne participe pas au calcul chronologique.

Le critère personnel « CT favorable documenté avant déplacement » est satisfait pour le résultat du dernier PV. L’écart kilométrique reste à clarifier. La synthèse demande aussi le rapport HistoVec s’il manque. Aucune conclusion n’est déduite sur l’état mécanique ou la régularité de la vente.

**Test de correction.** Si l’acheteur corrige la dernière lecture en 148 300 km, l’écart devient +1 100 km. L’alerte de baisse disparaît. La question sur le rapport absent et l’incertitude de version demeurent. Un second dossier B reste intact.

## 3. Parcours et écrans

### 3.1 Rechercher et comparer

1. Choisir « Marque et modèle » ou « CNIT (D.2.1) ». Présenter un exemple fictif et une aide pour localiser la rubrique. Autoriser la poursuite sans code.
2. Ignorer casse, accents usuels, ponctuation et espaces superflus pour la recherche libre. Garder la valeur source pour l’affichage. Classer le CNIT exact avant les correspondances partielles.
3. Afficher le nombre de candidats, les filtres actifs et une commande pour les effacer. Si le catalogue ne contient aucun résultat, préciser l’édition consultée et proposer de poursuivre sans fiche.
4. Mettre les différences utiles en évidence, notamment énergie, puissance, boîte, masse et variante. Ne jamais sélectionner arbitrairement la première ligne.
5. Conserver deux sélections indépendantes. Remplacer une sélection nécessite une action explicite. Modifier une fiche candidate ne supprime pas les relevés saisis.

Chaque fiche donne accès au producteur, à l’édition, aux unités, à la licence et aux limites. Une donnée absente s’affiche « Non renseigné ». Une valeur d’homologation reste identifiée comme telle. Le couple et sa plage de régime nécessitent une donnée publiée pour la variante concernée.

### 3.2 Préparer la demande au vendeur

L’utilisateur peut ouvrir la démarche officielle [HistoVec acheteur](https://histovec.interieur.gouv.fr/histovec/acheteur) ou copier un texte modifiable. L’application n’adresse aucun message au vendeur.

> Bonjour, avant de me déplacer, pourriez-vous me partager le rapport HistoVec et le dernier procès-verbal du contrôle technique, avec le résultat et le kilométrage lisibles ? Si possible, pourriez-vous aussi me confirmer le code D.2.1 et les derniers entretiens importants ? Vous pouvez masquer vos coordonnées et les informations personnelles inutiles. Merci !

La consultation du rapport a lieu dans le service officiel. Le lien de partage reste hors de l’application. Une impossibilité de partage reste une information manquante. Le dossier fonctionne aussi sans HistoVec.

### 3.3 Constituer le dossier

L’acheteur choisit « Document consulté » ou « Déclaration » avant de saisir un fait. Cette distinction indique comment il a obtenu l’information. L’application ne certifie pas l’authenticité d’une pièce.

| Pièce ou origine | Champs utiles | À éviter |
|---|---|---|
| Annonce ou échange | Kilométrage déclaré, date connue ou inconnue, version annoncée | URL de l’annonce, coordonnées, conversation intégrale |
| Certificat d’immatriculation | CNIT, informations techniques nécessaires et première mise en circulation | Copie intégrale, nom, adresse |
| HistoVec | Date de consultation, événements effectivement visibles, situation administrative observée | Lien personnel, déduction d’un nombre de propriétaires par simple addition |
| PV de contrôle technique | Date, résultat indiqué, lecture du compteur, unité, contre-visite éventuelle | Identité du contrôleur ou du vendeur |
| Facture ou carnet | Date, opération, kilométrage éventuel | Copie, numéro de facture, coordonnées |

L’utilisateur peut corriger, retirer ou laisser inconnu chaque fait. Le dossier est utilisable avec un seul événement. Une comparaison facultative de deux identifiants se fait en mémoire et ne conserve, après validation, que le résultat du rapprochement. Aucune requête par VIN ou plaque ne part vers un fournisseur.

### 3.4 Lire et agir

Présenter d’abord les **écarts à clarifier**, puis les **pièces à demander**, puis les **éléments documentés**. Une ligne contient un résumé, les observations qui la justifient et une action possible. Un événement peut être documenté tout en soulevant une question.

| Observation | Formulation proposée | Action |
|---|---|---|
| « CT passé » sans PV | Résultat non vérifié | Demander le PV lisible |
| Relevé plus faible | Baisse de 3 400 km entre deux relevés | Vérifier les chiffres et demander un justificatif |
| Deux versions possibles | Version à confirmer | Comparer les champs qui les distinguent |
| Pas de sinistre visible | Aucun sinistre de ce type relevé dans les éléments consultés. L’historique peut être incomplet. | Demander les justificatifs de réparation disponibles |
| Campagne potentielle | Correspondance possible avec ce modèle | Contrôler auprès du constructeur |
| Rapport ancien | Situation observée à la date du rapport | Demander une information actualisée |

Le mode « CT favorable documenté avant déplacement » est un choix personnel. Un CT annoncé, un document sans résultat ou une contre-visite non résolue ne satisfont pas ce critère. Si les informations sur le dernier contrôle se contredisent, afficher « À clarifier ». L’application ne statue pas sur une échéance réglementaire.

### 3.5 Exporter et quitter

La synthèse commence par la date de préparation, le modèle et les incertitudes. Puis viennent les questions, la chronologie, les caractéristiques et les sources. Viser une première page autonome. Répartir les détails sur plusieurs pages quand nécessaire sans tronquer les avertissements.

Une prévisualisation et une action volontaire précèdent l’export local. Le nom de fichier est générique. Exclure par défaut les identifiants, notes libres, pièces originales, liens personnels et métadonnées sensibles. Afficher que la copie enregistrée restera sur l’appareil après effacement du dossier. Si l’export échoue, conserver la vue consultable.

## 4. Données et qualité des correspondances

### 4.1 Registre initial des sources

Ce tableau indique les pistes retenues et les validations encore nécessaires. Avant intégration, consigner URL exacte, version, date de consultation, licence applicable à la ressource, attribution, territoire, limites, cadence, empreinte et procédure de mise à jour.

| Ressource | Usage prévu | Décision initiale |
|---|---|---|
| [ADEME, véhicules commercialisés en France](https://www.data.gouv.fr/datasets/emissions-de-co2-et-de-polluants-des-vehicules-commercialises-en-france) | Versions, caractéristiques, émissions | Mars 2015 intégré sous [Licence Ouverte](https://www.etalab.gouv.fr/licence-ouverte-open-licence/). Contrôler séparément chaque autre édition |
| [HistoVec](https://histovec.interieur.gouv.fr/histovec/acheteur) et [Service Public](https://www.service-public.gouv.fr/particuliers/vosdroits/R68264) | Partage volontaire et lecture d’informations administratives | Renvoi officiel et saisie par l’acheteur. Les sinistres à réparation contrôlée ne couvrent pas tous les accidents |
| [RappelConso V2](https://www.data.gouv.fr/datasets/rappelconso-v2-rappels-de-produits) | Campagnes françaises potentielles | Évaluer les données automobiles, leurs identifiants et les conditions de réutilisation avant import |
| [Safety Gate](https://ec.europa.eu/safety-gate/screen/home) | Alertes européennes candidates | Évaluer le recouvrement, les dates de fabrication et les droits de redistribution |
| Portail officiel du constructeur | Vérification individuelle de campagne | Lien vérifié et explicite, sans identifiant prérempli |

Si la licence d’un lot ou la qualité d’une correspondance reste incertaine, suspendre son intégration. Un portail consultable publiquement n’implique pas que ses données puissent être redistribuées. Une référence à une source ne vaut pas validation de sa couverture.

### 4.2 Modèle logique proposé

| Objet | Clé et propriétés essentielles | Durée de vie |
|---|---|---|
| Édition | producteur, ressource, version, schéma, empreinte, licence, date de publication | Catalogue public versionné |
| Variante | édition + identifiant de ligne, CNIT, TVV, marque, nom, énergie, valeurs et unités | Catalogue public |
| Dossier | identifiant local aléatoire, alias, variantes candidates, sélection éventuelle, critères | Mémoire de la page |
| Observation | dossier, type, valeur, unité, date ou précision, origine, date de consultation, validation | Mémoire de la page |
| Vérification | règle, observations liées, statut, justification, question proposée | Recalculée après modification |
| Campagne | source, référence, révision, modèles, période, risque, consigne, lien | Lot public autorisé |
| Synthèse | instantané filtré, date, sources et réserves | Aperçu temporaire puis copie locale volontaire |

Une clé de ligne est stable pour une édition figée. Une nouvelle édition ne remplace pas silencieusement les lignes précédentes. Garder les colonnes d’origine et expliciter toute conversion. Différencier donnée absente, valeur invalide, zéro mesuré et champ sans objet.

### 4.3 Règles de calcul et d’interprétation

- **Puissance.** Utiliser les kW de la source. Convertir en chevaux métriques par multiplication par 1,3596216173. Distinguer les chevaux fiscaux. Arrondir à l’affichage.
- **Puissance massique.** Pour une masse minimale en ordre de marche strictement positive, calculer `ch × 1 000 / kg`. Montrer la plage de masse et la borne utilisée. Suspendre le calcul si une donnée indispensable manque.
- **Émissions et consommation.** Afficher unité et cycle lorsqu’ils sont connus. Calculer un écart seulement à périmètre compatible. Éviter un classement entre cycles inconnus ou différents.
- **Kilométrage.** Comparer les observations confirmées de même unité et de dates ordonnables. À date identique avec valeurs différentes, demander une clarification. Une date partielle reste visible sans inventer de jour. Après remplacement du compteur, ouvrir une nouvelle série. Une baisse déclenche une question et conserve les deux relevés d’origine.
- **Titularité.** Reprendre les événements observés. Afficher un nombre seulement si le document le donne explicitement, en conservant son libellé et sa date.
- **Rappels.** Distinguer fabrication, commercialisation et immatriculation. Une proximité de modèle justifie au mieux une piste. Une absence de résultat dans un lot ne permet aucune conclusion individuelle.

## 5. Architecture et exploitation

**Décision de départ.** Conserver un dépôt unique `OpenCarHistory/app`. Une évolution de schéma peut ainsi modifier le convertisseur, le lecteur Dart, les tests et les mentions de source dans la même pull request. L’application Web reste statique et publiée sous `/app/`.

```mermaid
flowchart TD
    A["Lot public autorisé"] --> B["Import explicite et contrôle Python"]
    B --> C["Catalogue versionné et manifeste"]
    C --> D["Application Flutter Web"]
    E["Saisie de l’acheteur"] --> F["Dossier temporaire en mémoire"]
    D --> F
    F --> G["Règles locales et chronologie"]
    G --> H["Questions et synthèse"]
    H --> I["Export local volontaire"]
```

| Emplacement | Responsabilité | Évolution proposée |
|---|---|---|
| `tools/` | Préparation Flutter, conversion et validation | Un adaptateur par format de source, validations communes |
| `assets/` | Ressources publiques embarquées | Manifeste par édition, chargement progressif si les mesures le justifient |
| `lib/` | Interface et calculs Dart | Isoler catalogue, dossier, règles et présentation au fil des fonctionnalités |
| `test/` | Tests Dart et jeux fictifs | Ajouter des tests de widgets, de confidentialité et de régression |
| `docs/` | Installation, spécification et décisions | Registre des sources, procédure de recette et limites connues |

**Quand extraire un dépôt data.** Réexaminer ce choix si un deuxième client consomme les mêmes artefacts, si le rythme de publication des lots devient indépendant du code, ou si leur taille pénalise les clones et la CI. Avant séparation, définir un format public versionné, un manifeste signé ou vérifié par empreinte de référence, une période de compatibilité et le retour à l’édition précédente. Garder un petit échantillon de test local. L’application doit rester utilisable si la distribution du nouveau lot échoue.

### 5.1 Chaîne de données publiques

1. Vérifier la réutilisation et l’attribution de la ressource exacte. Fixer la version attendue, les effectifs de référence, l’empreinte et la date d’extraction.
2. Télécharger uniquement lors d’un import explicite ou lire une archive locale. Contrôler l’intégrité avant traitement. Borner la taille et ne lire que les entrées attendues.
3. Convertir vers un schéma documenté et versionné. Ne jamais masquer une évolution de colonnes en leur attribuant silencieusement une valeur par défaut.
4. Produire dans un espace temporaire le lot et le bilan de qualité. Vérifier les unités, valeurs manquantes, variantes et collisions. Répéter la conversion et comparer les sorties.
5. Soumettre les différences à revue. Remplacer le lot seulement si les contrôles passent. En cas d’échec, conserver le dernier lot valide et afficher sa date.

### 5.2 Confidentialité et sécurité

Le navigateur télécharge les ressources de l’hébergeur, qui reçoit les requêtes habituelles du site. La recherche, le rapprochement et les calculs restent locaux. Distinguer ressources publiques du site et contenu d’un dossier. Interdire les requêtes construites à partir d’un identifiant ou d’un document.

- **Mémoire.** Aucun dossier dans les paramètres d’URL, fragments, historique applicatif persistant, stockage local, IndexedDB, cache du service worker ou journaux. Prévenir avant la première saisie qu’un rechargement peut faire perdre les données. Prévoir « Effacer ce dossier » et « Tout effacer » avec confirmation.
- **Sorties.** Ne pas envoyer de statistiques, erreurs détaillées ou captures. N’ouvrir une destination externe qu’après action explicite, sans données du dossier. Protéger les liens externes contre l’accès à la fenêtre d’origine. Signaler que le navigateur, le système et le presse-papiers restent sous le contrôle de l’utilisateur.
- **Documents facultatifs.** La saisie manuelle reste le parcours de référence. Avant d’accepter un fichier, fixer des plafonds de taille, de pages et de durée par des essais mobiles. Désactiver actions et ressources externes des documents. Refuser les formats non reconnus et revenir à la saisie manuelle. Libérer les références et révoquer les URL temporaires après lecture, refus ou annulation.
- **Développement.** Utiliser exclusivement des pièces fictives, y compris dans les issues, traces CI, captures, démos et tests. Ne demander aucun document réel pour reproduire une anomalie. Un signalement de fuite doit omettre les valeurs concernées et passer par un canal privé.

### 5.3 Mobile et hors ligne

Cibler d’abord Safari sur iPhone et Chrome sur Android. Conserver l’utilisation dans un navigateur de bureau. Un premier chargement en ligne est nécessaire. Le mode hors ligne doit indiquer sa disponibilité réelle et la dernière édition chargée. Éviter les mises à jour en milieu de saisie. Prévoir un retour à la version précédente si les ressources du nouveau cache ne sont pas toutes disponibles.

Mesurer séparément le coût de chargement initial, le décodage du catalogue, le temps de recherche et le poids transféré. Pour la première série, prendre au moins cinq mesures par scénario et publier le profil du téléphone ou de l’émulateur. **Objectifs proposés à confirmer par #8** · résultats en moins de 300 ms pour 95 % des recherches à chaud sur une série d’au moins 30 requêtes, et justification en PR de toute hausse de plus de 20 % du poids initial compressé. Aucune mesure en production sur les utilisateurs.

## 6. Recette et publication

| Essai | Action | Résultat requis |
|---|---|---|
| R01 | Saisir un CNIT partagé entre deux lignes | Conserver les deux variantes et leur provenance |
| R02 | Chercher un modèle absent | Indiquer la limite de couverture et permettre un dossier manuel |
| R03 | Activer le critère CT avec la seule mention « CT passé » | Maintenir la demande du PV |
| R04 | Rejouer l’exemple de la section 2 | Expliquer la baisse, puis retirer uniquement l’alerte corrigée |
| R05 | Entrer deux relevés distincts le même jour | Montrer le conflit sans inventer d’ordre |
| R06 | Ne fournir aucun rapport | Maintenir l’historique inconnu et proposer une demande au vendeur |
| R07 | Fermer ou effacer le dossier A | Ne retrouver aucun champ de A dans B, dans les URL, les caches ou les journaux |
| R08 | Refuser un document illisible si l’import est activé | Aucun fait ajouté, saisie manuelle disponible |
| R09 | Interrompre la mise à jour du catalogue | Dernière édition valide encore disponible avec sa date |
| R10 | Tester à 320 px et à 200 % de taille de texte | Actions utiles atteignables, erreurs annoncées et lecture sans code couleur seul |
| R11 | Exporter une synthèse fictive si le PDF est activé | Aucun identifiant personnel, y compris dans les propriétés du fichier |
| R12 | Recharger après mise en cache sans connexion | Catalogue public utilisable, dossier antérieur absent, liens distants signalés |

### Définition d’une tâche terminée

- L’issue désigne un résultat observable et ses cas limites. Les règles métier sont testées avec des données synthétiques.
- Une nouvelle source dispose d’une fiche de provenance et d’une décision de réutilisation. Une étude conclut par une recommandation motivée, y compris si la source est écartée.
- La PR précise les essais effectués et ceux qui restent à faire. Exécuter `bash tools/check.sh` à la racine. Conserver le verrou de dépendances et exclure les répertoires de compilation.
- La branche principale reçoit les changements par pull request après validation du contrôle `verify`. Vérifier ensuite le déploiement, le chemin de base, la version du catalogue et un cas de recherche sur le site.
- En cas de régression, restaurer le dernier état valide par une PR de retour arrière. Vérifier aussi les caches clients. Ne jamais forcer la branche principale.

### Conditions de sortie

**Première démonstration acheteur.** Recherche ou dossier manuel, demande au vendeur, relevé du CT, saisie HistoVec, chronologie et liste de questions. Les scénarios R01 à R07 doivent être reproductibles.

**Version stable.** Recette complète pour toutes les fonctions livrées, confidentialité vérifiée, documentation et sources à jour, accès mobile et chemin de retour arrière testés. Un import de PDF, une base de rappels ou une autre fonction conditionnelle peut rester désactivé si les essais ou les droits sont insuffisants. Expliquer ces limites dans les notes de version.

**Décisions ultérieures.** Choix de la licence du code par le mainteneur, ajout de pays, stockage durable facultatif et distribution native. Aucun de ces choix ne découle automatiquement de la licence des données publiques.
