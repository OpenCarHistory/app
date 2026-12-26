# Plan de développement · OpenCarHistory

[Spécification](SPEC.md) · [Issues ouvertes](https://github.com/OpenCarHistory/app/issues) · [Projets de l’organisation](https://github.com/orgs/OpenCarHistory/projects)

Les versions sont des cibles de travail. GitHub fait foi pour le statut courant. Une étude peut aboutir à un report motivé. Les fonctions conditionnelles ne doivent pas bloquer le parcours manuel.

## Par où commencer

- **Données** · [#1](https://github.com/OpenCarHistory/app/issues/1) pour qualifier les sources et [#3](https://github.com/OpenCarHistory/app/issues/3) pour stabiliser la représentation des fiches. Intégrer ensuite une deuxième édition avec #4.
- **Parcours acheteur** · Commencer par [#2](https://github.com/OpenCarHistory/app/issues/2), puis réaliser #13 pour pouvoir demander les justificatifs dès la lecture d’une annonce. La saisie du CT (#15) et de HistoVec (#14) peut commencer dès que le dossier temporaire (#12) existe.
- **Mesures** · [#8](https://github.com/OpenCarHistory/app/issues/8) fixe le point de comparaison mobile avant les imports supplémentaires.

**Première démonstration utile.** À la fin du parcours de la v0.5, montrer un dossier sans fiche certaine, un dernier CT et deux relevés discordants. Corriger la valeur puis vérifier les questions restantes. Ce parcours doit rester disponible même sans lecture automatique de PDF ni catalogue de rappels.

## Ordre et effort initial

S représente une modification limitée, M une évolution avec plusieurs cas à tester et L une évolution à découper avant réalisation. Les dépendances désignent les prérequis fonctionnels. Les priorités restent modifiables dans GitHub.

### v0.2 · Fiabiliser et étendre les fiches publiques

| Issue | Priorité | Effort | Dépend de |
|---|---|---|---|
| [#1 Cartographier les sources automobiles françaises et européennes](https://github.com/OpenCarHistory/app/issues/1) | Haute | M | — |
| [#2 Définir et tester les limites de confidentialité du parcours acheteur](https://github.com/OpenCarHistory/app/issues/2) | Haute | M | — |
| [#3 Versionner le schéma des fiches et leur provenance](https://github.com/OpenCarHistory/app/issues/3) | Haute | M | — |
| [#4 Intégrer une archive ADEME 2014 en conservant mars 2015](https://github.com/OpenCarHistory/app/issues/4) | Haute | M | #1, #3 |
| [#5 Automatiser les contrôles de qualité du catalogue](https://github.com/OpenCarHistory/app/issues/5) | Haute | M | #3 |
| [#6 Évaluer les catalogues récents et les données de performances](https://github.com/OpenCarHistory/app/issues/6) | Moyenne | M | #1 |
| [#7 Afficher la source et les limites de chaque fiche technique](https://github.com/OpenCarHistory/app/issues/7) | Haute | S | #3 |
| [#8 Mesurer le poids et le temps de chargement sur mobile](https://github.com/OpenCarHistory/app/issues/8) | Moyenne | S | — |

### v0.3 · Passer de l’annonce à un dossier temporaire

| Issue | Priorité | Effort | Dépend de |
|---|---|---|---|
| [#9 Rechercher par CNIT ou par modèle et filtrer les versions](https://github.com/OpenCarHistory/app/issues/9) | Haute | M | #3, #7 |
| [#10 Guider la lecture de la carte grise et lever les ambiguïtés](https://github.com/OpenCarHistory/app/issues/10) | Haute | S | #9 |
| [#11 Comparer deux versions et expliquer les écarts techniques](https://github.com/OpenCarHistory/app/issues/11) | Moyenne | M | #7, #9 |
| [#12 Créer un dossier de comparaison temporaire et effaçable](https://github.com/OpenCarHistory/app/issues/12) | Haute | M | #2 |

### v0.4 · Consigner les justificatifs du vendeur

| Issue | Priorité | Effort | Dépend de |
|---|---|---|---|
| [#13 Préparer la demande HistoVec à envoyer au vendeur](https://github.com/OpenCarHistory/app/issues/13) | Haute | S | #2 |
| [#14 Saisir et confirmer les événements provenant de HistoVec](https://github.com/OpenCarHistory/app/issues/14) | Haute | M | #12 |
| [#15 Relever le résultat et le kilométrage du contrôle technique](https://github.com/OpenCarHistory/app/issues/15) | Haute | M | #12 |
| [#16 Comparer localement les identifiants des documents](https://github.com/OpenCarHistory/app/issues/16) | Moyenne | S | #12 |

### v0.5 · Préparer la décision de déplacement

| Issue | Priorité | Effort | Dépend de |
|---|---|---|---|
| [#17 Construire une chronologie vérifiable par véhicule](https://github.com/OpenCarHistory/app/issues/17) | Haute | M | #14, #15 |
| [#18 Signaler les incohérences de kilométrage sans conclure à une fraude](https://github.com/OpenCarHistory/app/issues/18) | Haute | M | #17 |
| [#19 Générer une liste de vérifications avant déplacement](https://github.com/OpenCarHistory/app/issues/19) | Haute | M | #13, #17, #18 |

### v0.6 · Orienter vers les rappels officiels

| Issue | Priorité | Effort | Dépend de |
|---|---|---|---|
| [#20 Vérifier la couverture des rappels RappelConso et Safety Gate](https://github.com/OpenCarHistory/app/issues/20) | Haute | M | #1 |
| [#21 Préparer un catalogue local des campagnes de rappel réutilisables](https://github.com/OpenCarHistory/app/issues/21) | Moyenne | M | #20, #5 |
| [#22 Présenter les rappels possibles et la vérification constructeur](https://github.com/OpenCarHistory/app/issues/22) | Moyenne | M | #20, #9 |

### v0.7 · Évaluer l’extraction locale facultative

| Issue | Priorité | Effort | Dépend de |
|---|---|---|---|
| [#23 Étudier la lecture locale de PDF sur téléphone](https://github.com/OpenCarHistory/app/issues/23) | Moyenne | M | #2, #14, #15 |
| [#24 Prévisualiser et valider les champs extraits d’un document](https://github.com/OpenCarHistory/app/issues/24) | Basse | L | #23, #17 |

### v0.8 · Relire et exporter la synthèse

| Issue | Priorité | Effort | Dépend de |
|---|---|---|---|
| [#25 Composer une synthèse d’achat lisible sur une page](https://github.com/OpenCarHistory/app/issues/25) | Haute | M | #19, #7 |
| [#26 Exporter le rapport en PDF sur l’appareil](https://github.com/OpenCarHistory/app/issues/26) | Moyenne | M | #25, #2 |

### v0.9 · Utiliser l’application en mobilité

| Issue | Priorité | Effort | Dépend de |
|---|---|---|---|
| [#27 Rendre le parcours essentiel utilisable hors ligne après chargement](https://github.com/OpenCarHistory/app/issues/27) | Moyenne | L | #8, #12 |
| [#28 Proposer l’installation Web sur iPhone et Android](https://github.com/OpenCarHistory/app/issues/28) | Moyenne | M | #27 |
| [#29 Vérifier l’accessibilité et l’ergonomie du parcours mobile](https://github.com/OpenCarHistory/app/issues/29) | Haute | M | #19, #25 |

### v1.0 · Valider et publier la première version stable

| Issue | Priorité | Effort | Dépend de |
|---|---|---|---|
| [#30 Vérifier qu’aucune donnée du dossier ne quitte l’appareil](https://github.com/OpenCarHistory/app/issues/30) | Haute | M | #16, #25, #27 |
| [#31 Rejouer les scénarios d’achat avant mise en production](https://github.com/OpenCarHistory/app/issues/31) | Haute | M | #5, #19, #25, #29, #30 |
| [#32 Préparer la publication et le retour arrière de la v1.0](https://github.com/OpenCarHistory/app/issues/32) | Haute | S | #31 |
