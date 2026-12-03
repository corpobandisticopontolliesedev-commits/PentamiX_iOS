import SwiftUI
import Supabase

// Modello locale per la verifica veloce dello stato utente senza conflitti
struct CVUtenteLoginCheck: Codable {
    let ruolo: String?
    let stato: String?
}

struct ContentView: View {
    @State private var currentRole: String? = nil
    @State private var isCheckingRole = true
    
    var body: some View {
        ZStack {
            Theme.accademiaDark.ignoresSafeArea()
            
            if isCheckingRole {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: Theme.accademiaRed))
                    .scaleEffect(1.5)
            } else {
                if currentRole == nil {
                    LoginView(onLoginSuccess: { ruolo in
                        currentRole = ruolo
                    })
                } else if currentRole == "Docente" {
                    DocenteDashboardView(
                        onLogout: {
                            currentRole = nil
                        },
                        onSwitchRole: { nuovoRuolo in
                            currentRole = nuovoRuolo
                        }
                    )
                } else {
                    AlunnoDashboardView(
                        onLogout: {
                            currentRole = nil
                        },
                        onSwitchRole: { nuovoRuolo in
                            currentRole = nuovoRuolo
                        }
                    )
                }
            }
        }
        .task {
            await checkSession()
        }
    }
    
    func checkSession() async {
        isCheckingRole = true
        do {
            let session = try await supabase.auth.session
            let user = session.user
            
            let profili: [CVUtenteLoginCheck] = try await supabase.from("utenti")
                .select("ruolo, stato")
                .eq("id", value: user.id.uuidString)
                .execute()
                .value
            
            if let profilo = profili.first, profilo.stato != "Inattivo" {
                // Leggiamo il Ruolo Attivo dalle preferenze; se non esiste, usiamo il Ruolo Base
                let savedRole = UserDefaults.standard.string(forKey: "accademia_active_role")
                currentRole = savedRole ?? profilo.ruolo
            } else {
                // Utente inattivo o non trovato: eseguiamo un log-off pulito
                try? await supabase.auth.signOut()
                UserDefaults.standard.removeObject(forKey: "accademia_active_role")
                currentRole = nil
            }
        } catch {
            currentRole = nil
        }
        isCheckingRole = false
    }
}
