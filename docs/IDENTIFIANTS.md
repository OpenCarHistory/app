# Comparer deux documents dans un dossier

Dans « Mes dossiers », choisir la voiture puis « Comparer · VIN » ou « Comparer · Plaque ». Recopier le même type d’identifiant depuis deux pièces dans les champs masqués. Pour les essais, utiliser exclusivement les chaînes fictives du [test local](../tools/check_identifiers.py).

- **Concordance** signifie que les deux saisies se ressemblent à la casse, aux espaces ordinaires et aux tirets simples près. Elle ne prouve ni l’identité du véhicule ni l’authenticité des pièces.
- **Écart** invite à relire les deux documents. Une erreur de transcription est possible.
- **Comparaison impossible** signale une valeur vide ou hors format. Les formats couverts sont les VIN de 17 caractères alphanumériques sans I, O ou Q et les plaques au format français de deux lettres, trois chiffres et deux lettres sans I, O ou U. Les anciens formats et les caractères ambigus ne sont pas corrigés. La comparaison ne contrôle ni l’attribution ni les séries réservées.

Chaque validation remplace le résultat précédent de ce type dans le dossier actif. Annuler le conserve. L’application ne garde que le résultat en mémoire, sans les deux valeurs. Retirer le résultat, effacer le dossier ou recharger la page le supprime. Aucun appel à un registre. Le clavier, le presse-papiers du système et les extensions du navigateur restent hors du contrôle de l’application.

## Préparer la visite

Dans « Préparer ma visite » puis « Questions », un écart invite à relire les deux pièces avant de demander une explication. Si la comparaison est impossible, vérifie le format et la lisibilité. Une concordance ou une comparaison non effectuée n’ajoute aucune question ni preuve au dossier.

La synthèse et l’impression volontaire reprennent uniquement le type de comparaison à revoir, le motif et la démarche proposée. Aucune des deux valeurs ne figure dans le rapport. Le brouillon destiné au vendeur reste générique. Après correction ou retrait, rouvre les questions et la synthèse. Une copie déjà enregistrée reste inchangée.

### Essai fictif

1. Dans A, ouvre « Comparer · Plaque » et utilise les valeurs fictives `SS-000-SS` et `SS-000-XX`. Vérifie que « Plaque · les deux saisies diffèrent » apparaît dans les écarts, puis dans la synthèse, sans les valeurs. B reste indépendant.
2. Recommence avec le second champ vide. La comparaison passe dans « À demander ». Le premier écart disparaît.
3. Utilise `SS-000-SS` et `ss 000 ss`. Vérifie que la question disparaît sans ajouter de fait documenté. Retire le résultat dans le dossier.

## Vérifier la confidentialité

Après `CI=true GITHUB_REPOSITORY=OpenCarHistory/app bash tools/check.sh`, lancer `python3 tools/check_identifiers.py` avec Playwright Python et Chromium disponibles localement. La variable `CHROMIUM` peut indiquer le chemin du navigateur.

Le test utilise le build Web à 360 px en contexte vierge. Il intercepte les ressources sur la machine de test et refuse toute requête supplémentaire après chargement. Il surveille les marqueurs fictifs dans la console, les navigations et les champs après validation, les stockages Web et les téléchargements. Il teste le retrait de chaque résultat. Pour vérifier les questions et le PDF en mémoire hors connexion, lancer aussi `python3 -B tools/check_dossier.py`. Le comportement des claviers sur téléphones réels reste à tester.
