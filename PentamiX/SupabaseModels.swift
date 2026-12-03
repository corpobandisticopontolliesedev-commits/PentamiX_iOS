import Foundation

// MARK: - Modelli Base Originali
struct UtenteLoggato: Codable {
    let id_collegato: String?
    let school_id: String?
}

struct AlunnoProfilo: Codable {
    let data_nascita: String?
    let anno_scheda_firmata: String?
    let anno_liberatoria_firmata: String?
}

struct TipoLezione: Codable {
    let tipo: String
    let modalita: String?
}

struct DocenteMinimo: Codable {
    let nome: String
    let cognome: String
}

struct LezioneDB: Codable, Identifiable {
    let id: String
    let data_lezione: String
    let ora_inizio: String
    let stato_lezione: String
    let tipi_lezioni: TipoLezione?
    let docenti: DocenteMinimo?
}

struct AnnoAccademico: Codable {
    let anno: String
    let data_inizio: String
    let data_fine: String?
    let is_current: Bool
    let school_id: String?
}

struct TariffaRef: Codable {
    let tipo_lezione: String
}

struct CompetenzaRef: Codable {
    let tipo_lezione_id: String
}

struct TipiLezioni: Codable, Identifiable, Hashable {
    let id: String
    let tipo: String
    let modalita: String?
    let colore_hex: String?
    let durata_minuti: Int?
}

struct AlunnoRef: Codable, Identifiable {
    let id: String
    let nome: String
    let cognome: String
}

struct DocenteRef: Codable, Identifiable {
    let id: String
    let nome: String
    let cognome: String
}

struct LezioneCompleta: Codable, Identifiable {
    let id: String?
    let data_lezione: String
    let ora_inizio: String
    let durata_minuti: Int?
    let stato_lezione: String
    let alunno_id: String?
    let tipo_lezione_id: String?
    let docente_id: String?
    let note: String?
    let importo_saldato: Double?
    let docente_sostituito_id: String?
    let recurrence_group_id: String?
    let contabilizza_docente: Bool?
    let alunni: AlunnoRef?
    let tipi_lezioni: TipiLezioni?
    let docenti: DocenteRef?
}

// MARK: - NUOVI MODELLI REFERENTI
struct AlunnoReferente: Codable, Identifiable {
    let id: String? // Supabase restituisce UUID come String in JSON
    let ruolo: String
    let nome: String?
    let cognome: String?
    let email: String?
    let telefono: String?
    let utente_id: String?
}

// Modello di appoggio locale per le viste SwiftUI
struct ReferenteUI: Identifiable {
    let id = UUID()
    var ruolo: String
    var nome: String
    var cognome: String
    var email: String
    var telefono: String
}

struct AlunnoDettaglio: Codable, Identifiable {
    let id: String
    let nome: String
    let cognome: String
    let email: String?
    let cellulare: String?
    let stato: String?
    let anno_scheda_firmata: String?
    let anno_liberatoria_firmata: String?
    let data_nascita: String?
    let indirizzo: String?
    let numero_civico: String?
    let cap: String?
    let paese: String?
    let provincia: String?
    let codice_fiscale: String?
    let luogo_nascita: String?
    let provincia_nascita: String?
    let numero_tessera: String?
    let is_socio: Bool?
    let alunni_referenti: [AlunnoReferente]? // <-- Aggiunto array referenti
}

struct AssociazioneDocente: Codable {
    let alunni: AlunnoDettaglio?
}


// MARK: - Modelli di Inserimento / Aggiornamento
struct RegistroInsertUpdate: Codable {
    let id: String?
    let docente_id: String?
    let docente_sostituito_id: String?
    let tipo_lezione_id: String?
    let alunno_id: String?
    let ora_inizio: String
    let durata_minuti: Int
    let note: String
    let stato_lezione: String
    let contabilizza_docente: Bool
    let anno_accademico: String
    let data_lezione: String
    let recurrence_group_id: String?
}

struct RegistroFutureUpdate: Codable {
    let docente_id: String?
    let docente_sostituito_id: String?
    let tipo_lezione_id: String?
    let alunno_id: String?
    let ora_inizio: String
    let durata_minuti: Int
    let note: String
    let contabilizza_docente: Bool
    let anno_accademico: String
}

struct StatoLezioneUpdate: Codable {
    let stato_lezione: String
}

struct NuovoAlunnoInsert: Codable {
    let nome: String
    let cognome: String
    let email: String?
    let cellulare: String?
    let stato: String
    let school_id: String?
    let indirizzo: String?
    let numero_civico: String?
    let cap: String?
    let paese: String?
    let provincia: String?
    let codice_fiscale: String?
    let data_nascita: String?
    let luogo_nascita: String?
    let provincia_nascita: String?
    let numero_tessera: String?
    let is_socio: Bool
}

struct AlunnoUpdate: Codable {
    let nome: String
    let cognome: String
    let email: String?
    let cellulare: String?
    let indirizzo: String?
    let numero_civico: String?
    let cap: String?
    let paese: String?
    let provincia: String?
    let codice_fiscale: String?
    let data_nascita: String?
    let luogo_nascita: String?
    let provincia_nascita: String?
    let numero_tessera: String?
    let is_socio: Bool
}

struct ReferenteInsertUpdate: Codable {
    let alunno_id: String
    let school_id: String?
    let ruolo: String
    let nome: String?
    let cognome: String?
    let email: String?
    let telefono: String?
    let utente_id: String?
}

struct AssociazioneInsert: Codable {
    let alunno_id: String
    let docente_id: String
}


// MARK: - Nuovi Modelli Dati per i Compensi
struct CompensoRecord: Codable {
    let docente_id: String?
    let data_lezione: String
    let ora_inizio: String
    let durata_minuti: Int?
    let importo_compenso: Double?
    let tipo_lezione_id: String?
    let stato_lezione: String
    let modalita: String?
    let tipo_lezione: String?
    let alunno_nome: String?
    let alunno_cognome: String?
}

struct DettaglioLezioneCompenso: Identifiable {
    let id = UUID()
    let dataLezione: String
    let alunno: String
    let tipoLezione: String
    let stato: String
    let importo: Double
    let durataMinuti: Int
    let isCollettivaDuplicato: Bool
}

struct MeseCompenso: Identifiable {
    let id = UUID()
    let numeroMese: Int
    let nomeMese: String
    var oreTotali: Double = 0.0
    var importoTotale: Double = 0.0
    var lezioni: [DettaglioLezioneCompenso] = []
}

// MARK: - Funzioni di Formattazione e Costanti Globali

func formatCurrency(_ amount: Double) -> String {
    let formatter = NumberFormatter()
    formatter.numberStyle = .currency
    formatter.locale = Locale(identifier: "it_IT")
    return formatter.string(from: NSNumber(value: amount)) ?? "€ 0,00"
}

func formatDecimalHours(_ decimalHours: Double) -> String {
    if decimalHours <= 0.0 { return "0h" }
    var h = Int(decimalHours)
    var m = Int(round((decimalHours - Double(h)) * 60))
    if m == 60 {
        h += 1
        m = 0
    }
    if m == 0 { return "\(h)h" }
    if h == 0 { return "\(m)m" }
    return "\(h)h \(String(format: "%02d", m))m"
}

let mesiStandardNomi: [Int: String] = [
    9: "Settembre", 10: "Ottobre", 11: "Novembre", 12: "Dicembre",
    1: "Gennaio", 2: "Febbraio", 3: "Marzo", 4: "Aprile",
    5: "Maggio", 6: "Giugno", 7: "Luglio", 8: "Agosto"
]
