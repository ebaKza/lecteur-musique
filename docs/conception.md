# Lecteur de musique iPhone — conception

Date : 2026-12-08. Statut : à valider.

## Pourquoi

L'utilisateur écoute sa musique hors ligne sur iPhone avec « Offline Music ». Cette appli fait payer certaines fonctions. Il veut sa propre appli, faite de zéro et gratuite. Elle ne doit copier ni le code ni l'apparence d'une autre appli. Ses 634 MP3 viennent de YouTube, et il continue d'en ajouter de la même façon.

## Objectifs

1. **Bibliothèque.** On peut trier par titre, nom de fichier, artiste, album, date d'ajout, durée, taille, écoute la plus récente et nombre d'écoutes, dans un sens ou dans l'autre. Une recherche filtre sur le titre, l'artiste, l'album et le nom de fichier.
2. **Playlists** sans limite de nombre : créer, renommer, supprimer, ajouter et retirer des morceaux, réordonner. Un même morceau peut figurer dans plusieurs playlists.
3. **Lecture.** File d'attente, suivant et précédent, barre de progression, lecture en arrière-plan, contrôles sur l'écran verrouillé et dans le Centre de contrôle, gestion des écouteurs (pause quand on les débranche).
4. **Aléatoire.** Il porte sur la liste affichée au moment où on le lance. Si une recherche est active, seuls les morceaux qui correspondent à la recherche sont tirés. Cela vaut pour la bibliothèque, une playlist, ou une playlist filtrée.
5. **Boucle** à trois états : désactivée, toute la liste, un seul morceau.
6. **Égaliseur** à 10 bandes, avec des préréglages (Plat, Basses+, Voix, Aigus+…) et un préréglage personnalisé enregistré. Un bouton permet de l'activer ou de le désactiver.
7. **Import**
   - depuis l'appli Fichiers de l'iPhone. Cela couvre aussi Google Drive, iCloud Drive et OneDrive quand leurs applis sont installées, car elles apparaissent dans Fichiers ;
   - depuis une autre appli, par « Ouvrir avec » ou « Partager vers » (par exemple un MP3 reçu sur WhatsApp, Telegram ou par mail) ;
   - depuis le PC en Wi-Fi : l'appli affiche une adresse, on l'ouvre dans le navigateur du PC et on glisse-dépose les fichiers ;
   - formats : MP3, M4A, AAC, WAV, FLAC.
8. **Partage d'un morceau** : envoyer le fichier par la feuille de partage iOS (AirDrop, messageries, Fichiers…). Si l'origine YouTube du morceau est connue, on peut aussi copier son lien.
9. **Onglet Découvertes**, visible seulement avec une connexion internet. Il propose des morceaux inconnus, choisis d'après les goûts de l'utilisateur : les morceaux aimés (bouton cœur) et les plus écoutés. On peut écouter un extrait en ligne, puis télécharger le morceau en MP3 dans la bibliothèque, avec pochette, et l'ajouter directement à une playlist.
10. **Ajout depuis un lien YouTube.** On colle un lien YouTube dans l'appli, et le morceau arrive dans la bibliothèque, écoutable hors ligne, avec titre, pochette et lien d'origine. L'appli essaie d'abord seule sur l'iPhone (format m4a) ; si ça échoue, elle passe par le relais du PC (MP3) ; si le PC est éteint, le lien reste en attente et repart tout seul plus tard.
11. **Reprise de la bibliothèque actuelle.** Les 634 morceaux sont copiés dans la nouvelle appli, avec pochettes et artiste, sans toucher à Offline Music.

## Hors objectifs

- Pas de streaming, de compte, de synchronisation entre appareils ni de version Android.
- Pas de paroles, de widget ni d'Apple Watch. Un widget demanderait un identifiant d'appli de plus, ce que le compte Apple gratuit limite.
- Pas de téléchargement depuis Spotify : ses fichiers sont protégés. Spotify ne sert pas non plus de source de recommandations, son service étant fermé aux nouvelles applis.
- Pas de publication sur l'App Store.

## Anti-objectifs (échecs même si « ça marche »)

- Perdre ou abîmer un morceau, une playlist ou les compteurs d'écoute, y compris lors d'une mise à jour de l'appli ou de la ré-signature hebdomadaire.
- Un coût récurrent quelconque : abonnement, compte Apple payant, serveur payant.
- Le son qui se coupe quand l'écran se verrouille.
- Modifier la bibliothèque d'Offline Music.

## Contraintes

- **iPhone, PC Windows, pas de Mac.**
- **Fabrication** sur les Mac gratuits de GitHub Actions. Le dépôt sera public pour que les minutes soient illimitées ; il ne contient aucun secret. Le résultat est un `.ipa` non signé, téléchargé ensuite sur le PC.
- **Installation** avec Sideloadly sur le PC et l'identifiant Apple gratuit de l'utilisateur. La signature expire au bout de 7 jours. Sideloadly la renouvelle automatiquement en Wi-Fi quand le PC est allumé. On a au plus 3 applis de ce type à la fois sur le téléphone.
- **Les données ne doivent jamais dépendre de la signature.** Un renouvellement ou une mise à jour réinstalle l'appli par-dessus en gardant ses données. Il faut donc garder le même identifiant d'appli, fixé dans le projet : `fr.perso.lecteurmusique` (choix du constructeur).
- **Aucun moyen de compiler en Swift sur le PC.** Chaque vérification passe par GitHub Actions, d'où l'importance de tests unitaires qui tournent là-bas.
- **L'iPhone ne peut pas convertir YouTube en MP3.** Les téléchargements de l'onglet Découvertes passent par un « relais » sur le PC (voir plus bas). Ce téléchargement va contre les conditions d'utilisation de YouTube ; l'utilisateur l'assume pour un usage personnel.
- **Les MP3 actuels n'ont presque aucune étiquette** (seulement l'encodeur), juste un nom de fichier qui est le titre de la vidéo YouTube. Les vidéos d'origine ont déjà été retrouvées pour 627 morceaux : `pochettes-musique/correspondances.json`, avec l'identifiant de vidéo et un score de ressemblance. Les copies avec pochette intégrée sont dans `pochettes-musique/musiques/`.

## Approches envisagées

| | Comment | Pour | Contre |
|---|---|---|---|
| A | Appli web posée sur l'écran d'accueil | Pas de ré-signature, tout se fait depuis Windows | Sur iOS, l'égaliseur (Web Audio) coupe le son quand l'écran se verrouille ; contrôles d'écran verrouillé peu fiables |
| **B (choisie)** | Vraie appli SwiftUI, fabriquée sur GitHub Actions, installée par Sideloadly | Arrière-plan, égaliseur, écran verrouillé, Fichiers, partage : tout est natif | Ré-signature tous les 7 jours (automatisable) ; on ne peut vérifier la compilation qu'en ligne |
| C | Comme B, avec le compte Apple payant (99 €/an) | Pas d'expiration | Contraire au but : ne pas payer |

L'utilisateur a choisi **B** : un lecteur de musique doit marcher écran verrouillé, avec l'égaliseur.

## Comment c'est construit

### Appli iPhone

- SwiftUI pour l'interface, au minimum iOS 17 (version à confirmer selon l'iPhone). SwiftData pour la base : morceaux, playlists avec leurs entrées ordonnées, compteurs d'écoute.
- Le projet Xcode est décrit par un `project.yml` lu par **XcodeGen**, pour ne jamais éditer de `.pbxproj` à la main depuis Windows.
- **Lecteur** : `AVAudioEngine`, `AVAudioPlayerNode`, `AVAudioUnitEQ` (10 bandes de 32 Hz à 16 kHz). Mode d'arrière-plan `audio` déclaré dans Info.plist. L'affichage sur l'écran verrouillé passe par `MPNowPlayingInfoCenter` et `MPRemoteCommandCenter`, les coupures (appel, débranchement des écouteurs) par les notifications d'interruption de la session audio.
- **Stockage** : les fichiers sont copiés dans `Documents/Musique/` de l'appli, et la base n'enregistre qu'un chemin relatif à ce dossier. Le dossier est visible dans l'appli Fichiers (`UIFileSharingEnabled` et `LSSupportsOpeningDocumentsInPlace`), ce qui permet de sauvegarder sa musique à la main.
- **Fiche d'un morceau** : titre, artiste, album, pochette, durée lus dans les étiquettes du fichier (`AVAsset`).
  - Sans titre dans les étiquettes, on prend le nom du fichier sans extension.
  - Sans artiste, on essaie de découper « Artiste - Titre » dans le nom ; sinon « Inconnu ».
  - On peut modifier titre, artiste et album dans l'appli. Ces modifications sont enregistrées dans la base, pas dans le fichier.
  - Champs ajoutés : date d'ajout, taille, nombre d'écoutes, dernière écoute, aimé (oui ou non), lien d'origine (facultatif).
- **Une écoute compte** quand on a écouté au moins 30 secondes, ou la moitié d'un morceau plus court. Ce seuil est le choix du constructeur.
- **Doublons à l'import** : même nom et même taille, on ignore le fichier. Même nom mais taille différente, on renomme la copie « (2) ».
- **Serveur Wi-Fi** : un petit serveur HTTP intégré, avec une page d'envoi par glisser-déposer et une adresse `/api/upload` utilisée par le script de reprise. Il tourne seulement quand l'écran « Import Wi-Fi » est ouvert. L'appli demande l'accès au réseau local (`NSLocalNetworkUsageDescription`). La bibliothèque utilisée pour ce serveur reste à choisir par le constructeur, si possible un paquet Swift encore maintenu.
- **Onglets** : Bibliothèque, Playlists, Découvertes, Réglages (égaliseur, import Wi-Fi, adresse du relais PC). Un mini-lecteur reste en bas de l'écran et s'ouvre en plein écran.

```
┌──────────────────────────┐
│ 🔍 Rechercher            │
│ Trier : Titre ▾   ⇅      │
│ [🔀 Aléatoire] [▶ Tout]   │
│ ▢ Lithium — SLG      4:34│
│ ▢ Major Crimes — …   3:36│
│ …                        │
├──────────────────────────┤
│ ▢ Lithium      ⏮ ⏸ ⏭    │  ← mini-lecteur
├──────────────────────────┤
│ Biblio Playlists Découv. ⚙│
└──────────────────────────┘
```

### Relais sur le PC (pour l'onglet Découvertes)

- Un petit service Python (`relais/`) qui démarre avec Windows, sur le modèle des autres applis du dossier. Il utilise yt-dlp et ffmpeg, qui sont déjà là, et se met à jour une fois par semaine comme clipper.
- **Joignable** à l'adresse Tailscale du PC (100.64.25.72) quand l'iPhone a Tailscale, sinon à son adresse sur le Wi-Fi de la maison. L'appli essaie les deux. Un jeton secret partagé, saisi une fois dans les Réglages, protège l'accès.
- **Recommandations** : `POST /reco` reçoit les identifiants YouTube des morceaux aimés et les plus écoutés. Pour chacun, le relais lit le « Mix » YouTube associé (playlist `RD<id>`, aucune clé d'API nécessaire). Il retire ce qui est déjà dans la bibliothèque, classe par nombre d'apparitions dans les Mix, puis renvoie environ 30 propositions : titre, chaîne, durée, miniature, identifiant.
- **Téléchargement** : `GET /telecharger/<id>` convertit en MP3 192 kbit/s, intègre la miniature recadrée en carré et les étiquettes (titre, artiste = chaîne, lien d'origine en commentaire), puis renvoie le fichier.
- **Écoute d'un extrait** : `GET /ecouter/<id>` renvoie l'audio en continu pour l'écouter avant de télécharger.
- **Relais injoignable** (PC éteint) : l'onglet Découvertes l'indique clairement ; le reste de l'appli n'en dépend pas. Les morceaux sans lien YouTube ne servent pas de point de départ aux recommandations.

### Ajout depuis un lien YouTube

- **Entrée** : bouton « + » de la Bibliothèque → « Depuis un lien YouTube », avec un champ prérempli si le presse-papiers contient un lien YouTube. L'identifiant est lu par `idYouTube(depuis:)` (youtu.be, watch, shorts).
- **Sur l'iPhone d'abord** : le paquet Swift **YouTubeKit** (extraction locale, sans serveur) donne le meilleur flux audio seul en m4a, le titre et la miniature. L'appli télécharge le flux, puis réécrit le conteneur sans réencoder (`AVAssetExportSession`, préréglage passthrough) pour y poser titre, artiste, pochette recadrée en carré et lien d'origine en commentaire. Le fichier passe ensuite par l'import normal.
  - YouTubeKit ne donne pas la chaîne : l'artiste vient de `analyserNom(titre)` (« Artiste - Titre »), sinon « Inconnu ». On peut le corriger dans la fiche.
  - Pas de conversion en MP3 sur l'iPhone : il faudrait embarquer ffmpeg. Le m4a est le format d'origine de YouTube, sans perte supplémentaire.
- **Repli sur le PC** : si l'extraction locale échoue (YouTube change souvent son fonctionnement interne), l'appli appelle `GET /telecharger/<id>` du relais, qui renvoie un MP3 étiqueté.
- **File d'attente** : si les deux échouent faute de PC joignable, le lien est gardé (persisté) et retenté au retour de l'appli au premier plan. Un lien déjà dans la bibliothèque ou déjà en attente n'est pas ajouté deux fois. Un lien qui échoue 3 fois avec le PC joignable est marqué « en échec » avec la raison, et on peut le retirer.
- **Limite connue** : quand YouTube casse l'extraction locale, le repli PC prend le relais ; la vraie correction passe par une mise à jour de l'appli (nouveau build Codemagic, réinstallation Sideloadly, données conservées).

### Reprise de la bibliothèque actuelle

Un script sur le PC (`relais/reprise.py`) part des 627 copies avec pochette de `pochettes-musique/musiques/`. Il y ajoute l'artiste (la chaîne YouTube) et le lien d'origine tirés de `correspondances.json`, quand le score dépasse 0,6. Il récupère les 7 morceaux restants sur le serveur Wi-Fi d'Offline Music, en lecture seule. Il envoie le tout à la nouvelle appli par `/api/upload`. Offline Music n'est jamais modifiée.

Les playlists d'Offline Music ne sont pas accessibles depuis le PC : il faudra les refaire à la main.

### Fabrication et installation

1. On pousse le code sur GitHub. Une action macOS lance XcodeGen, les tests unitaires, puis `xcodebuild archive` sans signature, et produit un `.ipa` en artefact.
2. Sur le PC, un script télécharge le dernier `.ipa`. L'utilisateur l'installe avec Sideloadly, puis active l'actualisation automatique.
3. Un guide `docs/installer.md` détaille ces étapes, le « Mode développeur » à activer une fois sur l'iPhone (obligatoire pour une appli installée ainsi), et ce qu'il faut faire au bout de 7 jours si l'actualisation automatique a échoué.

## Tests

- Tests unitaires Swift, lancés sur GitHub Actions : tri sur chaque critère, recherche, aléatoire limité aux résultats filtrés, les trois modes de boucle, découpage « Artiste - Titre », règle de comptage d'une écoute, doublons à l'import.
- Tests Python pour le relais : filtrage et classement des recommandations, format des fichiers produits.
- Le son, l'écran verrouillé et l'égaliseur ne se testent qu'à la main sur l'iPhone, avec une liste de contrôle dans `docs/installer.md`.

## Laissé au constructeur

Le découpage des écrans, les couleurs et l'icône (thème sombre par défaut). Le choix exact des préréglages de l'égaliseur. La bibliothèque du serveur HTTP. La structure du code.
