# Lecture de justificatifs sur téléphone

**Décision du 25 décembre 2026 · conserver la saisie guidée.** L’essai #23 montre qu’un lecteur local peut retrouver un texte simple. Il ne permet pas de rattacher de façon fiable un résultat ou un compteur à la bonne date et au bon véhicule. Une page numérisée reste sans texte. L’import et la prévisualisation #24 restent désactivés. Aucun fichier n’entre dans l’application. Cette décision concerne la lecture des pièces, indépendamment de la création éventuelle d’une synthèse.

## Deux parcours évalués

| Critère | Transcription guidée | Extraction de texte avec PDF.js |
| --- | --- | --- |
| Périmètre | L’acheteur choisit et relit les mentions utiles. Compatible avec une pièce papier lisible. | Lecture de la couche texte uniquement. Aucun rendu de page, OCR, formulaire interactif ou exécution d’action du document. |
| Dépendances et licence | Interfaces Flutter existantes, aucune nouvelle bibliothèque. Licence du code du projet inchangée. | [pdfjs-dist 6.5.438](https://www.npmjs.com/package/pdfjs-dist/v/6.5.438) de Mozilla, Apache-2.0 vérifiée dans le paquet. Conserver licence et notices applicables avant toute redistribution. Aucun module livré. |
| Poids supplémentaire | Aucun module PDF. | Module et worker minifiés seuls, 1 746 199 octets bruts ou 514 516 octets gzip. Hors intégration, ressources de polices et éventuels fichiers auxiliaires. |
| Réseau | Saisie après chargement avec le réseau coupé. | Modules fournis localement avant l’essai. Aucune requête observée pendant le traitement hors connexion. |
| Mémoire | Champs et événements temporaires, sans tampon de document. Le lecteur éventuellement utilisé à côté a sa propre consommation. | Surcoût du worker, du fichier, de sa conversion et des structures du lecteur. Hausse observée jusqu’à 77,2 Mio depuis une page vide sur le banc ci-dessous. |
| Maintenance | Garder les intitulés, unités et règles cohérents avec les justificatifs. | Suivre les mises à jour [PDF.js](https://github.com/mozilla/pdf.js), tester ensemble module et worker, réévaluer chaque format et les permissions Web. |
| Mobile | Parcours manuel rejoué à 360 px dans Chromium. | Essai Chromium simulé à 360 px. Le banc utilise les modules Web, un worker et Uint8Array.fromBase64. Compatibilité Safari et Android réels inconnue. |

## Saisie sans transférer la pièce

Parcours des propositions [#39](https://github.com/OpenCarHistory/app/pull/39), [#40](https://github.com/OpenCarHistory/app/pull/40), [#41](https://github.com/OpenCarHistory/app/pull/41) et [#43](https://github.com/OpenCarHistory/app/pull/43). Vérifier la version installée. Ne jamais copier de lien de partage dans l’application.

1. Ouvrir « Mes dossiers », choisir A ou B et garder cette page ouverte. Recharger efface les deux dossiers. Si le justificatif manque, préparer une demande au vendeur. Laisser les valeurs inconnues vides.
2. Dans « Ajouter un contrôle », choisir « Déclaration » si le vendeur a seulement annoncé le contrôle. Après lecture du procès-verbal, choisir « PV consulté ». Exemple fictif du 09/03/2026, résultat favorable, 143 800 km. Vérifier l’unité et laisser la contre-visite non précisée si elle est illisible. Relire, enregistrer et contrôler la ligne. Utiliser « Modifier » pour corriger une erreur.
3. Consulter HistoVec en dehors de l’application, uniquement après partage volontaire. Dans « Relevés HistoVec », ajouter une consultation. Distinguer la date du rapport (11/03/2026) de celle de consultation (12/03/2026). Pour un changement de titulaire ou un sinistre mentionné, créer un relevé distinct. Garder le nombre de propriétaires inconnu sauf indication explicite.
4. Cocher la vérification de transcription uniquement après comparaison avec la pièce. Une correction demande une nouvelle confirmation. En cas de doute, laisser le relevé à vérifier, annuler ou supprimer. Une information manquante ne prouve aucune absence de sinistre.
5. Dans « Préparer ma visite », relire sources, chronologie et questions. Vérifier que B reste intact après un essai sur A. Effacer le dossier voulu et confirmer. Les originaux consultés en dehors de l’application restent sous le contrôle de leur détenteur.

Essai sur l’assemblage local des PR #33 à #46, hors ligne après chargement. Enregistrement du contrôle puis de la consultation confirmée, sans requête supplémentaire ni entrée dans les stockages Web ou IndexedDB. Sur ce parcours, la somme des mémoires résidentes des processus Chromium a augmenté de 60,3 Mio dans le formulaire, 64,6 Mio après enregistrement et 68,1 Mio après HistoVec par rapport à l’accueil chargé. Ces points incluent les écrans Flutter et le navigateur. Ils ne sont pas directement comparables au banc isolé.

## Reproduire le banc isolé

Environnement observé sous Linux, Python 3.12.14, Chromium 156.0.8078.79, Playwright Python 1.62.0, ReportLab 4.4.9, Pillow 13.0.0, psutil 7.2.2. Préparer les outils séparément du projet. Si nécessaire, installer le paquet JavaScript une fois dans un dossier temporaire avec npm. Les deux premières commandes ne font pas partie du test hors ligne.

```bash
atelier="$(mktemp -d)"
npm install --prefix "$atelier" --ignore-scripts --omit=optional --no-audit --no-fund --no-save pdfjs-dist@6.5.438
python3 -B tools/pdf/bench.py "$atelier/node_modules/pdfjs-dist"
```

Pour rejouer hors ligne, passer directement le chemin du paquet local à la dernière commande. La variable CHROMIUM permet de choisir l’exécutable. Le [banc Python](../tools/pdf/bench.py) génère tous les cas en mémoire. Il n’accepte aucun chemin de document. Le [module d’essai](../tools/pdf/probe.mjs) recherche seulement un témoin fictif. Les réponses du navigateur sont servies en mémoire sur une origine locale interceptée. Le réseau est coupé avant transmission des octets. Les requêtes inattendues font échouer l’essai. Chaque contexte est fermé après un seul cas. Aucun PDF, mot de passe saisi ou texte extrait n’est journalisé.

| Cas synthétique | Octets | Résultat | Durée observée |
| --- | ---: | --- | ---: |
| Texte simple | 1 368 | Témoin lu | 43 ms |
| Image seule | 3 489 | Pas de texte | 43 ms |
| Protégé | 1 832 | Refus sans demander de mot de passe | 23 ms |
| Tronqué | 16 | Invalide | 19 ms |
| Cinq pages | 3 216 | Témoin lu | 71 ms |
| Six pages | 3 678 | Refus avant extraction | 23 ms |
| Image dense | 1 944 996 | Pas de texte | 38 ms |
| Au-dessus du plafond | 3 933 885 | Refus avant transfert au navigateur | Sans lecture |
| Attente simulée | 1 368 | Arrêt du worker | 3 009 ms |

Un passage par cas. Durée après chargement des modules, conversion des octets incluse. La dernière ligne simule une opération qui ne répond pas. Elle vérifie le temporisateur sans prétendre mesurer un document lent. Le pic est estimé par échantillonnage de la mémoire résidente des processus Chromium environ toutes les 20 ms. Des pages partagées peuvent être comptées plusieurs fois et des pics brefs manqués. Pour l’image dense, la variation après initialisation du lecteur atteint 25,1 Mio, transport de test en base64 inclus. Ces mesures ne prédisent pas la consommation sur téléphone.

## Conditions pour réexaminer la décision

- Conserver comme plafonds expérimentaux **2 Mio**, **5 pages** et **3 secondes** de traitement. Le cas dense a déjà un coût mémoire mesurable malgré l’absence de texte. Ces limites réduisent l’exposition sans borner la taille décompressée ni garantir la réactivité du navigateur.
- Rejouer sur iPhone et Android physiques, avec mémoire limitée, annulations, arrière-plan et échecs répétés. Vérifier que le traitement est interruptible et les ressources libérées. Mesurer démarrage, mémoire et latence avec les ressources réellement nécessaires.
- Limiter le premier format à un PV fictif documenté. Exiger provenance par page, distinction des dates et unités, rejet des ambiguïtés et confirmation explicite avant chaque ajout. Exclure les données d’identité et tout texte libre.
- Vérifier l’absence d’actions, ressources externes, transmission, trace ou stockage du document. Pour un fichier refusé, illisible ou sans texte, permettre de continuer manuellement sans créer de fait. Ne jamais télécharger un partage ni recourir à un OCR distant.
