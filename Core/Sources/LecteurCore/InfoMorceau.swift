import Foundation

/// Vue simple d'un morceau, sans dépendance à la base : c'est ce que trient, filtrent et jouent les règles du Core.
public struct InfoMorceau: Identifiable, Hashable, Sendable {
    public var id: UUID
    public var titre: String
    public var artiste: String
    public var album: String
    public var nomFichier: String
    public var dateAjout: Date
    public var duree: TimeInterval
    public var taille: Int64
    public var nbEcoutes: Int
    public var derniereEcoute: Date?
    public var aime: Bool

    public init(id: UUID = UUID(), titre: String, artiste: String = "Inconnu", album: String = "",
                nomFichier: String = "", dateAjout: Date = Date(timeIntervalSince1970: 0), duree: TimeInterval = 0,
                taille: Int64 = 0, nbEcoutes: Int = 0, derniereEcoute: Date? = nil, aime: Bool = false) {
        self.id = id; self.titre = titre; self.artiste = artiste; self.album = album
        self.nomFichier = nomFichier; self.dateAjout = dateAjout; self.duree = duree; self.taille = taille
        self.nbEcoutes = nbEcoutes; self.derniereEcoute = derniereEcoute; self.aime = aime
    }
}

public enum CritereTri: String, CaseIterable, Sendable {
    case titre, nomFichier, artiste, album, dateAjout, duree, taille, derniereEcoute, nbEcoutes
}
