# Recette de confidentialité du dossier

Cette vérification porte sur le build Web de production servi en boucle locale, sous `/app/`. Elle ne contacte ni le site public ni les organismes cités. Toutes les saisies sont fictives. Utiliser une machine de test sans extension et sans synchronisation. Ne pas activer les traces, les vidéos, les captures ou les journaux détaillés de Playwright.

## Exécution

Depuis la racine du dépôt préparé, utiliser Python 3 avec Playwright, Chromium et pypdf disponibles localement. La variable `CHROMIUM` peut désigner le binaire installé. Les outils de recette restent hors du build.

```bash
set -e
CI=true GITHUB_REPOSITORY=OpenCarHistory/app bash tools/check.sh
python3 -B tools/test_dossier_audit.py
python3 -B tools/check_dossier.py
```

Le premier script Python met le dispositif à l’épreuve avec quatre anomalies simulées, dont une réponse de cache différente à chemin inchangé. Le second lance un serveur temporaire sur 127.0.0.1 et un contexte Chromium vierge. Les commandes renvoient un code non nul en cas d’échec. La recette navigateur reste une étape explicite en plus du contrôle GitHub `verify`.

**Décision avant publication.** Si un contrôle échoue ou manque, suspendre la validation. Reproduire localement avec les seules données synthétiques, corriger puis rejouer sur la révision candidate. En cas de suspicion de fuite, informer le mainteneur en privé. Ne publier aucune valeur, pièce, trace ou procédure de reproduction sensible. Aucun de ces scripts ne déploie le site.

## Parcours et observations attendues

| Surface | Vérification |
|---|---|
| Saisie et correction | Modèle absent puis effacé, modification d’annonce, deux dossiers distincts, comparaison de deux pièces fictives en champs masqués. Date de contrôle impossible refusée puis corrigée. |
| Navigation et retrait | Retour interne au dossier A, annulation puis confirmation de sa suppression. B conserve sa propre version. Effacement des deux, retour à chaque dossier, fermeture avec une nouvelle saisie puis réouverture sans réseau. Les champs et l’arbre d’accessibilité sont contrôlés. |
| Réseau | Seuls les GET de ressources publiques prévues sont admis pendant le chargement et la préparation. Aucune requête de saisie, fenêtre spontanée, connexion WebSocket ou téléchargement. Nouvelle vérification au retour en ligne. |
| Adresse, historique et journaux | Inspection de l’URL, du titre, de l’état de navigation, des entrées d’historique Chromium, de la console et des erreurs. Recherche des marqueurs après décodage et normalisation. |
| Stockages | Aucun cookie, aucune base IndexedDB et aucun stockage local ou de session aux points de contrôle. Écoute des ajouts et modifications du stockage Web, même si un élément est supprimé ensuite. |
| Copie publique | Préparation volontaire avec un dossier rempli. Contrôle du périmètre, des URL, des en-têtes et des empreintes de toutes les réponses du cache avant la coupure, après effacement et après reconnexion. |
| Sorties volontaires | Presse-papiers simulé, refus puis copie du seul brouillon sur demande. Le guide HistoVec est intercepté et son adresse publique fixe contrôlée, sans ouverture effective. |
| Synthèse et PDF | Relevé HistoVec confirmé hors réseau. Annulation puis confirmation de l’impression. Les dates et kilométrages attendus restent présents. Exclusion des marqueurs libres, des identifiants et du kilométrage de B. Vérification du titre, de l’auteur, des annotations, des pièces jointes et du retrait du document temporaire. Le PDF reste en mémoire. |

## Portée

Les champs de saisie demandent la désactivation du remplissage automatique et de l’apprentissage personnalisé du clavier. Une application Web ne maîtrise pas le comportement de chaque système. Les dates et relevés exportés peuvent rester sensibles. Le fichier enregistré et le presse-papiers système survivent potentiellement à la fermeture.

Les observations portent sur les étapes et marqueurs testés. Elles ne prouvent ni l’effacement physique de la mémoire, ni l’absence de toute transformation possible des valeurs. La vérification du retour en ligne couvre une seconde d’observation puis une relecture du cache. Le cache HTTP interne, les journaux de l’hébergeur et la synchronisation du navigateur ne sont pas inspectés.

Compléter sur appareil réel avec un profil vierge, des valeurs fictives, le retour système et le clavier virtuel. Vérifier l’annulation de l’impression et l’enregistrement local sous un nom générique, sans en-tête de navigateur ni imprimante distante. Ne pas joindre le fichier au compte rendu.

## Résultat de référence

Sur Linux x86-64 avec Flutter 3.50.4, Python 3.12, Playwright 1.62, Chromium 156 et pypdf 6.21.4, les quatre anomalies simulées ont été détectées. Les huit surfaces du tableau ont passé le scénario local à 390 × 844 px sur la branche de recette. Aucun appareil physique testé. Rejouer cette procédure sur la cible intégrée avant toute décision de publication.
