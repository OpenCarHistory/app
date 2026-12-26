# Rejouer un achat avant publication

Cette recette teste le build de production sous `/app/` avec un profil Chromium vierge. Elle n’utilise aucun véhicule individuel. Le serveur temporaire écoute uniquement sur 127.0.0.1. Aucun fichier personnel, capture, vidéo ou journal brut ne doit être joint aux résultats.

## Procédure locale

Reprendre les prérequis de la [recette de confidentialité](RECETTE_CONFIDENTIALITE.md). Depuis le dépôt préparé, lancer les contrôles suivants.

```bash
set -e
CI=true GITHUB_REPOSITORY=OpenCarHistory/app bash tools/check.sh
python3 -B tools/test_dossier_audit.py
python3 -B tools/check_dossier.py
python3 -B tools/check_visit.py
```

Le dernier script joue le même scénario deux fois. Le premier passage utilise le serveur en ligne. Après préparation de la copie publique, le script ferme la page, rend le serveur indisponible, coupe le réseau dans Chromium puis ouvre une nouvelle page. Le second passage doit repartir de dossiers vides. Les deux parcours contrôlent les requêtes, le stockage et le contenu du cache public. Le script s’arrête dès qu’une étape échoue. La CI standard ne remplace pas ces essais navigateur.

## Résultats attendus dans les deux modes

| Cas | Manipulation | Résultat observable |
|---|---|---|
| R02 · Modèle absent | Chercher le modèle fictif du script. Ouvrir A sans fiche et remplir la version annoncée. | La limite de couverture est visible. La saisie manuelle reste possible et survit au retour au catalogue. |
| R01 · Code partagé | En mode CNIT, chercher le type public `M10LEXVP000Y688` puis comparer les deux lignes. | Deux lignes LEXUS RC F, édition ADEME de mars 2015. Vérifier les mentions distinctes `UXC1(EU,M)` et `UXC1(EU.M)`. Cette ponctuation ne prouve pas une différence mécanique. |
| R03 · Contrôle technique | Sans contrôle, ouvrir les questions. Activer le critère favorable et ajouter une simple déclaration sans résultat. | Le dernier PV doit être demandé. Le critère reste en attente jusqu’au PV favorable documenté. |
| R04 et R06 · Justificatifs manquants | Ajouter deux PV favorables, en km, à 147 200 le 11/03/2024 puis 143 800 le 09/03/2026. Corriger le deuxième à 148 300. | Le compteur présente les deux sources. La baisse de 3 400 km devient une hausse de 1 100 km. La question sur la baisse disparaît. La demande HistoVec reste présente. |
| R05 · Même jour | Ajouter une facture confirmée à 148 500 km le 09/03/2026. La corriger à 148 300 et reconfirmer. | Les deux valeurs différentes sont visibles sans ordre imposé, le calcul est suspendu. Après correction, le calcul reprend sans compter deux fois la même lecture. |
| R07 · Deux dossiers | Ajouter la consultation HistoVec fictive, confirmer la transcription, associer une fiche et relire la synthèse de A. Revenir à B. | La version reste à confirmer et l’historique incomplet ne permet pas d’exclure un sinistre. B garde sa version distincte, sans contrôle ni mention HistoVec de A. L’effacement est testé séparément par `check_dossier.py`. |

## Contrôles complémentaires

- **R08** · Import automatique de document indisponible. Continuer avec la saisie manuelle.
- **R09 et R12** · Rejouer `python3 -B tools/check_offline.py` pour la coupure pendant la mise à jour, la reprise et la purge. Vérifier manuellement les avertissements sur les destinations externes.
- **R10** · Suivre la [recette mobile](ACCESSIBILITE.md). Refaire les actions au clavier et au lecteur d’écran sur iPhone et Android physiques. La fenêtre simulée du scénario d’achat mesure 390 × 844 px.
- **R11** · Compléter la vérification de la synthèse avec `python3 -B tools/check_print.py` et le dialogue local d’impression sur appareil. Annuler et vérifier le retour au dossier.

Consigner la révision, l’environnement, les cas exécutés, les écarts et les références des corrections. Ne pas autoriser de publication si la recette échoue. Rejouer après intégration sur la cible retenue par le mainteneur.
