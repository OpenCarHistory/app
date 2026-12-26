# Vérifier les rappels avant l’achat

Depuis l’accueil, une recherche sans résultat, une fiche ou le comparatif, choisir « Vérifier les rappels ». Le guide fonctionne hors connexion. Il affiche les variantes de la fiche ouverte pour préparer la discussion avec le vendeur. Aucun avis de rappel n’est embarqué et aucune recherche externe ne se déclenche à l’ouverture du guide.

Consulter les avis à la main si nécessaire. Après confirmation, le navigateur ouvre la page publique choisie dans un autre onglet, sans référent, saisie ni identifiant ajouté. Le site tiers reçoit alors les informations de connexion habituelles et applique ses propres règles. Annuler permet de rester dans l’application.

Pour un véhicule précis, demander au constructeur ou à un réparateur agréé de vérifier les campagnes applicables, les opérations restantes et les précautions à prendre avant de rouler. Passer par les coordonnées officielles de la marque. Si une intervention est annoncée, demander la preuve datée et sa référence. L’absence d’avis ne permet aucune conclusion.

## Décision du 25 décembre 2026

Évaluation documentaire provisoire pour les issues #20 à #22, dans la continuité de [l’inventaire des sources](https://github.com/OpenCarHistory/app/pull/34). Les deux services n’ont pas pu être consultés depuis l’environnement de développement. Aucune campagne examinée, aucune licence ni couverture présumée. Les liens de consultation sont fixes et leur disponibilité reste à vérifier en ligne.

| Source envisagée | Contrôles à effectuer avant réutilisation | Décision actuelle |
| --- | --- | --- |
| DGCCRF · [RappelConso V2](https://www.data.gouv.fr/datasets/rappelconso-v2-rappels-de-produits) | Confirmer les droits applicables aux données et aux textes, les éditions disponibles, la cadence et le traitement des fiches corrigées ou retirées. Mesurer la présence des voitures, références constructeur, variantes et dates de production distinctes des dates de vente. | [Consultation manuelle en France](https://rappel.conso.gouv.fr/) uniquement. Import suspendu. |
| Commission européenne · [Safety Gate](https://ec.europa.eu/safety-gate/screen/home) | Vérifier les conditions de l’export et des traductions, l’historique, la fréquence, les rectifications et retraits. Relever pays, référence d’alerte, référence constructeur, véhicule, période de production et éventuels doublons français. | Consultation manuelle uniquement. Couverture du marché français à établir pour chaque avis. Import suspendu. |

## Conditions d’un futur rapprochement

1. Vérifier d’abord la provenance et l’actualité du lot. Une publication retirée, une date de mise à jour inconnue ou une cadence dépassée impose de renvoyer à la source à jour. Ne jamais présenter un lot périmé comme un état actuel.
2. Comparer constructeur, modèle, génération, variante et marché sur des champs documentés. Un homonyme, une appellation proche ou un CNIT partagé ne suffisent pas. En cas de doute, laisser la situation indéterminée et demander confirmation à la marque.
3. Comparer la fabrication documentée aux bornes de production explicites de l’avis. La commercialisation concerne la vente. L’édition ADEME et l’immatriculation ne datent pas la fabrication. Une date absente ou partielle qui chevauche une borne est indécidable. Hors période, écarter uniquement cette piste.
4. Même en cas de concordance, présenter une piste avec source, date du lot, période, éléments concordants, incertitudes, risque et consigne officielle. Seul le réseau de la marque peut confirmer l’application au véhicule et les travaux restant à faire. Distinguer cette confirmation du justificatif des travaux réalisés.

## Conditions de reprise de l’import

Après vérification des droits, examiner les dix premiers avis automobiles de chaque lot par référence triée, ou la totalité si le lot en contient moins. Consigner les dates extrêmes, les champs manquants et les incertitudes par source sans collecter de données individuelles. Comparer les références constructeur et les marchés entre sources. Conserver les deux provenances en cas de doublon confirmé. Une simple traduction ou un nom proche ne justifie aucun regroupement automatique.

Avant activation, documenter l’édition, la licence, l’attribution, l’empreinte et la date de contrôle du lot. Tester sur données fictives les corrections, retraits, doublons traduits, conflits de périmètre, domaines de destination, péremption et reprise du dernier lot valide après échec. Tant que ces contrôles manquent, aucune tâche de téléchargement ni de mise à jour des rappels ne doit démarrer.
