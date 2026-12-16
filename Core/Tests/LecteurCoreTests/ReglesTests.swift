import XCTest
@testable import LecteurCore

final class ReglesTests: XCTestCase {
    func test_compte_comme_ecoute() {
        XCTAssertFalse(compteCommeEcoute(ecoute: 29, duree: 300))
        XCTAssertTrue(compteCommeEcoute(ecoute: 30, duree: 300))
        // morceau court : la moitié suffit
        XCTAssertTrue(compteCommeEcoute(ecoute: 20, duree: 40))
        XCTAssertFalse(compteCommeEcoute(ecoute: 19, duree: 40))
    }

    func test_analyser_nom() {
        XCTAssertEqual(analyserNom("SLG - Lithium.mp3"), NomAnalyse(artiste: "SLG", titre: "Lithium"))
        XCTAssertEqual(analyserNom("Lithium.mp3"), NomAnalyse(artiste: nil, titre: "Lithium"))
        XCTAssertEqual(analyserNom("- Titre.mp3"), NomAnalyse(artiste: nil, titre: "- Titre"))
        XCTAssertEqual(analyserNom("A - B - C.m4a"), NomAnalyse(artiste: "A", titre: "B - C"))
    }

    func test_decision_import() {
        XCTAssertEqual(decisionImport(nom: "x.mp3", taille: 10, existants: [:]), .importer(nomFinal: "x.mp3"))
        XCTAssertEqual(decisionImport(nom: "x.mp3", taille: 10, existants: ["x.mp3": 10]), .ignorer)
        XCTAssertEqual(decisionImport(nom: "x.mp3", taille: 10, existants: ["x.mp3": 5]), .importer(nomFinal: "x (2).mp3"))
        XCTAssertEqual(decisionImport(nom: "x.mp3", taille: 10, existants: ["x.mp3": 5, "x (2).mp3": 7]), .importer(nomFinal: "x (3).mp3"))
        XCTAssertEqual(decisionImport(nom: "x.mp3", taille: 10, existants: ["x.mp3": 5, "x (2).mp3": 10]), .ignorer)
        let exotique = "★ 𝙢𝙖𝙮 #5 “x”.mp3"
        XCTAssertEqual(decisionImport(nom: exotique, taille: 1, existants: [:]), .importer(nomFinal: exotique))
    }

    func test_format_accepte() {
        XCTAssertTrue(formatAccepte("a.MP3"))
        XCTAssertTrue(formatAccepte("a.flac"))
        XCTAssertFalse(formatAccepte("a.txt"))
        XCTAssertFalse(formatAccepte("mp3"))
    }

    func test_egaliseur() {
        XCTAssertEqual(Egaliseur.frequences, [32, 64, 125, 250, 500, 1000, 2000, 4000, 8000, 16000])
        let p = Dictionary(uniqueKeysWithValues: Egaliseur.prereglages.map { ($0.nom, $0.gains) })
        XCTAssertEqual(p["Plat"], [0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
        XCTAssertEqual(p["Basses+"], [6, 5, 4, 2, 0, 0, 0, 0, 0, 0])
        XCTAssertEqual(p["Voix"], [-2, -1, 0, 2, 4, 4, 3, 1, 0, -1])
        XCTAssertEqual(p["Aigus+"], [0, 0, 0, 0, 0, 1, 3, 4, 5, 6])
        for (_, g) in Egaliseur.prereglages {
            XCTAssertEqual(g.count, 10)
            XCTAssertTrue(g.allSatisfy { (-12...12).contains($0) })
        }
    }

    func test_id_youtube() {
        XCTAssertEqual(idYouTube(depuis: "https://youtu.be/FXk7qopHCMY"), "FXk7qopHCMY")
        XCTAssertEqual(idYouTube(depuis: "https://www.youtube.com/watch?v=FXk7qopHCMY&t=3"), "FXk7qopHCMY")
        XCTAssertEqual(idYouTube(depuis: "https://music.youtube.com/watch?v=FXk7qopHCMY"), "FXk7qopHCMY")
        XCTAssertNil(idYouTube(depuis: "https://example.com"))
        XCTAssertNil(idYouTube(depuis: "pas un lien"))
    }
}
