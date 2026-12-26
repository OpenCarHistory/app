# OpenCarHistory · Essai privé du parcours acheteur

Utilise uniquement les valeurs fictives de ce guide et les types publics du catalogue. Ne saisis aucun identifiant de véhicule, lien de partage ou document personnel. Aucun compte ni envoi au vendeur. Les dossiers sont perdus au rechargement.

## Ouvrir l’application

1. Décompresse l’archive dans un nouveau dossier vide. Il doit contenir ce guide et le sous-dossier `app`. Ne lance pas le serveur depuis le dossier de tes téléchargements.
2. Dans ce nouveau dossier, ouvre un terminal et lance avec Python 3 `python3 -m http.server 3040 --bind 127.0.0.1`. Le serveur temporaire reste limité à cet ordinateur.
3. Dans une fenêtre privée de Chrome ou Chromium, ouvre [l’application locale](http://127.0.0.1:3040/app/). Conserve la barre finale. L’ouverture directe du fichier HTML ne permet pas de préparer la copie hors ligne.

## Comparer deux variantes

- Recherche `modeleabsentfictif`. Vérifie que l’application explique la limite du catalogue et permet d’ouvrir « Mes dossiers ». Dans B, écris « Fictive beta » pour la version annoncée. Reviens à A puis au catalogue.
- Efface la recherche. En mode CNIT, saisis le code de type public `M10LEXVP000Y688`. Coche les deux lignes LEXUS RC F et compare-les. Les mentions `UXC1(EU,M)` et `UXC1(EU.M)` doivent rester distinctes. La ponctuation ne prouve aucune différence mécanique.

## Préparer la visite de A

1. Dans « Mes dossiers », active le critère de contrôle favorable. Ajoute une déclaration sans résultat. Dans « Préparer ma visite » puis « Questions », vérifie que le dernier PV et le rapport HistoVec restent à demander.
2. Ajoute deux contrôles fictifs « PV consulté » avec le résultat « Favorable » et l’unité km. Indique 147200 le 11/03/2024 puis 143800 le 09/03/2026. Le critère est satisfait. Dans « Compteur », vérifie la baisse de 3 400 km et ses deux sources.
3. Corrige le second relevé à 148300. Le compteur indique maintenant +1 100 km. La question sur la baisse disparaît et la demande HistoVec reste visible.
4. Dans la chronologie, ajoute un entretien confirmé sur facture au 09/03/2026 à 148500 km. Vérifie que les deux lectures du jour sont à clarifier. Corrige l’entretien à 148300 km et confirme de nouveau. Le calcul reprend.
5. Reviens au dossier puis ouvre « Relire la synthèse ». Vérifie les réserves sur la version et l’historique. Si tu ouvres l’impression, annule sans enregistrer. Vérifie que B conserve « Fictive beta » et aucun contrôle de A.

## Vérifier la reprise hors ligne et terminer

Depuis le catalogue, ouvre « Hors ligne » puis « Préparer hors ligne ». Attends « Prêt hors ligne ». Garde une fenêtre privée ouverte sur un onglet vide et ferme les onglets de l’application. Arrête le serveur avec Ctrl+C. Rouvre la même adresse dans la session privée. Le catalogue doit fonctionner et les deux dossiers doivent être vides.

Ferme la session privée et arrête le serveur s’il tourne encore. Un PDF volontairement enregistré reste sur l’appareil. L’essai local ne valide ni le comportement du clavier système ni les lecteurs d’écran sur téléphone.

## Sources et limites

Catalogue ADEME France, édition de mars 2015, onze champs extraits et espaces de bord retirés. [Notice](https://www.data.gouv.fr/datasets/emissions-de-co2-et-de-polluants-des-vehicules-commercialises-en-france) et [Licence Ouverte](https://www.etalab.gouv.fr/licence-ouverte-open-licence/) indiquée par le dépôt. Ce lot ne fournit aucun historique individuel. Les transcriptions sont manuelles. Aucune conclusion sur l’état mécanique ou la validité juridique du contrôle.

Les mentions des composants tiers figurent dans `app/assets/NOTICES`. La licence du code reste à décider séparément. Cette copie est destinée à la recette privée.
