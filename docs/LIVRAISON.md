# Préparer et vérifier une livraison Web

**Cible v1.0 en revue, publication non autorisée.** Le numéro technique reste `0.1.1+2`. Cette fiche décrit la branche de recette issue de [#52](https://github.com/OpenCarHistory/app/pull/52). Revoir le périmètre sur le commit effectivement retenu avant de dater les notes. Suivi dans [#32](https://github.com/OpenCarHistory/app/issues/32).

## Notes pour les acheteurs

- Rechercher une version par modèle ou CNIT, filtrer, examiner les variantes et comparer deux fiches. La puissance, la masse, les consommations et le CO₂ concernent le type homologué. Une valeur absente reste inconnue.
- Ouvrir deux dossiers temporaires, même sans fiche. Préparer une demande au vendeur, comparer localement deux saisies d’un identifiant et relever manuellement les mentions de l’annonce, des contrôles, de l’entretien et d’HistoVec.
- [Préparer une visite](VISITE.md), distinguer déclarations et pièces consultées, vérifier les dates et les unités, relire les écarts et les questions. Une baisse du compteur appelle une vérification. Aucun résultat ne garantit l’état du véhicule ou l’absence d’accident.
- Associer une fiche à titre d’hypothèse. [Relire la synthèse](SYNTHESE.md) et, si le navigateur le permet, enregistrer un PDF avec l’impression locale. [Préparer la copie publique](HORS_LIGNE.md) et [ajouter une icône](INSTALLATION_WEB.md) sont deux choix distincts.

Aucun accès au SIV, identification automatique, import de rapport privé, interprétation de PDF, vérification d’authenticité ou rapprochement automatique avec des campagnes de rappel. Une ouverture de site externe nécessite le réseau. La disponibilité de guides supplémentaires dépend des PR retenues.

**Confidentialité.** Aucun compte, publicité ni télémétrie. Les requêtes de chargement passent par l’hébergeur. Les dossiers restent en mémoire et sont perdus au rechargement. Ne pas saisir de coordonnées ou de liens de partage. Terminer la relecture avant de fermer la page. Les copies volontaires dans le presse-papiers et les fichiers imprimés dépendent du système. Les supprimer séparément, surtout sur appareil partagé.

## Données, composants et droits

**Seul jeu redistribué** · ADEME, [véhicules commercialisés en France](https://www.data.gouv.fr/datasets/emissions-de-co2-et-de-polluants-des-vehicules-commercialises-en-france), édition 40 de mars 2015. [Licence Ouverte](https://www.etalab.gouv.fr/licence-ouverte-open-licence/) indiquée dans le dépôt. Confirmer la version exacte et les mentions exigées pour cette archive sur la notice officielle avant publication ([#1](https://github.com/OpenCarHistory/app/issues/1)). Onze champs extraits, espaces de bord retirés, aucune fusion. Sur 20 880 lignes, 20 819 CNIT distincts. La date est celle du catalogue. Mise à jour explicite par le [convertisseur](../tools/catalog.py) après revue des droits et du [schéma](CATALOGUE.md). Aucune actualisation en cours de visite.

**Mentions distribuées** · Conserver `assets/NOTICES` dans le build et la copie hors ligne. Avec Flutter 3.50.4 et le verrou actuel, [le contrôle](../tools/notices.py) suit les 14 dépendances d’exécution du graphe Dart, hors outils de test. Il compare les textes locaux aux mentions générées avant le calcul des empreintes.

| Composants | Vérification et obligations à conserver |
|---|---|
| Flutter, flutter_localizations, material_ui, cupertino_ui, characters, collection, intl, listen, meta, path, vector_math | Textes BSD à trois clauses, dont le texte du SDK pour flutter_localizations. Conserver les crédits, conditions et exclusions de garantie. Ne pas suggérer de parrainage. |
| clock, material_color_utilities, Roboto Regular | Apache 2.0. Garder la licence, les mentions applicables et signaler les modifications. |
| sky_engine | Plusieurs licences. Comparer chaque texte, même si Flutter regroupe les noms. Revoir aussi les composants Web et CanvasKit lors de tout changement de SDK. |
| Material Icons | Sous-ensemble généré par Flutter. Ajouter crédit Google, source, transformation et texte CC BY 4.0 fourni dans `MaterialIcons_LICENSE.txt` du SDK. |

**Code OpenCarHistory** · Aucune décision de licence prise ici. Attendre l’accord du mainteneur et le consigner séparément. La présence des textes ne prouve ni l’exhaustivité des obligations pour chaque binaire ni la compatibilité avec une future licence du code. Revoir cette compatibilité, les polices et les droits sur les données avant tout feu vert.

## Avant la validation du mainteneur

1. Identifier le commit candidat, les PR incluses, le dernier commit déployé et vérifié et son exécution Pages. Relever la version technique, les empreintes du catalogue et le préfixe de cache affiché par le build. Conserver les références et résultats sans données de visite.
2. Sur une copie propre de la cible, vérifier les dépendances, les droits et la version retenue. Exécuter les commandes ci-dessous avec les [prérequis locaux](RECETTE_CONFIDENTIALITE.md). Vérifier aussi les deux OS physiques avec la [grille mobile](ACCESSIBILITE.md), le dialogue d’impression, l’installation et le redémarrage sans réseau.
3. Reporter les écarts et la décision sur la PR. Suspendre si un contrôle manque, si un droit reste incertain ou si la révision change. Rejouer sur la nouvelle cible. Une suspicion de fuite se signale en privé sans trace brute.

```bash
set -e
CI=true GITHUB_REPOSITORY=OpenCarHistory/app bash tools/check.sh
python3 -B tools/test_dossier_audit.py
python3 -B tools/check_dossier.py
python3 -B tools/check_visit.py
python3 -B tools/check_print.py
python3 -B tools/check_install.py
python3 -B tools/check_offline.py
```

Le [workflow Pages](../.github/workflows/pages.yml) vérifie les PR. Une mise à jour de `main` ou un lancement manuel sur `main` peut publier après vérification. L’autorisation doit donc précéder l’intégration sur cette branche. Ne pas utiliser le script d’initialisation de dépôt pour une livraison.

## Préparer une copie privée de recette

Après les contrôles sur une copie propre du commit retenu, lancer `python3 -B tools/candidate.py`. Cette étape facultative écrit dans `build/`, hors de `build/web/`. Elle ne publie rien. Pour un même build, le même [guide](ESSAIS.md) et les mêmes versions de Python et zlib, deux exécutions produisent les mêmes octets. Le nom reprend les douze premiers caractères du SHA-256 du ZIP. Conserver l’empreinte complète affichée avec le commit testé. Un fichier de même nom au contenu différent bloque l’écriture.

Le ZIP contient le guide, les 22 ressources publiques utilisées hors ligne et `och-worker.js` sous `app/`. Le script vérifie le chemin de base, le catalogue figé, le repère des crédits de polices et la correspondance exacte du worker avec les ressources et son modèle. Une modification du build nécessite une nouvelle compilation et une nouvelle recette. Les autres fichiers restent exclus, y compris les sources, les journaux et les fichiers de débogage.

Sur Linux, comparer le résultat de `sha256sum chemin/vers/archive.zip` à l’empreinte communiquée. Sur macOS, utiliser `shasum -a 256 chemin/vers/archive.zip`. Décompresser ensuite dans un dossier vide et suivre `ESSAIS.md`. Le guide indique la version complète du cache, distincte de l’empreinte du ZIP. Ces contrôles de cohérence ne prouvent ni l’origine du build ni la validation des droits. Ils ne remplacent pas les essais navigateur et téléphone.

## Après un déploiement autorisé

- Contrôler le commit de l’exécution et la réussite de `verify` puis de `publish`. Depuis un profil neuf, vérifier l’adresse HTTPS indiquée par Pages, la base `/app/`, le catalogue de mars 2015, les mentions dans `assets/NOTICES` et la version de `och-worker.js` sur le serveur.
- Rejouer les [cas d’achat](RECETTE_ACHAT.md) sur données fictives. Vérifier notamment les deux lignes du CNIT partagé, la correction de −3 400 à +1 100 km, le dossier B intact et l’absence de saisie après rechargement.
- Depuis un profil déjà préparé, rechercher la mise à jour en ligne, terminer la visite puis fermer tous les onglets et fenêtres de l’application. Rouvrir sans réseau et consulter une fiche. Tester aussi la suppression volontaire puis la réouverture en ligne.
- Consigner révision, navigateur, résultats et heure. En cas d’anomalie bloquante, suspendre la validation et préparer le retour ci-dessous.

## Revenir à la dernière version vérifiée

1. Partir de la tête de `main` sur une branche de correction dédiée. Dans une PR, annuler les changements fautifs en ordre inverse, préserver les correctifs indépendants et comparer le résultat au dernier commit valide. Restaurer ensemble les ressources, le catalogue et le verrou compatibles. Aucun déplacement forcé de branche ni réemploi d’un ancien répertoire de build.
2. **Si la cible possède le mode hors ligne**, reconstruire et régénérer le worker avec les ressources restaurées. Garder le même chemin et le même périmètre. Vérifier que les empreintes correspondent au contenu restauré. Un appareil hors réseau conserve son édition jusqu’à la prochaine mise à jour réussie.
3. **Si la cible précède le mode hors ligne**, une simple disparition du script peut laisser une copie active. Inclure dans la PR de secours [le script de retrait](../tools/retire_worker.js) comme `web/och-worker.js` à la place du générateur. Vérifier après compilation que `build/web/och-worker.js` lui est identique, accessible en JavaScript sans redirection à l’ancienne adresse. Conserver cette réponse pour les appareils revenant tardivement en ligne. Le script attend la fermeture des clients, supprime seulement les caches de ce périmètre et se désinscrit. Il reste hors du build normal.
4. Vérifier la PR de secours et rejouer les scénarios applicables à la cible. Faire valider par le mainteneur avant toute intégration. Après déploiement autorisé, refaire les contrôles serveur et navigateur, y compris avec un profil possédant l’édition retirée. Sans mode hors ligne, attendre la disparition du worker puis une ouverture en ligne.
5. Si une ancienne copie persiste, terminer la visite puis utiliser « Hors ligne » → « Supprimer la copie publique », confirmer, fermer toutes les fenêtres et rouvrir en ligne. Vérifier séparément l’icône installée. Éviter l’effacement global des données de l’origine, qui peut toucher d’autres applications.

[La simulation locale](../tools/check_offline.py) utilise deux pages publiques différenciées par un marqueur et leurs empreintes. Elle exerce A → B → A puis le retrait à deux onglets. Elle ne reproduit ni le réseau Pages ni un déploiement réel d’une ancienne version.
