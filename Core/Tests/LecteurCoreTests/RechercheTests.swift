import XCTest
@testable import LecteurCore

final class RechercheTests: XCTestCase {
    let biblio = [
        InfoMorceau(titre: "Akaza Theme EPIC", artiste: "Samuel Kim"),
        InfoMorceau(titre: "Akaza Theme", artiste: "Ufotable"),
        InfoMorceau(titre: "Lithium", artiste: "SLG", album: "Edgerunners", nomFichier: "lithium_ost.mp3"),
        InfoMorceau(titre: "été indien", artiste: "Joe"),
    ]

    func test_tous_les_mots_requis() {
        XCTAssertEqual(filtrer(biblio, requete: "akaza epic").map(\.titre), ["Akaza Theme EPIC"])
    }

    func test_cherche_dans_artiste_album_nomFichier() {
        XCTAssertEqual(filtrer(biblio, requete: "slg").map(\.titre), ["Lithium"])
        XCTAssertEqual(filtrer(biblio, requete: "edgerunners").map(\.titre), ["Lithium"])
        XCTAssertEqual(filtrer(biblio, requete: "ost").map(\.titre), ["Lithium"])
    }

    func test_insensible_casse_accents() {
        XCTAssertEqual(filtrer(biblio, requete: "ETE").map(\.titre), ["été indien"])
    }

    func test_requete_vide_rend_tout() {
        XCTAssertEqual(filtrer(biblio, requete: "  ").count, 4)
    }

    func test_aucun_resultat() {
        XCTAssertTrue(filtrer(biblio, requete: "zzz").isEmpty)
    }
}
