import SwiftUI
import Supabase

// --- MODELLI DI SUPPORTO LOGIN ---
struct LVUtenteDashboardData: Codable {
    let id: String?
    let ruolo: String?
    let stato: String?
    let link_docente_id: String?
    let link_alunno_id: String?
}

struct LVUtentePonteData: Codable {
    let alunno_id: String
}

struct LVStatoAnagrafica: Codable {
    let stato: String?
}

struct LoginView: View {
    var onLoginSuccess: (String) -> Void
    
    @State private var email = ""
    @State private var password = ""
    @State private var loading = false
    @State private var errorMessage: String? = nil
    
    var body: some View {
        ZStack {
            Theme.accademiaDark.ignoresSafeArea()
            
            VStack {
                VStack(spacing: 0) {
                    Image("logo_pentamix")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 240, height: 240)
                        .cornerRadius(20)
                        .padding(.bottom, 16)
                    
                    Text("AREA RISERVATA")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(Theme.accademiaText)
                        .padding(.bottom, 4)
                    
                    Text("PENTAMIX MOBILE")
                        .font(.system(size: 12))
                        .foregroundColor(Theme.accademiaMuted)
                        .padding(.bottom, 32)
                    
                    if let errorMessage = errorMessage {
                        Text(errorMessage)
                            .foregroundColor(Theme.accademiaRed)
                            .font(.system(size: 14))
                            .multilineTextAlignment(.center)
                            .padding(.bottom, 16)
                    }
                    
                    TextField("Email", text: $email)
                        .padding()
                        .background(Theme.accademiaInput)
                        .foregroundColor(Theme.accademiaText)
                        .cornerRadius(8)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.accademiaRed, lineWidth: 1))
                        .padding(.bottom, 16)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                    
                    SecureField("Password", text: $password)
                        .padding()
                        .background(Theme.accademiaInput)
                        .foregroundColor(Theme.accademiaText)
                        .cornerRadius(8)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.accademiaRed, lineWidth: 1))
                        .padding(.bottom, 32)
                    
                    Button(action: {
                        Task { await eseguiLogin() }
                    }) {
                        Text(loading ? "ACCESSO IN CORSO..." : "ACCEDI")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(Theme.accademiaText)
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(Theme.accademiaRed)
                            .cornerRadius(8)
                    }
                    .disabled(loading)
                }
                .padding(32)
                .background(Theme.accademiaCard)
                .cornerRadius(16)
                .padding(16)
            }
        }
    }
    
    func eseguiLogin() async {
        loading = true
        errorMessage = nil
        
        do {
            let currentEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
            
            try await supabase.auth.signIn(email: currentEmail, password: password)
            let user = try await supabase.auth.session.user
            
            let profili: [LVUtenteDashboardData] = try await supabase.from("utenti")
                .select("id, ruolo, stato, link_docente_id, link_alunno_id")
                .eq("id", value: user.id.uuidString)
                .execute()
                .value
            
            guard let profilo = profili.first else {
                try? await supabase.auth.signOut()
                errorMessage = "Profilo utente non configurato nel database."
                loading = false
                return
            }
            
            if profilo.stato == "Inattivo" {
                try? await supabase.auth.signOut()
                errorMessage = "Accesso negato: account disabilitato."
                loading = false
                return
            }
            
            // Determina le aree mobili disponibili in base ai nuovi link
            var availableRoles: [String] = []
            
            if let _ = profilo.link_docente_id {
                availableRoles.append("Docente")
            }
            if let _ = profilo.link_alunno_id {
                availableRoles.append("Alunno")
            }
            
            let ponte: [LVUtentePonteData] = (try? await supabase.from("utenti_alunni")
                .select("alunno_id")
                .eq("utente_id", value: user.id.uuidString)
                .execute()
                .value) ?? []
                
            if !ponte.isEmpty {
                availableRoles.append("Genitore")
            }
            
            if availableRoles.isEmpty {
                try? await supabase.auth.signOut()
                errorMessage = "L'app mobile è riservata a Docenti, Allievi e Genitori."
                loading = false
                return
            }
            
            // CONTROLLO STATO IN TEMPO REALE SULLE ANAGRAFICHE
            if let linkAlunnoId = profilo.link_alunno_id {
                let records: [LVStatoAnagrafica] = (try? await supabase.from("alunni")
                    .select("stato")
                    .eq("id", value: linkAlunnoId)
                    .execute()
                    .value) ?? []
                    
                if let primo = records.first, primo.stato == "Inattivo" {
                    try? await supabase.auth.signOut()
                    errorMessage = "Accesso negato: l'account alunno risulta inattivo."
                    loading = false
                    return
                }
            }
            
            if let linkDocenteId = profilo.link_docente_id {
                let records: [LVStatoAnagrafica] = (try? await supabase.from("docenti")
                    .select("stato")
                    .eq("id", value: linkDocenteId)
                    .execute()
                    .value) ?? []
                    
                if let primo = records.first, primo.stato == "Inattivo" {
                    try? await supabase.auth.signOut()
                    errorMessage = "Accesso negato: l'account docente risulta inattivo."
                    loading = false
                    return
                }
            }
            
            // Memorizzazione ruolo attivo in UserDefaults
            var activeRole = UserDefaults.standard.string(forKey: "accademia_active_role")
            
            // Se non c'è un ruolo in memoria, o il ruolo in memoria non fa parte dei ruoli disponibili per questo utente
            if activeRole == nil || !availableRoles.contains(activeRole!) {
                if let pRuolo = profilo.ruolo, availableRoles.contains(pRuolo) {
                    activeRole = pRuolo
                } else {
                    activeRole = availableRoles.first
                }
                UserDefaults.standard.set(activeRole, forKey: "accademia_active_role")
            }
            
            // Richiama la callback passando il ruolo effettivo
            if let finalRole = activeRole {
                onLoginSuccess(finalRole)
            } else {
                errorMessage = "Errore di inizializzazione del ruolo."
            }
            
        } catch {
            errorMessage = "Credenziali non valide o errore di connessione."
        }
        
        loading = false
    }
}
