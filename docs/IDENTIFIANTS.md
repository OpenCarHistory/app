# Comparer deux documents dans un dossier

Dans « Mes dossiers », choisir la voiture puis « Comparer · VIN » ou « Comparer · Plaque ». Recopier le même type d’identifiant depuis deux pièces dans les champs masqués. Pour les essais, utiliser exclusivement les chaînes fictives du [test local](../tools/check_identifiers.py).

- **Concordance** signifie que les deux saisies se ressemblent à la casse, aux espaces ordinaires et aux tirets simples près. Elle ne prouve ni l’identité du véhicule ni l’authenticité des pièces.
- **Écart** invite à relire les deux documents. Une erreur de transcription est possible.
- **Comparaison impossible** signale une valeur vide ou hors format. Les formats couverts sont les VIN de 17 caractères alphanumériques sans I, O ou Q et les plaques au format français de deux lettres, trois chiffres et deux lettres sans I, O ou U. Les anciens formats et les caractères ambigus ne sont pas corrigés. La comparaison ne contrôle ni l’attribution ni les séries réservées.

Chaque validation remplace le résultat précédent de ce type dans le dossier actif. Annuler le conserve. L’application ne garde que le résultat en mémoire, sans les deux valeurs. Retirer le résultat, effacer le dossier ou recharger la page le supprime. Aucun appel à un registre. Le clavier, le presse-papiers du système et les extensions du navigateur restent hors du contrôle de l’application.

## Vérifier la confidentialité

Après `CI=true GITHUB_REPOSITORY=OpenCarHistory/app bash tools/check.sh`, lancer `python3 tools/check_identifiers.py` avec Playwright Python et Chromium disponibles localement. La variable `CHROMIUM` peut indiquer le chemin du navigateur.

Le test utilise le build Web à 360 px en contexte vierge. Il intercepte les ressources sur la machine de test et refuse toute requête supplémentaire après chargement. Il surveille les marqueurs fictifs dans la console, les navigations et les champs après validation, les stockages Web et les téléchargements. Il teste le retrait de chaque résultat. Aucun export de dossier n’est disponible dans cette version. Vérifier les futurs exports au titre des issues #26 et #30, ainsi que le comportement des claviers sur téléphones réels.
