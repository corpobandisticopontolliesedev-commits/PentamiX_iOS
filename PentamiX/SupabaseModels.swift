import Foundation

// MARK: - Modelli Base Originali
struct UtenteLoggato: Codable {
    let id_collegato: String?
    let school_id: String?
}

struct DocenteSchoolIdRef: Codable {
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

struct TipoLezioneNome: Codable {
    let tipo: String?
}

struct DocenteMinimo: Codable {
    let nome: String
    let cognome: String
}

struct AlunnoNomeCognome: Codable {
    let nome: String?
    let cognome: String?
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

struct AlunnoRef: Codable, Identifiable, Hashable {
    let id: String
    let nome: String
    let cognome: String
    let stato: String?

    init(id: String, nome: String, cognome: String, stato: String? = "Attivo") {
        self.id = id
        self.nome = nome
        self.cognome = cognome
        self.stato = stato
    }
}

struct DocenteRef: Codable, Identifiable, Hashable {
    let id: String
    let nome: String
    let cognome: String
    let stato: String?
    let strumento: String?

    init(id: String, nome: String, cognome: String, stato: String? = "Attivo", strumento: String? = nil) {
        self.id = id
        self.nome = nome
        self.cognome = cognome
        self.stato = stato
        self.strumento = strumento
    }
}

struct LezioneCompleta: Codable, Identifiable {
    let id: String?
    let data_lezione: String
    let data_competenza: String?
    let ora_inizio: String
    let durata_minuti: Int?
    let stato_lezione: String
    let alunno_id: String?
    let tipo_lezione_id: String?
    let docente_id: String?
    let school_id: String?
    let note: String?
    let importo_saldato: Double?
    let docente_sostituito_id: String?
    let recurrence_group_id: String?
    let contabilizza_docente: Bool?
    let richiesta_eliminazione: Bool?
    let motivo_eliminazione: String?
    let richiesta_eliminazione_at: String?
    let alunni: AlunnoRef?
    let tipi_lezioni: TipiLezioni?
    let docenti: DocenteRef?

    init(
        id: String?,
        data_lezione: String,
        data_competenza: String? = nil,
        ora_inizio: String,
        durata_minuti: Int?,
        stato_lezione: String,
        alunno_id: String?,
        tipo_lezione_id: String?,
        docente_id: String?,
        school_id: String? = nil,
        note: String?,
        importo_saldato: Double?,
        docente_sostituito_id: String?,
        recurrence_group_id: String?,
        contabilizza_docente: Bool?,
        richiesta_eliminazione: Bool? = false,
        motivo_eliminazione: String? = nil,
        richiesta_eliminazione_at: String? = nil,
        alunni: AlunnoRef?,
        tipi_lezioni: TipiLezioni?,
        docenti: DocenteRef?
    ) {
        self.id = id
        self.data_lezione = data_lezione
        self.data_competenza = data_competenza
        self.ora_inizio = ora_inizio
        self.durata_minuti = durata_minuti
        self.stato_lezione = stato_lezione
        self.alunno_id = alunno_id
        self.tipo_lezione_id = tipo_lezione_id
        self.docente_id = docente_id
        self.school_id = school_id
        self.note = note
        self.importo_saldato = importo_saldato
        self.docente_sostituito_id = docente_sostituito_id
        self.recurrence_group_id = recurrence_group_id
        self.contabilizza_docente = contabilizza_docente
        self.richiesta_eliminazione = richiesta_eliminazione
        self.motivo_eliminazione = motivo_eliminazione
        self.richiesta_eliminazione_at = richiesta_eliminazione_at
        self.alunni = alunni
        self.tipi_lezioni = tipi_lezioni
        self.docenti = docenti
    }
}

// MARK: - Modelli Supporto ModalEvento (Supplenza, Codocenza, Conflitti, Eliminazione)
struct LezionePropostaSupplenza: Codable {
    let id: String
    let ora_inizio: String
    let durata_minuti: Int?
    let tipo_lezione_id: String?
    let note: String?
    let stato_lezione: String
    let recurrence_group_id: String?
    let tipi_lezioni: TipoLezioneNome?
}

struct LezioneCollegaRecord: Codable {
    let id: String
    let ora_inizio: String
    let durata_minuti: Int?
    let tipo_lezione_id: String?
    let note: String?
    let alunni: AlunnoNomeCognome?
    let tipi_lezioni: TipoLezioneNome?
}

struct LezioneCollegaGruppo: Identifiable, Hashable {
    let id: String
    let ora_inizio: String
    let durata_minuti: Int?
    let tipo_lezione_id: String?
    let tipo_nome: String?
    let alunni: [String]
}

struct ConflittoLezioneRecord: Codable {
    let id: String
    let alunno_id: String?
    let docenti: DocenteMinimo?
}

struct ImportoSaldatoCheck: Codable {
    let id: String?
    let importo_saldato: Double?
}

struct RichiestaEliminazioneUpdate: Encodable {
    let richiesta_eliminazione: Bool
    let motivo_eliminazione: String?
    let richiesta_eliminazione_at: String?

    enum CodingKeys: String, CodingKey {
        case richiesta_eliminazione, motivo_eliminazione, richiesta_eliminazione_at
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(richiesta_eliminazione, forKey: .richiesta_eliminazione)
        if let motivo = motivo_eliminazione {
            try container.encode(motivo, forKey: .motivo_eliminazione)
        } else {
            try container.encodeNil(forKey: .motivo_eliminazione)
        }
        if let at = richiesta_eliminazione_at {
            try container.encode(at, forKey: .richiesta_eliminazione_at)
        } else {
            try container.encodeNil(forKey: .richiesta_eliminazione_at)
        }
    }
}

// MARK: - Modelli Referenti & Alunno
struct AlunnoReferente: Codable, Identifiable {
    let id: String?
    let ruolo: String
    let nome: String?
    let cognome: String?
    let email: String?
    let telefono: String?
    let utente_id: String?
}

struct ReferenteUI: Identifiable {
    let id = UUID()
    var ruolo: String
    var nome: String
    var cognome: String
    var email: String
    var telefono: String
    var utente_id: String?

    init(ruolo: String, nome: String = "", cognome: String = "", email: String = "", telefono: String = "", utente_id: String? = nil) {
        self.ruolo = ruolo
        self.nome = nome
        self.cognome = cognome
        self.email = email
        self.telefono = telefono
        self.utente_id = utente_id
    }
}

struct AssociazioneDocenteReadOnly: Codable, Identifiable {
    let docente_id: String
    let docenti: DocenteRef?
    var id: String { docente_id }
}

struct AlunnoDettaglio: Codable, Identifiable {
    let id: String
    let nome: String
    let cognome: String
    let email: String?
    let cellulare: String?
    let stato: String?
    let school_id: String?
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
    let alunni_referenti: [AlunnoReferente]?
    let associazioni: [AssociazioneDocenteReadOnly]?
}

struct AssociazioneDocente: Codable {
    let alunni: AlunnoDettaglio?
}

struct UtenteEsistenteCheck: Codable {
    let id: String
    let nome_esteso: String?
    let ruolo: String?
    let link_alunno_id: String?
}

struct UtenteLinkAlunnoUpdate: Encodable {
    let link_alunno_id: String
}

struct SyncAlunnoAuthParams: Encodable {
    let p_alunno_id: String
    let p_nuova_email: String?
    let p_nuova_password: String?
    let p_nuovo_stato: String
    let p_nome_esteso: String

    enum CodingKeys: String, CodingKey {
        case p_alunno_id, p_nuova_email, p_nuova_password, p_nuovo_stato, p_nome_esteso
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(p_alunno_id, forKey: .p_alunno_id)
        if let v = p_nuova_email { try c.encode(v, forKey: .p_nuova_email) } else { try c.encodeNil(forKey: .p_nuova_email) }
        if let v = p_nuova_password { try c.encode(v, forKey: .p_nuova_password) } else { try c.encodeNil(forKey: .p_nuova_password) }
        try c.encode(p_nuovo_stato, forKey: .p_nuovo_stato)
        try c.encode(p_nome_esteso, forKey: .p_nome_esteso)
    }
}

// MARK: - Modelli di Inserimento / Aggiornamento (con null espliciti, mai su school_id)
struct RegistroInsertUpdate: Encodable {
    let id: String?
    let school_id: String?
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
    let data_competenza: String?
    let recurrence_group_id: String?

    init(
        id: String?,
        school_id: String? = nil,
        docente_id: String?,
        docente_sostituito_id: String?,
        tipo_lezione_id: String?,
        alunno_id: String?,
        ora_inizio: String,
        durata_minuti: Int,
        note: String,
        stato_lezione: String,
        contabilizza_docente: Bool,
        anno_accademico: String,
        data_lezione: String,
        data_competenza: String? = nil,
        recurrence_group_id: String?
    ) {
        self.id = id
        self.school_id = cleanSchoolId(school_id)
        self.docente_id = docente_id
        self.docente_sostituito_id = docente_sostituito_id
        self.tipo_lezione_id = tipo_lezione_id
        self.alunno_id = alunno_id
        self.ora_inizio = ora_inizio
        self.durata_minuti = durata_minuti
        self.note = note
        self.stato_lezione = stato_lezione
        self.contabilizza_docente = contabilizza_docente
        self.anno_accademico = anno_accademico
        self.data_lezione = data_lezione
        self.data_competenza = data_competenza
        self.recurrence_group_id = recurrence_group_id
    }

    enum CodingKeys: String, CodingKey {
        case id, school_id, docente_id, docente_sostituito_id, tipo_lezione_id, alunno_id,
             ora_inizio, durata_minuti, note, stato_lezione, contabilizza_docente,
             anno_accademico, data_lezione, data_competenza, recurrence_group_id
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        if let v = id { try c.encode(v, forKey: .id) }
        // Mai codificare null su school_id: in UPDATE preserva il valore esistente, in INSERT evita orfani espliciti
        if let v = cleanSchoolId(school_id) { try c.encode(v, forKey: .school_id) }
        if let v = docente_id { try c.encode(v, forKey: .docente_id) } else { try c.encodeNil(forKey: .docente_id) }
        if let v = docente_sostituito_id { try c.encode(v, forKey: .docente_sostituito_id) } else { try c.encodeNil(forKey: .docente_sostituito_id) }
        if let v = tipo_lezione_id { try c.encode(v, forKey: .tipo_lezione_id) } else { try c.encodeNil(forKey: .tipo_lezione_id) }
        if let v = alunno_id { try c.encode(v, forKey: .alunno_id) } else { try c.encodeNil(forKey: .alunno_id) }
        try c.encode(ora_inizio, forKey: .ora_inizio)
        try c.encode(durata_minuti, forKey: .durata_minuti)
        try c.encode(note, forKey: .note)
        try c.encode(stato_lezione, forKey: .stato_lezione)
        try c.encode(contabilizza_docente, forKey: .contabilizza_docente)
        try c.encode(anno_accademico, forKey: .anno_accademico)
        try c.encode(data_lezione, forKey: .data_lezione)
        if let v = data_competenza { try c.encode(v, forKey: .data_competenza) } else { try c.encodeNil(forKey: .data_competenza) }
        if let v = recurrence_group_id { try c.encode(v, forKey: .recurrence_group_id) } else { try c.encodeNil(forKey: .recurrence_group_id) }
    }
}

struct RegistroFutureUpdate: Encodable {
    let school_id: String?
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
    let data_competenza: String?

    enum CodingKeys: String, CodingKey {
        case school_id, docente_id, docente_sostituito_id, tipo_lezione_id, alunno_id,
             ora_inizio, durata_minuti, note, stato_lezione, contabilizza_docente,
             anno_accademico, data_competenza
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        if let v = cleanSchoolId(school_id) { try c.encode(v, forKey: .school_id) }
        if let v = docente_id { try c.encode(v, forKey: .docente_id) } else { try c.encodeNil(forKey: .docente_id) }
        if let v = docente_sostituito_id { try c.encode(v, forKey: .docente_sostituito_id) } else { try c.encodeNil(forKey: .docente_sostituito_id) }
        if let v = tipo_lezione_id { try c.encode(v, forKey: .tipo_lezione_id) } else { try c.encodeNil(forKey: .tipo_lezione_id) }
        if let v = alunno_id { try c.encode(v, forKey: .alunno_id) } else { try c.encodeNil(forKey: .alunno_id) }
        try c.encode(ora_inizio, forKey: .ora_inizio)
        try c.encode(durata_minuti, forKey: .durata_minuti)
        try c.encode(note, forKey: .note)
        try c.encode(stato_lezione, forKey: .stato_lezione)
        try c.encode(contabilizza_docente, forKey: .contabilizza_docente)
        try c.encode(anno_accademico, forKey: .anno_accademico)
        if let v = data_competenza { try c.encode(v, forKey: .data_competenza) } else { try c.encodeNil(forKey: .data_competenza) }
    }
}

struct StatoLezioneUpdate: Codable {
    let stato_lezione: String
}

struct NuovoAlunnoInsert: Encodable {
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

    init(
        nome: String,
        cognome: String,
        email: String?,
        cellulare: String?,
        stato: String = "Attivo",
        school_id: String?,
        indirizzo: String?,
        numero_civico: String?,
        cap: String?,
        paese: String?,
        provincia: String?,
        codice_fiscale: String?,
        data_nascita: String?,
        luogo_nascita: String?,
        provincia_nascita: String?,
        numero_tessera: String? = nil,
        is_socio: Bool = false
    ) {
        self.nome = nome
        self.cognome = cognome
        self.email = email
        self.cellulare = cellulare
        self.stato = stato
        self.school_id = cleanSchoolId(school_id)
        self.indirizzo = indirizzo
        self.numero_civico = numero_civico
        self.cap = cap
        self.paese = paese
        self.provincia = provincia
        self.codice_fiscale = codice_fiscale
        self.data_nascita = data_nascita
        self.luogo_nascita = luogo_nascita
        self.provincia_nascita = provincia_nascita
        self.numero_tessera = numero_tessera
        self.is_socio = is_socio
    }
}

struct AlunnoUpdate: Encodable {
    let nome: String
    let cognome: String
    let email: String?
    let cellulare: String?
    let stato: String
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
    let is_socio: Bool?

    init(
        nome: String,
        cognome: String,
        email: String?,
        cellulare: String?,
        stato: String = "Attivo",
        indirizzo: String?,
        numero_civico: String?,
        cap: String?,
        paese: String?,
        provincia: String?,
        codice_fiscale: String?,
        data_nascita: String?,
        luogo_nascita: String?,
        provincia_nascita: String?,
        numero_tessera: String? = nil,
        is_socio: Bool? = nil
    ) {
        self.nome = nome
        self.cognome = cognome
        self.email = email
        self.cellulare = cellulare
        self.stato = stato
        self.indirizzo = indirizzo
        self.numero_civico = numero_civico
        self.cap = cap
        self.paese = paese
        self.provincia = provincia
        self.codice_fiscale = codice_fiscale
        self.data_nascita = data_nascita
        self.luogo_nascita = luogo_nascita
        self.provincia_nascita = provincia_nascita
        self.numero_tessera = numero_tessera
        self.is_socio = is_socio
    }

    enum CodingKeys: String, CodingKey {
        case nome, cognome, email, cellulare, stato, indirizzo, numero_civico, cap, paese,
             provincia, codice_fiscale, data_nascita, luogo_nascita, provincia_nascita,
             numero_tessera, is_socio
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(nome, forKey: .nome)
        try c.encode(cognome, forKey: .cognome)
        if let v = email { try c.encode(v, forKey: .email) } else { try c.encodeNil(forKey: .email) }
        if let v = cellulare { try c.encode(v, forKey: .cellulare) } else { try c.encodeNil(forKey: .cellulare) }
        try c.encode(stato, forKey: .stato)
        if let v = indirizzo { try c.encode(v, forKey: .indirizzo) } else { try c.encodeNil(forKey: .indirizzo) }
        if let v = numero_civico { try c.encode(v, forKey: .numero_civico) } else { try c.encodeNil(forKey: .numero_civico) }
        if let v = cap { try c.encode(v, forKey: .cap) } else { try c.encodeNil(forKey: .cap) }
        if let v = paese { try c.encode(v, forKey: .paese) } else { try c.encodeNil(forKey: .paese) }
        if let v = provincia { try c.encode(v, forKey: .provincia) } else { try c.encodeNil(forKey: .provincia) }
        if let v = codice_fiscale { try c.encode(v, forKey: .codice_fiscale) } else { try c.encodeNil(forKey: .codice_fiscale) }
        if let v = data_nascita { try c.encode(v, forKey: .data_nascita) } else { try c.encodeNil(forKey: .data_nascita) }
        if let v = luogo_nascita { try c.encode(v, forKey: .luogo_nascita) } else { try c.encodeNil(forKey: .luogo_nascita) }
        if let v = provincia_nascita { try c.encode(v, forKey: .provincia_nascita) } else { try c.encodeNil(forKey: .provincia_nascita) }
        // numero_tessera e is_socio vengono codificati solo se esplicitamente valorizzati (il Docente non li modifica)
        if let v = numero_tessera { try c.encode(v, forKey: .numero_tessera) }
        if let v = is_socio { try c.encode(v, forKey: .is_socio) }
    }
}

struct ReferenteInsertUpdate: Encodable {
    let alunno_id: String
    let school_id: String?
    let ruolo: String
    let nome: String?
    let cognome: String?
    let email: String?
    let telefono: String?
    let utente_id: String?

    enum CodingKeys: String, CodingKey {
        case alunno_id, school_id, ruolo, nome, cognome, email, telefono, utente_id
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(alunno_id, forKey: .alunno_id)
        if let v = cleanSchoolId(school_id) { try c.encode(v, forKey: .school_id) }
        try c.encode(ruolo, forKey: .ruolo)
        if let v = nome { try c.encode(v, forKey: .nome) } else { try c.encodeNil(forKey: .nome) }
        if let v = cognome { try c.encode(v, forKey: .cognome) } else { try c.encodeNil(forKey: .cognome) }
        if let v = email { try c.encode(v, forKey: .email) } else { try c.encodeNil(forKey: .email) }
        if let v = telefono { try c.encode(v, forKey: .telefono) } else { try c.encodeNil(forKey: .telefono) }
        if let v = utente_id { try c.encode(v, forKey: .utente_id) } else { try c.encodeNil(forKey: .utente_id) }
    }
}

struct AssociazioneInsert: Codable {
    let alunno_id: String
    let docente_id: String
    let school_id: String?

    init(alunno_id: String, docente_id: String, school_id: String? = nil) {
        self.alunno_id = alunno_id
        self.docente_id = docente_id
        self.school_id = cleanSchoolId(school_id)
    }
}

// MARK: - Modelli Dati per i Compensi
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

func cleanSchoolId(_ value: String?) -> String? {
    guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
        return nil
    }
    return trimmed
}

func getCurrentAcademicYear() -> String {
    let cal = Calendar.current
    let now = Date()
    let year = cal.component(.year, from: now)
    let month = cal.component(.month, from: now)
    let startYear = month >= 9 ? year : (year - 1)
    return "\(startYear)/\(startYear + 1)"
}

func isUnder14(dataNascita: String?, referenceDateStr: String?) -> Bool {
    guard let nascita = dataNascita, !nascita.isEmpty else { return false }
    let df = DateFormatter()
    df.locale = Locale(identifier: "en_US_POSIX")
    df.dateFormat = "yyyy-MM-dd"
    guard let birthDate = df.date(from: String(nascita.prefix(10))) else { return false }

    let refDate: Date
    if let refStr = referenceDateStr, let parsed = df.date(from: String(refStr.prefix(10))) {
        refDate = parsed
    } else {
        let startYear = getCurrentAcademicYear().split(separator: "/").first.map(String.init) ?? "\(Calendar.current.component(.year, from: Date()))"
        refDate = df.date(from: "\(startYear)-09-01") ?? Date()
    }

    let cal = Calendar.current
    let bComps = cal.dateComponents([.year, .month, .day], from: birthDate)
    let rComps = cal.dateComponents([.year, .month, .day], from: refDate)
    guard let bY = bComps.year, let bM = bComps.month, let bD = bComps.day,
          let rY = rComps.year, let rM = rComps.month, let rD = rComps.day else { return false }

    var age = rY - bY
    if rM < bM || (rM == bM && rD < bD) {
        age -= 1
    }
    return age < 14
}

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
