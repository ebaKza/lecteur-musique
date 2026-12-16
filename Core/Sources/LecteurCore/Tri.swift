import Foundation

private func comparerTexte(_ a: String, _ b: String) -> ComparisonResult {
    a.compare(b, options: [.caseInsensitive, .diacriticInsensitive, .numeric])
}

private func comparerValeur<T: Comparable>(_ a: T, _ b: T) -> ComparisonResult {
    a < b ? .orderedAscending : (a > b ? .orderedDescending : .orderedSame)
}

/// Trie selon le critère. Les morceaux jamais écoutés restent en fin de liste dans les deux sens,
/// et les égalités sont toujours départagées par titre croissant.
public func trier(_ m: [InfoMorceau], par critere: CritereTri, croissant: Bool) -> [InfoMorceau] {
    m.sorted { a, b in
        var r: ComparisonResult
        switch critere {
        case .titre: r = comparerTexte(a.titre, b.titre)
        case .nomFichier: r = comparerTexte(a.nomFichier, b.nomFichier)
        case .artiste: r = comparerTexte(a.artiste, b.artiste)
        case .album: r = comparerTexte(a.album, b.album)
        case .dateAjout: r = comparerValeur(a.dateAjout, b.dateAjout)
        case .duree: r = comparerValeur(a.duree, b.duree)
        case .taille: r = comparerValeur(a.taille, b.taille)
        case .nbEcoutes: r = comparerValeur(a.nbEcoutes, b.nbEcoutes)
        case .derniereEcoute:
            switch (a.derniereEcoute, b.derniereEcoute) {
            case let (x?, y?): r = comparerValeur(x, y)
            case (nil, nil): r = .orderedSame
            case (nil, _): return false
            case (_, nil): return true
            }
        }
        if r == .orderedSame { return comparerTexte(a.titre, b.titre) == .orderedAscending }
        return croissant ? r == .orderedAscending : r == .orderedDescending
    }
}
