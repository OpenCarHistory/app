# Démarrage sur GitHub Free

## Option 1 · Dépôt neuf avec GitHub CLI

Sur Mac avec Homebrew, installer GitHub CLI si nécessaire avec `brew install gh`. Ouvrir un terminal dans le dossier décompressé, en dehors de tout dépôt. Remplacer COMPTE par le pseudo GitHub personnel. Le script crée un dépôt **public** et tente d’activer Pages. Il ne faut pas créer de dépôt au préalable.

```bash
gh auth login --hostname github.com --web --git-protocol https --scopes workflow
bash tools/publish.sh COMPTE opencarhistory
```

Le script refuse un compte différent ou un dépôt déjà existant. Il versionne uniquement les fichiers du projet prévus dans l’archive. La commande de connexion est inutile si le compte actif est déjà autorisé à publier des workflows. En cas d’échec après création du dépôt, ne pas relancer le script depuis zéro. Vérifier `git status`, `git remote -v` et la page du dépôt. Si seul le push manque, lancer `gh auth setup-git` puis `git push -u origin main`.

## Option 2 · Dépôt créé sur le site

Sur [GitHub](https://github.com/new), choisir le propriétaire et créer un dépôt public vide nommé opencarhistory ou app. Ne pas initialiser de README, de .gitignore ni de licence. Décompresser l’archive puis ouvrir le terminal à la racine contenant pubspec.yaml. Avec un Git authentifié et autorisé à publier des workflows, remplacer PROPRIETAIRE et DEPOT dans la commande suivante.

```bash
git init -b main
git add .github .gitignore AGENTS.md README.md assets docs lib pubspec.yaml pubspec.lock test tools web
git commit -m "Initialiser le comparateur Flutter et les données ADEME"
git remote add origin https://github.com/PROPRIETAIRE/DEPOT.git
git push -u origin main
```

Si le dépôt est déjà initialisé, le cloner d’abord. Comparer les fichiers existants avant d’ajouter le projet, y compris .github et .gitignore. Ne jamais forcer un push.

## Publication

Dans Settings → Pages, vérifier la source GitHub Actions. Si le premier déploiement a précédé ce réglage, ouvrir Actions → Vérification et Pages → Run workflow → main. Les pull requests vérifient le code sans publier. Seule la branche main déclenche la mise en ligne. L’adresse prévue est https://PROPRIETAIRE.github.io/DEPOT/ une fois le déploiement réussi. Le nom du dépôt détermine automatiquement le chemin de base du build. Ni serveur permanent, ni carte bancaire, ni domaine personnalisé requis.

## Codex Cloud

Dans [les paramètres GitHub du connecteur](https://github.com/apps/chatgpt-codex-connector/installations/select_target), choisir le compte, conserver les autres dépôts déjà autorisés et ajouter uniquement ce nouveau dépôt. Ne placer aucun jeton dans le code ou le chat.

Sur le Web ou dans l’application de bureau, ouvrir Codex, choisir Cloud puis Create environment. Nom suggéré OpenCarHistory. Choisir le dépôt et donner cette instruction à l’assistant de configuration.

> Utilise Linux x86_64 et le dépôt sélectionné sur main. Lis AGENTS.md et README.md. Depuis la racine du dépôt, exécute bash tools/setup.sh pour installer Flutter 3.50.4 en cache, puis bash tools/check.sh pour vérifier le catalogue, le formatage, l’analyse, les tests et la compilation Web. Ne configure ni secret ni service payant. Limite le réseau à l’installation et vérifie que les tests fonctionnent hors ligne. Indique les étapes validées et toute erreur restante.

Le téléchargement nécessite un accès aux distributions Flutter et aux paquets Dart pendant la préparation. Prévoir plusieurs gigaoctets temporaires. Vérifier le compte rendu, publier l’environnement pour le réutiliser, puis le sélectionner depuis le téléphone. La consommation de Codex dépend du forfait ChatGPT, indépendamment du fonctionnement gratuit de l’application.

[Documentation Codex Cloud](https://learn.chatgpt.com/docs/environments/cloud-environments)

### Première tâche suggérée

> Lis AGENTS.md. Ouvre une branche pour intégrer l’archive ADEME 2014 en conservant la couverture 2015. Documente la licence, vérifie les colonnes et l’empreinte du fichier, conserve les doublons utiles et indique la source de chaque résultat. Ajoute les tests de correspondance et de champs absents. Aucune API payante et aucune donnée personnelle. Exécute bash tools/check.sh et prépare une pull request avec les résultats, sans fusionner.
