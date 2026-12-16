import XCTest
@testable import LecteurCore

final class TriTests: XCTestCase {
    private func titres(_ m: [InfoMorceau]) -> [String] { m.map(\.titre) }

    func test_titre_croissant_ignore_casse_et_accents() {
        let m = ["été", "Abc", "zèbre"].map { InfoMorceau(titre: $0) }
        XCTAssertEqual(titres(trier(m, par: .titre, croissant: true)), ["Abc", "été", "zèbre"])
        XCTAssertEqual(titres(trier(m, par: .titre, croissant: false)), ["zèbre", "été", "Abc"])
    }

    func test_tri_numerique() {
        let m = ["Piste 10", "Piste 2"].map { InfoMorceau(titre: $0) }
        XCTAssertEqual(titres(trier(m, par: .titre, croissant: true)), ["Piste 2", "Piste 10"])
    }

    func test_derniere_ecoute_nil_toujours_en_dernier() {
        let jamais = InfoMorceau(titre: "jamais")
        let vieux = InfoMorceau(titre: "vieux", derniereEcoute: Date(timeIntervalSince1970: 100))
        let recent = InfoMorceau(titre: "recent", derniereEcoute: Date(timeIntervalSince1970: 200))
        XCTAssertEqual(titres(trier([jamais, recent, vieux], par: .derniereEcoute, croissant: false)), ["recent", "vieux", "jamais"])
        XCTAssertEqual(titres(trier([jamais, recent, vieux], par: .derniereEcoute, croissant: true)), ["vieux", "recent", "jamais"])
    }

    func test_egalite_departagee_par_titre() {
        let m = [InfoMorceau(titre: "B", duree: 60), InfoMorceau(titre: "A", duree: 60), InfoMorceau(titre: "C", duree: 30)]
        XCTAssertEqual(titres(trier(m, par: .duree, croissant: true)), ["C", "A", "B"])
        XCTAssertEqual(titres(trier(m, par: .duree, croissant: false)), ["A", "B", "C"])
    }

    func test_nbEcoutes_decroissant() {
        let m = [InfoMorceau(titre: "peu", nbEcoutes: 1), InfoMorceau(titre: "beaucoup", nbEcoutes: 9), InfoMorceau(titre: "moyen", nbEcoutes: 4)]
        XCTAssertEqual(titres(trier(m, par: .nbEcoutes, croissant: false)), ["beaucoup", "moyen", "peu"])
    }

    func test_artiste_album_nomFichier_taille_dateAjout() {
        let a = InfoMorceau(titre: "a", artiste: "Zed", album: "B", nomFichier: "2.mp3", dateAjout: Date(timeIntervalSince1970: 5), taille: 10)
        let b = InfoMorceau(titre: "b", artiste: "Ado", album: "A", nomFichier: "10.mp3", dateAjout: Date(timeIntervalSince1970: 1), taille: 99)
        XCTAssertEqual(titres(trier([a, b], par: .artiste, croissant: true)), ["b", "a"])
        XCTAssertEqual(titres(trier([a, b], par: .album, croissant: true)), ["b", "a"])
        XCTAssertEqual(titres(trier([a, b], par: .nomFichier, croissant: true)), ["a", "b"])
        XCTAssertEqual(titres(trier([a, b], par: .taille, croissant: true)), ["a", "b"])
        XCTAssertEqual(titres(trier([a, b], par: .dateAjout, croissant: true)), ["b", "a"])
    }

    func test_noms_exotiques_ne_plantent_pas() {
        let m = ["★ 𝙢𝙖𝙮", "Ｔａｐｉｏｎ", "“Lithium”", ""].map { InfoMorceau(titre: $0) }
        XCTAssertEqual(trier(m, par: .titre, croissant: true).count, 4)
    }
}
