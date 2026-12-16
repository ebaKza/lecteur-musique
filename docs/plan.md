# Lecteur de musique iPhone — plan de construction

> **Pour l'agent qui exécute :** sous-skill requis : superpowers:subagent-driven-development (recommandé) ou superpowers:executing-plans, tâche par tâche. Les étapes se cochent (`- [ ]`).

**But :** une appli iPhone de musique hors ligne, perso et gratuite, plus un relais PC pour les découvertes et un script de reprise de la bibliothèque actuelle.

**Architecture :** la logique pure (tri, recherche, file de lecture, aléatoire, boucle, règles d'import) vit dans un paquet Swift `LecteurCore`, sans dépendance Apple, testé sur Linux par GitHub Actions. L'appli SwiftUI (`App/`) s'appuie dessus, avec SwiftData pour la base et AVAudioEngine pour le son. Elle est compilée sans signature sur un runner macOS, puis installée par Sideloadly. Le relais (`relais/`) est un service Python stdlib + yt-dlp sur le PC.

**Pile technique :** Swift 5.10+, SwiftUI, SwiftData, AVFoundation, MediaPlayer, FlyingFox (serveur HTTP, paquet SPM), YouTubeKit (extraction YouTube sur l'iPhone, paquet SPM), XcodeGen, GitHub Actions (`ubuntu-latest` + `macos-15`), Python 3.14, yt-dlp, mutagen, ffmpeg.

**Spec :** `docs/conception.md`

## Contraintes globales

- iOS minimum : 17.0. Identifiant d'appli : `fr.perso.lecteurmusique`. Nom affiché : « Lecteur » (provisoire).
- Aucun coût récurrent : pas de compte Apple payant, pas de service payant, dépôt GitHub public.
- `LecteurCore` n'importe que Foundation, et doit compiler sur Linux.
- Fichiers audio dans `Documents/Musique/`. La base stocke des chemins **relatifs** à ce dossier, jamais absolus : le chemin du conteneur change à chaque réinstallation.
- Formats acceptés : `mp3 m4a aac wav flac`.
- Une écoute compte quand la durée écoutée ≥ `min(30 s, durée / 2)`.
- Égaliseur à 10 bandes : 32, 64, 125, 250, 500, 1000, 2000, 4000, 8000, 16000 Hz, gain de −12 à +12 dB.
- Relais : port 8765, en-tête `X-Jeton` obligatoire. Adresses essayées dans l'ordre : Tailscale `100.64.25.72`, puis l'adresse réseau local saisie.
- Ne jamais écrire sur le serveur d'Offline Music (192.168.1.36) : lecture seule (`/list`, `/download`).
- Tout le texte visible est en français.

## Points à surveiller en relecture

Cas que la spec implique sans qu'aucun test d'interface ne les couvre ; chacun a son test dans la tâche indiquée.

1. **Noms de fichiers exotiques** (★, 𝙢𝙖𝙮, guillemets “ ”, pleine chasse Ｔａｐｉｏｎ, `#`, `&`). Import, envoi Wi-Fi et tri doivent tous les accepter. Tests dans les tâches 2 et 8.
2. **Recherche sans résultat puis Aléatoire** : rien ne joue, pas de plantage. Test dans la tâche 2.
3. **Morceau supprimé** pendant qu'il est dans la file ou dans une playlist : il disparaît des deux, la lecture passe au suivant. Test dans la tâche 2 (`retirer`), à reproduire dans la tâche 6.
4. **Appel entrant ou écouteurs débranchés** : pause. Pas de reprise automatique après un débranchement. Vérification à la main dans la tâche 5.
5. **Réinstallation ou ré-signature** : morceaux, playlists, compteurs et réglages de l'égaliseur sont conservés. Vérification à la main dans la tâche 12.

---

## Arborescence

```
lecteur-musique/
  .github/workflows/core.yml        tests LecteurCore (Linux)
  .github/workflows/app.yml         xcodegen + build iPhone non signé -> artefact Lecteur.ipa
  Core/Package.swift
  Core/Sources/LecteurCore/
    InfoMorceau.swift   Tri.swift   Recherche.swift   FileLecture.swift
    NomFichier.swift    Ecoute.swift   Import.swift   Egaliseur.swift   Lien.swift
  Core/Tests/LecteurCoreTests/      un fichier de test par fichier source
  App/project.yml
  App/Sources/
    LecteurApp.swift  Modeles.swift  Bibliotheque.swift  Lecteur.swift
    ServeurWifi.swift  ClientRelais.swift
    Vues/ (BibliothequeVue, PlaylistsVue, PlaylistDetailVue, DecouvertesVue,
           ReglagesVue, EgaliseurVue, MiniLecteur, LecteurPleinEcran, FicheMorceauVue)
  App/Resources/envoi.html          page d'envoi Wi-Fi
  relais/
    relais.py  reco.py  telechargement.py  reprise.py  install.ps1  requirements.txt
    tests/test_reco.py  tests/test_reprise.py
  docs/conception.md  docs/plan.md  docs/installer.md
```

---

### Tâche 1 : socle, tri et recherche

**Prérequis côté utilisateur :** un compte GitHub gratuit. Installer `gh` avec `winget install GitHub.cli`, puis l'utilisateur lance lui-même `gh auth login`. Il saisit seul ses identifiants.

**Fichiers :**
- Création : `Core/Package.swift`, `InfoMorceau.swift`, `Tri.swift`, `Recherche.swift`, `.github/workflows/core.yml`, `.gitignore`
- Tests : `Core/Tests/LecteurCoreTests/TriTests.swift`, `RechercheTests.swift`

**Interfaces produites :**
```swift
public struct InfoMorceau: Identifiable, Hashable, Sendable {
  public var id: UUID; public var titre: String; public var artiste: String; public var album: String
  public var nomFichier: String; public var dateAjout: Date; public var duree: TimeInterval
  public var taille: Int64; public var nbEcoutes: Int; public var derniereEcoute: Date?; public var aime: Bool
}
public enum CritereTri: String, CaseIterable, Sendable { case titre, nomFichier, artiste, album, dateAjout, duree, taille, derniereEcoute, nbEcoutes }
public func trier(_ m: [InfoMorceau], par: CritereTri, croissant: Bool) -> [InfoMorceau]
public func filtrer(_ m: [InfoMorceau], requete: String) -> [InfoMorceau]
```

- [ ] **1.** `git init` dans `lecteur-musique/`. Créer un dépôt public `lecteur-musique` avec `gh repo create --public --source . --push`, une fois `gh` connecté.
- [ ] **2. Tests qui échouent** (`TriTests`) :
  - `test_titre_croissant_ignore_casse_et_accents` : `["été","Abc","zèbre"]` → `["Abc","été","zèbre"]`.
  - `test_tri_numerique` : `"Piste 2"` avant `"Piste 10"`.
  - `test_derniere_ecoute_nil_toujours_en_dernier` : vrai dans les deux sens.
  - `test_egalite_departagee_par_titre` : deux morceaux avec la même durée, ordre stable selon le titre.
  - `test_nbEcoutes_decroissant`.
  - `test_noms_exotiques_ne_plantent_pas` : `"★ 𝙢𝙖𝙮"`, `"Ｔａｐｉｏｎ"`, `"“Lithium”"` se trient sans erreur.
- [ ] **3. Tests qui échouent** (`RechercheTests`) :
  - `test_tous_les_mots_requis` : `"akaza epic"` trouve « Akaza Theme EPIC », pas « Akaza Theme ».
  - `test_cherche_dans_artiste_album_nomFichier`.
  - `test_insensible_casse_accents` : `"ETE"` trouve « été ».
  - `test_requete_vide_rend_tout`.
- [ ] **4.** Écrire `core.yml` : sur `ubuntu-latest`, `swift-actions/setup-swift`, puis `swift test --package-path Core`. Pousser et constater l'échec des tests dans l'onglet Actions.
- [ ] **5.** Implémenter `trier` et `filtrer`. Les chaînes se comparent avec `compare(_:options: [.caseInsensitive, .diacriticInsensitive, .numeric])`.
- [ ] **6.** Pousser et vérifier que la CI est verte. Commit : `feat(core): tri et recherche`.

### Tâche 2 : file de lecture, aléatoire, boucle et règles pures

**Fichiers :** `FileLecture.swift`, `Ecoute.swift`, `NomFichier.swift`, `Import.swift`, `Egaliseur.swift`, `Lien.swift`, et leurs tests.

**Interfaces produites :**
```swift
public enum ModeBoucle: String, Sendable, Codable { case aucune, tout, un }
public struct FileLecture: Sendable {
  public private(set) var ordre: [UUID]; public private(set) var index: Int; public var boucle: ModeBoucle
  public init<G: RandomNumberGenerator>(morceaux: [UUID], depart: Int?, aleatoire: Bool, boucle: ModeBoucle, generateur: inout G)
  public var courant: UUID? { get }
  public mutating func suivant(automatique: Bool) -> UUID?
  public mutating func precedent() -> UUID?
  public mutating func retirer(_ id: UUID)
}
public func compteCommeEcoute(ecoute: TimeInterval, duree: TimeInterval) -> Bool
public struct NomAnalyse: Equatable, Sendable { public var artiste: String?; public var titre: String }
public func analyserNom(_ nomFichier: String) -> NomAnalyse
public enum DecisionImport: Equatable, Sendable { case ignorer, importer(nomFinal: String) }
public func decisionImport(nom: String, taille: Int64, existants: [String: Int64]) -> DecisionImport
public enum Egaliseur { public static let frequences: [Float]; public static let prereglages: [(nom: String, gains: [Float])] }
public func idYouTube(depuis lien: String) -> String?
```

- [ ] **1. Tests qui échouent** (`FileLectureTests`). Ils utilisent un générateur SplitMix64 à graine fixe, défini dans les tests.
  - `test_aleatoire_ne_tire_que_les_resultats_filtres` : `filtrer(bibliotheque, requete: "akaza")`, puis `FileLecture(aleatoire: true)`. L'ensemble `ordre` est exactement celui des identifiants filtrés.
  - `test_aleatoire_depart_choisi_joue_en_premier`.
  - `test_liste_vide` : `courant == nil`, `suivant == nil`, aucun plantage.
  - `test_boucle_aucune_s_arrete_a_la_fin` : `suivant` renvoie `nil` après le dernier morceau.
  - `test_boucle_tout_revient_au_debut`.
  - `test_boucle_un_rejoue_si_automatique_mais_avance_si_manuel`.
  - `test_precedent_au_debut_reste_au_premier`.
  - `test_retirer_le_courant_passe_au_suivant`.
  - `test_retirer_avant_le_courant_garde_le_courant`.
- [ ] **2. Tests qui échouent**, pour les règles pures :
  - `compteCommeEcoute` : (29, 300) → faux, (30, 300) → vrai, (50, 100) → vrai, (49, 100) → faux.
  - `analyserNom` : « SLG - Lithium.mp3 » → (SLG, Lithium). « Lithium.mp3 » → (nil, Lithium). « - Titre.mp3 » → (nil, « - Titre »).
  - `decisionImport` :
    - même nom et même taille → `.ignorer` ;
    - même nom, taille différente → `"x (2).mp3"` ; si `(2)` existe déjà → `"x (3).mp3"` ;
    - le nom `"★ 𝙢𝙖𝙮 #5 “x”.mp3"` est gardé tel quel.
  - `Egaliseur` : 10 fréquences ; chaque préréglage a 10 gains compris entre −12 et +12. Préréglages, avec ces valeurs exactes :
    - Plat : `[0,0,0,0,0,0,0,0,0,0]`
    - Basses+ : `[6,5,4,2,0,0,0,0,0,0]`
    - Voix : `[-2,-1,0,2,4,4,3,1,0,-1]`
    - Aigus+ : `[0,0,0,0,0,1,3,4,5,6]`
  - `idYouTube` : `https://youtu.be/FXk7qopHCMY`, `https://www.youtube.com/watch?v=FXk7qopHCMY&t=3` → `FXk7qopHCMY` ; `https://example.com` → nil.
- [ ] **3.** Implémenter. Pour l'aléatoire avec un départ : le morceau de départ d'abord, puis les autres mélangés (`shuffled(using:)`).
- [ ] **4.** CI verte. Commit : `feat(core): file de lecture et règles`.

### Tâche 3 : squelette d'appli, build non signé et première installation

But : vérifier tôt que l'appli s'installe et tient le coup chez l'utilisateur.

**Fichiers :** `App/project.yml`, `LecteurApp.swift`, `Modeles.swift`, `.github/workflows/app.yml`, `docs/installer.md`.

**Interfaces produites (SwiftData) :**
```swift
@Model final class Morceau { @Attribute(.unique) var id: UUID; var cheminRelatif: String; var titre, artiste, album, nomFichier: String
  var dateAjout: Date; var duree: TimeInterval; var taille: Int64; var nbEcoutes: Int; var derniereEcoute: Date?; var aime: Bool; var lien: String?
  var info: InfoMorceau { get } }
@Model final class Playlist { var id: UUID; var nom: String; var dateCreation: Date; @Relationship(deleteRule: .cascade) var entrees: [EntreePlaylist] }
@Model final class EntreePlaylist { var position: Int; var morceau: Morceau? }   // un morceau peut figurer dans plusieurs playlists
```

- [ ] **1.** Écrire `project.yml` (XcodeGen) :
  - cible `Lecteur`, iOS 17.0, `PRODUCT_BUNDLE_IDENTIFIER: fr.perso.lecteurmusique` ;
  - dépendance SPM locale `../Core` ;
  - clés Info.plist : `UIBackgroundModes: [audio]`, `UIFileSharingEnabled: YES`, `LSSupportsOpeningDocumentsInPlace: NO`, `NSLocalNetworkUsageDescription: "Pour recevoir de la musique depuis ton ordinateur."`, `CFBundleDocumentTypes` sur `public.audio` (rôle Viewer), `UIRequiredDeviceCapabilities: [arm64]`.
  - Note : `LSSupportsOpeningDocumentsInPlace` vaut NO pour que « Ouvrir avec » fournisse une copie. La spec visait la visibilité dans Fichiers, que `UIFileSharingEnabled` assure déjà.
- [ ] **2.** `LecteurApp.swift` : `TabView` avec Bibliothèque, Playlists, Découvertes et Réglages (vues vides) ; `.modelContainer(for: [Morceau.self, Playlist.self, EntreePlaylist.self])`.
- [ ] **3.** Écrire `app.yml` sur `macos-15` :
  - `brew install xcodegen`, puis `xcodegen --spec App/project.yml` ;
  - `xcodebuild -project App/Lecteur.xcodeproj -scheme Lecteur -sdk iphoneos -configuration Release CODE_SIGNING_ALLOWED=NO archive -archivePath build/Lecteur.xcarchive` ;
  - zipper `Payload/Lecteur.app` en `Lecteur.ipa` et le publier avec `actions/upload-artifact`.
  - Déclencheurs : push sur `main`, plus lancement manuel.
- [ ] **4.** `docs/installer.md`, en français et pas à pas :
  - télécharger l'artefact avec `gh run download -n Lecteur.ipa` ;
  - installer Sideloadly et les composants Apple qu'il demande ;
  - brancher l'iPhone, choisir l'IPA, saisir l'identifiant Apple (l'utilisateur le tape lui-même) ;
  - sur l'iPhone, faire confiance au profil (Réglages > Général > VPN et gestion de l'appareil) et activer le Mode développeur (Réglages > Confidentialité et sécurité) ;
  - activer le renouvellement automatique dans Sideloadly ;
  - ce qu'il faut faire si l'appli refuse de s'ouvrir au bout de 7 jours.
- [ ] **5.** CI verte et artefact présent. L'utilisateur installe l'appli, et elle s'ouvre sur les 4 onglets. **Point d'arrêt : ne pas continuer tant que l'installation n'a pas marché.**
- [ ] **6.** Commit : `feat(app): squelette et build non signé`.

### Tâche 4 : bibliothèque (import, fiche, tri, recherche)

**Fichiers :** `Bibliotheque.swift`, `Vues/BibliothequeVue.swift`, `Vues/FicheMorceauVue.swift`.

**Interfaces produites :**
```swift
@MainActor final class Bibliotheque {
  init(contexte: ModelContext)
  static var dossierMusique: URL { get }  // Documents/Musique, créé au besoin
  func importer(_ urls: [URL]) async -> (ajoutes: Int, ignores: Int)  // copie, decisionImport, métadonnées
  func supprimer(_ m: Morceau) throws  // fichier + entrées de playlists
  func url(de m: Morceau) -> URL
}
```

- [ ] **1.** `importer` :
  - copie chaque fichier dans `dossierMusique` sous le nom donné par `decisionImport`, en refusant tout autre format que ceux autorisés ;
  - lit avec `AVURLAsset.load(.commonMetadata, .duration)` le titre, l'artiste, l'album et l'illustration ;
  - lit le lien d'origine dans le commentaire ID3 (`AVMetadataItem.identifier == .id3MetadataComments`) ;
  - à défaut de titre ou d'artiste, utilise `analyserNom`, puis « Inconnu » pour l'artiste ;
  - accède aux fichiers venus d'ailleurs avec `startAccessingSecurityScopedResource`.
- [ ] **2.** Brancher l'import : bouton « Importer » qui ouvre `.fileImporter(allowedContentTypes: [.audio], allowsMultipleSelection: true)`, et `.onOpenURL` pour « Ouvrir avec » et « Partager vers ».
- [ ] **3.** `BibliothequeVue` :
  - champ de recherche (`.searchable`) ;
  - menu de tri avec les 9 critères en français et un bouton ⇅ ; critère et sens sont mémorisés dans `@AppStorage` ;
  - liste avec pochette, titre, artiste et durée ;
  - boutons « Aléatoire » et « Tout lire » qui agissent sur **la liste affichée**, donc filtrée (l'appel au lecteur arrive dans la tâche 5) ;
  - suppression par balayage, avec confirmation.
- [ ] **4.** `FicheMorceauVue` : modifier titre, artiste et album (enregistrés dans la base seulement), voir taille, date, écoutes et lien.
- [ ] **5.** CI verte. Vérification à la main sur l'iPhone, après installation : importer 3 MP3 depuis Fichiers, dont un depuis Google Drive ; trier sur chaque critère ; chercher.
- [ ] **6.** Commit : `feat(app): bibliothèque`.

### Tâche 5 : lecteur (son, égaliseur, écran verrouillé)

**Fichiers :** `Lecteur.swift`, `Vues/MiniLecteur.swift`, `Vues/LecteurPleinEcran.swift`, `Vues/EgaliseurVue.swift`.

**Interfaces produites :**
```swift
@MainActor @Observable final class Lecteur {
  var courant: Morceau?; var enLecture: Bool; var position: TimeInterval; var boucle: ModeBoucle; var aleatoire: Bool
  var egaliseurActif: Bool; var gains: [Float]   // mémorisés dans UserDefaults
  func jouer(_ liste: [Morceau], depart: Morceau?, aleatoire: Bool)
  func basculerLecture(); func suivant(); func precedent(); func aller(a: TimeInterval)
  func retirer(_ id: UUID)
}
```

- [ ] **1.** Chaîne audio : `AVAudioEngine`, puis `AVAudioPlayerNode`, puis `AVAudioUnitEQ(numberOfBands: 10)`, puis la sortie. Bandes : `.parametric`, Q de 1,0, aux fréquences de `Egaliseur.frequences`. Quand l'égaliseur est désactivé, `bypass = true`.
- [ ] **2.** Session audio : `AVAudioSession` en `.playback`. Écouter `interruptionNotification` (pause, puis reprise si `.shouldResume`) et `routeChangeNotification` (pause sur `.oldDeviceUnavailable`, sans reprise automatique).
- [ ] **3.** File d'attente : une `FileLecture` du Core. À la fin naturelle d'un morceau, `suivant(automatique: true)`. Pour compter l'écoute, cumuler le temps réellement joué ; une avance rapide ne compte pas. Quand `compteCommeEcoute` devient vrai, `nbEcoutes += 1` et `derniereEcoute = .now`, une seule fois par lecture. Un fichier introuvable fait passer au suivant.
- [ ] **4.** Écran verrouillé :
  - `MPNowPlayingInfoCenter` affiche titre, artiste, pochette, durée et position ;
  - `MPRemoteCommandCenter` gère lecture/pause, suivant, précédent et `changePlaybackPositionCommand`.
- [ ] **5.** Vues :
  - mini-lecteur au-dessus des onglets (`safeAreaInset`) ;
  - lecteur plein écran avec pochette, barre de progression, boutons Aléatoire et Boucle (aucune → tout → un, avec l'icône `repeat` ou `repeat.1`) ;
  - écran Égaliseur dans Réglages : 10 curseurs verticaux, préréglages, un « Personnalisé » mémorisé, et un interrupteur.
- [ ] **6.** Relier « Aléatoire » et « Tout lire » de la bibliothèque à `lecteur.jouer(listeAffichee, …)`.
- [ ] **7.** CI verte. Vérifications à la main sur l'iPhone :
  - le son continue écran verrouillé, avec l'égaliseur actif ;
  - les contrôles de l'écran verrouillé marchent ;
  - un appel ou un débranchement des écouteurs met en pause ;
  - un aléatoire lancé après une recherche ne joue que les résultats ;
  - les trois modes de boucle se comportent comme prévu.
- [ ] **8.** Commit : `feat(app): lecteur et égaliseur`.

### Tâche 6 : playlists

**Fichiers :** `Vues/PlaylistsVue.swift`, `Vues/PlaylistDetailVue.swift`, modification de `Bibliotheque.swift` et `BibliothequeVue.swift`.

- [ ] **1.** Créer, renommer et supprimer des playlists, sans limite de nombre. Le menu contextuel d'un morceau propose « Ajouter à une playlist… » avec la liste des playlists et « Nouvelle playlist ».
- [ ] **2.** Détail d'une playlist :
  - réordonner avec `.onMove`, puis réécrire les `position` ;
  - retirer un morceau ;
  - recherche, Aléatoire et Tout lire, qui agissent sur la liste filtrée de la playlist.
- [ ] **3.** `Bibliotheque.supprimer` retire aussi les entrées des playlists et appelle `lecteur.retirer(id)`.
- [ ] **4.** CI verte. Vérification à la main : créer 3 playlists, mettre un morceau dans deux d'entre elles, supprimer le morceau (il disparaît des deux), réordonner.
- [ ] **5.** Commit : `feat(app): playlists`.

### Tâche 7 : partage et cœur

**Fichiers :** modification de `BibliothequeVue.swift`, `LecteurPleinEcran.swift` et `FicheMorceauVue.swift`.

- [ ] **1.** Menu d'un morceau et lecteur plein écran :
  - `ShareLink(item: url(de: m))` pour envoyer le fichier ;
  - si `lien != nil`, « Copier le lien » avec `UIPasteboard.general.string = lien`, et `ShareLink(item: URL(lien))`.
- [ ] **2.** Bouton cœur pour basculer `aime`, dans le lecteur et dans le menu. Ajouter le filtre « Aimés » à la bibliothèque.
- [ ] **3.** CI verte. Vérification à la main : AirDrop vers le PC ou envoi par WhatsApp, et lien copié.
- [ ] **4.** Commit : `feat(app): partage et favoris`.

### Tâche 8 : import Wi-Fi depuis le PC

**Fichiers :** `ServeurWifi.swift`, `App/Resources/envoi.html`, section dans `ReglagesVue.swift`, dépendance FlyingFox (dernière version publiée) dans `project.yml`.

**Interfaces produites :** route `PUT /api/upload?nom=<nom encodé en URL>` dont le corps est le fichier brut ; réponse `200 {"resultat":"ajoute"|"ignore","nom":"…"}`. Route `GET /` qui sert `envoi.html`.

- [ ] **1.** Test Core qui échoue : `test_nom_upload_decode`. `nomDepuisRequete("%E2%98%85%20x%20%235.mp3")` → `"★ x #5.mp3"`. Les noms contenant `/` ou `..` renvoient nil. Ajouter `public func nomDepuisRequete(_ brut: String) -> String?` dans `Import.swift`.
- [ ] **2.** `ServeurWifi` démarre sur le port 8080 quand l'écran « Import Wi-Fi » s'ouvre, et s'arrête quand il se ferme. L'écran affiche `http://<IP Wi-Fi>:8080`, obtenue par `getifaddrs` sur `en0`. Le corps est écrit en continu dans un fichier temporaire, sans tout charger en mémoire (fichiers jusqu'à 100 Mo et plus), puis passe par `Bibliotheque.importer`.
- [ ] **3.** `envoi.html` : une zone de glisser-déposer ; pour chaque fichier, un `fetch` PUT, une barre de progression et le résultat. Aucune bibliothèque externe.
- [ ] **4.** CI verte. Vérification à la main : glisser 20 MP3 depuis le PC, dont un de plus de 80 Mo et un nom avec ★. Garder l'écran allumé pendant l'envoi.
- [ ] **5.** Commit : `feat(app): import Wi-Fi`.

### Tâche 9 : relais PC

**Fichiers :** `relais/reco.py`, `telechargement.py`, `relais.py`, `install.ps1`, `requirements.txt` (`yt-dlp[default]`, `mutagen`), `tests/test_reco.py`.

**Interfaces produites (HTTP, en-tête `X-Jeton` requis, sinon 401) :**
- `POST /reco` avec le corps `{"graines": ["id", …], "connus": ["id", …]}` → `[{"id","titre","chaine","duree","miniature"}]`, 30 au plus.
- `GET /telecharger/<id>` → `audio/mpeg`, le MP3 complet ; en-tête `Content-Disposition` avec le nom encodé en RFC 5987.
- `GET /ecouter/<id>` → l'audio en flux, meilleur format audio (proxy du flux yt-dlp).
- `GET /sante` → `{"ok": true}`, sans jeton.

- [ ] **1. Tests qui échouent** (`test_reco.py`), sur `classer(mixes: dict[str, list[dict]], connus: set[str], limite: int = 30) -> list[dict]` :
  - un identifiant présent dans 3 mix passe devant un identifiant présent dans 1 ;
  - les identifiants connus et les graines elles-mêmes sont exclus ;
  - en cas d'égalité, l'ordre de première apparition est gardé ;
  - le résultat est coupé à `limite` ;
  - un mix vide ne fait pas planter.
- [ ] **2.** `pytest relais/tests` échoue, puis implémenter `classer`, puis `pytest` passe.
- [ ] **3.** `telechargement.py` :
  - `mix(id)` utilise yt-dlp en `extract_flat` sur `https://www.youtube.com/watch?v=<id>&list=RD<id>`. Les graines sont tirées au plus à 10 au hasard, et chaque mix est mis en cache 24 h.
  - `telecharger(id) -> Path` utilise yt-dlp avec ces options : `-x --audio-format mp3 --audio-quality 192K --embed-thumbnail --convert-thumbnails jpg --embed-metadata --parse-metadata "%(channel)s:%(meta_artist)s" --parse-metadata "%(webpage_url)s:%(meta_comment)s"`. La miniature est recadrée en carré avec `--ppa "ThumbnailsConvertor+ffmpeg_o:-vf crop='min(iw,ih)':'min(iw,ih)'"`. Le résultat va dans un dossier de cache, effacé après 7 jours.
- [ ] **4.** `relais.py` : `ThreadingHTTPServer` sur `0.0.0.0:8765`. Le jeton est lu dans `%APPDATA%\LecteurRelais\jeton.txt`, et généré au premier lancement avec `secrets.token_urlsafe(24)`.
- [ ] **5.** `install.ps1` :
  - crée un environnement virtuel ;
  - crée une tâche planifiée « Lecteur relais » au démarrage de session, avec `pythonw` ;
  - ajoute la règle de pare-feu entrante TCP 8765 pour les profils Privé, plus l'interface Tailscale (cela demande une élévation, que l'utilisateur accepte) ;
  - affiche le jeton à saisir dans l'appli ;
  - met à jour yt-dlp chaque semaine, comme `clipper/app/maintenance.py`.
- [ ] **6.** Vérification : `curl -H "X-Jeton: …" -X POST localhost:8765/reco -d '{"graines":["FXk7qopHCMY"],"connus":[]}'` renvoie des propositions, et `/telecharger/FXk7qopHCMY` produit un MP3 dont `ffprobe` montre `attached pic` et `artist`.
- [ ] **7.** Commit : `feat(relais): recommandations et téléchargement`.

### Tâche 10 : onglet Découvertes

**Fichiers :** `ClientRelais.swift`, `Vues/DecouvertesVue.swift`, section « Relais PC » dans `ReglagesVue.swift`.

**Interfaces produites :**
```swift
struct Proposition: Codable, Identifiable { let id: String; let titre: String; let chaine: String; let duree: Double?; let miniature: String? }
actor ClientRelais { func joignable() async -> URL?; func reco(graines: [String], connus: [String]) async throws -> [Proposition]
  func telecharger(_ id: String) async throws -> URL  /* fichier temporaire */; func urlEcoute(_ id: String) -> URL? }
```

- [ ] **1.** Réglages : saisie du jeton et de l'adresse locale (Keychain pour le jeton, `@AppStorage` pour l'adresse). Bouton « Tester », qui appelle `/sante`.
- [ ] **2.** `joignable()` essaie `http://100.64.25.72:8765/sante`, puis l'adresse locale, avec un délai de 3 s chacune. Le résultat est gardé pendant la session. Ajouter `NSAllowsLocalNetworking: YES` dans `NSAppTransportSecurity` (HTTP local).
- [ ] **3.** `DecouvertesVue` :
  - si `NWPathMonitor` indique qu'il n'y a pas de réseau, ou que le relais est injoignable, afficher un message clair (« Allume ton PC » ou « Pas de connexion ») ;
  - sinon, les graines sont les identifiants YouTube (`idYouTube(lien)`) des morceaux aimés, plus les 20 plus écoutés ; les connus sont tous les identifiants de la bibliothèque ;
  - une liste de propositions avec la miniature ; tirer vers le bas recharge.
- [ ] **4.** Une proposition offre :
  - « Écouter » : un `AVPlayer` sur `urlEcoute`, qui met en pause le lecteur principal ;
  - « Télécharger » : `telecharger`, puis `Bibliotheque.importer`, avec un indicateur de progression, puis le choix facultatif d'une playlist ;
  - « Ignorer » : l'identifiant va dans une liste noire `@AppStorage`, envoyée avec les connus.
- [ ] **5.** CI verte. Vérification à la main, sur le Wi-Fi de la maison puis en 4G avec Tailscale : propositions, extrait, téléchargement, le morceau apparaît avec sa pochette.
- [ ] **6.** Commit : `feat(app): découvertes`.

### Tâche 10 bis : ajout depuis un lien YouTube

**Fichiers :** `Core/Sources/LecteurCore/AttenteLiens.swift`, `Core/Tests/LecteurCoreTests/AttenteLiensTests.swift`, `App/Sources/AjoutLien.swift`, `Vues/AjoutLienVue.swift`, `project.yml` (paquet YouTubeKit), `Bibliotheque.swift` (lecture du commentaire m4a).

**Interfaces consommées :** `idYouTube(depuis:)` (tâche 2), `analyserNom` (tâche 2), `Bibliotheque.importer` (tâche 4), `ClientRelais.joignable()` et `telecharger(_:)` (tâche 10).

**Interfaces produites :**
```swift
// LecteurCore, Foundation seule
public enum EtatLien: String, Codable { case enAttente, enEchec }
public struct LienEnAttente: Codable, Equatable { public let id: String; public let lien: String; public var essais: Int; public var etat: EtatLien; public var raison: String? }
public enum ResultatAjoutLien: Equatable { case ajoute(String), invalide, dejaEnAttente, dejaDansBibliotheque }
public struct AttenteLiens: Codable, Equatable {
  public private(set) var liens: [LienEnAttente]
  public mutating func ajouter(_ lien: String, connus: Set<String>) -> ResultatAjoutLien
  public mutating func echec(_ id: String, raison: String, pcJoignable: Bool)  // essais+1 seulement si pcJoignable ; enEchec à 3
  public mutating func retirer(_ id: String)
  public var aTraiter: [LienEnAttente] { get }  // état enAttente, ordre d'ajout
}
// App
@MainActor final class AjoutLien { func ajouter(_ lien: String) async -> String /* message affiché */; func reprendre() async }
```

- [ ] **1. Tests qui échouent** (`AttenteLiensTests.swift`) :
  - `ajouter("https://youtu.be/FXk7qopHCMY", connus: [])` → `.ajoute("FXk7qopHCMY")`, et `liens.count == 1` ;
  - le même identifiant sous une autre forme (`watch?v=…&t=30`, `/shorts/…`) → `.dejaEnAttente`, et `liens.count == 1` ;
  - `connus: ["FXk7qopHCMY"]` → `.dejaDansBibliotheque`, et rien n'est ajouté ;
  - `"bonjour"` et `"https://vimeo.com/123"` → `.invalide` ;
  - `echec(id, pcJoignable: false)` ×5 → `essais == 0`, toujours `enAttente` ;
  - `echec(id, pcJoignable: true)` ×3 → `enEchec`, raison gardée, absent de `aTraiter` ;
  - `retirer` vide la liste ; un aller-retour `JSONEncoder`/`JSONDecoder` rend une valeur égale.
- [ ] **2.** `swift test --package-path Core` échoue sur la CI, puis implémenter `AttenteLiens`, puis la CI passe.
- [ ] **3.** `project.yml` : paquet `https://github.com/alexeichhorn/YouTubeKit`, version exacte figée (dernière version publiée au moment de la tâche), lié à la cible `Lecteur`. Vérifier sa licence avant de l'ajouter.
- [ ] **4.** `AjoutLien.ajouter` :
  - passe par `AttenteLiens.ajouter` (connus = identifiants des liens de la bibliothèque) ; `.invalide` → « Ce n'est pas un lien YouTube » ;
  - local : `YouTube(videoID:methods:[.local])`, `streams.filterAudioOnly().filter { $0.fileExtension == .m4a }.highestAudioBitrateStream()`, téléchargement par `URLSession.download` vers un dossier temporaire ;
  - étiquettes : `AVAssetExportSession` avec `AVAssetExportPresetPassthrough`, type `.m4a`, métadonnées titre (`metadata.title`), artiste (`analyserNom`, sinon « Inconnu »), pochette (miniature recadrée en carré, JPEG) et commentaire = `https://youtu.be/<id>` ;
  - repli : si l'étape locale lève une erreur, `ClientRelais.joignable()` puis `telecharger(id)` ;
  - succès : `Bibliotheque.importer([fichier])`, `retirer(id)`, message « Ajouté : <titre> » ; échec : `echec(id, raison:, pcJoignable:)`, message « En attente : le PC est éteint » ou « Échec : <raison> ».
  - La file est enregistrée en JSON dans `@AppStorage("attenteLiens")`.
- [ ] **5.** `reprendre()` est appelé quand l'appli revient au premier plan (`scenePhase == .active`) et traite `aTraiter` un par un.
- [ ] **6.** `Bibliotheque.importer` lit aussi le lien dans le commentaire iTunes des m4a (`.iTunesMetadataUserComment`), en plus du commentaire ID3.
- [ ] **7.** `AjoutLienVue` : depuis le bouton « + » de la Bibliothèque, champ prérempli si `UIPasteboard.general.hasURLs` donne un lien YouTube, bouton « Ajouter », indicateur pendant le téléchargement, liste des liens en attente ou en échec avec la raison et un balayage pour retirer.
- [ ] **8.** CI verte. Vérification à la main sur l'iPhone :
  - PC éteint, Wi-Fi : un lien est ajouté par l'iPhone seul ; le morceau a titre, pochette et lien, et se lit en mode avion ;
  - même lien une 2e fois → « déjà dans la bibliothèque » ;
  - mode avion : le lien passe en attente, puis il est traité au retour du réseau ;
  - repli PC : forcer l'échec local (lien d'une vidéo qui demande une connexion, ou `methods: []` en build de test) avec le PC allumé → MP3 reçu par le relais.
- [ ] **9.** Commit : `feat(app): ajout depuis un lien YouTube`.

### Tâche 11 : reprise de la bibliothèque actuelle

**Fichiers :** `relais/reprise.py`, `relais/tests/test_reprise.py`.

- [ ] **1. Tests qui échouent** sur `etiquettes(nom: str, corresp: dict | None) -> dict` :
  - si le score est ≥ 0,6 → `{"artiste": chaine, "lien": "https://youtu.be/<id>"}` ;
  - si le score est < 0,6 ou si `corresp` vaut None → `{}`.
  - La chaîne n'est pas dans `correspondances.json` : `reprise.py` la récupère d'abord avec yt-dlp (`extract_flat` sur la vidéo) et la met en cache dans `pochettes-musique/chaines.json`.
- [ ] **2.** Implémenter. Ensuite, `reprise.py` :
  - écrit `TPE1` et `COMM` avec mutagen sur une **copie** de chaque fichier de `pochettes-musique/musiques/` (les originaux ne sont pas touchés) ;
  - télécharge les 7 morceaux restants depuis `http://192.168.1.36/download?path=…`, en lecture seule ;
  - envoie tout par `PUT http://<iphone>:8080/api/upload?nom=…`, une seule requête à la fois ;
  - garde dans `reprise-faits.json` ce qui est déjà envoyé, pour pouvoir reprendre.
- [ ] **3.** Vérification : l'appli contient 634 morceaux, dont 627 avec pochette, et l'artiste est renseigné pour ceux dont le score est ≥ 0,6. Offline Music contient toujours ses 634 fichiers (comparer avec `/list`).
- [ ] **4.** Commit : `feat(relais): reprise de la bibliothèque`.

### Tâche 12 : installation finale et contrôle

- [ ] **1.** Compléter `docs/installer.md` avec la liste de contrôle à la main de la section « Points à surveiller ».
- [ ] **2.** Avec l'utilisateur : réinstaller la dernière version par-dessus l'ancienne avec Sideloadly. Vérifier que morceaux, playlists, compteurs et égaliseur sont intacts.
- [ ] **3.** Faire un renouvellement forcé dans Sideloadly, puis la même vérification.
- [ ] **4.** Commit : `docs: guide d'installation final`.
