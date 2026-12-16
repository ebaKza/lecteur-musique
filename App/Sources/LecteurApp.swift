import SwiftUI
import SwiftData

@main
struct LecteurApp: App {
    var body: some Scene {
        WindowGroup { RacineVue() }
            .modelContainer(for: [Morceau.self, Playlist.self, EntreePlaylist.self])
    }
}

struct RacineVue: View {
    var body: some View {
        TabView {
            onglet("Bibliothèque", icone: "music.note.list", vide: "Aucun morceau pour l'instant")
            onglet("Playlists", icone: "list.bullet.rectangle", vide: "Aucune playlist")
            onglet("Découvertes", icone: "sparkles", vide: "Bientôt : des morceaux choisis pour toi")
            onglet("Réglages", icone: "gearshape", vide: "Version \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?")")
        }
    }

    private func onglet(_ titre: String, icone: String, vide: String) -> some View {
        NavigationStack {
            ContentUnavailableView(titre, systemImage: icone, description: Text(vide))
                .navigationTitle(titre)
        }
        .tabItem { Label(titre, systemImage: icone) }
    }
}
