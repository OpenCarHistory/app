# Relire une synthèse d’achat

1. Facultatif, cocher une ou deux versions du catalogue. Dans « Mes dossiers », sélectionner la voiture A ou B, puis « Associer une fiche ». Choisir la variante à examiner. Une fiche cochée seule ne modifie aucun dossier.
2. Relire les contrôles et ajouter les faits utiles. Choisir « Relire la synthèse ». La date est celle de la préparation sur l’appareil. L’association indique une hypothèse de version. Le catalogue donne les caractéristiques du type et son édition, sans dater ce véhicule.
3. Commencer par les écarts et les pièces à demander. Les relevés documentés sont séparés des déclarations. Les mentions sans jour certain restent à la fin de chaque groupe. Les calculs précisent les deux lectures et leurs sources. Une baisse appelle une vérification. L’authenticité des pièces, la validité du contrôle et l’absence de sinistre ne sont jamais certifiées.
4. Revenir au dossier pour corriger une lecture, changer la fiche ou la retirer. Rouvrir la synthèse pour la recalculer. Le bouton de retrait laisse la sélection du comparateur intacte. Effacer un dossier retire aussi sa fiche associée.

La synthèse est un instantané en mémoire. Elle ne reprend ni alias, ni texte de l’annonce, ni identifiant, ni lien privé, ni pièce d’origine. Les dates, valeurs numériques et mentions documentées peuvent rester sensibles. Relire la totalité avant de montrer cette vue à un tiers.

## Reconnaître la ligne choisie

Le choix et le dossier affichent les mêmes repères du catalogue. Comparer le CNIT, la variante, l’énergie, la puissance et le code de boîte lorsqu’ils sont renseignés. La référence de ligne est la position dans le catalogue de cette édition, à partir de 1. Elle distingue deux entrées proches sans identifier une voiture particulière. Elle ne permet pas de suivre une version entre éditions.

Le CNIT peut être partagé. Deux codes d’énergie affichés dans un ordre différent ne prouvent pas une différence mécanique. Conserver les fiches cochées et annuler le choix en cas de doute. La synthèse et le document imprimé excluent le CNIT, la variante technique et la référence de ligne.

## Essai local

Sans fiche associée, vérifier que la version reste à confirmer. Choisir ensuite une fiche et vérifier la source, la puissance et l’édition. Dans A, ajouter deux PV fictifs du 09/03/2024 et du 09/03/2026 à 147 200 et 143 800 km. Vérifier la baisse de 3 400 km et la demande HistoVec. Corriger à 148 300 km, rouvrir et retrouver +1 100 km sans la question sur la baisse. La demande de rapport subsiste. B reste indépendant.

Pour tester un choix ambigu, chercher le type public `M10ALFVP000K441` et cocher ses deux lignes. Ouvrir « Mes dossiers » puis « Associer une fiche ». Les deux options ont le même nom commercial, la même variante et la même puissance. Sélectionner la ligne « GP/ES » et retrouver ce code dans A. Choisir « Changer de fiche » puis « Annuler ». Vérifier que la ligne reste la même, puis choisir « ES/GP ». Vérifier que B reste vide et que les deux sélections du catalogue sont intactes.

## Enregistrer localement

L’icône d’impression de la synthèse ouvre une confirmation. « Annuler » ne prépare aucun document. « Ouvrir l’impression » transmet la vue filtrée au dialogue du navigateur. Choisir « Enregistrer au format PDF », un nom générique comme `OpenCarHistory.pdf` et un dossier local non synchronisé. Désactiver les en-têtes et pieds de page ajoutés par le navigateur. Contrôler l’aperçu et les propriétés avant toute transmission.

Le titre proposé reste OpenCarHistory. Le nom final, les options d’impression, les dates et les propriétés ajoutées par le système dépendent du navigateur et de la destination. L’application ne sait pas si la copie a été enregistrée. Si aucun dialogue ne s’ouvre, revenir à la synthèse consultable. Si le PDF local est indisponible, ne pas choisir d’imprimante distante. Effacer le dossier ne supprime ni le fichier, ni une éventuelle copie gérée par le système.

Le navigateur compose une table temporaire à partir de la même synthèse. Aucun téléchargement de police ou de service PDF. La date, la version et la réserve sur l’historique sont répétées dans l’en-tête du tableau. La mise en page des sauts et la répétition de l’en-tête sont à vérifier sur le navigateur utilisé. La table est retirée en fin d’impression, à la fermeture de la vue ou au départ de la page.

Après compilation, exécuter `python3 tools/check_print.py` avec Chromium, Playwright Python 1.62 et pypdf 6.21.4. Le test produit deux PDF synthétiques en mémoire et vérifie la pagination, le texte, le titre, l’absence d’auteur et d’un marqueur privé, le retrait de la table et l’absence de requête. Il simule la commande d’impression. Compléter sur téléphone en vérifiant l’annulation et les options locales du système.
