import Foundation

private func plier(_ s: String) -> String {
    s.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
}

/// Garde les morceaux qui contiennent tous les mots de la requête, dans le titre, l'artiste, l'album ou le nom de fichier.
public func filtrer(_ m: [InfoMorceau], requete: String) -> [InfoMorceau] {
    let mots = plier(requete).split(whereSeparator: \.isWhitespace)
    guard !mots.isEmpty else { return m }
    return m.filter { x in
        let texte = plier([x.titre, x.artiste, x.album, x.nomFichier].joined(separator: "\n"))
        return mots.allSatisfy { texte.contains($0) }
    }
}
