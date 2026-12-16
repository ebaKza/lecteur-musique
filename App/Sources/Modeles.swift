import Foundation
import SwiftData
import LecteurCore

@Model final class Morceau {
    @Attribute(.unique) var id: UUID
    /// Relatif à Documents/Musique : le chemin du conteneur change à chaque réinstallation.
    var cheminRelatif: String
    var titre: String
    var artiste: String
    var album: String
    var nomFichier: String
    var dateAjout: Date
    var duree: TimeInterval
    var taille: Int64
    var nbEcoutes: Int
    var derniereEcoute: Date?
    var aime: Bool
    var lien: String?
    /// Supprimer un morceau le retire de toutes ses playlists.
    @Relationship(deleteRule: .cascade, inverse: \EntreePlaylist.morceau) var entrees: [EntreePlaylist] = []

    init(id: UUID = UUID(), cheminRelatif: String, titre: String, artiste: String, album: String = "",
         nomFichier: String, dateAjout: Date = .now, duree: TimeInterval = 0, taille: Int64 = 0, lien: String? = nil) {
        self.id = id; self.cheminRelatif = cheminRelatif; self.titre = titre; self.artiste = artiste; self.album = album
        self.nomFichier = nomFichier; self.dateAjout = dateAjout; self.duree = duree; self.taille = taille
        self.nbEcoutes = 0; self.derniereEcoute = nil; self.aime = false; self.lien = lien
    }

    var info: InfoMorceau {
        InfoMorceau(id: id, titre: titre, artiste: artiste, album: album, nomFichier: nomFichier, dateAjout: dateAjout,
                    duree: duree, taille: taille, nbEcoutes: nbEcoutes, derniereEcoute: derniereEcoute, aime: aime)
    }
}

@Model final class Playlist {
    @Attribute(.unique) var id: UUID
    var nom: String
    var dateCreation: Date
    @Relationship(deleteRule: .cascade, inverse: \EntreePlaylist.playlist) var entrees: [EntreePlaylist] = []

    init(nom: String) {
        self.id = UUID(); self.nom = nom; self.dateCreation = .now
    }
}

/// Un morceau peut figurer dans plusieurs playlists, à une position propre à chacune.
@Model final class EntreePlaylist {
    var position: Int
    var morceau: Morceau?
    var playlist: Playlist?

    init(position: Int, morceau: Morceau, playlist: Playlist) {
        self.position = position; self.morceau = morceau; self.playlist = playlist
    }
}
