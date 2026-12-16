import Foundation

/// Une écoute compte après 30 s, ou la moitié d'un morceau plus court.
public func compteCommeEcoute(ecoute: TimeInterval, duree: TimeInterval) -> Bool {
    ecoute >= min(30, duree / 2)
}

public struct NomAnalyse: Equatable, Sendable {
    public var artiste: String?
    public var titre: String
    public init(artiste: String?, titre: String) { self.artiste = artiste; self.titre = titre }
}

private func sansExtension(_ nom: String) -> String {
    (nom as NSString).deletingPathExtension
}

/// Devine artiste et titre d'un nom « Artiste - Titre.mp3 », pour les fichiers sans étiquettes.
public func analyserNom(_ nomFichier: String) -> NomAnalyse {
    let base = sansExtension(nomFichier)
    if let r = base.range(of: " - ") {
        let artiste = base[..<r.lowerBound].trimmingCharacters(in: .whitespaces)
        let titre = base[r.upperBound...].trimmingCharacters(in: .whitespaces)
        if !artiste.isEmpty && !titre.isEmpty { return NomAnalyse(artiste: artiste, titre: titre) }
    }
    return NomAnalyse(artiste: nil, titre: base.trimmingCharacters(in: .whitespaces))
}

public let formatsAcceptes: Set<String> = ["mp3", "m4a", "aac", "wav", "flac"]

public func formatAccepte(_ nom: String) -> Bool {
    formatsAcceptes.contains((nom as NSString).pathExtension.lowercased())
}

public enum DecisionImport: Equatable, Sendable {
    case ignorer
    case importer(nomFinal: String)
}

/// Même nom et même taille : c'est le même fichier, on l'ignore. Même nom, autre taille : on numérote « x (2).mp3 ».
public func decisionImport(nom: String, taille: Int64, existants: [String: Int64]) -> DecisionImport {
    let ext = (nom as NSString).pathExtension
    let base = sansExtension(nom)
    var candidat = nom
    var n = 2
    while let t = existants[candidat] {
        if t == taille { return .ignorer }
        candidat = ext.isEmpty ? "\(base) (\(n))" : "\(base) (\(n)).\(ext)"
        n += 1
    }
    return .importer(nomFinal: candidat)
}

public enum Egaliseur {
    public static let frequences: [Float] = [32, 64, 125, 250, 500, 1000, 2000, 4000, 8000, 16000]
    public static let gainMax: Float = 12
    public static let prereglages: [(nom: String, gains: [Float])] = [
        ("Plat", [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
        ("Basses+", [6, 5, 4, 2, 0, 0, 0, 0, 0, 0]),
        ("Voix", [-2, -1, 0, 2, 4, 4, 3, 1, 0, -1]),
        ("Aigus+", [0, 0, 0, 0, 0, 1, 3, 4, 5, 6]),
    ]
}

/// Identifiant d'une vidéo YouTube (11 caractères) depuis un lien youtu.be ou youtube.com/watch.
public func idYouTube(depuis lien: String) -> String? {
    guard let c = URLComponents(string: lien.trimmingCharacters(in: .whitespaces)), let hote = c.host?.lowercased() else { return nil }
    var id: String?
    if hote == "youtu.be" {
        id = c.path.split(separator: "/").first.map(String.init)
    } else if hote == "youtube.com" || hote.hasSuffix(".youtube.com") {
        if c.path == "/watch" {
            id = c.queryItems?.first { $0.name == "v" }?.value
        } else if c.path.hasPrefix("/shorts/") {
            id = c.path.split(separator: "/").dropFirst().first.map(String.init)
        }
    }
    guard let id, id.count == 11, id.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_") }) else { return nil }
    return id
}
