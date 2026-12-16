import XCTest
@testable import LecteurCore

/// Générateur déterministe pour que l'aléatoire soit reproductible dans les tests.
struct SplitMix64: RandomNumberGenerator {
    var etat: UInt64
    mutating func next() -> UInt64 {
        etat &+= 0x9E37_79B9_7F4A_7C15
        var z = etat
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

final class FileLectureTests: XCTestCase {
    var gen = SplitMix64(etat: 42)
    let ids = (0..<5).map { _ in UUID() }

    private func file(_ m: [UUID], depart: Int? = nil, aleatoire: Bool = false, boucle: ModeBoucle = .aucune) -> FileLecture {
        FileLecture(morceaux: m, depart: depart, aleatoire: aleatoire, boucle: boucle, generateur: &gen)
    }

    func test_aleatoire_ne_tire_que_les_resultats_filtres() {
        let biblio = ["Akaza Theme", "Akaza EPIC", "Lithium", "Akaza Remix", "Gurenge", "akaza lofi"].map { InfoMorceau(titre: $0) }
        let filtres = filtrer(biblio, requete: "akaza")
        let f = file(filtres.map(\.id), aleatoire: true)
        XCTAssertEqual(f.ordre.count, 4)
        XCTAssertEqual(Set(f.ordre), Set(filtres.map(\.id)))
    }

    func test_recherche_vide_puis_aleatoire_ne_joue_rien() {
        var f = file(filtrer([InfoMorceau(titre: "x")], requete: "zzz").map(\.id), aleatoire: true)
        XCTAssertNil(f.courant)
        XCTAssertNil(f.suivant(automatique: true))
    }

    func test_aleatoire_depart_choisi_joue_en_premier() {
        let f = file(ids, depart: 3, aleatoire: true)
        XCTAssertEqual(f.courant, ids[3])
        XCTAssertEqual(Set(f.ordre), Set(ids))
    }

    func test_sans_aleatoire_garde_l_ordre_et_le_depart() {
        let f = file(ids, depart: 2)
        XCTAssertEqual(f.ordre, ids)
        XCTAssertEqual(f.courant, ids[2])
    }

    func test_liste_vide() {
        var f = file([])
        XCTAssertNil(f.courant)
        XCTAssertNil(f.suivant(automatique: false))
        XCTAssertNil(f.precedent())
        f.retirer(UUID())
        XCTAssertNil(f.courant)
    }

    func test_boucle_aucune_s_arrete_a_la_fin() {
        var f = file(Array(ids[0..<2]))
        XCTAssertEqual(f.suivant(automatique: true), ids[1])
        XCTAssertNil(f.suivant(automatique: true))
    }

    func test_boucle_tout_revient_au_debut() {
        var f = file(Array(ids[0..<2]), boucle: .tout)
        XCTAssertEqual(f.suivant(automatique: true), ids[1])
        XCTAssertEqual(f.suivant(automatique: true), ids[0])
    }

    func test_boucle_un_rejoue_si_automatique_mais_avance_si_manuel() {
        var f = file(Array(ids[0..<2]), boucle: .un)
        XCTAssertEqual(f.suivant(automatique: true), ids[0])
        XCTAssertEqual(f.suivant(automatique: false), ids[1])
    }

    func test_precedent_au_debut_reste_au_premier() {
        var f = file(ids)
        XCTAssertEqual(f.precedent(), ids[0])
    }

    func test_retirer_le_courant_passe_au_suivant() {
        var f = file(ids, depart: 1)
        f.retirer(ids[1])
        XCTAssertEqual(f.courant, ids[2])
        XCTAssertFalse(f.ordre.contains(ids[1]))
    }

    func test_retirer_avant_le_courant_garde_le_courant() {
        var f = file(ids, depart: 3)
        f.retirer(ids[0])
        XCTAssertEqual(f.courant, ids[3])
    }

    func test_retirer_le_dernier_en_lecture_arrete() {
        var f = file(Array(ids[0..<2]), depart: 1)
        f.retirer(ids[1])
        XCTAssertNil(f.courant)
    }
}
