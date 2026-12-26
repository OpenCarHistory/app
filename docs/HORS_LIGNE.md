# Préparer une visite sans réseau

1. En ligne, ouvrir l’application à son adresse habituelle en HTTPS ou en local sur `http://127.0.0.1:3030/app/`. Un premier lancement sans réseau ni copie ne peut pas afficher l’application.
2. Choisir « Hors ligne » puis « Préparer hors ligne ». Prévoir environ 20 Mo de ressources publiques sur l’appareil, hors surcoût du navigateur. Laisser la page ouverte jusqu’au message « Prêt hors ligne ». La date affichée est celle du catalogue ADEME.
3. Avant le déplacement, vérifier la disponibilité et essayer de rouvrir la même adresse sans réseau dans le même navigateur. Faire cet essai avant de commencer la saisie. Le système peut évincer le cache, notamment si le stockage est plein ou la navigation privée terminée. Si la copie est incomplète, se reconnecter et choisir « Réparer la copie ».
4. La recherche, les fiches, la comparaison et les outils des dossiers fonctionnent dans la page. Les sites externes nécessitent une connexion. Aucune saisie ne sera envoyée au retour du réseau.
5. Terminer la relecture avant de fermer les onglets. **Une réouverture ne retrouve pas les dossiers.** Pour supprimer la copie de l’application, aller dans « Hors ligne », choisir « Supprimer la copie publique » et confirmer. Les dossiers de la page en cours et les PDF déjà enregistrés ne sont pas supprimés. Le cache HTTP ordinaire est géré séparément par le navigateur.

## Mise à jour

La préparation est volontaire. Ensuite le navigateur peut rechercher une nouvelle version du service worker lors d’une navigation. « Rechercher une mise à jour » permet aussi de déclencher cette vérification. Pendant la préparation, prévoir temporairement la place pour deux éditions. En cas d’interruption, vérifier la disponibilité et réessayer en ligne. Si une mise à jour est prête, fermer tous les onglets et fenêtres de l’application après avoir terminé la saisie. La nouvelle version prend effet à la prochaine ouverture. Aucun rechargement forcé.

## Contrat du build Web

Après vérification des mentions et ajout des crédits des polices, la dernière étape de `bash tools/check.sh` utilise [une liste fermée](../tools/offline.py) pour calculer les empreintes SHA-256 des fichiers publics du build et générer `och-worker.js`. Un build Flutter seul ne prépare pas le service worker. Toute modification des ressources après compilation impose de régénérer le fichier et de rejouer la recette. Le périmètre suit la balise de base de l’application, soit `/app/` sur le dépôt actuel.

- La version combine les empreintes des ressources et le code du worker. Seuls les fichiers de l’interface, le catalogue, les polices, les mentions de licence, les shaders et les deux variantes CanvasKit nécessaires sont éligibles. Aucun cache de requêtes arbitraires, URL paramétrée, saisie, rapport ou pièce.
- [Le worker](../tools/worker.js) télécharge les ressources sans identifiants de connexion ni référent. Il refuse les redirections, les réponses autres que 200 et les contenus dont l’empreinte diffère. L’empreinte vérifie la cohérence de la livraison. L’origine HTTPS reste responsable de son authenticité.
- Le nouveau cache reste séparé jusqu’à la fin de l’installation. Une erreur de téléchargement rejette le candidat. Le navigateur conserve le worker précédent. Après activation normale, les anciennes copies de ce périmètre sont retirées. La vérification de disponibilité relit les clés présentes, sans télécharger les contenus.
- Une purge ne concerne que ce worker et ses caches identifiés par l’origine et le chemin. Elle ne modifie ni les autres applications ni les autorisations du site. Sur un appareil partagé, effacer aussi les dossiers et les copies locales dont on n’a plus besoin.

## Essai reproductible

Depuis le dépôt préparé, avec Chromium et Playwright Python, exécuter les deux commandes suivantes.

```bash
CI=true GITHUB_REPOSITORY=OpenCarHistory/app bash tools/check.sh
python3 -B tools/check_offline.py
```

Le test démarre un serveur temporaire limité à la boucle locale et un profil Chromium vierge. Il utilise un vrai service worker, un marqueur fictif et un cache voisin de contrôle. Il couvre le départ à froid sans réseau, la préparation volontaire, une réouverture hors ligne sans dossier, la consultation d’une fiche, une page incohérente, une indisponibilité HTTP pendant la mise à jour, la reprise, l’activation différée, une éviction, la réparation et la purge. Aucune nouvelle édition de données n’est téléchargée. Le changement de version est simulé sur la page publique.


Le test revient aussi de la version B à la version A, ouvre une fiche sans réseau puis simule le [retrait du mode hors ligne](LIVRAISON.md) avec deux onglets. Un cache témoin de même origine, sous un autre chemin, doit survivre aux transitions. Cet essai ne modifie aucun site public.
