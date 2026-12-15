import SwiftUI
import Supabase

// MARK: - Rubrica View (Allineata a AlunniList.jsx lato Docente)
struct RubricaDocenteView: View {
    let docenteId: String
    let schoolId: String?
    var onAlunnoAggiunto: (AlunnoDettaglio) -> Void
    
    @State private var alunni: [AlunnoDettaglio] = []
    @State private var searchQuery = ""
    @State private var filterStato = "Attivo"
    @State private var loading = true
    
    @State private var selectedAlunno: AlunnoDettaglio? = nil
    @State private var showNewAlunno = false
    
    @State private var annoAccademicoCorrente = getCurrentAcademicYear()
    @State private var annoDataInizio: String? = nil
    
    // Prompt pulizia lezioni pianificate al passaggio Attivo -> Inattivo/Sospeso
    @State private var alunnoPerPuliziaPianificazione: AlunnoDettaglio? = nil
    @State private var feedbackTitle = ""
    @State private var feedbackMessage: String? = nil
    
    private let statiFiltro: [(val: String, label: String)] = [
        ("Attivo", "Attivi"),
        ("", "Tutti"),
        ("Sospeso", "Sospesi"),
        ("Inattivo", "Inattivi"),
        ("Incompleto", "⚠️ Da perfezionare")
    ]
    
    var filteredAlunni: [AlunnoDettaglio] {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return alunni.filter { a in
            let refString = (a.alunni_referenti ?? [])
                .map { "\($0.nome ?? "") \($0.cognome ?? "") \($0.email ?? "") \($0.telefono ?? "")" }
                .joined(separator: " ")
            let fullSearch = "\(a.nome) \(a.cognome) \(a.email ?? "") \(a.codice_fiscale ?? "") \(refString)".lowercased()
            let matchSearch = q.isEmpty || fullSearch.contains(q)
            
            let matchStato: Bool
            if filterStato == "Incompleto" {
                matchStato = (a.codice_fiscale ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            } else if !filterStato.isEmpty {
                matchStato = (a.stato ?? "Attivo") == filterStato
            } else {
                matchStato = true
            }
            
            return matchSearch && matchStato
        }
    }
    
    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                VStack(spacing: 10) {
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(Theme.accademiaMuted)
                        
                        TextField("Cerca alunno, genitore/tutore, CF...", text: $searchQuery)
                            .foregroundColor(Theme.accademiaText)
                            .autocapitalization(.none)
                        
                        if !searchQuery.isEmpty {
                            Button(action: { searchQuery = "" }) {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(Theme.accademiaMuted)
                            }
                        }
                        
                        Text("\(filteredAlunni.count)")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(Theme.accademiaMuted)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Theme.accademiaCard)
                            .cornerRadius(10)
                    }
                    .padding(12)
                    .background(Theme.accademiaInput)
                    .cornerRadius(12)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.accademiaCard, lineWidth: 1))
                    
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(statiFiltro, id: \.val) { item in
                                let isSel = filterStato == item.val
                                Button(action: { filterStato = item.val }) {
                                    Text(item.label)
                                        .font(.system(size: 12, weight: isSel ? .bold : .medium))
                                        .foregroundColor(isSel ? .white : Theme.accademiaMuted)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .background(isSel ? Theme.accademiaRed : Theme.accademiaInput)
                                        .cornerRadius(16)
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 12)
                
                rubricaListContent
            }
            
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Button(action: { showNewAlunno = true }) {
                        Image(systemName: "plus")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundColor(Theme.accademiaText)
                            .frame(width: 56, height: 56)
                            .background(Theme.accademiaRed)
                            .clipShape(Circle())
                            .shadow(radius: 4)
                    }.padding()
                }
            }
        }
        .task { await fetchAlunni() }
        .sheet(item: $selectedAlunno) { alunno in
            ModalAlunnoDocenteView(
                alunnoIniziale: alunno,
                schoolId: schoolId,
                docenteId: docenteId,
                annoCorrente: annoAccademicoCorrente,
                annoDataInizio: annoDataInizio,
                onDismiss: { selectedAlunno = nil },
                onSaved: { savedAlunno, originalAlunno in
                    selectedAlunno = nil
                    onAlunnoAggiunto(savedAlunno)
                    Task { await fetchAlunni() }
                    checkPianificazioneAfterSave(saved: savedAlunno, original: originalAlunno)
                },
                onDeleted: {
                    selectedAlunno = nil
                    Task { await fetchAlunni() }
                }
            )
        }
        .sheet(isPresented: $showNewAlunno) {
            ModalAlunnoDocenteView(
                alunnoIniziale: nil,
                schoolId: schoolId,
                docenteId: docenteId,
                annoCorrente: annoAccademicoCorrente,
                annoDataInizio: annoDataInizio,
                onDismiss: { showNewAlunno = false },
                onSaved: { savedAlunno, originalAlunno in
                    showNewAlunno = false
                    onAlunnoAggiunto(savedAlunno)
                    Task { await fetchAlunni() }
                    checkPianificazioneAfterSave(saved: savedAlunno, original: originalAlunno)
                },
                onDeleted: {
                    showNewAlunno = false
                    Task { await fetchAlunni() }
                }
            )
        }
        .alert("Elimina Pianificazione Settimanale", isPresented: Binding(
            get: { alunnoPerPuliziaPianificazione != nil },
            set: { if !$0 { alunnoPerPuliziaPianificazione = nil } }
        )) {
            Button("No, mantienila", role: .cancel) {
                if let a = alunnoPerPuliziaPianificazione {
                    feedbackTitle = "Operazione Annullata"
                    feedbackMessage = "Alunno \((a.stato ?? "inattivo").lowercased()), ma la pianificazione settimanale è stata mantenuta."
                }
                alunnoPerPuliziaPianificazione = nil
            }
            Button("Sì, elimina pianificazione", role: .destructive) {
                if let a = alunnoPerPuliziaPianificazione {
                    alunnoPerPuliziaPianificazione = nil
                    Task { await eliminaLezioniPianificate(per: a) }
                }
            }
        } message: {
            if let a = alunnoPerPuliziaPianificazione {
                Text("L'alunno \(a.nome) \(a.cognome) è stato reso \((a.stato ?? "inattivo").lowercased()). Vuoi eliminare le sue lezioni ricorrenti da tutti i calendari settimanali dei docenti?")
            }
        }
        .alert(feedbackTitle, isPresented: Binding(
            get: { feedbackMessage != nil },
            set: { if !$0 { feedbackMessage = nil } }
        )) {
            Button("OK") { feedbackMessage = nil }
        } message: {
            Text(feedbackMessage ?? "")
        }
    }
    
    @ViewBuilder
    private var rubricaListContent: some View {
        if loading {
            Spacer(); ProgressView().progressViewStyle(CircularProgressViewStyle(tint: Theme.accademiaRed)); Spacer()
        } else if filteredAlunni.isEmpty {
            Spacer(); Text("Nessun alunno trovato con i filtri attuali.").foregroundColor(Theme.accademiaMuted); Spacer()
        } else {
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(filteredAlunni) { a in
                        rubricaRow(for: a)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 80)
            }
        }
    }
    
    private func rubricaRow(for a: AlunnoDettaglio) -> some View {
        let u14 = isUnder14(dataNascita: a.data_nascita, referenceDateStr: annoDataInizio)
        let schedaOk = a.anno_scheda_firmata == annoAccademicoCorrente
        let libOk = a.anno_liberatoria_firmata == annoAccademicoCorrente
        let isIncompleto = (a.codice_fiscale ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let statoVal = a.stato ?? "Attivo"
        let statoColor: Color = statoVal == "Attivo"
            ? Color(hex: 0x10B981)
            : (statoVal == "Sospeso" ? Color(hex: 0xF59E0B) : Color.gray)
        
        let fullAddress: String = {
            guard let ind = a.indirizzo, !ind.isEmpty else { return "" }
            let civ = (a.numero_civico ?? "").isEmpty ? "" : " \(a.numero_civico!)"
            let cap = (a.cap ?? "").isEmpty ? "" : "\(a.cap!) "
            let paese = a.paese ?? ""
            let prov = (a.provincia ?? "").isEmpty ? "" : " (\(a.provincia!))"
            return "\(ind)\(civ), \(cap)\(paese)\(prov)".trimmingCharacters(in: .whitespaces)
        }()
        
        return Button(action: { selectedAlunno = a }) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .center) {
                    HStack(spacing: 6) {
                        Text("\(a.cognome) \(a.nome)")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(Theme.accademiaText)
                            .lineLimit(1)
                        if a.is_socio == true {
                            Circle().fill(Color.blue).frame(width: 8, height: 8)
                        }
                    }
                    Spacer()
                    Text(statoVal)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(statoColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(statoColor.opacity(0.2))
                        .cornerRadius(16)
                }
                
                if isIncompleto {
                    HStack(spacing: 4) {
                        Image(systemName: "exclamationmark.circle.fill").font(.system(size: 10))
                        Text("DA PERFEZIONARE (SENZA CF)")
                            .font(.system(size: 9, weight: .bold))
                    }
                    .foregroundColor(Color(hex: 0xF59E0B))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color(hex: 0x78350F).opacity(0.35))
                    .cornerRadius(6)
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color(hex: 0xD97706).opacity(0.5), lineWidth: 1))
                }
                
                if !fullAddress.isEmpty {
                    HStack(spacing: 4) {
                        Image(systemName: "mappin.and.ellipse").font(.system(size: 10))
                        Text(fullAddress).lineLimit(1)
                    }
                    .font(.system(size: 11))
                    .foregroundColor(Theme.accademiaMuted)
                }
                
                HStack(spacing: 16) {
                    if let cell = a.cellulare, !cell.isEmpty {
                        HStack(spacing: 4) {
                            Image(systemName: "phone.fill")
                            Text(cell).lineLimit(1)
                        }
                        .font(.system(size: 12))
                        .foregroundColor(Theme.accademiaMuted)
                    }
                    if let email = a.email, !email.isEmpty {
                        HStack(spacing: 4) {
                            Image(systemName: "envelope.fill")
                            Text(email).lineLimit(1)
                        }
                        .font(.system(size: 12))
                        .foregroundColor(Color(hex: 0x60A5FA))
                    }
                }
                
                HStack {
                    Spacer()
                    HStack(spacing: 4) {
                        Image(systemName: schedaOk ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                            .foregroundColor(schedaOk ? Color(hex: 0x10B981) : Theme.accademiaRed)
                            .font(.system(size: 12))
                        Text("Iscriz.")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(Theme.accademiaMuted)
                    }
                    if u14 {
                        HStack(spacing: 4) {
                            Image(systemName: libOk ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                .foregroundColor(libOk ? Color(hex: 0x10B981) : Color(hex: 0xF59E0B))
                                .font(.system(size: 12))
                            Text("Lib. U14")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(Theme.accademiaMuted)
                        }
                        .padding(.leading, 12)
                    }
                }
            }
            .padding(16)
            .background(Theme.accademiaInput)
            .cornerRadius(12)
        }.buttonStyle(PlainButtonStyle())
    }
    
    func checkPianificazioneAfterSave(saved: AlunnoDettaglio, original: AlunnoDettaglio?) {
        let origStato = original?.stato ?? "Attivo"
        let newStato = saved.stato ?? "Attivo"
        if original != nil && origStato == "Attivo" && (newStato == "Inattivo" || newStato == "Sospeso") {
            alunnoPerPuliziaPianificazione = saved
        }
    }
    
    func eliminaLezioniPianificate(per alunno: AlunnoDettaglio) async {
        do {
            try await supabase.from("registro")
                .delete()
                .eq("alunno_id", value: alunno.id)
                .eq("stato_lezione", value: "Pianificata")
                .execute()
            feedbackTitle = "Completato"
            feedbackMessage = "Alunno \((alunno.stato ?? "inattivo").lowercased()) e pianificazione eliminata con successo."
        } catch {
            feedbackTitle = "Errore Eliminazione"
            feedbackMessage = error.localizedDescription
        }
    }
    
    func fetchAlunni() async {
        loading = true
        do {
            var aaQuery = supabase.from("anni_accademici").select().eq("is_current", value: true)
            if let sid = cleanSchoolId(schoolId) { aaQuery = aaQuery.eq("school_id", value: sid) }
            let aaList: [AnnoAccademico] = try await aaQuery.execute().value
            if let currentAA = aaList.first {
                annoAccademicoCorrente = currentAA.anno
                annoDataInizio = currentAA.data_inizio
            } else {
                annoAccademicoCorrente = getCurrentAcademicYear()
                let startY = annoAccademicoCorrente.split(separator: "/").first.map(String.init) ?? "\(Calendar.current.component(.year, from: Date()))"
                annoDataInizio = "\(startY)-09-01"
            }
            
            let result: [AssociazioneDocente] = try await supabase.from("associazioni")
                .select("alunni(*, alunni_referenti(*), associazioni(docente_id, docenti(id, nome, cognome, strumento, stato)))")
                .eq("docente_id", value: docenteId)
                .execute()
                .value
            
            self.alunni = result.compactMap { $0.alunni }.sorted {
                let cmp = $0.cognome.localizedCaseInsensitiveCompare($1.cognome)
                return cmp == .orderedSame
                    ? $0.nome.localizedCaseInsensitiveCompare($1.nome) == .orderedAscending
                    : cmp == .orderedAscending
            }
        } catch {
            print("Errore fetch alunni: \(error)")
        }
        loading = false
    }
}

// MARK: - Modale Unificato Gestione Alunno (Allineato a ModalAlunno.jsx lato Docente)
struct ModalAlunnoDocenteView: View {
    let alunnoIniziale: AlunnoDettaglio?
    let schoolId: String?
    let docenteId: String
    let annoCorrente: String
    let annoDataInizio: String?
    var onDismiss: () -> Void
    var onSaved: (AlunnoDettaglio, AlunnoDettaglio?) -> Void
    var onDeleted: () -> Void
    
    // Tab in creazione: "search" vs "form"
    @State private var activeTab: String
    @State private var isEditing: Bool
    @State private var resolvedSchoolId: String?
    
    // Ricerca esistente
    @State private var searchQuery = ""
    @State private var searchResults: [AlunnoDettaglio] = []
    @State private var searching = false
    @State private var searchError: String? = nil
    
    // Dati alunno corrente (può essere valorizzato da alunnoIniziale o da Cerca Esistente)
    @State private var loadedOriginalAlunno: AlunnoDettaglio? = nil
    @State private var alunnoId: String? = nil
    @State private var nome = ""
    @State private var cognome = ""
    @State private var stato = "Attivo"
    @State private var email = ""
    @State private var cellulare = ""
    @State private var indirizzo = ""
    @State private var nCivico = ""
    @State private var citta = ""
    @State private var cap = ""
    @State private var prov = ""
    @State private var codiceFiscale = ""
    @State private var hasDataNascita = false
    @State private var dataNascita = Date()
    @State private var luogoNascita = ""
    @State private var provNascita = ""
    @State private var docentiAssociati: [DocenteRef] = []
    
    // Referenti (4 tab, preservando utente_id!)
    @State private var referenti: [ReferenteUI] = [
        ReferenteUI(ruolo: "Genitore 1"),
        ReferenteUI(ruolo: "Genitore 2"),
        ReferenteUI(ruolo: "Tutore 1"),
        ReferenteUI(ruolo: "Tutore 2")
    ]
    @State private var activeRefIndex = 0
    
    // Stati salvataggio / dialoghi
    @State private var saving = false
    @State private var errorTitle = "Attenzione"
    @State private var errorMsg: String? = nil
    @State private var existingUserToLink: UtenteEsistenteCheck? = nil
    @State private var showDeleteConfirm = false
    
    private let ruoliReferenti = ["Genitore 1", "Genitore 2", "Tutore 1", "Tutore 2"]
    private let dfQuery: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "yyyy-MM-dd"
        return df
    }()
    private let dfDisplay: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "it_IT")
        df.dateFormat = "dd/MM/yyyy"
        return df
    }()
    
    private var isEditMode: Bool { alunnoId != nil }
    
    init(
        alunnoIniziale: AlunnoDettaglio?,
        schoolId: String?,
        docenteId: String,
        annoCorrente: String,
        annoDataInizio: String?,
        onDismiss: @escaping () -> Void,
        onSaved: @escaping (AlunnoDettaglio, AlunnoDettaglio?) -> Void,
        onDeleted: @escaping () -> Void
    ) {
        self.alunnoIniziale = alunnoIniziale
        self.schoolId = schoolId
        self.docenteId = docenteId
        self.annoCorrente = annoCorrente
        self.annoDataInizio = annoDataInizio
        self.onDismiss = onDismiss
        self.onSaved = onSaved
        self.onDeleted = onDeleted
        
        _activeTab = State(initialValue: alunnoIniziale != nil ? "form" : "search")
        _isEditing = State(initialValue: alunnoIniziale == nil)
        _resolvedSchoolId = State(initialValue: cleanSchoolId(alunnoIniziale?.school_id) ?? cleanSchoolId(schoolId))
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                Theme.accademiaDark.ignoresSafeArea()
                
                VStack(spacing: 0) {
                    if alunnoIniziale == nil {
                        Picker("Modalità", selection: $activeTab) {
                            Text("Cerca Esistente").tag("search")
                            Text("Crea Nuovo").tag("form")
                        }
                        .pickerStyle(SegmentedPickerStyle())
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Theme.accademiaCard)
                    }
                    
                    if activeTab == "search" {
                        cercaEsistenteContent
                    } else {
                        formAlunnoContent
                    }
                }
            }
            .navigationTitle(navigationTitleText)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(isEditing ? "Annulla" : "Chiudi") { onDismiss() }
                        .foregroundColor(Theme.accademiaMuted)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    if activeTab == "form" {
                        if isEditing {
                            Button(saving ? "Salvataggio..." : "Salva") {
                                Task { await handlePreSubmit() }
                            }
                            .bold()
                            .foregroundColor(Theme.accademiaRed)
                            .disabled(saving || nome.trimmingCharacters(in: .whitespaces).isEmpty || cognome.trimmingCharacters(in: .whitespaces).isEmpty)
                        } else {
                            HStack(spacing: 14) {
                                Button(action: handleDeleteAttempt) {
                                    Image(systemName: "trash")
                                        .foregroundColor(Color(hex: 0xF87171))
                                }
                                Button(action: { isEditing = true }) {
                                    Image(systemName: "pencil")
                                        .foregroundColor(Theme.accademiaText)
                                }
                            }
                        }
                    }
                }
            }
            .alert(errorTitle, isPresented: Binding(
                get: { errorMsg != nil },
                set: { if !$0 { errorMsg = nil } }
            )) {
                Button("OK") { errorMsg = nil }
            } message: {
                Text(errorMsg ?? "")
            }
            .alert("Trovato Account Esistente", isPresented: Binding(
                get: { existingUserToLink != nil },
                set: { if !$0 { existingUserToLink = nil } }
            )) {
                Button("Annulla e Cambia Email", role: .cancel) {
                    existingUserToLink = nil
                }
                Button("Associa e Salva") {
                    let uid = existingUserToLink?.id
                    existingUserToLink = nil
                    Task { await eseguiSalvataggio(targetUserIdToLink: uid) }
                }
            } message: {
                if let u = existingUserToLink {
                    Text("L'indirizzo email \(email) appartiene già all'utente \(u.nome_esteso ?? "esistente") (Ruolo: \(u.ruolo ?? "N/D")).\n\nVuoi collegare questa scheda Allievo al suo account di accesso esistente?")
                }
            }
            .alert("Elimina Alunno", isPresented: $showDeleteConfirm) {
                Button("Annulla", role: .cancel) {}
                Button("Elimina", role: .destructive) {
                    Task { await eseguiEliminazione() }
                }
            } message: {
                Text("Sei sicuro di voler eliminare l'alunno \(nome) \(cognome)?")
            }
        }
        .preferredColorScheme(.dark)
        .tint(Theme.accademiaRed)
        .onAppear {
            if let initial = alunnoIniziale, loadedOriginalAlunno == nil {
                populateForm(from: initial)
            }
        }
        .task(id: searchQuery) {
            await performSearchDebounced()
        }
    }
    
    private var navigationTitleText: String {
        if activeTab == "search" { return "Gestione Alunno" }
        if !isEditMode { return "Nuovo Alunno" }
        return isEditing ? "Modifica Alunno" : "Dettaglio Alunno"
    }
    
    // MARK: - Risoluzione Blindata school_id (con fallback da docenti)
    func resolveSchoolIdIfNeeded() async -> String? {
        if let existing = cleanSchoolId(loadedOriginalAlunno?.school_id)
            ?? cleanSchoolId(resolvedSchoolId)
            ?? cleanSchoolId(schoolId) {
            if resolvedSchoolId == nil { resolvedSchoolId = existing }
            return existing
        }
        guard !docenteId.isEmpty else { return nil }
        do {
            let rows: [DocenteSchoolIdRef] = try await supabase.from("docenti")
                .select("school_id")
                .eq("id", value: docenteId)
                .execute()
                .value
            if let sid = cleanSchoolId(rows.first?.school_id) {
                resolvedSchoolId = sid
                return sid
            }
        } catch {
            print("Errore fallback school_id docente in Rubrica: \(error)")
        }
        return nil
    }
    
    // MARK: - Tab Cerca Esistente
    private var cercaEsistenteContent: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: "magnifyingglass").foregroundColor(Theme.accademiaMuted)
                TextField("Inizia a digitare Nome o Cognome...", text: $searchQuery)
                    .foregroundColor(Theme.accademiaText)
                    .autocapitalization(.none)
                if searching {
                    ProgressView().scaleEffect(0.8)
                }
            }
            .padding(12)
            .background(Theme.accademiaInput)
            .cornerRadius(12)
            .padding(.horizontal, 16)
            .padding(.top, 16)
            
            if let sErr = searchError {
                Text(sErr)
                    .font(.system(size: 12))
                    .foregroundColor(Color(hex: 0xF87171))
                    .padding(.horizontal, 16)
            }
            
            if searchQuery.trimmingCharacters(in: .whitespaces).count < 2 {
                Spacer()
                Text("Digita almeno 2 caratteri per cercare un alunno già registrato nella scuola ed evitare duplicati.")
                    .font(.system(size: 13))
                    .foregroundColor(Theme.accademiaMuted)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                Spacer()
            } else if !searching && searchResults.isEmpty {
                Spacer()
                VStack(spacing: 12) {
                    Text("Nessun alunno trovato.")
                        .foregroundColor(Theme.accademiaMuted)
                    Button(action: { activeTab = "form" }) {
                        Text("Crea Nuovo Alunno")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Theme.accademiaRed)
                            .cornerRadius(8)
                    }
                }
                Spacer()
            } else {
                ScrollView {
                    VStack(spacing: 10) {
                        ForEach(searchResults) { res in
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("\(res.cognome) \(res.nome)")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundColor(Theme.accademiaText)
                                    if (res.codice_fiscale ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                        Text("DA PERFEZIONARE")
                                            .font(.system(size: 9, weight: .bold))
                                            .foregroundColor(Color(hex: 0xF59E0B))
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Color(hex: 0x78350F).opacity(0.35))
                                            .cornerRadius(4)
                                    }
                                }
                                Spacer()
                                Button(action: {
                                    populateForm(from: res)
                                    isEditing = true
                                    activeTab = "form"
                                }) {
                                    HStack(spacing: 4) {
                                        Image(systemName: "pencil")
                                        Text("Gestisci")
                                    }
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(Color(hex: 0x93C5FD))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(Color(hex: 0x1E3A8A).opacity(0.35))
                                    .cornerRadius(8)
                                }
                            }
                            .padding(14)
                            .background(Theme.accademiaInput)
                            .cornerRadius(12)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 20)
                }
            }
        }
    }
    
    // MARK: - Form Anagrafica + Referenti + Docenti Associati
    private var formAlunnoContent: some View {
        VStack(spacing: 0) {
            Form {
                Section(header: Text("Dati Personali & Nascita").foregroundColor(Theme.accademiaRed)) {
                    if isEditing {
                        TextField("Nome *", text: $nome)
                        TextField("Cognome *", text: $cognome)
                        
                        if stato == "Sospeso" {
                            HStack {
                                Text("Stato")
                                Spacer()
                                Text("Sospeso (impostato da Segreteria)")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(Color(hex: 0xF59E0B))
                            }
                            Picker("Cambia stato", selection: $stato) {
                                Text("Sospeso").tag("Sospeso")
                                Text("Attivo").tag("Attivo")
                                Text("Inattivo").tag("Inattivo")
                            }
                        } else {
                            Picker("Stato", selection: $stato) {
                                Text("Attivo").tag("Attivo")
                                Text("Inattivo").tag("Inattivo")
                            }
                        }
                        
                        TextField("Codice Fiscale", text: $codiceFiscale)
                            .autocapitalization(.allCharacters)
                            .onChange(of: codiceFiscale) { _, val in
                                let up = val.uppercased()
                                if up != codiceFiscale { codiceFiscale = up }
                            }
                        
                        Toggle("Data di Nascita", isOn: $hasDataNascita)
                        if hasDataNascita {
                            DatePicker("Seleziona data", selection: $dataNascita, displayedComponents: .date)
                        }
                        TextField("Luogo di Nascita", text: $luogoNascita)
                        TextField("Prov. Nascita (es. PC)", text: $provNascita)
                            .autocapitalization(.allCharacters)
                            .onChange(of: provNascita) { _, val in
                                let cleaned = String(val.uppercased().prefix(2))
                                if cleaned != provNascita { provNascita = cleaned }
                            }
                    } else {
                        readOnlyRow(label: "Nome", value: nome)
                        readOnlyRow(label: "Cognome", value: cognome)
                        readOnlyRow(label: "Stato", value: stato)
                        readOnlyRow(label: "Codice Fiscale", value: codiceFiscale)
                        readOnlyRow(label: "Data di Nascita", value: hasDataNascita ? dfDisplay.string(from: dataNascita) : "")
                        readOnlyRow(label: "Luogo di Nascita", value: luogoNascita)
                        readOnlyRow(label: "Prov. Nascita", value: provNascita)
                    }
                }
                .listRowBackground(Theme.accademiaInput)
                .foregroundColor(Theme.accademiaText)
                
                Section(header: Text("Contatti & Residenza").foregroundColor(Theme.accademiaRed)) {
                    if isEditing {
                        TextField("Email Alunno (Login)", text: $email)
                            .keyboardType(.emailAddress)
                            .autocapitalization(.none)
                        TextField("Cellulare / Tel.", text: $cellulare)
                            .keyboardType(.phonePad)
                        TextField("Indirizzo (Via / Piazza)", text: $indirizzo)
                        TextField("N. Civico", text: $nCivico)
                        TextField("Comune / Paese", text: $citta)
                        TextField("CAP", text: $cap)
                            .keyboardType(.numberPad)
                            .onChange(of: cap) { _, val in
                                let trimmed = String(val.prefix(5))
                                if trimmed != cap { cap = trimmed }
                            }
                        TextField("Prov. (es. PC)", text: $prov)
                            .autocapitalization(.allCharacters)
                            .onChange(of: prov) { _, val in
                                let cleaned = String(val.uppercased().prefix(2))
                                if cleaned != prov { prov = cleaned }
                            }
                    } else {
                        readOnlyRow(label: "Email Alunno", value: email)
                        readOnlyRow(label: "Cellulare / Tel.", value: cellulare)
                        readOnlyRow(label: "Indirizzo", value: indirizzo)
                        readOnlyRow(label: "N. Civico", value: nCivico)
                        readOnlyRow(label: "Comune / Paese", value: citta)
                        readOnlyRow(label: "CAP", value: cap)
                        readOnlyRow(label: "Provincia", value: prov)
                    }
                }
                .listRowBackground(Theme.accademiaInput)
                .foregroundColor(Theme.accademiaText)
                
                Section(header: HStack {
                    Text("Genitori / Tutori (Referenti)").foregroundColor(Theme.accademiaRed)
                    Spacer()
                    Text("\(filledReferentiCount) su 4")
                        .font(.system(size: 11))
                        .foregroundColor(Theme.accademiaMuted)
                }) {
                    Picker("Referente", selection: $activeRefIndex) {
                        ForEach(0..<4, id: \.self) { idx in
                            let r = referenti[idx]
                            let filled = !r.nome.isEmpty || !r.cognome.isEmpty || !r.email.isEmpty || !r.telefono.isEmpty
                            Text(filled ? "\(ruoliReferenti[idx]) •" : ruoliReferenti[idx]).tag(idx)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    
                    if isEditing {
                        TextField("Nome (\(ruoliReferenti[activeRefIndex]))", text: $referenti[activeRefIndex].nome)
                        TextField("Cognome (\(ruoliReferenti[activeRefIndex]))", text: $referenti[activeRefIndex].cognome)
                        TextField("Email (Accesso Portale)", text: $referenti[activeRefIndex].email)
                            .keyboardType(.emailAddress)
                            .autocapitalization(.none)
                        TextField("Telefono", text: $referenti[activeRefIndex].telefono)
                            .keyboardType(.phonePad)
                    } else {
                        readOnlyRow(label: "Nome", value: referenti[activeRefIndex].nome)
                        readOnlyRow(label: "Cognome", value: referenti[activeRefIndex].cognome)
                        readOnlyRow(label: "Email", value: referenti[activeRefIndex].email)
                        readOnlyRow(label: "Telefono", value: referenti[activeRefIndex].telefono)
                    }
                }
                .listRowBackground(Theme.accademiaInput)
                .foregroundColor(Theme.accademiaText)
                
                // Nota per il Docente (identica a ModalAlunno.jsx: la Segreteria gestisce tessera/Libro Soci/documenti)
                Section {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "info.circle.fill")
                            .foregroundColor(Color(hex: 0x60A5FA))
                        Text("Nota per il Docente: Puoi inserire anche solo Nome e Cognome dell'allievo per associarlo e iniziare a pianificare le lezioni. Il completamento dei dati fiscali, i documenti e l'iscrizione al Libro Soci verranno curati dalla Segreteria.")
                            .font(.system(size: 12))
                            .foregroundColor(Color(hex: 0x93C5FD))
                    }
                    .listRowBackground(Color(hex: 0x1E3A8A).opacity(0.22))
                }
                
                // Docenti Associati (Sola lettura per il Docente, come in ModalAlunno.jsx)
                if isEditMode && !docentiAssociati.isEmpty {
                    Section(header: Text("Docenti Associati (Sola Lettura)").foregroundColor(Theme.accademiaRed)) {
                        ForEach(docentiAssociati) { doc in
                            HStack {
                                Image(systemName: "lock.fill")
                                    .font(.system(size: 11))
                                    .foregroundColor(Theme.accademiaMuted)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(doc.cognome) \(doc.nome)")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(Theme.accademiaText)
                                    if let strum = doc.strumento, !strum.isEmpty {
                                        Text(strum)
                                            .font(.system(size: 11))
                                            .foregroundColor(Theme.accademiaMuted)
                                    }
                                }
                            }
                        }
                    }
                    .listRowBackground(Theme.accademiaInput)
                }
                
                // Chiamata rapida in sola lettura
                if !isEditing {
                    let cellToCall = referenti.first(where: { !$0.telefono.trimmingCharacters(in: .whitespaces).isEmpty })?.telefono
                        ?? (!cellulare.trimmingCharacters(in: .whitespaces).isEmpty ? cellulare : nil)
                    if let phone = cellToCall {
                        Section {
                            Button(action: {
                                let clean = phone.filter { $0.isNumber || $0 == "+" }
                                if let url = URL(string: "tel:\(clean)") {
                                    UIApplication.shared.open(url)
                                }
                            }) {
                                HStack {
                                    Spacer()
                                    Image(systemName: "phone.fill").foregroundColor(Color(hex: 0x10B981))
                                    Text("Chiama \(phone)").foregroundColor(Theme.accademiaText).bold()
                                    Spacer()
                                }
                            }
                        }
                        .listRowBackground(Theme.accademiaInput)
                    }
                }
            }
            .scrollContentBackground(.hidden)
        }
    }
    
    private var filledReferentiCount: Int {
        referenti.filter {
            !$0.nome.trimmingCharacters(in: .whitespaces).isEmpty ||
            !$0.cognome.trimmingCharacters(in: .whitespaces).isEmpty ||
            !$0.email.trimmingCharacters(in: .whitespaces).isEmpty ||
            !$0.telefono.trimmingCharacters(in: .whitespaces).isEmpty
        }.count
    }
    
    private func readOnlyRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 13))
                .foregroundColor(Theme.accademiaMuted)
            Spacer()
            Text(value.isEmpty ? "-" : value)
                .font(.system(size: 14))
                .foregroundColor(Theme.accademiaText)
                .multilineTextAlignment(.trailing)
        }
    }
    
    // MARK: - Popolamento Form
    func populateForm(from a: AlunnoDettaglio) {
        loadedOriginalAlunno = a
        if let sid = cleanSchoolId(a.school_id) {
            resolvedSchoolId = sid
        }
        alunnoId = a.id
        nome = a.nome
        cognome = a.cognome
        stato = a.stato ?? "Attivo"
        email = a.email ?? ""
        cellulare = a.cellulare ?? ""
        indirizzo = a.indirizzo ?? ""
        nCivico = a.numero_civico ?? ""
        citta = a.paese ?? ""
        cap = a.cap ?? ""
        prov = a.provincia ?? ""
        codiceFiscale = a.codice_fiscale ?? ""
        luogoNascita = a.luogo_nascita ?? ""
        provNascita = a.provincia_nascita ?? ""
        
        if let dn = a.data_nascita, !dn.isEmpty, let parsed = dfQuery.date(from: String(dn.prefix(10))) {
            hasDataNascita = true
            dataNascita = parsed
        } else {
            hasDataNascita = false
            dataNascita = Date()
        }
        
        var refs = ruoliReferenti.map { ReferenteUI(ruolo: $0) }
        if let dbRefs = a.alunni_referenti {
            for r in dbRefs {
                if let idx = ruoliReferenti.firstIndex(of: r.ruolo) {
                    refs[idx] = ReferenteUI(
                        ruolo: r.ruolo,
                        nome: r.nome ?? "",
                        cognome: r.cognome ?? "",
                        email: r.email ?? "",
                        telefono: r.telefono ?? "",
                        utente_id: r.utente_id
                    )
                }
            }
        }
        referenti = refs
        docentiAssociati = (a.associazioni ?? []).compactMap { $0.docenti }
    }
    
    // MARK: - Ricerca Alunni Esistenti
    func performSearchDebounced() async {
        let trimmed = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else {
            searchResults = []
            searchError = nil
            searching = false
            return
        }
        
        try? await Task.sleep(nanoseconds: 400_000_000)
        if Task.isCancelled { return }
        
        searching = true
        searchError = nil
        do {
            let searchSchoolId = await resolveSchoolIdIfNeeded()
            let terms = trimmed.split(whereSeparator: { $0.isWhitespace }).map(String.init)
            var query = supabase.from("alunni")
                .select("*, alunni_referenti(*), associazioni(docente_id, docenti(id, nome, cognome, strumento, stato))")
            
            if let sid = searchSchoolId {
                query = query.eq("school_id", value: sid)
            }
            
            if terms.count == 1 {
                let t = terms[0]
                query = query.or("nome.ilike.%\(t)%,cognome.ilike.%\(t)%")
            } else if terms.count >= 2 {
                let t1 = terms[0]
                let t2 = terms[1]
                query = query.or("and(nome.ilike.%\(t1)%,cognome.ilike.%\(t2)%),and(nome.ilike.%\(t2)%,cognome.ilike.%\(t1)%)")
            }
            
            let res: [AlunnoDettaglio] = try await query.limit(10).execute().value
            searchResults = res
        } catch {
            if !Task.isCancelled {
                searchError = error.localizedDescription
            }
        }
        searching = false
    }
    
    // MARK: - Salvataggio (allineato a ModalAlunno.jsx lato Docente)
    func handlePreSubmit() async {
        let cleanNome = nome.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanCognome = cognome.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanNome.isEmpty && !cleanCognome.isEmpty else {
            errorTitle = "Dati Mancanti"
            errorMsg = "Nome e Cognome sono campi obbligatori."
            return
        }
        
        // Controllo email esistente in utenti (identico a ModalAlunno.jsx)
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanEmail.isEmpty {
            saving = true
            do {
                let existing: [UtenteEsistenteCheck] = try await supabase.from("utenti")
                    .select("id, nome_esteso, ruolo, link_alunno_id")
                    .ilike("email", pattern: cleanEmail)
                    .execute()
                    .value
                saving = false
                if let u = existing.first, u.link_alunno_id != alunnoId {
                    existingUserToLink = u
                    return
                }
            } catch {
                saving = false
            }
        }
        
        await eseguiSalvataggio(targetUserIdToLink: nil)
    }
    
    func eseguiSalvataggio(targetUserIdToLink: String?) async {
        saving = true
        defer { saving = false }
        
        let effectiveSchoolId = await resolveSchoolIdIfNeeded()
        if alunnoId == nil && effectiveSchoolId == nil {
            errorTitle = "Errore Salvataggio"
            errorMsg = "Impossibile determinare la scuola associata al docente. Riprova o effettua nuovamente il login."
            return
        }
        
        let cleanNome = nome.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanCognome = cognome.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanEmail = nonEmpty(email)
        let cleanCell = nonEmpty(cellulare)
        let cleanInd = nonEmpty(indirizzo)
        let cleanCiv = nonEmpty(nCivico)
        let cleanCap = nonEmpty(cap)
        let cleanPaese = nonEmpty(citta)
        let cleanProv = nonEmpty(prov)?.uppercased()
        let cleanCF = nonEmpty(codiceFiscale)?.uppercased()
        let cleanDataNascita = hasDataNascita ? dfQuery.string(from: dataNascita) : nil
        let cleanLuogoNascita = nonEmpty(luogoNascita)
        let cleanProvNascita = nonEmpty(provNascita)?.uppercased()
        
        do {
            let savedAlunno: AlunnoDettaglio
            
            if let existingId = alunnoId {
                let payload = AlunnoUpdate(
                    nome: cleanNome,
                    cognome: cleanCognome,
                    email: cleanEmail,
                    cellulare: cleanCell,
                    stato: stato,
                    indirizzo: cleanInd,
                    numero_civico: cleanCiv,
                    cap: cleanCap,
                    paese: cleanPaese,
                    provincia: cleanProv,
                    codice_fiscale: cleanCF,
                    data_nascita: cleanDataNascita,
                    luogo_nascita: cleanLuogoNascita,
                    provincia_nascita: cleanProvNascita,
                    numero_tessera: nil,
                    is_socio: nil
                )
                let res: [AlunnoDettaglio] = try await supabase.from("alunni")
                    .update(payload)
                    .eq("id", value: existingId)
                    .select()
                    .execute()
                    .value
                savedAlunno = res.first ?? AlunnoDettaglio(
                    id: existingId, nome: cleanNome, cognome: cleanCognome, email: cleanEmail, cellulare: cleanCell,
                    stato: stato, school_id: effectiveSchoolId,
                    anno_scheda_firmata: loadedOriginalAlunno?.anno_scheda_firmata,
                    anno_liberatoria_firmata: loadedOriginalAlunno?.anno_liberatoria_firmata,
                    data_nascita: cleanDataNascita, indirizzo: cleanInd, numero_civico: cleanCiv,
                    cap: cleanCap, paese: cleanPaese, provincia: cleanProv, codice_fiscale: cleanCF,
                    luogo_nascita: cleanLuogoNascita, provincia_nascita: cleanProvNascita,
                    numero_tessera: loadedOriginalAlunno?.numero_tessera,
                    is_socio: loadedOriginalAlunno?.is_socio,
                    alunni_referenti: nil, associazioni: nil
                )
            } else {
                let payload = NuovoAlunnoInsert(
                    nome: cleanNome,
                    cognome: cleanCognome,
                    email: cleanEmail,
                    cellulare: cleanCell,
                    stato: stato,
                    school_id: effectiveSchoolId,
                    indirizzo: cleanInd,
                    numero_civico: cleanCiv,
                    cap: cleanCap,
                    paese: cleanPaese,
                    provincia: cleanProv,
                    codice_fiscale: cleanCF,
                    data_nascita: cleanDataNascita,
                    luogo_nascita: cleanLuogoNascita,
                    provincia_nascita: cleanProvNascita,
                    numero_tessera: nil,
                    is_socio: false
                )
                let res: [AlunnoDettaglio] = try await supabase.from("alunni")
                    .insert(payload)
                    .select()
                    .execute()
                    .value
                guard let created = res.first else {
                    throw NSError(domain: "PentamiX", code: -1, userInfo: [NSLocalizedDescriptionKey: "Impossibile creare l'alunno."])
                }
                savedAlunno = created
            }
            
            let finalSchoolId = cleanSchoolId(savedAlunno.school_id) ?? effectiveSchoolId
            
            // 1. Sync alunni_referenti con UPSERT preservando utente_id
            try await syncReferenti(alunnoId: savedAlunno.id, schoolId: finalSchoolId)
            
            // 2. Collegamento eventuale utente esistente
            if let uid = targetUserIdToLink {
                do {
                    _ = try await supabase.from("utenti")
                        .update(UtenteLinkAlunnoUpdate(link_alunno_id: savedAlunno.id))
                        .eq("id", value: uid)
                        .execute()
                } catch {
                    print("Errore collegamento utente esistente: \(error)")
                }
            }
            
            // 3. Sincronizzazione credenziali Auth (RPC sync_alunno_auth)
            let rpcParams = SyncAlunnoAuthParams(
                p_alunno_id: savedAlunno.id,
                p_nuova_email: cleanEmail,
                p_nuova_password: loadedOriginalAlunno?.numero_tessera,
                p_nuovo_stato: stato,
                p_nome_esteso: "\(cleanCognome) \(cleanNome)"
            )
            do {
                _ = try await supabase.rpc("sync_alunno_auth", params: rpcParams).execute()
            } catch {
                print("Errore durante la sincronizzazione delle credenziali di accesso: \(error)")
            }
            
            // 4. Associazione col docente corrente (con school_id, senza toccare gli altri docenti)
            let existingAssoc: [AssociazioneDocenteReadOnly] = (try? await supabase.from("associazioni")
                .select("docente_id")
                .eq("alunno_id", value: savedAlunno.id)
                .eq("docente_id", value: docenteId)
                .execute()
                .value) ?? []
            if existingAssoc.isEmpty {
                try await supabase.from("associazioni")
                    .insert(AssociazioneInsert(alunno_id: savedAlunno.id, docente_id: docenteId, school_id: finalSchoolId))
                    .execute()
            }
            
            onSaved(savedAlunno, loadedOriginalAlunno)
        } catch {
            let msg = error.localizedDescription
            errorTitle = "Errore Salvataggio"
            if msg.contains("alunni_email_key") {
                errorMsg = "Errore: L'indirizzo email inserito è già utilizzato da un altro alunno."
            } else if msg.contains("alunni_nominativo_school_unique") || msg.contains("alunni_nome_cognome_school_id_key") {
                errorMsg = "Errore: Esiste già un alunno con questo Nome e Cognome nella stessa scuola. Usa il tab 'Cerca Esistente' per associarlo."
            } else if msg.contains("23505") || msg.lowercased().contains("duplicate key") {
                errorMsg = "Errore di duplicazione: alcuni dati inseriti sono già presenti a sistema."
            } else {
                errorMsg = msg
            }
        }
    }
    
    func syncReferenti(alunnoId targetAlunnoId: String, schoolId targetSchoolId: String?) async throws {
        var toUpsert: [ReferenteInsertUpdate] = []
        var rolesToDelete: [String] = []
        
        for r in referenti {
            let n = nonEmpty(r.nome)
            let c = nonEmpty(r.cognome)
            let e = nonEmpty(r.email)
            let t = nonEmpty(r.telefono)
            
            if n != nil || c != nil || e != nil || t != nil {
                toUpsert.append(ReferenteInsertUpdate(
                    alunno_id: targetAlunnoId,
                    school_id: targetSchoolId,
                    ruolo: r.ruolo,
                    nome: n,
                    cognome: c,
                    email: e,
                    telefono: t,
                    utente_id: r.utente_id
                ))
            } else {
                rolesToDelete.append(r.ruolo)
            }
        }
        
        if !rolesToDelete.isEmpty {
            try await supabase.from("alunni_referenti")
                .delete()
                .eq("alunno_id", value: targetAlunnoId)
                .in("ruolo", values: rolesToDelete)
                .execute()
        }
        
        if !toUpsert.isEmpty {
            try await supabase.from("alunni_referenti")
                .upsert(toUpsert, onConflict: "alunno_id,ruolo")
                .execute()
        }
    }
    
    // MARK: - Eliminazione Alunno Bozza (Allineata a AlunniList.jsx lato Docente)
    func handleDeleteAttempt() {
        guard let orig = loadedOriginalAlunno else { return }
        let hasCF = !(orig.codice_fiscale ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        if orig.is_socio == true || hasCF {
            errorTitle = "Operazione non consentita"
            errorMsg = "Questo alunno è già stato completato e registrato dalla Segreteria. Contatta il Gestore o l'Admin per modificarne lo stato o rimuoverlo."
            return
        }
        showDeleteConfirm = true
    }
    
    func eseguiEliminazione() async {
        guard let targetId = alunnoId else { return }
        saving = true
        defer { saving = false }
        do {
            try await supabase.from("alunni").delete().eq("id", value: targetId).execute()
            onDeleted()
        } catch {
            let msg = error.localizedDescription
            if msg.contains("23503") || msg.lowercased().contains("foreign key constraint") {
                errorTitle = "Eliminazione Bloccata"
                errorMsg = "Impossibile eliminare l'alunno perché ha già lezioni a registro o pagamenti associati.\n\nPer non perdere lo storico, modifica la scheda e imposta lo Stato su 'Inattivo'."
            } else {
                errorTitle = "Errore"
                errorMsg = msg
            }
        }
    }
    
    private func nonEmpty(_ s: String) -> String? {
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? nil : t
    }
}
