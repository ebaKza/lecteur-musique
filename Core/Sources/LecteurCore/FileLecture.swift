import Foundation

public enum ModeBoucle: String, Sendable, Codable, CaseIterable {
    case aucune, tout, un
}

/// Ordre de lecture figé au lancement : la liste affichée (donc déjà filtrée par la recherche), mélangée ou non.
public struct FileLecture: Sendable {
    public private(set) var ordre: [UUID]
    public private(set) var index: Int
    public var boucle: ModeBoucle

    public init<G: RandomNumberGenerator>(morceaux: [UUID], depart: Int?, aleatoire: Bool, boucle: ModeBoucle, generateur: inout G) {
        self.boucle = boucle
        let d = depart.flatMap { morceaux.indices.contains($0) ? $0 : nil }
        if aleatoire {
            if let d {
                var reste = morceaux
                let premier = reste.remove(at: d)
                ordre = [premier] + reste.shuffled(using: &generateur)
            } else {
                ordre = morceaux.shuffled(using: &generateur)
            }
            index = 0
        } else {
            ordre = morceaux
            index = d ?? 0
        }
    }

    public var courant: UUID? { ordre.indices.contains(index) ? ordre[index] : nil }

    /// `automatique` : fin naturelle du morceau (la boucle « un » le rejoue) ; sinon l'utilisateur a appuyé sur Suivant.
    public mutating func suivant(automatique: Bool) -> UUID? {
        guard !ordre.isEmpty else { return nil }
        if boucle == .un && automatique { return courant }
        if index + 1 < ordre.count {
            index += 1
        } else if boucle == .aucune {
            index = ordre.count  // fin de file : plus rien à jouer
        } else {
            index = 0
        }
        return courant
    }

    public mutating func precedent() -> UUID? {
        guard !ordre.isEmpty else { return nil }
        index = index >= ordre.count ? ordre.count - 1 : max(0, index - 1)
        return courant
    }

    /// Un morceau supprimé de la bibliothèque disparaît de la file ; s'il jouait, on passe au suivant.
    public mutating func retirer(_ id: UUID) {
        guard let i = ordre.firstIndex(of: id) else { return }
        ordre.remove(at: i)
        if i < index { index -= 1 }
        if index >= ordre.count && boucle != .aucune && !ordre.isEmpty { index = 0 }
    }
}
