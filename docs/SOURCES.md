# Sources pour préparer un achat en France

**État du 24 décembre 2026 · étude partielle, issue [#1](https://github.com/OpenCarHistory/app/issues/1).**
Pour comparer des types, on dispose du lot ADEME de mars 2015. Pour vérifier une voiture précise, il faut revenir aux pièces que le vendeur accepte de montrer. Aucune ligne du catalogue ne permet de retrouver un titulaire, de certifier un kilométrage ou d’écarter un sinistre.

## Ce qui a été vérifié

Contrôle hors ligne sur le dépôt à la révision `57a71cd` le 24 décembre 2026. Le réseau de préparation ne permettait pas de consulter les portails officiels. Les liens sont des points de départ pour la revue, pas des attestations d’accès. La date de contrôle du dépôt ne vaut pour aucune page distante.

| Critère | ADEME · véhicules commercialisés en France |
|---|---|
| Références | [Notice data.gouv.fr](https://www.data.gouv.fr/datasets/emissions-de-co2-et-de-polluants-des-vehicules-commercialises-en-france) · [ZIP de l’édition 40](https://static.data.gouv.fr/resources/emissions-de-co2-et-de-polluants-des-vehicules-commercialises-en-france/20151015-121340/fic_etiq_edition_40-mars-2015.zip) · [convertisseur](../tools/catalog.py) |
| Périmètre et période | Catalogue français de mars 2015. Une ligne décrit un type homologué. Ni intervalle de fabrication ni date d’immatriculation déductibles de cette édition. |
| Accès, cadence, coût | ZIP à la préparation explicite, CSV Windows-1252 séparé par des points-virgules selon le convertisseur. Instantané figé, aucune synchronisation. Lecture locale gratuite, sans clé ni quota applicatif. Cadence amont, disponibilité et quotas de téléchargement à confirmer. |
| Provenance | SHA-256 du ZIP attendu par le convertisseur `ffd87cbcb91392e4892bb514414234bfe4ddd83c52302e12f3434110ddcd315f`. ZIP non retéléchargé. SHA-256 mesuré sur [le JSON](../assets/ademe.json) `f390fb0b4ee60872915341a000a532ac32b6232c38476f72ab54b3343214043d`. |
| Réutilisation | [Licence Ouverte](https://www.etalab.gouv.fr/licence-ouverte-open-licence/) déclarée dans le [README](../README.md). Conserver le crédit ADEME, l’édition, le lien et la description des transformations. Relever sur la notice la version exacte, les conditions de transformation et de redistribution et les mentions requises avant toute extension. Aucune licence du code n’en découle. |
| Décision | Conserver le lot local existant. Onze chaînes par ligne, espaces de bord retirés. Garder toutes les correspondances CNIT, comparer aussi TVV, énergie, puissance et boîte. Ne jamais agréger par nom commercial. |

### Risque mesuré sur le lot complet

Sur 20 880 lignes, 20 819 CNIT distincts. **61 CNIT ont chacun deux lignes**. Pour 57 paires le code énergie change, pour 4 le TVV change. Le nom commercial est identique dans chacune des 61 paires. Même en ajoutant ce nom au CNIT, on perdrait 61 lignes en ne conservant qu’un résultat par clé. Le fait que CNIT, TVV et énergie distinguent ici les lignes ne garantit rien sur un autre lot.

Les mêmes 56 lignes ont des champs puissance, consommation et CO₂ vides. Ne pas les remplacer par zéro. Ces effectifs décrivent le fichier inclus et ne mesurent aucune couverture du parc français.

Reproduire à la racine, sans téléchargement, avec Python 3.

```bash
python3 tools/catalog.py
python3 - <<'PY'
from collections import Counter, defaultdict
from hashlib import sha256
import json
from pathlib import Path

data = Path('assets/ademe.json').read_bytes()
rows = json.loads(data)
groups = defaultdict(list)
for row in rows:
    groups[row[2]].append(row)
print(sha256(data).hexdigest(), Counter(map(len, rows)))
print(len(groups), Counter(map(len, groups.values())))
pairs = [g for g in groups.values() if len(g) == 2]
for i in (1, 3, 10):
    print(i, sum(a[i] != b[i] for a, b in pairs))
print(len({(r[2], r[10], r[3]) for r in rows}))
print([sum(not r[i] for r in rows) for i in (4, 7, 8)])
print(sum(not (r[4] or r[7] or r[8]) for r in rows))
PY
```

## Registre des pistes à vérifier à la source

Pour **chaque ligne** ci-dessous, date de consultation distante, période exacte, fréquence de mise à jour, licence, droits de téléchargement, transformation et redistribution, prix et quotas restent **non vérifiés**. Aucun import, appel automatique ou droit de republication n’est présumé. Les territoires, formats et clés sont des cibles de vérification. Pour chaque lot, compléter ces champs sur la ressource exacte, y compris les éventuelles exceptions et dates de retrait. Pour un parcours manuel, relever les conditions de consultation et ne conserver aucun document.

| Fournisseur ou guichet à examiner | Territoire, période et granularité visés | Accès, format et clés à contrôler | Décision proposée et risque |
|---|---|---|---|
| ADEME · [archives](https://www.data.gouv.fr/datasets/emissions-de-co2-et-de-polluants-des-vehicules-commercialises-en-france) | France, édition 2014 à identifier, type | Relever URL du lot, date d’édition, fichier, encodage, colonnes CNIT et TVV, unités et cycle | Vérification préalable à #4. L’empreinte et la licence de 2015 ne valident pas 2014. |
| ADEME · [Car Labelling](https://carlabelling.ademe.fr/) et [portail de données](https://data.ademe.fr/) | France, catalogues plus récents, version | Distinguer consultation et export documenté. Chercher dictionnaire, identifiant stable, CNIT, TVV, énergie, boîte, puissance des hybrides et cycle | Différer pour #6. Vérifier la disponibilité réelle du couple et des régimes. Ne pas comparer directement NEDC et WLTP. |
| Agence européenne pour l’environnement · [catalogue](https://www.eea.europa.eu/en/datahub) | Europe, suivi du CO₂ des voitures neuves par année et pays, chercher la France | Repérer lot final et format, type, variante, version, pays et cycle. Écarter toute donnée individuelle | Étudier pour #6. Une immatriculation statistique ne démontre ni finition ni historique. Ne pas supposer l’équivalence d’un identifiant européen au CNIT. |
| Ministère de l’Intérieur · [HistoVec acheteur](https://histovec.interieur.gouv.fr/histovec/acheteur) · [Service Public](https://www.service-public.gouv.fr/particuliers/vosdroits/R68264) | France, exemplaire, événements visibles à la consultation | Partage volontaire du vendeur. Vérifier les rubriques, dates, périmètre des sinistres et limites de l’historique sur la notice publique | Renvoi puis saisie volontaire des seuls faits observés. Ne jamais aspirer ou enregistrer un lien de partage. Un événement de titularité ne donne pas un compte de propriétaires. |
| Ministère de l’Intérieur · [France Titres, immatriculation](https://immatriculation.ants.gouv.fr/) · [CNIL](https://www.cnil.fr/) | France, SIV, dossier administratif individuel | Rechercher la notice du traitement, les destinataires habilités et les conditions d’accès. Plaque et VIN à exclure des requêtes | Exclure l’interrogation du SIV. Demander au vendeur les seuls champs techniques nécessaires. Aucune recherche de personne. |
| [Service Public, contrôle technique](https://www.service-public.gouv.fr/particuliers/vosdroits/F2878) · [UTAC-OTC](https://www.utac-otc.com/) | France, voiture particulière, contrôle daté | Distinguer information réglementaire, statistiques et PV montré par le vendeur. Vérifier résultat, unité, date et contre-visite | Lien d’information et saisie volontaire du PV. « CT passé » reste à vérifier. Aucun diagnostic à partir d’une statistique. |
| DGCCRF · [RappelConso V2](https://www.data.gouv.fr/datasets/rappelconso-v2-rappels-de-produits) | France, avis et révisions, catégorie automobile à isoler | Examiner formats proposés, référence de campagne, marque, modèle, lots, dates de fabrication et de commercialisation | Différer l’import pour #20. Un modèle homonyme ou une période de vente ne suffit pas. |
| Commission européenne · [Safety Gate](https://ec.europa.eu/safety-gate/screen/home) | Europe, alertes par produit et pays | Vérifier export, identifiant d’alerte, références constructeur, pays concernés, dates de production, rectifications et retraits | Étudier le chevauchement avec RappelConso. Deux avis peuvent décrire une seule campagne. Ne pas compter deux réparations. |
| Constructeurs · [Renault France](https://www.renault.fr/) et [Peugeot France](https://www.peugeot.fr/) | Marché français, modèle et campagne, véhicule précis à confirmer | Rechercher la page « campagnes de rappel » par marque et sa portée, ou la procédure réseau. Vérifier les données requises et l’interprétation du résultat | Simple renvoi après validation du domaine et de la procédure. L’utilisateur effectue la vérification hors application. Aucun VIN prérempli. Demander une preuve d’intervention. |
| Constructeur · notice technique ou certificat de conformité montré par le vendeur | Marché, variante et période exacts | Contrôler version du document, TVV, code moteur, boîte, unité et régime. Relever la page consultée | Saisie volontaire. Pas de copie de catalogue commercial. Une brochure peut couvrir plusieurs moteurs. |

### Accidents statistiques, hors historique individuel

| Fournisseur à consulter | Périmètre et accès à vérifier | Décision |
|---|---|---|
| ONISR · [observatoire national](https://www.onisr.securite-routiere.gouv.fr/) · rechercher les fichiers BAAC | France, séries par année, accidents corporels, fichiers et définitions à vérifier. Même statut documentaire et juridique en attente que ci-dessus. | Exclure du dossier. Une clé d’accident statistique, un lieu, un modèle ou une date ne permettent aucune attribution à un exemplaire. Aucun croisement avec les pièces du vendeur. |

## Quelle preuve demander ?

« Absent » vise les onze colonnes de mars 2015. Une autre source reste à qualifier avant d’être présentée comme ouverte. Une déclaration du vendeur et une pièce consultée sont deux origines distinctes.

| Information | Catalogue local ou calcul | À demander au vendeur | Limite, accès réservé ou inconnue |
|---|---|---|---|
| Plaque | Absente | Champs techniques utiles du certificat | Aucune consultation SIV par plaque |
| VIN | Absent | Vérification visuelle de concordance sur place | Aucune transmission ou conservation dans l’application |
| CNIT | Code de type | Rubrique D.2.1 si renseignée | Plusieurs lignes possibles |
| Variante | TVV, marque, nom | Type, variante et version du certificat | Finition et options à confirmer |
| Motorisation | Code énergie, désignation | Code moteur, fiche de la variante | L’énergie ne suffit pas à identifier le moteur |
| Boîte | Code ADEME brut | Type et nombre de rapports | Décodage à vérifier par édition |
| Puissance | kW, ch métriques ≈ kW × 1,3596216173 | Fiche moteur | Ni puissance fiscale ni nécessairement puissance cumulée hybride |
| Couple et plage de régime | Absents | Valeur en Nm et intervalle en tr/min pour ce moteur | Indéductibles de la seule puissance maximale |
| Masse | Minimum et maximum en ordre de marche, kg | Caractéristiques de la version | Charge réelle inconnue |
| Rapport ch/t | ch × 1 000 / masse minimale en kg, si positive et puissance connue | Confirmer la variante | Calcul théorique, dépend de la borne |
| Consommation | Mixte homologuée, L/100 km | Cycle et version | Usage réel inconnu, ne pas classer des cycles incompatibles |
| Émissions | CO₂ mixte, g/km | Valeur et cycle du document | Autres polluants absents de l’extrait |
| Rappels | Absents, avis publics à étudier | Confirmation constructeur, justificatif daté | Application et réalisation à confirmer séparément |
| CT | Absent | Dernier PV et éventuelle contre-visite | Résultat inconnu sans pièce lisible |
| Kilométrage | Absent | Relevés datés avec unité, PV et entretien | Lecture ponctuelle, continuité non garantie |
| Changements de titulaire | Absents | Événements effectivement visibles dans le rapport partagé | Ne pas déduire un nombre de propriétaires |
| Sinistres | Absents | Mentions visibles, expertises et réparations documentées | Un dossier vide ou partiel n’écarte aucun accident |

## Protocole avant de retenir un nouveau lot

1. Sur la page primaire, relever producteur, ressource exacte, date de consultation, version, territoire, période couverte, cadence et corrections. Archiver la référence des conditions applicables, y compris attribution, téléchargement, modification, redistribution, quotas et coût. Arrêter si les droits nécessaires restent incertains ou si un paiement est requis.
2. Sur un lot public autorisé sans identifiants individuels, figer le SHA-256, l’encodage, le séparateur et le dictionnaire. Convertir deux fois hors ligne et comparer les sorties. Mesurer les effectifs, valeurs absentes, unités et collisions sur le lot entier.
3. Pour chaque édition, examiner dans l’ordre source les dix premières clés uniques, les dix premières clés ambiguës et les dix premières lignes incomplètes, ou toutes si moins nombreuses. Comparer les lignes originales et les champs lus. Compter séparément correspondances confirmées, contradictoires et indécidables. Cet échantillon ciblé ne donne pas un taux de couverture.
4. Pour les rappels, prendre les dix premiers avis automobiles par référence triée de chaque lot autorisé. Vérifier manuellement référence, version, pays et fenêtre de fabrication. Inclure des contre-exemples synthétiques de modèle homonyme, fabrication hors période, date inconnue, doublon traduit et avis retiré. Un résultat demeure une piste à vérifier auprès de la marque.
5. Pour les démarches individuelles, se limiter aux notices publiques et à des relevés fictifs hors ligne. Tester pièce absente, résultat ambigu et deux relevés contradictoires. Ne jamais soumettre de plaque, VIN ou document à un portail pour tester. Publier uniquement les constats agrégés et les limites.

## Trois intégrations recommandées

1. **Demande HistoVec et dernier PV** — Aider immédiatement l’acheteur sans identification exacte. Texte local et lien officiel après vérification, faisabilité élevée, coût applicatif nul. Le partage et la lisibilité des pièces restent incertains.
2. **Relevés manuels datés du CT** — Comparer des lectures de compteur et préparer les questions. Faisabilité moyenne, calcul local gratuit, avec gestion des corrections, unités et dates incertaines. Aucun besoin d’extraction de PDF.
3. **Deuxième édition ADEME** — Élargir les variantes recherchables. Faisabilité conditionnelle à la revue du lot 2014, de ses droits et du poids mobile. Import statique sans service payant uniquement si ces contrôles aboutissent. Préserver les ambiguïtés entre éditions.
