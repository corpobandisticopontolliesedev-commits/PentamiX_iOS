import SwiftUI
import Supabase

// Modello leggero per leggere in modo sicuro associazioni -> alunni(id, nome, cognome, stato)
private struct ModalAssocAlunnoRef: Codable {
    let alunni: AlunnoRef?
}

private enum ModalEventoSubSheet: Identifiable {
    case tipoLezione
    case alunno
    case alunniGruppo
    case docenteSostituito
    case collega
    case richiestaEliminazione

    var id: String {
        switch self {
        case .tipoLezione: return "tipoLezione"
        case .alunno: return "alunno"
        case .alunniGruppo: return "alunniGruppo"
        case .docenteSostituito: return "docenteSostituito"
        case .collega: return "collega"
        case .richiestaEliminazione: return "richiestaEliminazione"
        }
    }
}

// MARK: - Agenda View
struct AgendaDocenteView: View {
    let docenteId: String
    let schoolId: String?
    let alunniList: [AlunnoRef]
    let tipiLezioniList: [TipiLezioni]
    
    @State private var selectedDate = Date()
    @State private var lezioni: [LezioneCompleta] = []
    @State private var loading = true
    @State private var showDatePicker = false
    @State private var editingLezione: LezioneCompleta? = nil
    
    let queryFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "yyyy-MM-dd"
        return df
    }()
    let displayFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "it_IT")
        df.dateFormat = "dd/MM/yyyy"
        return df
    }()
    
    var body: some View {
        ZStack {
            VStack {
                HStack {
                    Button(action: { changeDate(by: -1) }) {
                        Image(systemName: "arrow.left").foregroundColor(Theme.accademiaText).font(.system(size: 20))
                    }
                    Spacer()
                    VStack {
                        Text(displayFormatter.string(from: selectedDate))
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(Theme.accademiaText)
                        Text("Cambia Data")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(Theme.accademiaRed)
                    }.onTapGesture { showDatePicker = true }
                    Spacer()
                    Button(action: { changeDate(by: 1) }) {
                        Image(systemName: "arrow.right").foregroundColor(Theme.accademiaText).font(.system(size: 20))
                    }
                }
                .padding()
                
                agendaListContent
            }
            
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Button(action: {
                        editingLezione = LezioneCompleta(
                            id: nil,
                            data_lezione: queryFormatter.string(from: selectedDate),
                            data_competenza: nil,
                            ora_inizio: getNextHalfHour(),
                            durata_minuti: 60,
                            stato_lezione: "Pianificata",
                            alunno_id: nil,
                            tipo_lezione_id: nil,
                            docente_id: docenteId,
                            school_id: cleanSchoolId(schoolId),
                            note: nil,
                            importo_saldato: nil,
                            docente_sostituito_id: nil,
                            recurrence_group_id: nil,
                            contabilizza_docente: true,
                            richiesta_eliminazione: false,
                            motivo_eliminazione: nil,
                            richiesta_eliminazione_at: nil,
                            alunni: nil,
                            tipi_lezioni: nil,
                            docenti: nil
                        )
                    }) {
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
        .task(id: selectedDate) { await fetchAgenda() }
        .sheet(isPresented: $showDatePicker) {
            VStack {
                DatePicker("Seleziona Data", selection: $selectedDate, displayedComponents: .date)
                    .datePickerStyle(GraphicalDatePickerStyle())
                    .colorScheme(.dark)
                    .accentColor(Theme.accademiaRed)
                    .padding()
                Button("OK") { showDatePicker = false }
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(Theme.accademiaRed)
                    .padding()
            }
            .background(Theme.accademiaCard)
            .presentationDetents([.medium])
        }
        .sheet(item: $editingLezione) { lezione in
            ModalEventoDialog(
                lezione: lezione,
                schoolId: schoolId,
                alunniList: alunniList,
                tipiLezioniList: tipiLezioniList,
                onDismiss: { editingLezione = nil },
                onSave: { Task { await fetchAgenda(); editingLezione = nil } }
            )
        }
    }
    
    @ViewBuilder
    private var agendaListContent: some View {
        if loading {
            Spacer(); ProgressView().progressViewStyle(CircularProgressViewStyle(tint: Theme.accademiaRed)); Spacer()
        } else if lezioni.isEmpty {
            Spacer(); Text("Nessuna lezione in agenda.").foregroundColor(Theme.accademiaMuted).font(.system(size: 16)); Spacer()
        } else {
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(lezioni, id: \.id) { l in
                        agendaRow(for: l)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 80)
            }
        }
    }
    
    private func agendaRow(for l: LezioneCompleta) -> some View {
        let isGruppo = l.tipi_lezioni?.modalita == "Collettiva"
        let isPendingDelete = l.richiesta_eliminazione == true
        
        return Button(action: { editingLezione = l }) {
            HStack(alignment: .center) {
                VStack {
                    Text(String(l.ora_inizio.prefix(5)))
                        .foregroundColor(Theme.accademiaRed)
                        .font(.system(size: 16, weight: .bold))
                    Text("\(l.durata_minuti ?? 60) min")
                        .foregroundColor(Theme.accademiaMuted)
                        .font(.system(size: 10))
                }.frame(width: 60)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(isGruppo ? "Gruppo: \(l.tipi_lezioni?.tipo ?? "")" : (l.alunni != nil ? "\(l.alunni!.cognome) \(l.alunni!.nome)" : "Attività / Riunione"))
                        .foregroundColor(Theme.accademiaText)
                        .font(.system(size: 16, weight: .bold))
                        .multilineTextAlignment(.leading)
                    Text(l.tipi_lezioni?.tipo ?? "N.D.")
                        .foregroundColor(Theme.accademiaMuted)
                        .font(.system(size: 13))
                    if let comp = l.data_competenza, !comp.isEmpty, let compDate = queryFormatter.date(from: String(comp.prefix(10))) {
                        Text("Rif. competenza: \(displayFormatter.string(from: compDate))")
                            .foregroundColor(Color(hex: 0x60A5FA))
                            .font(.system(size: 11, weight: .semibold))
                    }
                    HStack(spacing: 8) {
                        if l.docente_sostituito_id != nil {
                            Text("Supplenza")
                                .foregroundColor(Color(hex: 0xF59E0B))
                                .font(.system(size: 11, weight: .bold))
                        }
                        if isPendingDelete {
                            HStack(spacing: 3) {
                                Image(systemName: "hourglass")
                                Text("ELIM. IN ATTESA")
                            }
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(Color(hex: 0xF59E0B))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color(hex: 0xF59E0B).opacity(0.2))
                            .cornerRadius(6)
                        }
                    }
                    if let note = l.note, !note.isEmpty {
                        Text("Note: \(note)")
                            .foregroundColor(Color(hex: 0xF59E0B))
                            .font(.system(size: 11))
                            .lineLimit(2)
                    }
                }.padding(.leading, 12)
                Spacer()
                Text(l.stato_lezione.uppercased())
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(colorForStato(l.stato_lezione))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .background(colorForStato(l.stato_lezione).opacity(0.2))
                    .cornerRadius(6)
            }
            .padding(16)
            .background(isPendingDelete ? Color(hex: 0x78350F).opacity(0.22) : Theme.accademiaInput)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isPendingDelete ? Color(hex: 0xD97706).opacity(0.6) : Color.clear, lineWidth: 1)
            )
        }.buttonStyle(PlainButtonStyle())
    }
    
    func changeDate(by days: Int) {
        if let newDate = Calendar.current.date(byAdding: .day, value: days, to: selectedDate) {
            selectedDate = newDate
        }
    }
    
    func getNextHalfHour() -> String {
        let now = Date()
        let cal = Calendar.current
        let minute = cal.component(.minute, from: now)
        var nextDate = now
        if minute < 30 {
            nextDate = cal.date(bySetting: .minute, value: 30, of: now) ?? now
        } else {
            nextDate = cal.date(byAdding: .hour, value: 1, to: now) ?? now
            nextDate = cal.date(bySetting: .minute, value: 0, of: nextDate) ?? nextDate
        }
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "HH:mm:ss"
        return df.string(from: nextDate)
    }
    
    func colorForStato(_ stato: String) -> Color {
        switch stato {
        case "Svolta": return Color(hex: 0x10B981)
        case "Alunno Assente": return Color(hex: 0xF59E0B)
        case "Docente Assente": return Theme.accademiaRed
        default: return Color(hex: 0x3B82F6)
        }
    }
    
    func fetchAgenda() async {
        loading = true
        let dateStr = queryFormatter.string(from: selectedDate)
        do {
            let result: [LezioneCompleta] = try await supabase.from("registro")
                .select("id, data_lezione, data_competenza, ora_inizio, durata_minuti, stato_lezione, note, alunno_id, tipo_lezione_id, docente_id, school_id, importo_saldato, docente_sostituito_id, recurrence_group_id, contabilizza_docente, richiesta_eliminazione, motivo_eliminazione, richiesta_eliminazione_at, tipi_lezioni(id, tipo, modalita, colore_hex, durata_minuti), alunni(id, nome, cognome, stato)")
                .eq("docente_id", value: docenteId)
                .eq("data_lezione", value: dateStr)
                .execute()
                .value
            self.lezioni = result.sorted { $0.ora_inizio < $1.ora_inizio }
        } catch {
            print("Errore fetch agenda: \(error)")
        }
        loading = false
    }
}

// MARK: - Modale Evento (Allineato 100% a ModalEvento.jsx per ruolo Docente)
struct ModalEventoDialog: View {
    let lezione: LezioneCompleta
    let schoolId: String?
    let alunniList: [AlunnoRef]
    let tipiLezioniList: [TipiLezioni]
    var onDismiss: () -> Void
    var onSave: () -> Void
    
    let isInitialCreate: Bool
    let initialIsEdit: Bool
    let isPaid: Bool
    let isPendingDelete: Bool
    let effectiveReadOnly: Bool
    
    @State private var hasInitialized = false
    @State private var loadingInitData = false
    @State private var resolvedSchoolId: String?
    
    // Liste locali verificate direttamente dal DB (sempre sincronizzate e filtrate per docente)
    @State private var localAlunni: [AlunnoRef]
    @State private var localTipiLezioni: [TipiLezioni]
    
    @State private var activeEventId: String?
    @State private var activeRecurrenceGroupId: String?
    
    @State private var dataLezione: Date
    @State private var useDataCompetenza: Bool
    @State private var dataCompetenza: Date
    @State private var oraInizio: Date
    @State private var durata: String
    @State private var stato: String
    @State private var note: String
    @State private var contabilizzaDocente: Bool
    
    @State private var selectedAlunnoId: String
    @State private var selectedAlunniIds: Set<String> = []
    @State private var selectedTipoId: String
    
    // Supplenza
    @State private var isSupplenza: Bool
    @State private var docenteSostituitoId: String
    @State private var tuttiDocenti: [DocenteRef] = []
    @State private var alunniSupplenza: [AlunnoRef] = []
    @State private var lezioneProposta: LezionePropostaSupplenza? = nil
    @State private var lezioneAgganciata = false
    
    // Tutor / Codocenza / Riunione
    @State private var isTutor: Bool
    @State private var collegaId: String = ""
    @State private var lezioniCollega: [LezioneCollegaGruppo] = []
    @State private var selectedLezioneGroup: String = ""
    
    // Ricorrenza & Anno Accademico
    @State private var isRecurring = false
    @State private var recurrenceType = "weekly"
    @State private var annoAccademicoCorrente = ""
    @State private var dataFineCalculated: Date? = nil
    
    // Sub-sheet unico e Dialoghi
    @State private var activeSubSheet: ModalEventoSubSheet? = nil
    @State private var showPastWarning = false
    @State private var showRecurrencePrompt = false
    @State private var motivoEliminazione = ""
    @State private var deleteRequestScope = "single"
    @State private var showCancelRequestConfirm = false
    @State private var showCancelRequestSeriesDialog = false
    
    @State private var saving = false
    @State private var errorMsg: String? = nil
    
    private var isEdit: Bool { activeEventId != nil }
    private var isCollettiva: Bool {
        localTipiLezioni.first(where: { $0.id == selectedTipoId })?.modalita == "Collettiva"
    }
    private var alunniAttivi: [AlunnoRef] {
        isSupplenza ? alunniSupplenza : localAlunni
    }
    private var effectiveSchoolId: String? {
        cleanSchoolId(resolvedSchoolId) ?? cleanSchoolId(schoolId) ?? cleanSchoolId(lezione.school_id)
    }
    
    private let dfDate: DateFormatter = {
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
    private let dfTimeRead: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "HH:mm:ss"
        return df
    }()
    private let dfTimeShort: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "HH:mm"
        return df
    }()
    
    init(
        lezione: LezioneCompleta,
        schoolId: String?,
        alunniList: [AlunnoRef],
        tipiLezioniList: [TipiLezioni],
        onDismiss: @escaping () -> Void,
        onSave: @escaping () -> Void
    ) {
        self.lezione = lezione
        self.schoolId = schoolId
        self.alunniList = alunniList
        self.tipiLezioniList = tipiLezioniList
        self.onDismiss = onDismiss
        self.onSave = onSave
        
        let initIsEdit = lezione.id != nil
        self.isInitialCreate = !initIsEdit
        self.initialIsEdit = initIsEdit
        self.isPaid = (lezione.importo_saldato ?? 0.0) > 0.0
        self.isPendingDelete = lezione.richiesta_eliminazione == true
        self.effectiveReadOnly = lezione.richiesta_eliminazione == true
        
        let dfD = DateFormatter()
        dfD.locale = Locale(identifier: "en_US_POSIX")
        dfD.dateFormat = "yyyy-MM-dd"
        let dfT = DateFormatter()
        dfT.locale = Locale(identifier: "en_US_POSIX")
        dfT.dateFormat = "HH:mm:ss"
        let dfTS = DateFormatter()
        dfTS.locale = Locale(identifier: "en_US_POSIX")
        dfTS.dateFormat = "HH:mm"
        
        let parsedDate = dfD.date(from: String(lezione.data_lezione.prefix(10))) ?? Date()
        let parsedComp = lezione.data_competenza.flatMap { dfD.date(from: String($0.prefix(10))) }
        let parsedTime = dfT.date(from: lezione.ora_inizio)
            ?? dfTS.date(from: String(lezione.ora_inizio.prefix(5)))
            ?? Date()
        
        let autoTipoId = lezione.tipo_lezione_id ?? (!initIsEdit && tipiLezioniList.count == 1 ? tipiLezioniList[0].id : "")
        let autoDurata: String = {
            if let d = lezione.durata_minuti, initIsEdit { return "\(d)" }
            if let t = tipiLezioniList.first(where: { $0.id == autoTipoId }), let td = t.durata_minuti { return "\(td)" }
            if let d = lezione.durata_minuti { return "\(d)" }
            return ""
        }()
        
        _resolvedSchoolId = State(initialValue: cleanSchoolId(schoolId) ?? cleanSchoolId(lezione.school_id))
        _localAlunni = State(initialValue: alunniList)
        _localTipiLezioni = State(initialValue: tipiLezioniList)
        _activeEventId = State(initialValue: lezione.id)
        _activeRecurrenceGroupId = State(initialValue: lezione.recurrence_group_id)
        _dataLezione = State(initialValue: parsedDate)
        _useDataCompetenza = State(initialValue: parsedComp != nil)
        _dataCompetenza = State(initialValue: parsedComp ?? parsedDate)
        _oraInizio = State(initialValue: parsedTime)
        _durata = State(initialValue: autoDurata)
        _stato = State(initialValue: lezione.stato_lezione)
        _note = State(initialValue: lezione.note ?? "")
        _contabilizzaDocente = State(initialValue: lezione.contabilizza_docente ?? true)
        _selectedAlunnoId = State(initialValue: lezione.alunno_id ?? "")
        _selectedTipoId = State(initialValue: autoTipoId)
        _isSupplenza = State(initialValue: lezione.docente_sostituito_id != nil)
        _docenteSostituitoId = State(initialValue: lezione.docente_sostituito_id ?? "")
        _isTutor = State(initialValue: initIsEdit && lezione.alunno_id == nil)
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Theme.accademiaDark.ignoresSafeArea()
                
                Form {
                    bannersSection
                    modalitaSection
                    dettagliMateriaAlunnoSection
                    pianificazioneSection
                    statoNoteSection
                    opzioniRicorrenzaSection
                    azioniEliminazioneSection
                }
                .scrollContentBackground(.hidden)
                .navigationTitle(effectiveReadOnly ? "Dettaglio Lezione" : (isEdit ? "Modifica Lezione" : "Pianifica Lezione"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button(effectiveReadOnly ? "Chiudi" : "Annulla") { onDismiss() }
                            .foregroundColor(Theme.accademiaMuted)
                    }
                    if !effectiveReadOnly {
                        ToolbarItem(placement: .navigationBarTrailing) {
                            Button(saving ? "Salvataggio..." : "Salva") {
                                Task { await handlePreSubmit() }
                            }
                            .bold()
                            .foregroundColor(Theme.accademiaRed)
                            .disabled(saving || !isValid())
                        }
                    }
                }
            }
            .alert("Attenzione", isPresented: Binding(
                get: { errorMsg != nil },
                set: { if !$0 { errorMsg = nil } }
            )) {
                Button("OK") { errorMsg = nil }
            } message: {
                Text(errorMsg ?? "")
            }
            .alert("Attenzione", isPresented: $showPastWarning) {
                Button("Annulla", role: .cancel) {}
                Button("Procedi", role: .destructive) { checkRecurrenceAndSave() }
            } message: {
                Text("Stai per modificare una lezione che risulta già consuntivata (Svolta o Assente). Vuoi procedere comunque?")
            }
            .confirmationDialog("Modifica Serie", isPresented: $showRecurrencePrompt, titleVisibility: .visible) {
                Button("Solo questa lezione") { Task { await executeSave(mode: "single") } }
                Button("Questa e tutte le successive") { Task { await executeSave(mode: "future") } }
                Button("Annulla", role: .cancel) {}
            } message: {
                Text("Questa lezione fa parte di una serie ripetuta. Come vuoi applicare le modifiche?")
            }
            .alert("Annulla Richiesta di Eliminazione", isPresented: $showCancelRequestConfirm) {
                Button("Chiudi", role: .cancel) {}
                Button("Annulla richiesta") { Task { await executeResetDeleteRequest(mode: "single") } }
            } message: {
                Text("Vuoi annullare la richiesta di eliminazione e ripristinare questa lezione?")
            }
            .confirmationDialog("Annulla Richiesta", isPresented: $showCancelRequestSeriesDialog, titleVisibility: .visible) {
                Button("Solo questa lezione") { Task { await executeResetDeleteRequest(mode: "single") } }
                Button("Questa e tutte le successive richieste") { Task { await executeResetDeleteRequest(mode: "future") } }
                Button("Chiudi", role: .cancel) {}
            } message: {
                Text("Questa lezione fa parte di una serie. Quali richieste vuoi annullare?")
            }
            .sheet(item: $activeSubSheet) { sheet in
                subSheetContent(for: sheet)
            }
        }
        .preferredColorScheme(.dark)
        .tint(Theme.accademiaRed)
        .task {
            await setupInitialDataOnce()
        }
        .task(id: "\(isSupplenza)_\(docenteSostituitoId)_\(selectedAlunnoId)_\(dfDate.string(from: dataLezione))_\(lezioneAgganciata)") {
            await cercaLezioneDaSostituire()
        }
        .task(id: "\(isTutor)_\(collegaId)_\(dfDate.string(from: dataLezione))") {
            await fetchLezioniCollega()
        }
    }
    
    // MARK: - Sub-Sheet Unico (evita qualsiasi reset del Form sottostante)
    @ViewBuilder
    private func subSheetContent(for sheet: ModalEventoSubSheet) -> some View {
        let altriDocenti = tuttiDocenti.filter { $0.id != lezione.docente_id }
        switch sheet {
        case .tipoLezione:
            TipoLezionePickerSheet(
                tipiLezioni: localTipiLezioni,
                selectedId: $selectedTipoId,
                onSelect: { tipo in
                    selectedTipoId = tipo.id
                    if let d = tipo.durata_minuti {
                        durata = "\(d)"
                    }
                    activeSubSheet = nil
                },
                onClose: { activeSubSheet = nil }
            )
            
        case .alunno:
            SearchableSingleSelectSheet(
                title: isSupplenza ? "Alunno (Supplenza)" : "I Tuoi Alunni",
                emptyHint: isSupplenza
                    ? "Seleziona prima un docente da sostituire o verifica che abbia alunni associati."
                    : "Nessun alunno associato al tuo profilo docente.",
                options: alunniAttivi.map {
                    SearchableOption(id: $0.id, label: "\($0.cognome) \($0.nome)", stato: $0.stato ?? "Attivo")
                },
                selectedId: $selectedAlunnoId,
                onClose: { activeSubSheet = nil }
            )
            
        case .alunniGruppo:
            SearchableMultiSelectSheet(
                title: isSupplenza ? "Alunni Gruppo (Supplenza)" : "Alunni (Gruppo)",
                options: alunniAttivi.map {
                    SearchableOption(id: $0.id, label: "\($0.cognome) \($0.nome)", stato: $0.stato ?? "Attivo")
                },
                selectedIds: $selectedAlunniIds,
                onClose: { activeSubSheet = nil }
            )
            
        case .docenteSostituito:
            SearchableSingleSelectSheet(
                title: "Docente da Sostituire",
                emptyHint: "Nessun altro docente disponibile in questa scuola.",
                options: altriDocenti.map {
                    SearchableOption(id: $0.id, label: "\($0.cognome) \($0.nome)", stato: $0.stato ?? "Attivo")
                },
                selectedId: Binding(
                    get: { docenteSostituitoId },
                    set: { newDocId in
                        let changed = newDocId != docenteSostituitoId
                        docenteSostituitoId = newDocId
                        if changed && !isEdit {
                            selectedAlunnoId = ""
                            selectedAlunniIds.removeAll()
                            lezioneProposta = nil
                        }
                        Task { await loadAlunniSupplenza() }
                    }
                ),
                onClose: { activeSubSheet = nil }
            )
            
        case .collega:
            SearchableSingleSelectSheet(
                title: "Collega (Docente Titolare)",
                emptyHint: "Nessun altro docente disponibile in questa scuola.",
                options: altriDocenti.map {
                    SearchableOption(id: $0.id, label: "\($0.cognome) \($0.nome)", stato: $0.stato ?? "Attivo")
                },
                selectedId: $collegaId,
                onClose: { activeSubSheet = nil }
            )
            
        case .richiestaEliminazione:
            richiestaEliminazioneSheet
        }
    }
    
    // MARK: - Sections
    @ViewBuilder
    private var bannersSection: some View {
        if isPendingDelete {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        Image(systemName: "hourglass")
                            .foregroundColor(Color(hex: 0xF59E0B))
                        Text("ELIMINAZIONE IN ATTESA DI APPROVAZIONE")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(Color(hex: 0xFCD34D))
                    }
                    Text("Motivazione: \(lezione.motivo_eliminazione ?? "Nessuna motivazione specificata")")
                        .font(.system(size: 12))
                        .foregroundColor(Color(hex: 0xFEF3C7))
                    if let reqAt = formatTimestampIT(lezione.richiesta_eliminazione_at) {
                        Text("Richiesta inviata il \(reqAt)")
                            .font(.system(size: 11))
                            .foregroundColor(Color(hex: 0xFCD34D).opacity(0.75))
                    }
                    Button(action: handleCancelDeleteRequestClick) {
                        HStack {
                            Image(systemName: "arrow.uturn.backward")
                            Text("Annulla richiesta")
                        }
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Color(hex: 0xD97706))
                        .cornerRadius(8)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .disabled(saving)
                    .padding(.top, 4)
                }
                .padding(.vertical, 4)
                .listRowBackground(Color(hex: 0x78350F).opacity(0.35))
            }
        }
        
        if isPaid && !effectiveReadOnly {
            Section {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(Color(hex: 0xF59E0B))
                    Text("Questa lezione risulta già coperta (totalmente o in parte) da un pagamento. Solo lo stato o le note possono essere modificati.")
                        .font(.system(size: 12))
                        .foregroundColor(Color(hex: 0xF59E0B))
                }
                .listRowBackground(Color(hex: 0xF59E0B).opacity(0.18))
            }
        }
        
        if let proposta = lezioneProposta, !lezioneAgganciata {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(Color(hex: 0x60A5FA))
                        Text("Trovata lezione del docente titolare!")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(Color(hex: 0x93C5FD))
                    }
                    Text("È già prevista una lezione di \(proposta.tipi_lezioni?.tipo ?? "Materia non definita") alle \(String(proposta.ora_inizio.prefix(5))). Vuoi subentrare a questa lezione invece di crearne una nuova?")
                        .font(.system(size: 12))
                        .foregroundColor(Color(hex: 0xDBEAFE))
                    Button(action: handleConfermaSostituzione) {
                        Text("Sì, sostituisci lezione")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(Color(hex: 0x2563EB))
                            .cornerRadius(8)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .padding(.top, 2)
                }
                .padding(.vertical, 4)
                .listRowBackground(Color(hex: 0x1E3A8A).opacity(0.35))
            }
        }
        
        if lezioneAgganciata {
            Section {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(Color(hex: 0x4ADE80))
                    Text("Lezione agganciata con successo! Tocca \"Salva\" in alto per confermare la sostituzione nel registro.")
                        .font(.system(size: 12))
                        .foregroundColor(Color(hex: 0x86EFAC))
                }
                .listRowBackground(Color(hex: 0x14532D).opacity(0.35))
            }
        }
    }
    
    @ViewBuilder
    private var modalitaSection: some View {
        let locked = effectiveReadOnly || isPaid
        let altriDocenti = tuttiDocenti.filter { $0.id != lezione.docente_id }
        
        Section(header: Text("Modalità Docente").foregroundColor(Theme.accademiaRed)) {
            Toggle("Questa lezione è una supplenza?", isOn: $isSupplenza)
                .disabled(locked)
                .onChange(of: isSupplenza) { _, newValue in
                    if newValue {
                        isTutor = false
                        collegaId = ""
                        lezioniCollega = []
                        selectedLezioneGroup = ""
                    } else {
                        docenteSostituitoId = ""
                        alunniSupplenza = []
                        lezioneProposta = nil
                        if !isEdit {
                            selectedAlunnoId = ""
                            selectedAlunniIds.removeAll()
                        }
                    }
                }
            
            if isSupplenza {
                let docSelected = altriDocenti.first(where: { $0.id == docenteSostituitoId })
                Button(action: { activeSubSheet = .docenteSostituito }) {
                    HStack {
                        Text("Docente da Sostituire *")
                            .foregroundColor(Color(hex: 0xF59E0B))
                        Spacer()
                        Text(docSelected.map { "\($0.cognome) \($0.nome)" } ?? "-- Seleziona Docente --")
                            .foregroundColor(docSelected != nil ? Theme.accademiaText : Theme.accademiaMuted)
                            .lineLimit(1)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12))
                            .foregroundColor(Theme.accademiaMuted)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(PlainButtonStyle())
                .disabled(locked)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Toggle("Attività Tutor / Codocenza / Riunione", isOn: $isTutor)
                    .disabled(locked)
                    .onChange(of: isTutor) { _, newValue in
                        if newValue {
                            isSupplenza = false
                            docenteSostituitoId = ""
                            alunniSupplenza = []
                            lezioneProposta = nil
                            selectedAlunnoId = ""
                            selectedAlunniIds.removeAll()
                        } else {
                            collegaId = ""
                            lezioniCollega = []
                            selectedLezioneGroup = ""
                        }
                    }
                Text("Seleziona un collega per agganciare la sua lezione (nessuna retta per l'alunno), o lascia vuoto per registrare una riunione.")
                    .font(.system(size: 10))
                    .foregroundColor(Theme.accademiaMuted)
            }
            
            if isTutor && isInitialCreate {
                let colSelected = altriDocenti.first(where: { $0.id == collegaId })
                Button(action: { activeSubSheet = .collega }) {
                    HStack {
                        Text("Collega (Opzionale)")
                            .foregroundColor(Color(hex: 0x60A5FA))
                        Spacer()
                        Text(colSelected.map { "\($0.cognome) \($0.nome)" } ?? "Nessuno")
                            .foregroundColor(colSelected != nil ? Theme.accademiaText : Theme.accademiaMuted)
                            .lineLimit(1)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12))
                            .foregroundColor(Theme.accademiaMuted)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(PlainButtonStyle())
                .disabled(locked)
                
                if !collegaId.isEmpty {
                    if !lezioniCollega.isEmpty {
                        Picker("Lezione da affiancare", selection: $selectedLezioneGroup) {
                            Text("-- Seleziona Lezione --").tag("")
                            ForEach(lezioniCollega) { grp in
                                Text("\(String(grp.ora_inizio.prefix(5))) - \(grp.tipo_nome ?? "Lezione") (\(grp.alunni.count) alunni)")
                                    .tag(grp.id)
                            }
                        }
                        .disabled(locked)
                        .onChange(of: selectedLezioneGroup) { _, newVal in
                            handleSelectLezioneCollega(groupKey: newVal)
                        }
                    } else {
                        Text("Nessuna lezione trovata per questo collega nella data selezionata (\(dfDisplay.string(from: dataLezione))).")
                            .font(.system(size: 11))
                            .italic()
                            .foregroundColor(Color(hex: 0xF59E0B))
                    }
                }
            }
        }
        .listRowBackground(Theme.accademiaInput)
        .foregroundColor(Theme.accademiaText)
    }
    
    @ViewBuilder
    private var dettagliMateriaAlunnoSection: some View {
        let locked = effectiveReadOnly || isPaid
        let tipoSelected = localTipiLezioni.first(where: { $0.id == selectedTipoId })
            ?? (lezione.tipi_lezioni?.id == selectedTipoId ? lezione.tipi_lezioni : nil)
        
        Section(header: HStack {
            Text("Partecipanti e Materia").foregroundColor(Theme.accademiaRed)
            if loadingInitData {
                Spacer()
                ProgressView().scaleEffect(0.75)
            }
        }) {
            // Selettore Tipo Lezione via sheet dedicato (affidabile su tutte le versioni iOS)
            Button(action: { activeSubSheet = .tipoLezione }) {
                HStack {
                    Text("Tipo Lezione *")
                        .foregroundColor(Theme.accademiaText)
                    Spacer()
                    if let t = tipoSelected {
                        Text("\(t.tipo) (\(t.modalita == "Collettiva" ? "Gruppo" : "Singolo"))")
                            .foregroundColor(Theme.accademiaText)
                            .lineLimit(1)
                    } else {
                        Text("-- Seleziona --")
                            .foregroundColor(Theme.accademiaMuted)
                    }
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12))
                        .foregroundColor(Theme.accademiaMuted)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(PlainButtonStyle())
            .disabled(locked)
            
            if !isTutor {
                if !initialIsEdit && isCollettiva {
                    Button(action: { activeSubSheet = .alunniGruppo }) {
                        HStack {
                            Text("Alunni (Gruppo) *")
                                .foregroundColor(Theme.accademiaText)
                            Spacer()
                            Text("\(selectedAlunniIds.count) selezionati")
                                .foregroundColor(selectedAlunniIds.isEmpty ? Theme.accademiaMuted : Theme.accademiaRed)
                                .fontWeight(.semibold)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12))
                                .foregroundColor(Theme.accademiaMuted)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PlainButtonStyle())
                    .disabled(locked)
                } else {
                    let alunnoSelected = alunniAttivi.first(where: { $0.id == selectedAlunnoId })
                        ?? (lezione.alunni?.id == selectedAlunnoId ? lezione.alunni : nil)
                    Button(action: { activeSubSheet = .alunno }) {
                        HStack {
                            Text("Alunno *")
                                .foregroundColor(Theme.accademiaText)
                            Spacer()
                            Text(alunnoSelected.map { "\($0.cognome) \($0.nome)" } ?? "-- Seleziona Alunno --")
                                .foregroundColor(alunnoSelected != nil ? Theme.accademiaText : Theme.accademiaMuted)
                                .lineLimit(1)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12))
                                .foregroundColor(Theme.accademiaMuted)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PlainButtonStyle())
                    .disabled(locked)
                }
            }
        }
        .listRowBackground(Theme.accademiaInput)
        .foregroundColor(Theme.accademiaText)
    }
    
    @ViewBuilder
    private var pianificazioneSection: some View {
        let locked = effectiveReadOnly || isPaid
        
        Section(header: Text("Pianificazione Temporale").foregroundColor(Theme.accademiaRed)) {
            DatePicker("Data Lezione *", selection: $dataLezione, displayedComponents: .date)
                .disabled(locked)
            
            VStack(alignment: .leading, spacing: 6) {
                Toggle("Data Competenza (Opzionale)", isOn: $useDataCompetenza)
                    .disabled(locked)
                if useDataCompetenza {
                    DatePicker("Seleziona data riferimento", selection: $dataCompetenza, displayedComponents: .date)
                        .disabled(locked)
                }
                Text("Usa questo campo per le lezioni di recupero se vuoi associare gli sconti/pacchetti a una specifica settimana passata.")
                    .font(.system(size: 10))
                    .italic()
                    .foregroundColor(Color(hex: 0x93C5FD).opacity(0.8))
            }
            
            DatePicker("Ora Inizio", selection: $oraInizio, displayedComponents: .hourAndMinute)
                .disabled(locked)
            
            HStack {
                Text("Durata (min)")
                Spacer()
                Text(durata.isEmpty ? "-" : "\(durata) min")
                    .foregroundColor(Theme.accademiaMuted)
            }
        }
        .listRowBackground(Theme.accademiaInput)
        .foregroundColor(Theme.accademiaText)
    }
    
    @ViewBuilder
    private var statoNoteSection: some View {
        Section(header: Text("Stato e Note").foregroundColor(Theme.accademiaRed)) {
            Picker("Stato Lezione", selection: $stato) {
                Text("Pianificata 📅").tag("Pianificata")
                Text("Svolta ✅").tag("Svolta")
                Text("Alunno Assente ❌").tag("Alunno Assente")
                Text("Docente Assente ❌").tag("Docente Assente")
            }
            .disabled(effectiveReadOnly || isRecurring)
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Note / Argomento")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(Theme.accademiaMuted)
                TextField("Aggiungi eventuali dettagli sulla lezione...", text: $note, axis: .vertical)
                    .lineLimit(3...6)
                    .disabled(effectiveReadOnly)
                    .foregroundColor(Theme.accademiaText)
            }
        }
        .listRowBackground(Theme.accademiaInput)
        .foregroundColor(Theme.accademiaText)
    }
    
    @ViewBuilder
    private var opzioniRicorrenzaSection: some View {
        if !initialIsEdit && !effectiveReadOnly {
            Section(header: Text("Ricorrenza").foregroundColor(Theme.accademiaRed)) {
                Toggle("Ripeti lezione (Ricorsiva)", isOn: $isRecurring)
                    .onChange(of: isRecurring) { _, newValue in
                        if newValue { stato = "Pianificata" }
                    }
                if isRecurring {
                    Picker("Frequenza", selection: $recurrenceType) {
                        Text("Ogni settimana").tag("weekly")
                        Text("Ogni 2 sett.").tag("biweekly")
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    
                    Text("La lezione verrà inserita in automatico fino a fine anno con stato \"Pianificata\". Data di competenza ignorata.")
                        .font(.system(size: 10))
                        .foregroundColor(Theme.accademiaMuted)
                }
            }
            .listRowBackground(Theme.accademiaInput)
            .foregroundColor(Theme.accademiaText)
        }
    }
    
    @ViewBuilder
    private var azioniEliminazioneSection: some View {
        if isEdit && !isPendingDelete {
            Section {
                Button(action: handleDeleteClick) {
                    HStack {
                        Image(systemName: "trash")
                        Text("Richiedi Eliminazione")
                    }
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(Color(hex: 0xF87171))
                    .frame(maxWidth: .infinity)
                }
            }
            .listRowBackground(Color(hex: 0x7F1D1D).opacity(0.28))
        }
    }
    
    // MARK: - Sheet Richiesta Eliminazione
    private var richiestaEliminazioneSheet: some View {
        NavigationStack {
            ZStack {
                Theme.accademiaDark.ignoresSafeArea()
                Form {
                    Section {
                        Text("La lezione non verrà eliminata subito: la richiesta verrà inviata alla segreteria/gestione per l'approvazione.")
                            .font(.system(size: 12))
                            .foregroundColor(Theme.accademiaMuted)
                    }
                    .listRowBackground(Theme.accademiaInput)
                    
                    if activeRecurrenceGroupId != nil {
                        Section(header: Text("Ambito della richiesta").foregroundColor(Color(hex: 0xF59E0B))) {
                            Picker("Ambito", selection: $deleteRequestScope) {
                                Text("Solo questa lezione").tag("single")
                                Text("Questa e tutte le successive della serie").tag("future")
                            }
                            .pickerStyle(.inline)
                            .labelsHidden()
                        }
                        .listRowBackground(Theme.accademiaInput)
                    }
                    
                    Section(header: Text("Motivazione / Note *").foregroundColor(Color(hex: 0xFCD34D))) {
                        TextField("Specifica il motivo della richiesta di eliminazione...", text: $motivoEliminazione, axis: .vertical)
                            .lineLimit(3...6)
                            .foregroundColor(Theme.accademiaText)
                        if motivoEliminazione.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Text("Campo obbligatorio: inserisci una motivazione per inviare la richiesta.")
                                .font(.system(size: 11))
                                .foregroundColor(Color(hex: 0xF59E0B))
                        }
                    }
                    .listRowBackground(Theme.accademiaInput)
                }
                .scrollContentBackground(.hidden)
                .navigationTitle("Richiedi Eliminazione")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button("Annulla") { activeSubSheet = nil }
                            .foregroundColor(Theme.accademiaMuted)
                    }
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button(saving ? "Invio..." : "Invia Richiesta") {
                            Task { await executeRequestDelete() }
                        }
                        .bold()
                        .foregroundColor(Color(hex: 0xF59E0B))
                        .disabled(saving || motivoEliminazione.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
        .tint(Color(hex: 0xF59E0B))
    }
    
    // MARK: - Risoluzione Blindata school_id (con fallback da docenti)
    func resolveSchoolIdIfNeeded() async -> String? {
        if let existing = effectiveSchoolId {
            if resolvedSchoolId == nil { resolvedSchoolId = existing }
            return existing
        }
        guard let docId = lezione.docente_id, !docId.isEmpty else { return nil }
        do {
            let rows: [DocenteSchoolIdRef] = try await supabase.from("docenti")
                .select("school_id")
                .eq("id", value: docId)
                .execute()
                .value
            if let sid = cleanSchoolId(rows.first?.school_id) {
                resolvedSchoolId = sid
                return sid
            }
        } catch {
            print("Errore fallback school_id docente: \(error)")
        }
        return nil
    }
    
    // MARK: - Caricamento Iniziale Protetto (eseguito una sola volta)
    func setupInitialDataOnce() async {
        guard !hasInitialized else { return }
        hasInitialized = true
        loadingInitData = true
        defer { loadingInitData = false }
        
        let currentSchoolId = await resolveSchoolIdIfNeeded()
        
        // 1. Verifica / carica gli alunni associati al docente corrente
        if let docId = lezione.docente_id, !docId.isEmpty {
            do {
                let assoc: [ModalAssocAlunnoRef] = try await supabase.from("associazioni")
                    .select("alunni(id, nome, cognome, stato)")
                    .eq("docente_id", value: docId)
                    .execute()
                    .value
                var uniqueMap: [String: AlunnoRef] = [:]
                for item in assoc {
                    if let a = item.alunni {
                        uniqueMap[a.id] = AlunnoRef(id: a.id, nome: a.nome, cognome: a.cognome, stato: a.stato ?? "Attivo")
                    }
                }
                localAlunni = uniqueMap.values.sorted {
                    let cmp = $0.cognome.localizedCaseInsensitiveCompare($1.cognome)
                    return cmp == .orderedSame
                        ? $0.nome.localizedCaseInsensitiveCompare($1.nome) == .orderedAscending
                        : cmp == .orderedAscending
                }
            } catch {
                print("Errore fetch alunni associati docente: \(error)")
            }
        }
        
        // 2. Verifica / carica i tipi lezione abilitati per il docente (identico a ModalEvento.jsx)
        if let docId = lezione.docente_id, !docId.isEmpty, let sid = currentSchoolId {
            do {
                let competenze: [CompetenzaRef] = try await supabase.from("docenti_tipi_lezioni")
                    .select("tipo_lezione_id")
                    .eq("docente_id", value: docId)
                    .execute()
                    .value
                let competenzeIds = competenze.map { $0.tipo_lezione_id }
                if !competenzeIds.isEmpty {
                    let lezioniData: [TipiLezioni] = try await supabase.from("tipi_lezioni")
                        .select()
                        .eq("school_id", value: sid)
                        .eq("attivo", value: true)
                        .in("id", values: competenzeIds)
                        .order("tipo", ascending: true)
                        .execute()
                        .value
                    localTipiLezioni = lezioniData
                    if !isEdit && lezioniData.count == 1 && selectedTipoId.isEmpty {
                        selectedTipoId = lezioniData[0].id
                        if let d = lezioniData[0].durata_minuti {
                            durata = "\(d)"
                        }
                    }
                } else {
                    localTipiLezioni = []
                }
            } catch {
                print("Errore fetch tipi_lezioni docente: \(error)")
            }
        }
        
        // 3. Carica elenco docenti della scuola (per Supplenza e Codocenza)
        do {
            var docQuery = supabase.from("docenti").select("id, nome, cognome, stato")
            if let sid = currentSchoolId { docQuery = docQuery.eq("school_id", value: sid) }
            let docs: [DocenteRef] = try await docQuery.execute().value
            tuttiDocenti = docs.sorted {
                let cmp = $0.cognome.localizedCaseInsensitiveCompare($1.cognome)
                return cmp == .orderedSame
                    ? $0.nome.localizedCaseInsensitiveCompare($1.nome) == .orderedAscending
                    : cmp == .orderedAscending
            }
        } catch {
            print("Errore fetch docenti scuola: \(error)")
        }
        
        // 4. Anno accademico corrente e data_fine per ricorrenze
        do {
            var aaQuery = supabase.from("anni_accademici").select().eq("is_current", value: true)
            if let sid = currentSchoolId { aaQuery = aaQuery.eq("school_id", value: sid) }
            let aaList: [AnnoAccademico] = try await aaQuery.execute().value
            let aa = aaList.first
            
            let currentAnno = aa?.anno ?? getCurrentAcademicYear()
            annoAccademicoCorrente = currentAnno
            if let fineStr = aa?.data_fine, let fineDate = dfDate.date(from: String(fineStr.prefix(10))) {
                dataFineCalculated = fineDate
            } else {
                let endYear = currentAnno.split(separator: "/").last.map(String.init) ?? "\(Calendar.current.component(.year, from: Date()) + 1)"
                dataFineCalculated = dfDate.date(from: "\(endYear)-06-30")
            }
        } catch {
            let currentAnno = getCurrentAcademicYear()
            annoAccademicoCorrente = currentAnno
            let endYear = currentAnno.split(separator: "/").last.map(String.init) ?? "\(Calendar.current.component(.year, from: Date()) + 1)"
            dataFineCalculated = dfDate.date(from: "\(endYear)-06-30")
        }
        
        if isSupplenza && !docenteSostituitoId.isEmpty {
            await loadAlunniSupplenza()
        }
    }
    
    func loadAlunniSupplenza() async {
        guard isSupplenza && !docenteSostituitoId.isEmpty else {
            alunniSupplenza = []
            return
        }
        do {
            let assoc: [ModalAssocAlunnoRef] = try await supabase.from("associazioni")
                .select("alunni(id, nome, cognome, stato)")
                .eq("docente_id", value: docenteSostituitoId)
                .execute()
                .value
            var uniqueMap: [String: AlunnoRef] = [:]
            for item in assoc {
                if let a = item.alunni {
                    uniqueMap[a.id] = AlunnoRef(id: a.id, nome: a.nome, cognome: a.cognome, stato: a.stato ?? "Attivo")
                }
            }
            alunniSupplenza = uniqueMap.values.sorted {
                let cmp = $0.cognome.localizedCaseInsensitiveCompare($1.cognome)
                return cmp == .orderedSame
                    ? $0.nome.localizedCaseInsensitiveCompare($1.nome) == .orderedAscending
                    : cmp == .orderedAscending
            }
        } catch {
            print("Errore loadAlunniSupplenza: \(error)")
        }
    }
    
    func cercaLezioneDaSostituire() async {
        guard isInitialCreate, isSupplenza, !docenteSostituitoId.isEmpty, !selectedAlunnoId.isEmpty, !lezioneAgganciata else {
            if isInitialCreate && (!isSupplenza || selectedAlunnoId.isEmpty) {
                lezioneProposta = nil
            }
            return
        }
        do {
            var query = supabase.from("registro")
                .select("id, ora_inizio, durata_minuti, tipo_lezione_id, note, stato_lezione, recurrence_group_id, tipi_lezioni(tipo)")
                .eq("docente_id", value: docenteSostituitoId)
                .eq("alunno_id", value: selectedAlunnoId)
                .eq("data_lezione", value: dfDate.string(from: dataLezione))
            if let sid = effectiveSchoolId {
                query = query.eq("school_id", value: sid)
            }
            let res: [LezionePropostaSupplenza] = try await query.execute().value
            lezioneProposta = res.first
        } catch {
            print("Errore ricerca lezione da sostituire: \(error)")
        }
    }
    
    func handleConfermaSostituzione() {
        guard let proposta = lezioneProposta else { return }
        activeEventId = proposta.id
        oraInizio = dfTimeRead.date(from: proposta.ora_inizio)
            ?? dfTimeShort.date(from: String(proposta.ora_inizio.prefix(5)))
            ?? oraInizio
        if let d = proposta.durata_minuti { durata = "\(d)" }
        if let tId = proposta.tipo_lezione_id { selectedTipoId = tId }
        if let n = proposta.note, !n.isEmpty { note = n }
        stato = proposta.stato_lezione
        activeRecurrenceGroupId = proposta.recurrence_group_id
        lezioneProposta = nil
        lezioneAgganciata = true
    }
    
    func fetchLezioniCollega() async {
        guard isTutor, !collegaId.isEmpty, isInitialCreate else {
            lezioniCollega = []
            selectedLezioneGroup = ""
            return
        }
        do {
            let res: [LezioneCollegaRecord] = try await supabase.from("registro")
                .select("id, ora_inizio, durata_minuti, tipo_lezione_id, note, alunni(nome, cognome), tipi_lezioni(tipo)")
                .eq("docente_id", value: collegaId)
                .eq("data_lezione", value: dfDate.string(from: dataLezione))
                .neq("stato_lezione", value: "Docente Assente")
                .execute()
                .value
            
            var grouped: [String: LezioneCollegaGruppo] = [:]
            for lez in res {
                let key = "\(lez.ora_inizio)-\(lez.tipo_lezione_id ?? "")"
                var currentAlunni = grouped[key]?.alunni ?? []
                if let al = lez.alunni {
                    let fullName = "\(al.cognome ?? "") \(al.nome ?? "")".trimmingCharacters(in: .whitespaces)
                    if !fullName.isEmpty { currentAlunni.append(fullName) }
                }
                grouped[key] = LezioneCollegaGruppo(
                    id: key,
                    ora_inizio: lez.ora_inizio,
                    durata_minuti: lez.durata_minuti,
                    tipo_lezione_id: lez.tipo_lezione_id,
                    tipo_nome: lez.tipi_lezioni?.tipo,
                    alunni: currentAlunni
                )
            }
            lezioniCollega = grouped.values.sorted { $0.ora_inizio < $1.ora_inizio }
            selectedLezioneGroup = ""
        } catch {
            print("Errore fetch lezioni collega: \(error)")
        }
    }
    
    func handleSelectLezioneCollega(groupKey: String) {
        guard !groupKey.isEmpty, let selected = lezioniCollega.first(where: { $0.id == groupKey }) else { return }
        let collega = tuttiDocenti.first(where: { $0.id == collegaId })
        let nomeCollega = collega.map { "\($0.cognome) \($0.nome)" } ?? "Collega"
        let elencoAlunni = selected.alunni.isEmpty ? "Nessun alunno specificato" : selected.alunni.joined(separator: ", ")
        let notaCodocenza = "Codocenza con \(nomeCollega) - Alunni presenti: \(elencoAlunni)"
        
        oraInizio = dfTimeRead.date(from: selected.ora_inizio)
            ?? dfTimeShort.date(from: String(selected.ora_inizio.prefix(5)))
            ?? oraInizio
        if let d = selected.durata_minuti { durata = "\(d)" }
        if let tId = selected.tipo_lezione_id { selectedTipoId = tId }
        if !note.contains("Codocenza con") {
            note = note.isEmpty ? notaCodocenza : "\(notaCodocenza)\n\n\(note)"
        }
    }
    
    func isValid() -> Bool {
        if selectedTipoId.isEmpty { return false }
        if isSupplenza && docenteSostituitoId.isEmpty { return false }
        if !isTutor {
            if !isEdit && isCollettiva && selectedAlunniIds.isEmpty { return false }
            if (isEdit || !isCollettiva) && selectedAlunnoId.isEmpty { return false }
        }
        return true
    }
    
    func handlePreSubmit() async {
        guard !effectiveReadOnly else { return }
        if selectedTipoId.isEmpty { errorMsg = "Devi selezionare un Tipo Lezione."; return }
        if isSupplenza && docenteSostituitoId.isEmpty { errorMsg = "Seleziona il Docente Assente da sostituire."; return }
        if !isTutor {
            if !isEdit && isCollettiva && selectedAlunniIds.isEmpty { errorMsg = "Seleziona almeno un alunno per il gruppo."; return }
            if (isEdit || !isCollettiva) && selectedAlunnoId.isEmpty { errorMsg = "Seleziona un alunno."; return }
        }
        
        // Blocco Anti-Doppione (identico a ModalEvento.jsx)
        if !isTutor {
            let alunniDaControllare = (!isEdit && isCollettiva) ? Array(selectedAlunniIds) : [selectedAlunnoId]
            let validIds = alunniDaControllare.filter { !$0.isEmpty }
            if !validIds.isEmpty {
                do {
                    let oraStr = "\(dfTimeShort.string(from: oraInizio)):00"
                    let conflitti: [ConflittoLezioneRecord] = try await supabase.from("registro")
                        .select("id, alunno_id, docenti(nome, cognome)")
                        .in("alunno_id", values: validIds)
                        .eq("data_lezione", value: dfDate.string(from: dataLezione))
                        .eq("ora_inizio", value: oraStr)
                        .eq("tipo_lezione_id", value: selectedTipoId)
                        .neq("id", value: activeEventId ?? "00000000-0000-0000-0000-000000000000")
                        .neq("stato_lezione", value: "Docente Assente")
                        .execute()
                        .value
                    
                    if let primo = conflitti.first {
                        let nomeCollega = "\(primo.docenti?.cognome ?? "") \(primo.docenti?.nome ?? "")".trimmingCharacters(in: .whitespaces)
                        errorMsg = "ATTENZIONE: Risulta già una lezione di questa materia a quest'ora per gli alunni selezionati (Docente Titolare: \(nomeCollega)).\n\nSe state facendo lezione insieme, spunta l'opzione \"Attività Tutor / Codocenza / Riunione\", seleziona il collega e aggancia la sua lezione per non generare doppie rette."
                        return
                    }
                } catch {
                    print("Errore verifica conflitti: \(error)")
                }
            }
        }
        
        if isEdit {
            if initialIsEdit && ["Svolta", "Alunno Assente", "Docente Assente"].contains(lezione.stato_lezione) {
                showPastWarning = true
                return
            }
            checkRecurrenceAndSave()
        } else {
            await executeSave(mode: "single")
        }
    }
    
    func checkRecurrenceAndSave() {
        if activeRecurrenceGroupId != nil {
            let isConsuntivazione = lezione.stato_lezione == "Pianificata" && stato != "Pianificata"
            if isConsuntivazione {
                Task { await executeSave(mode: "single") }
            } else {
                showRecurrencePrompt = true
            }
        } else {
            Task { await executeSave(mode: "single") }
        }
    }
    
    func executeSave(mode: String) async {
        saving = true
        showPastWarning = false
        showRecurrencePrompt = false
        
        let finalSchoolId = await resolveSchoolIdIfNeeded()
        if !isEdit && finalSchoolId == nil {
            saving = false
            errorMsg = "Impossibile determinare la scuola associata al docente. Riprova o effettua nuovamente il login."
            return
        }
        
        let alunniSelezionati: [String?] = isTutor
            ? [nil]
            : ((!isEdit && isCollettiva) ? Array(selectedAlunniIds) : [selectedAlunnoId])
        
        let baseDocenteId = lezione.docente_id
        let baseDocSostituito = isSupplenza ? docenteSostituitoId : nil
        let baseOra = "\(dfTimeShort.string(from: oraInizio)):00"
        let baseDurata = Int(durata) ?? 60
        let baseStato = (isRecurring && !isEdit) ? "Pianificata" : stato
        let baseDataCompetenza: String? = useDataCompetenza ? dfDate.string(from: dataCompetenza) : nil
        let effectiveAnno = annoAccademicoCorrente.isEmpty ? getCurrentAcademicYear() : annoAccademicoCorrente
        
        do {
            if isEdit, let targetId = activeEventId {
                if mode == "future", let recGroupId = activeRecurrenceGroupId {
                    let futurePayload = RegistroFutureUpdate(
                        school_id: finalSchoolId,
                        docente_id: baseDocenteId,
                        docente_sostituito_id: baseDocSostituito,
                        tipo_lezione_id: selectedTipoId,
                        alunno_id: isTutor ? nil : selectedAlunnoId,
                        ora_inizio: baseOra,
                        durata_minuti: baseDurata,
                        note: note,
                        stato_lezione: baseStato,
                        contabilizza_docente: contabilizzaDocente,
                        anno_accademico: effectiveAnno,
                        data_competenza: baseDataCompetenza
                    )
                    try await supabase.from("registro")
                        .update(futurePayload)
                        .eq("recurrence_group_id", value: recGroupId)
                        .gte("data_lezione", value: String(lezione.data_lezione.prefix(10)))
                        .lte("importo_saldato", value: 0)
                        .execute()
                } else {
                    let updatePayload = RegistroInsertUpdate(
                        id: targetId,
                        school_id: finalSchoolId,
                        docente_id: baseDocenteId,
                        docente_sostituito_id: baseDocSostituito,
                        tipo_lezione_id: selectedTipoId,
                        alunno_id: isTutor ? nil : selectedAlunnoId,
                        ora_inizio: baseOra,
                        durata_minuti: baseDurata,
                        note: note,
                        stato_lezione: baseStato,
                        contabilizza_docente: contabilizzaDocente,
                        anno_accademico: effectiveAnno,
                        data_lezione: dfDate.string(from: dataLezione),
                        data_competenza: baseDataCompetenza,
                        recurrence_group_id: activeRecurrenceGroupId
                    )
                    try await supabase.from("registro")
                        .update(updatePayload)
                        .eq("id", value: targetId)
                        .execute()
                }
            } else {
                var payloads: [RegistroInsertUpdate] = []
                for alId in alunniSelezionati {
                    if isRecurring, let endDate = dataFineCalculated {
                        let newGroupId = UUID().uuidString.lowercased()
                        var currDate = Calendar.current.startOfDay(for: dataLezione)
                        let endDay = Calendar.current.startOfDay(for: endDate)
                        let daysStep = recurrenceType == "biweekly" ? 14 : 7
                        
                        while currDate <= endDay {
                            payloads.append(RegistroInsertUpdate(
                                id: UUID().uuidString.lowercased(),
                                school_id: finalSchoolId,
                                docente_id: baseDocenteId,
                                docente_sostituito_id: baseDocSostituito,
                                tipo_lezione_id: selectedTipoId,
                                alunno_id: alId,
                                ora_inizio: baseOra,
                                durata_minuti: baseDurata,
                                note: note,
                                stato_lezione: "Pianificata",
                                contabilizza_docente: contabilizzaDocente,
                                anno_accademico: effectiveAnno,
                                data_lezione: dfDate.string(from: currDate),
                                data_competenza: nil,
                                recurrence_group_id: newGroupId
                            ))
                            guard let next = Calendar.current.date(byAdding: .day, value: daysStep, to: currDate) else { break }
                            currDate = next
                        }
                    } else {
                        payloads.append(RegistroInsertUpdate(
                            id: UUID().uuidString.lowercased(),
                            school_id: finalSchoolId,
                            docente_id: baseDocenteId,
                            docente_sostituito_id: baseDocSostituito,
                            tipo_lezione_id: selectedTipoId,
                            alunno_id: alId,
                            ora_inizio: baseOra,
                            durata_minuti: baseDurata,
                            note: note,
                            stato_lezione: baseStato,
                            contabilizza_docente: contabilizzaDocente,
                            anno_accademico: effectiveAnno,
                            data_lezione: dfDate.string(from: dataLezione),
                            data_competenza: baseDataCompetenza,
                            recurrence_group_id: nil
                        ))
                    }
                }
                if !payloads.isEmpty {
                    try await supabase.from("registro").insert(payloads).execute()
                }
            }
            onSave()
        } catch {
            errorMsg = "Errore durante il salvataggio: \(error.localizedDescription)"
        }
        saving = false
    }
    
    // MARK: - Richiesta / Annullamento Eliminazione (Docente)
    func handleDeleteClick() {
        if isPaid {
            errorMsg = "Operazione Annullata: Lezione già coperta da un pagamento o abbuono."
            return
        }
        motivoEliminazione = ""
        deleteRequestScope = "single"
        activeSubSheet = .richiestaEliminazione
    }
    
    func executeRequestDelete() async {
        let motivoPulito = motivoEliminazione.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !motivoPulito.isEmpty, let targetId = activeEventId else { return }
        
        saving = true
        do {
            let isoNow = ISO8601DateFormatter().string(from: Date())
            let payload = RichiestaEliminazioneUpdate(
                richiesta_eliminazione: true,
                motivo_eliminazione: motivoPulito,
                richiesta_eliminazione_at: isoNow
            )
            
            if deleteRequestScope == "future", let recGroupId = activeRecurrenceGroupId {
                let checkData: [ImportoSaldatoCheck] = try await supabase.from("registro")
                    .select("id")
                    .eq("recurrence_group_id", value: recGroupId)
                    .gte("data_lezione", value: String(lezione.data_lezione.prefix(10)))
                    .gt("importo_saldato", value: 0)
                    .execute()
                    .value
                
                if !checkData.isEmpty {
                    activeSubSheet = nil
                    errorMsg = "Impossibile richiedere l'eliminazione della serie: alcune lezioni risultano già coperte da un pagamento o abbuono."
                    saving = false
                    return
                }
                
                try await supabase.from("registro")
                    .update(payload)
                    .eq("recurrence_group_id", value: recGroupId)
                    .gte("data_lezione", value: String(lezione.data_lezione.prefix(10)))
                    .execute()
            } else {
                let checkData: [ImportoSaldatoCheck] = try await supabase.from("registro")
                    .select("importo_saldato")
                    .eq("id", value: targetId)
                    .execute()
                    .value
                
                if let primo = checkData.first, (primo.importo_saldato ?? 0.0) > 0.0 {
                    activeSubSheet = nil
                    errorMsg = "Operazione Annullata: Lezione già coperta da un pagamento o abbuono."
                    saving = false
                    return
                }
                
                try await supabase.from("registro")
                    .update(payload)
                    .eq("id", value: targetId)
                    .execute()
            }
            
            activeSubSheet = nil
            onSave()
        } catch {
            activeSubSheet = nil
            errorMsg = "Errore durante l'invio della richiesta: \(error.localizedDescription)"
        }
        saving = false
    }
    
    func handleCancelDeleteRequestClick() {
        if activeRecurrenceGroupId != nil {
            showCancelRequestSeriesDialog = true
        } else {
            showCancelRequestConfirm = true
        }
    }
    
    func executeResetDeleteRequest(mode: String) async {
        guard let targetId = activeEventId else { return }
        saving = true
        do {
            let resetPayload = RichiestaEliminazioneUpdate(
                richiesta_eliminazione: false,
                motivo_eliminazione: nil,
                richiesta_eliminazione_at: nil
            )
            
            if mode == "future", let recGroupId = activeRecurrenceGroupId {
                try await supabase.from("registro")
                    .update(resetPayload)
                    .eq("recurrence_group_id", value: recGroupId)
                    .gte("data_lezione", value: String(lezione.data_lezione.prefix(10)))
                    .eq("richiesta_eliminazione", value: true)
                    .execute()
            } else {
                try await supabase.from("registro")
                    .update(resetPayload)
                    .eq("id", value: targetId)
                    .execute()
            }
            onSave()
        } catch {
            errorMsg = "Errore durante il ripristino: \(error.localizedDescription)"
        }
        saving = false
    }
    
    func formatTimestampIT(_ isoStr: String?) -> String? {
        guard let s = isoStr, !s.isEmpty else { return nil }
        let isoFrac = ISO8601DateFormatter()
        isoFrac.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let isoStd = ISO8601DateFormatter()
        isoStd.formatOptions = [.withInternetDateTime]
        guard let date = isoFrac.date(from: s) ?? isoStd.date(from: s) else { return nil }
        let out = DateFormatter()
        out.locale = Locale(identifier: "it_IT")
        out.dateFormat = "dd/MM/yyyy HH:mm"
        return out.string(from: date)
    }
}

// MARK: - Sheet Selettore Tipo Lezione
struct TipoLezionePickerSheet: View {
    let tipiLezioni: [TipiLezioni]
    @Binding var selectedId: String
    var onSelect: (TipiLezioni) -> Void
    var onClose: () -> Void
    
    var body: some View {
        NavigationStack {
            ZStack {
                Theme.accademiaDark.ignoresSafeArea()
                if tipiLezioni.isEmpty {
                    Text("Nessuna tipologia di lezione abilitata per questo docente.")
                        .font(.system(size: 14))
                        .foregroundColor(Theme.accademiaMuted)
                        .multilineTextAlignment(.center)
                        .padding(24)
                } else {
                    List {
                        ForEach(tipiLezioni) { t in
                            Button(action: { onSelect(t) }) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(t.tipo)
                                            .font(.system(size: 15, weight: selectedId == t.id ? .bold : .medium))
                                            .foregroundColor(selectedId == t.id ? Theme.accademiaRed : Theme.accademiaText)
                                        HStack(spacing: 8) {
                                            Text(t.modalita == "Collettiva" ? "Gruppo" : "Singolo")
                                                .font(.system(size: 11))
                                                .foregroundColor(Theme.accademiaMuted)
                                            if let d = t.durata_minuti {
                                                Text("• \(d) min")
                                                    .font(.system(size: 11))
                                                    .foregroundColor(Theme.accademiaMuted)
                                            }
                                        }
                                    }
                                    Spacer()
                                    if selectedId == t.id {
                                        Image(systemName: "checkmark")
                                            .foregroundColor(Theme.accademiaRed)
                                    }
                                }
                                .contentShape(Rectangle())
                            }
                            .listRowBackground(Theme.accademiaInput)
                        }
                    }
                    .scrollContentBackground(.hidden)
                }
            }
            .navigationTitle("Tipo Lezione")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Chiudi") { onClose() }
                        .foregroundColor(Theme.accademiaMuted)
                }
            }
        }
        .preferredColorScheme(.dark)
        .tint(Theme.accademiaRed)
    }
}

// MARK: - Sheet Selettori con Ricerca + Filtro Inattivi (equivalenti a SearchableDropdown)
struct SearchableOption: Identifiable, Hashable {
    let id: String
    let label: String
    let stato: String
}

struct SearchableSingleSelectSheet: View {
    let title: String
    let emptyHint: String
    let options: [SearchableOption]
    @Binding var selectedId: String
    var onClose: () -> Void
    
    @State private var searchText = ""
    @State private var showInactive = false
    
    private var filtered: [SearchableOption] {
        options.filter { opt in
            let matchSearch = searchText.isEmpty || opt.label.localizedCaseInsensitiveContains(searchText)
            let isActive = opt.stato.caseInsensitiveCompare("Attivo") == .orderedSame
            let isCurrent = opt.id == selectedId
            return matchSearch && (showInactive || isActive || isCurrent)
        }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                VStack(spacing: 8) {
                    HStack {
                        Image(systemName: "magnifyingglass").foregroundColor(Theme.accademiaMuted)
                        TextField("Cerca...", text: $searchText)
                            .foregroundColor(Theme.accademiaText)
                            .autocapitalization(.none)
                        if !searchText.isEmpty {
                            Button(action: { searchText = "" }) {
                                Image(systemName: "xmark.circle.fill").foregroundColor(Theme.accademiaMuted)
                            }
                        }
                    }
                    .padding(10)
                    .background(Theme.accademiaInput)
                    .cornerRadius(10)
                    
                    Toggle("Mostra inattivi", isOn: $showInactive)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(Theme.accademiaMuted)
                }
                .padding()
                .background(Theme.accademiaCard)
                
                List {
                    Button(action: { selectedId = ""; onClose() }) {
                        HStack {
                            Text("-- Nessuna Selezione --").foregroundColor(Theme.accademiaMuted)
                            Spacer()
                            if selectedId.isEmpty {
                                Image(systemName: "checkmark").foregroundColor(Theme.accademiaRed)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .listRowBackground(Theme.accademiaInput)
                    
                    if filtered.isEmpty {
                        Text(options.isEmpty ? emptyHint : "Nessun risultato.")
                            .font(.system(size: 13))
                            .italic()
                            .foregroundColor(Theme.accademiaMuted)
                            .listRowBackground(Theme.accademiaDark)
                    } else {
                        ForEach(filtered) { opt in
                            Button(action: { selectedId = opt.id; onClose() }) {
                                HStack {
                                    Text(opt.label)
                                        .foregroundColor(selectedId == opt.id ? Theme.accademiaRed : Theme.accademiaText)
                                        .fontWeight(selectedId == opt.id ? .bold : .regular)
                                    Spacer()
                                    if opt.stato.caseInsensitiveCompare("Attivo") != .orderedSame {
                                        Text(opt.stato)
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundColor(Theme.accademiaMuted)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.gray.opacity(0.5), lineWidth: 1))
                                    }
                                    if selectedId == opt.id {
                                        Image(systemName: "checkmark").foregroundColor(Theme.accademiaRed)
                                    }
                                }
                                .contentShape(Rectangle())
                            }
                            .listRowBackground(Theme.accademiaInput)
                        }
                    }
                }
                .scrollContentBackground(.hidden)
                .background(Theme.accademiaDark)
            }
            .background(Theme.accademiaDark.ignoresSafeArea())
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Chiudi") { onClose() }
                        .foregroundColor(Theme.accademiaMuted)
                }
            }
        }
        .preferredColorScheme(.dark)
        .tint(Theme.accademiaRed)
    }
}

struct SearchableMultiSelectSheet: View {
    let title: String
    let options: [SearchableOption]
    @Binding var selectedIds: Set<String>
    var onClose: () -> Void
    
    @State private var searchText = ""
    @State private var showInactive = false
    
    private var filtered: [SearchableOption] {
        options.filter { opt in
            let matchSearch = searchText.isEmpty || opt.label.localizedCaseInsensitiveContains(searchText)
            let isActive = opt.stato.caseInsensitiveCompare("Attivo") == .orderedSame
            let isSelected = selectedIds.contains(opt.id)
            return matchSearch && (showInactive || isActive || isSelected)
        }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                VStack(spacing: 8) {
                    HStack {
                        Image(systemName: "magnifyingglass").foregroundColor(Theme.accademiaMuted)
                        TextField("Cerca alunno...", text: $searchText)
                            .foregroundColor(Theme.accademiaText)
                            .autocapitalization(.none)
                        if !searchText.isEmpty {
                            Button(action: { searchText = "" }) {
                                Image(systemName: "xmark.circle.fill").foregroundColor(Theme.accademiaMuted)
                            }
                        }
                    }
                    .padding(10)
                    .background(Theme.accademiaInput)
                    .cornerRadius(10)
                    
                    Toggle("Mostra inattivi", isOn: $showInactive)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(Theme.accademiaMuted)
                }
                .padding()
                .background(Theme.accademiaCard)
                
                List {
                    if filtered.isEmpty {
                        Text("Nessun alunno trovato.")
                            .font(.system(size: 13))
                            .italic()
                            .foregroundColor(Theme.accademiaMuted)
                            .listRowBackground(Theme.accademiaDark)
                    } else {
                        ForEach(filtered) { opt in
                            let isSel = selectedIds.contains(opt.id)
                            Button(action: {
                                if isSel { selectedIds.remove(opt.id) }
                                else { selectedIds.insert(opt.id) }
                            }) {
                                HStack {
                                    Text(opt.label).foregroundColor(Theme.accademiaText)
                                    Spacer()
                                    if opt.stato.caseInsensitiveCompare("Attivo") != .orderedSame {
                                        Text(opt.stato)
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundColor(Theme.accademiaMuted)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.gray.opacity(0.5), lineWidth: 1))
                                    }
                                    Image(systemName: isSel ? "checkmark.circle.fill" : "circle")
                                        .foregroundColor(isSel ? Theme.accademiaRed : Theme.accademiaMuted)
                                }
                                .contentShape(Rectangle())
                            }
                            .listRowBackground(Theme.accademiaInput)
                        }
                    }
                }
                .scrollContentBackground(.hidden)
                .background(Theme.accademiaDark)
            }
            .background(Theme.accademiaDark.ignoresSafeArea())
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Conferma (\(selectedIds.count))") { onClose() }
                        .bold()
                        .foregroundColor(Theme.accademiaRed)
                }
            }
        }
        .preferredColorScheme(.dark)
        .tint(Theme.accademiaRed)
    }
}
