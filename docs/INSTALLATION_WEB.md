# Ouvrir OpenCarHistory depuis l’écran d’accueil

L’application reste utilisable dans le navigateur. Aucune boutique ni création de compte. L’icône lance la page d’accueil et ne donne accès à aucun ancien dossier. Installer un raccourci ne garantit pas la disponibilité hors ligne.

## iPhone avec Safari

1. Ouvrir le site en HTTPS dans Safari. Ouvrir le menu de partage, puis choisir « Sur l’écran d’accueil ». Si nécessaire, rechercher cette commande parmi les actions proposées.
2. Si l’option « Ouvrir comme app web » apparaît, l’activer. Vérifier le nom OpenCarHistory et toucher « Ajouter ».
3. Lancer l’icône en ligne. Dans « Hors ligne », préparer la copie depuis cette fenêtre. Safari et l’application ajoutée à l’accueil peuvent utiliser des stockages distincts.
4. Pour retirer l’application, supprimer la copie publique depuis « Hors ligne », puis maintenir l’icône et choisir l’action de suppression. Vérifier séparément les données de site dans les réglages de Safari si nécessaire.

## Android avec Chrome

1. Ouvrir le site en HTTPS dans Chrome. Dans le menu, choisir « Ajouter à l’écran d’accueil » ou « Installer l’application ». Confirmer l’installation si elle est proposée.
2. Si seul « Créer un raccourci » est disponible, celui-ci peut simplement ouvrir un onglet. Lancer l’icône en ligne et vérifier « Hors ligne ».
3. Pour désinstaller, supprimer d’abord la copie publique. Maintenir l’icône puis choisir « Désinstaller » ou ouvrir les informations de l’application. Pour un simple raccourci, choisir « Retirer ». Les données de site peuvent rester dans Chrome.

## Avant la visite

Après la [préparation hors ligne](HORS_LIGNE.md), fermer toutes les fenêtres avant toute saisie et lancer à nouveau l’icône sans réseau. Vérifier une recherche puis ouvrir une fiche. Si l’appareil manque d’espace ou qu’une mise à jour est en attente, refaire la vérification en ligne. Les liens officiels nécessitent une connexion et une confirmation avant ouverture.

Un rechargement ou la fermeture de l’application fait perdre les dossiers. Quitter une page ne garantit pas l’effacement physique de sa mémoire. Utiliser les commandes d’effacement avant de quitter un appareil partagé. Désinstaller ne supprime pas les PDF déjà enregistrés.

## Contrôles de développement

Le [manifeste](../web/manifest.webmanifest) utilise des chemins relatifs. Sur le build du dépôt, l’identifiant, le périmètre et l’adresse de démarrage se résolvent tous vers `/app/`. Les trois PNG proviennent du [dessin original](ICONE.svg). L’icône tactile fait 180 px, les icônes du manifeste 192 et 512 px. Aucun identifiant de dossier ne figure dans l’adresse.

Après `CI=true GITHUB_REPOSITORY=OpenCarHistory/app bash tools/check.sh`, exécuter `python3 -B tools/check_install.py` avec Chromium 156 et Playwright Python 1.62. L’essai local vérifie les chemins, les dimensions, le chargement du manifeste, l’ouverture autonome avec le mode application de Chromium, le retour dans l’interface, les zones système simulées et une hauteur réduite pendant la saisie à 390 px de large. L’ouverture de la notice ADEME est interceptée sans requête au site.

Les intitulés des menus varient selon le système. Les gestes d’installation et de retrait, le clavier virtuel natif, les encoches, le bouton Retour du système et le passage au navigateur externe restent à vérifier sur de vrais iPhone et Android. La simulation ne crée aucune installation permanente.
