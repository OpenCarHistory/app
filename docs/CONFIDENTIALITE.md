# Confidentialité du parcours acheteur

La recherche fonctionne dans la page. Pour essayer l’application, utiliser une désignation commerciale ou un code de type public. Ne pas saisir de plaque, VIN, lien de partage, nom ou coordonnées. L’hébergeur reçoit les requêtes habituelles de chargement, dont l’adresse IP, le chemin demandé et des informations sur le navigateur. Le projet ne maîtrise pas la conservation de ces journaux.

## Flux et durée de vie

| Catégorie | Entrée et traitement | Destination et fin de vie |
|---|---|---|
| Ressources publiques actuelles | Le navigateur charge HTML, moteur Flutter, polices, code et catalogue depuis l’hébergeur. Recherche et comparaison locales. | Fichiers publics dans le dépôt et le build. Le cache HTTP du navigateur peut survivre à la fermeture. Aucune saisie ne doit entrer dans une URL de ressource ou une clé de cache. |
| Recherche et sélection actuelles | Texte dans le champ et sa représentation normalisée, résultats, références aux fiches cochées en mémoire. | « Effacer » vide la recherche et ses résultats. « Vider » retire les sélections et conserve la recherche. Un rechargement complet réinitialise ces deux états applicatifs. |
| Futur dossier, faits et brouillons | Saisie volontaire, provenance et date, observations séparées par dossier. Prévenir avant la première saisie de la perte possible au rechargement. | Mémoire de la page uniquement. À la confirmation d’effacement, retirer données, textes, sélections, états dérivés et ressources temporaires du seul dossier visé. Annuler préserve tout. « Tout effacer » doit traiter tous les dossiers. |
| Pièces d’origine, si l’import devient disponible | Fichier choisi explicitement. Contrôler type, taille et durée avant traitement local. Interdire contenu actif et chargements distants. Un lien de partage HistoVec reste hors application. | Original chez l’utilisateur. Libérer les références, arrêter les traitements et révoquer les URL temporaires après lecture, refus, erreur, annulation et effacement. Conserver uniquement les faits confirmés. |
| Message copié ou rapport exporté, si activés | Montrer le contenu avant l’action. Exclure par défaut identifiants, notes libres, pièces et métadonnées sensibles. Utiliser un nom de fichier générique. | Copie ou téléchargement volontaire uniquement. Le presse-papiers, les fichiers enregistrés et leur éventuelle synchronisation par le système restent sous le contrôle de l’utilisateur après effacement. Aucun envoi automatique. |

La mémoire de la page peut être restaurée lors d’un retour arrière. Les objets libérés peuvent subsister jusqu’au passage du ramasse-miettes. L’application ne garantit ni effacement physique de la mémoire, ni suppression des traces du clavier, du navigateur ou des extensions. Sur un appareil partagé, fermer la session privée et supprimer les copies locales après usage.

**Hors connexion.** Après chargement, la recherche ne demande aucun accès distant. Ne jamais mettre en file une saisie pour envoi au retour du réseau. Le redémarrage hors ligne reste à tester lors de l’ajout du cache applicatif. N’y autoriser que des ressources publiques identifiées. Une mise à jour ou une panne ne doit pas exporter le dossier.

**Démarches externes.** N’ouvrir qu’une destination officielle vérifiée, après action explicite, sans paramètre personnel, référent ni accès à la fenêtre d’origine. Signaler le changement de site. Ne pas importer le rapport depuis une URL personnelle. Une absence d’information ne prouve aucune absence de sinistre.

## Essai automatisé de la recherche

Prérequis de [préparation](../README.md), Chromium et Playwright Python (essai avec Chromium 156 et Playwright 1.62). Utiliser un environnement de développement isolé. Le navigateur système peut être indiqué avec la variable `CHROMIUM`. Aucun paquet n’est ajouté à l’application.

```bash
CI=true GITHUB_REPOSITORY=OpenCarHistory/app bash tools/check.sh
python3 tools/check_privacy.py
```

[Le script](../tools/check_privacy.py) lit le build local et intercepte les ressources du contexte de test. Il refuse les requêtes inattendues, utilise un marqueur fictif, vérifie les navigations, l’historique, la console et les stockages. Il rejoue la saisie et son effacement avec le réseau simulé indisponible, puis vérifie la réinitialisation après rechargement. Les workers de service sont bloqués pour isoler ce test. Il ne valide ni les journaux de l’hébergeur, ni un démarrage sans réseau, ni les fonctions futures. Le test complémentaire ci-dessous reste nécessaire, notamment sur téléphone.

## Liste de revue reproductible

Utiliser un profil temporaire vierge, sans extension ni synchronisation, sur le build de la PR. Couper la collecte de captures, vidéos, traces et journaux réseau exportés. Préparer un marqueur synthétique distinct par champ et dossier, par exemple `ochtestlocalqx` et `ochtestlocalqy`. Ne jamais reproduire une anomalie avec une pièce personnelle.

1. **Référence.** Ouvrir les outils du navigateur, relever les seules origines et catégories de ressources chargées à vide. Activer la conservation des événements de navigation dans l’inspecteur, sans exporter les traces. Noter la révision, le navigateur, les fonctions présentes et le scénario.
2. **Parcours.** Saisir, modifier, comparer, fermer et rouvrir les vues. Essayer résultat vide, erreur et annulation. Couper le réseau après chargement, répéter, rétablir la connexion, attendre les tâches différées. Revenir en arrière et en avant puis recharger. Pour des dossiers, effacer A, vérifier B, puis tout effacer et rouvrir chaque vue.
3. **URL et historique.** Examiner adresse, fragment, paramètres, titres, état de navigation et historique avant et après chaque transition. Aucun marqueur brut, encodé ou dérivé, y compris au retour arrière. Vérifier qu’aucun état effacé ne réapparaît.
4. **Réseau et console.** Contrôler requêtes, corps, en-têtes, référent, redirections, balises, connexions persistantes et erreurs. Aucune transmission liée aux valeurs saisies, même à la même origine. Aucun marqueur dans la console ou les rapports d’erreur. Un lien externe s’ouvre uniquement après confirmation volontaire, avec une destination fixe.
5. **Stockage.** Comparer cookies, localStorage, sessionStorage, IndexedDB, Cache Storage et workers avant et après chaque étape. Vérifier aussi les clés et réponses du cache hors ligne. Aucune donnée privée ni identifiant dérivé. Refaire le test hors ligne avec le worker réel dès son activation.
6. **Sorties.** Tester refus du presse-papiers, copie volontaire et retrait des identifiants. Pour un rapport, examiner aussi nom, texte extractible, métadonnées, pièces jointes et liens. Vérifier la libération des ressources temporaires même en erreur.
7. **Git et CI.** Relire le diff, les données de test, la configuration des tâches, les logs et la liste des fichiers du build et des artefacts. Aucune pièce originale, capture privée, trace brute ou valeur de session. Seuls les exemples synthétiques explicitement prévus sont admis dans les tests. Ne joindre qu’un bilan par surface avec « réussi », « échec » ou « non testé » et la raison.

## Si une fuite est suspectée

Bloquer la publication concernée, arrêter la reproduction et fermer le profil d’essai. Ne rien poster dans une issue, une discussion ou une PR publique. Ne joindre aucun fichier, lien de partage, jeton, capture ni journal brut.

Utiliser le [signalement privé GitHub](https://github.com/OpenCarHistory/app/security/advisories/new) uniquement si GitHub le propose pour ce dépôt. Au contrôle du 24 décembre 2026, cette fonction était désactivée. À défaut, transmettre un résumé au mainteneur par un canal privé déjà établi et vérifié, par exemple la conversation privée du projet pour son propriétaire. Si aucun canal privé n’est disponible, attendre un contact privé confirmé. Ne jamais rendre publics les détails pour obtenir une réponse.

Indiquer seulement révision, navigateur, catégorie de donnée, action, surface touchée et reproduction fictive minimale. Le mainteneur coordonne le retrait des artefacts exposés et les suites nécessaires. Rejouer le test de non-régression et consigner un résultat expurgé avant toute reprise.
