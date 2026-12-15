import SwiftUI
import Supabase

// MARK: - Modelli di Supporto Docente
struct DDUtenteDashboardData: Codable {
    let id: String?
    let ruolo: String?
    let school_id: String?
    let link_docente_id: String?
    let link_alunno_id: String?
}

struct DDUtentePonteData: Codable {
    let alunno_id: String
}

struct DDRuoloDisponibile: Identifiable, Hashable {
    let id: String
    let label: String
    let type: String
}

// MARK: - View Principale
struct DocenteDashboardView: View {
    var onLogout: () -> Void
    var onSwitchRole: (String) -> Void = { _ in }
    
    @State private var selectedTabIndex = 0
    
    @State private var docenteId: String? = nil
    @State private var schoolId: String? = nil
    @State private var alunniList: [AlunnoRef] = []
    @State private var tipiLezioniList: [TipiLezioni] = []
    @State private var loading = true
    
    // Stati per il Multi-Profilo (solo aree mobile: Docente, Alunno, Genitore)
    @State private var activeUserProfiles: [DDRuoloDisponibile] = []
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Image("logo_pentamix")
                    .resizable()
                    .frame(width: 36, height: 36)
                    .cornerRadius(8)
                
                VStack(alignment: .leading) {
                    Text("PentamiX")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(Theme.accademiaText)
                    Text(getTabDescription())
                        .font(.system(size: 12))
                        .foregroundColor(Theme.accademiaRed)
                }
                Spacer()
                
                HStack(spacing: 16) {
                    // SELETTORE MULTI-PROFILO
                    if activeUserProfiles.count > 1 {
                        Menu {
                            ForEach(activeUserProfiles) { prof in
                                Button(action: {
                                    UserDefaults.standard.set(prof.type, forKey: "accademia_active_role")
                                    onSwitchRole(prof.type)
                                }) {
                                    Text("🔄 \(prof.label)")
                                }
                            }
                        } label: {
                            Image(systemName: "person.2.fill")
                                .foregroundColor(Theme.accademiaText)
                                .font(.system(size: 20))
                        }
                    }
                    
                    // TASTO LOGOUT
                    Button(action: {
                        Task {
                            UserDefaults.standard.removeObject(forKey: "accademia_active_role")
                            try? await supabase.auth.signOut()
                            onLogout()
                        }
                    }) {
                        Image(systemName: "rectangle.portrait.and.arrow.right")
                            .foregroundColor(Theme.accademiaRed)
                            .font(.system(size: 20))
                    }
                }
            }
            .padding()
            .background(Theme.accademiaCard)
            
            ZStack {
                Theme.accademiaDark.ignoresSafeArea()
                
                if loading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: Theme.accademiaRed))
                        .scaleEffect(1.5)
                } else if let docId = docenteId {
                    tabContent(for: docId)
                }
            }
            
            HStack {
                TabBarItem(icon: "calendar", title: "Agenda", isSelected: selectedTabIndex == 0) { selectedTabIndex = 0 }
                TabBarItem(icon: "list.bullet", title: "Registro", isSelected: selectedTabIndex == 1) { selectedTabIndex = 1 }
                TabBarItem(icon: "eurosign.circle.fill", title: "Compensi", isSelected: selectedTabIndex == 2) { selectedTabIndex = 2 }
                TabBarItem(icon: "person.2.fill", title: "Alunni", isSelected: selectedTabIndex == 3) { selectedTabIndex = 3 }
            }
            .padding(.vertical, 8)
            .background(Theme.accademiaCard)
        }
        .task {
            await fetchInitialData()
        }
    }
    
    @ViewBuilder
    private func tabContent(for docId: String) -> some View {
        switch selectedTabIndex {
        case 0:
            AgendaDocenteView(
                docenteId: docId, schoolId: schoolId, alunniList: alunniList, tipiLezioniList: tipiLezioniList
            )
        case 1:
            RegistroDocenteView(
                docenteId: docId, schoolId: schoolId, alunniList: alunniList, tipiLezioniList: tipiLezioniList
            )
        case 2:
            CompensiDocenteView(
                docenteId: docId, schoolId: schoolId
            )
        default:
            RubricaDocenteView(
                docenteId: docId,
                schoolId: schoolId,
                onAlunnoAggiunto: { nuovoAlunno in
                    let ref = AlunnoRef(
                        id: nuovoAlunno.id,
                        nome: nuovoAlunno.nome,
                        cognome: nuovoAlunno.cognome,
                        stato: nuovoAlunno.stato ?? "Attivo"
                    )
                    if let idx = self.alunniList.firstIndex(where: { $0.id == ref.id }) {
                        self.alunniList[idx] = ref
                    } else {
                        self.alunniList.append(ref)
                    }
                    self.alunniList.sort {
                        let cmp = $0.cognome.localizedCaseInsensitiveCompare($1.cognome)
                        return cmp == .orderedSame
                            ? $0.nome.localizedCaseInsensitiveCompare($1.nome) == .orderedAscending
                            : cmp == .orderedAscending
                    }
                }
            )
        }
    }
    
    func getTabDescription() -> String {
        switch selectedTabIndex {
        case 0: return "Orario Settimanale"
        case 1: return "Storico e consuntivazione"
        case 2: return "I Miei Compensi"
        case 3: return "Rubrica allievi"
        default: return ""
        }
    }
    
    func fetchInitialData() async {
        loading = true
        do {
            let user = try await supabase.auth.session.user
            let authUserId = user.id.uuidString.lowercased()
            let profili: [DDUtenteDashboardData] = try await supabase.from("utenti")
                .select("id, ruolo, school_id, link_docente_id, link_alunno_id")
                .eq("id", value: authUserId)
                .execute()
                .value
            
            guard let profilo = profili.first else {
                loading = false
                return
            }
            
            // Popolamento dinamico dei soli ruoli mobile (Docente, Alunno, Genitore)
            var ruoliList: [DDRuoloDisponibile] = []
            if let linkDoc = profilo.link_docente_id {
                ruoliList.append(DDRuoloDisponibile(id: "docente_\(linkDoc)", label: "Area Insegnante", type: "Docente"))
            }
            if let linkAlu = profilo.link_alunno_id {
                ruoliList.append(DDRuoloDisponibile(id: "alunno_\(linkAlu)", label: "Area Allievo", type: "Alunno"))
            }
            
            let ponte: [DDUtentePonteData] = (try? await supabase.from("utenti_alunni")
                .select("alunno_id")
                .eq("utente_id", value: authUserId)
                .execute()
                .value) ?? []
                
            if !ponte.isEmpty {
                ruoliList.append(DDRuoloDisponibile(id: "genitore_base", label: "Area Famiglia", type: "Genitore"))
            }
            
            self.activeUserProfiles = ruoliList
            
            // Assicuriamoci che l'utente sia un docente per caricare questa dashboard
            guard let currentDocenteId = profilo.link_docente_id, !currentDocenteId.isEmpty else {
                loading = false
                return
            }
            
            // Risoluzione blindata di school_id (da utenti, con fallback automatico da docenti)
            var resolvedSchoolId = cleanSchoolId(profilo.school_id)
            if resolvedSchoolId == nil {
                let docRows: [DocenteSchoolIdRef] = (try? await supabase.from("docenti")
                    .select("school_id")
                    .eq("id", value: currentDocenteId)
                    .execute()
                    .value) ?? []
                resolvedSchoolId = cleanSchoolId(docRows.first?.school_id)
            }
            
            guard let currentSchoolId = resolvedSchoolId else {
                loading = false
                return
            }
            
            self.docenteId = currentDocenteId
            self.schoolId = currentSchoolId
            
            let assoc: [AssociazioneDocente] = try await supabase.from("associazioni")
                .select("alunni(id, nome, cognome, stato)")
                .eq("docente_id", value: currentDocenteId)
                .execute()
                .value
            
            self.alunniList = assoc.compactMap { $0.alunni }
                .map { AlunnoRef(id: $0.id, nome: $0.nome, cognome: $0.cognome, stato: $0.stato ?? "Attivo") }
                .sorted {
                    let cmp = $0.cognome.localizedCaseInsensitiveCompare($1.cognome)
                    return cmp == .orderedSame
                        ? $0.nome.localizedCaseInsensitiveCompare($1.nome) == .orderedAscending
                        : cmp == .orderedAscending
                }
            
            // Allineato a ModalEvento.jsx: tipi_lezioni attivi della scuola filtrati per competenze del docente
            let competenze: [CompetenzaRef] = try await supabase.from("docenti_tipi_lezioni")
                .select("tipo_lezione_id")
                .eq("docente_id", value: currentDocenteId)
                .execute()
                .value
            
            let competenzeIds = competenze.map { $0.tipo_lezione_id }
            
            if !competenzeIds.isEmpty {
                let lezioniData: [TipiLezioni] = try await supabase.from("tipi_lezioni")
                    .select()
                    .eq("school_id", value: currentSchoolId)
                    .eq("attivo", value: true)
                    .in("id", values: competenzeIds)
                    .order("tipo", ascending: true)
                    .execute()
                    .value
                
                self.tipiLezioniList = lezioniData
            } else {
                self.tipiLezioniList = []
            }
            
        } catch {
            print("Errore fetch dati base docente: \(error)")
        }
        loading = false
    }
}

// MARK: - Compensi View
struct CompensiDocenteView: View {
    let docenteId: String
    let schoolId: String?
    
    @State private var loading = true
    @State private var anniAccademici: [AnnoAccademico] = []
    @State private var filtroAnno: String = ""
    
    @State private var totaleAnnuoImporto: Double = 0.0
    @State private var totaleAnnuoOre: Double = 0.0
    @State private var datiMensili: [MeseCompenso] = []
    
    @State private var meseSelezionato: MeseCompenso? = nil
    
    var body: some View {
        VStack(spacing: 16) {
            VStack(spacing: 8) {
                Text("Totale Maturato")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Theme.accademiaRed)
                Text(formatCurrency(totaleAnnuoImporto))
                    .font(.system(size: 36, weight: .bold))
                    .foregroundColor(Theme.accademiaText)
                Text("Ore totali: \(formatDecimalHours(totaleAnnuoOre))")
                    .font(.system(size: 14))
                    .foregroundColor(Theme.accademiaMuted)
                
                Menu {
                    ForEach(anniAccademici, id: \.anno) { a in
                        Button(action: { filtroAnno = a.anno }) {
                            Text(a.anno)
                        }
                    }
                } label: {
                    HStack {
                        Text(filtroAnno.isEmpty ? "Caricamento..." : filtroAnno)
                        Image(systemName: "chevron.down").font(.system(size: 12))
                    }
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(Theme.accademiaText)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Theme.accademiaCard)
                    .cornerRadius(12)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.accademiaRed.opacity(0.5), lineWidth: 1))
                }
                .padding(.top, 8)
            }
            .padding(20)
            .frame(maxWidth: .infinity)
            .background(Theme.accademiaRed.opacity(0.15))
            .cornerRadius(20)
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.accademiaRed.opacity(0.3), lineWidth: 1))
            .padding(.horizontal, 16)
            .padding(.top, 16)
            
            if loading {
                Spacer()
                ProgressView().progressViewStyle(CircularProgressViewStyle(tint: Theme.accademiaRed))
                Spacer()
            } else {
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(datiMensili) { mese in
                            let hasData = mese.importoTotale > 0 || mese.oreTotali > 0
                            Button(action: {
                                if hasData { meseSelezionato = mese }
                            }) {
                                HStack {
                                    Text(mese.nomeMese)
                                        .font(.system(size: 18, weight: .bold))
                                        .foregroundColor(hasData ? Theme.accademiaText : Theme.accademiaMuted)
                                    Spacer()
                                    VStack(alignment: .trailing) {
                                        Text(formatCurrency(mese.importoTotale))
                                            .font(.system(size: 18, weight: .bold))
                                            .foregroundColor(hasData ? Color(hex: 0x10B981) : Theme.accademiaMuted)
                                        Text(formatDecimalHours(mese.oreTotali))
                                            .font(.system(size: 12))
                                            .foregroundColor(Theme.accademiaMuted)
                                    }
                                }
                                .padding(16)
                                .background(hasData ? Theme.accademiaInput : Theme.accademiaDark)
                                .cornerRadius(16)
                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(hasData ? Color.clear : Color.gray.opacity(0.3), lineWidth: 1))
                            }
                            .disabled(!hasData)
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 80)
                }
            }
        }
        .task { await fetchAnniAccademici() }
        .task(id: filtroAnno) { await fetchCompensi() }
        .sheet(item: $meseSelezionato) { mese in
            ModalDettaglioCompensiMobile(mese: mese, onDismiss: { meseSelezionato = nil })
        }
    }
    
    func fetchAnniAccademici() async {
        let fallbackAnno = getCurrentAcademicYear()
        let cleanedSchoolId = cleanSchoolId(schoolId)
        do {
            var query = supabase.from("anni_accademici").select()
            if let sid = cleanedSchoolId { query = query.eq("school_id", value: sid) }
            let aa: [AnnoAccademico] = try await query.execute().value
            
            var unique = [String: AnnoAccademico]()
            for a in aa { unique[a.anno] = a }
            let distinctAa = unique.values.sorted { $0.anno > $1.anno }
            
            self.anniAccademici = distinctAa
            if let current = distinctAa.first(where: { $0.is_current }) {
                self.filtroAnno = current.anno
            } else {
                self.filtroAnno = distinctAa.first?.anno ?? fallbackAnno
            }
        } catch {
            let parts = fallbackAnno.split(separator: "/")
            let startY = parts.first.map(String.init) ?? "\(Calendar.current.component(.year, from: Date()))"
            let endY = parts.last.map(String.init) ?? "\(Calendar.current.component(.year, from: Date()) + 1)"
            self.filtroAnno = fallbackAnno
            self.anniAccademici = [AnnoAccademico(anno: fallbackAnno, data_inizio: "\(startY)-09-01", data_fine: "\(endY)-08-31", is_current: true, school_id: cleanedSchoolId)]
        }
    }
    
    func fetchCompensi() async {
        guard !filtroAnno.isEmpty else { return }
        loading = true
        
        do {
            let anniParts = filtroAnno.split(separator: "/")
            if anniParts.count == 2 {
                let startYear = String(anniParts[0])
                let endYear = String(anniParts[1])
                let startDate = "\(startYear)-09-01"
                let nextAcademicYearStart = "\(endYear)-09-01"
                
                let datiValidi: [CompensoRecord] = try await supabase.from("view_calcolo_compensi")
                    .select("docente_id, data_lezione, ora_inizio, durata_minuti, importo_compenso, tipo_lezione_id, stato_lezione, modalita, tipo_lezione, alunno_nome, alunno_cognome")
                    .eq("docente_id", value: docenteId)
                    .eq("contabilizza_docente", value: true)
                    .in("stato_lezione", values: ["Svolta", "Alunno Assente"])
                    .gte("data_lezione", value: startDate)
                    .lt("data_lezione", value: nextAcademicYearStart)
                    .order("data_lezione", ascending: true)
                    .order("ora_inizio", ascending: true)
                    .limit(10000)
                    .execute()
                    .value
                
                var mappaMesi: [Int: MeseCompenso] = [:]
                for (num, nome) in mesiStandardNomi {
                    mappaMesi[num] = MeseCompenso(numeroMese: num, nomeMese: nome)
                }
                
                var lezioniCollettivePagate = Set<String>()
                var gTotalImporto = 0.0
                var gTotalOre = 0.0
                
                for riga in datiValidi {
                    let meseStr = riga.data_lezione.count >= 7 ? String(riga.data_lezione.prefix(7).suffix(2)) : "1"
                    let meseIndex = Int(meseStr) ?? 1
                    
                    var pagaQuestoRecord = true
                    if riga.modalita == "Collettiva" {
                        let key = "\(riga.docente_id ?? "")_\(riga.data_lezione)_\(riga.ora_inizio)_\(riga.tipo_lezione_id ?? "")"
                        if lezioniCollettivePagate.contains(key) {
                            pagaQuestoRecord = false
                        } else {
                            lezioniCollettivePagate.insert(key)
                        }
                    }
                    
                    let ore = Double(riga.durata_minuti ?? 0) / 60.0
                    let importo = pagaQuestoRecord ? (riga.importo_compenso ?? 0.0) : 0.0
                    
                    if pagaQuestoRecord {
                        mappaMesi[meseIndex]?.oreTotali += ore
                        mappaMesi[meseIndex]?.importoTotale += importo
                        gTotalOre += ore
                        gTotalImporto += importo
                    }
                    
                    let nomeAlunno = "\(riga.alunno_cognome ?? "") \(riga.alunno_nome ?? "")".trimmingCharacters(in: .whitespaces)
                    let finalNome = nomeAlunno.isEmpty ? "N/D" : nomeAlunno
                    
                    let dettaglio = DettaglioLezioneCompenso(
                        dataLezione: riga.data_lezione,
                        alunno: finalNome,
                        tipoLezione: riga.tipo_lezione ?? "N/D",
                        stato: riga.stato_lezione,
                        importo: pagaQuestoRecord ? importo : 0.0,
                        durataMinuti: riga.durata_minuti ?? 0,
                        isCollettivaDuplicato: !pagaQuestoRecord
                    )
                    
                    mappaMesi[meseIndex]?.lezioni.append(dettaglio)
                }
                
                self.totaleAnnuoImporto = gTotalImporto
                self.totaleAnnuoOre = gTotalOre
                
                let order = [9, 10, 11, 12, 1, 2, 3, 4, 5, 6, 7, 8]
                var resultMesi: [MeseCompenso] = []
                for m in order {
                    if let meseObj = mappaMesi[m] {
                        resultMesi.append(meseObj)
                    }
                }
                self.datiMensili = resultMesi
            }
        } catch { print("Errore fetch compensi: \(error)") }
        loading = false
    }
}

// MARK: - Modale Dettaglio Compensi Mobile
struct ModalDettaglioCompensiMobile: View {
    let mese: MeseCompenso
    var onDismiss: () -> Void
    
    var lezioniOrdinate: [DettaglioLezioneCompenso] {
        mese.lezioni.sorted { $0.dataLezione < $1.dataLezione }
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                Theme.accademiaDark.ignoresSafeArea()
                
                VStack(spacing: 16) {
                    HStack {
                        VStack(alignment: .leading) {
                            Text("Dettaglio \(mese.nomeMese)").font(.system(size: 20, weight: .bold)).foregroundColor(Theme.accademiaText)
                            Text("\(formatDecimalHours(mese.oreTotali)) - \(formatCurrency(mese.importoTotale))").font(.system(size: 14)).foregroundColor(Color(hex: 0x10B981))
                        }
                        Spacer()
                    }.padding(.horizontal, 16).padding(.top, 16)
                    
                    if lezioniOrdinate.isEmpty {
                        Spacer()
                        Text("Nessuna lezione retribuita in questo mese.").foregroundColor(Theme.accademiaMuted)
                        Spacer()
                    } else {
                        ScrollView {
                            VStack(spacing: 8) {
                                ForEach(lezioniOrdinate) { evt in
                                    dettaglioRow(evt)
                                }
                            }.padding(.horizontal, 16).padding(.bottom, 20)
                        }
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: onDismiss) { Image(systemName: "xmark").foregroundColor(Theme.accademiaMuted) }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
    
    private func dettaglioRow(_ evt: DettaglioLezioneCompenso) -> some View {
        let dfInput = DateFormatter()
        dfInput.locale = Locale(identifier: "en_US_POSIX")
        dfInput.dateFormat = "yyyy-MM-dd"
        let dfOutput = DateFormatter()
        dfOutput.locale = Locale(identifier: "it_IT")
        dfOutput.dateFormat = "dd/MM/yyyy"
        
        let dateStr = dfInput.date(from: String(evt.dataLezione.prefix(10))).map { dfOutput.string(from: $0) } ?? evt.dataLezione
        
        return HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text("\(dateStr) - \(evt.alunno)")
                    .font(.system(size: 14, weight: .bold)).foregroundColor(Theme.accademiaText)
                Text("\(evt.tipoLezione) (\(evt.durataMinuti) min)")
                    .font(.system(size: 11)).foregroundColor(Theme.accademiaMuted)
                Text(evt.stato.uppercased())
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(evt.stato == "Svolta" ? Color(hex: 0x10B981) : Color(hex: 0xF59E0B))
                    .padding(.top, 4)
            }
            Spacer()
            
            if evt.isCollettivaDuplicato {
                Text("Incl. nel gruppo")
                    .font(.system(size: 11, weight: .regular, design: .serif))
                    .italic()
                    .foregroundColor(Theme.accademiaMuted)
            } else {
                Text(formatCurrency(evt.importo))
                    .font(.system(size: 16, weight: .bold)).foregroundColor(Color(hex: 0x10B981))
            }
        }
        .padding(12)
        .background(Theme.accademiaInput)
        .cornerRadius(12)
    }
}

// MARK: - Registro View
struct RegistroDocenteView: View {
    let docenteId: String
    let schoolId: String?
    let alunniList: [AlunnoRef]
    let tipiLezioniList: [TipiLezioni]
    
    @State private var lezioni: [LezioneCompleta] = []
    @State private var loading = true
    @State private var statoFilter = "Pianificate"
    @State private var showFilters = false
    @State private var editingLezione: LezioneCompleta? = nil
    
    let stati = ["Tutti gli stati", "Pianificate", "Svolta", "Alunno Assente", "Docente Assente", "Elim. in attesa"]
    let displayFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "it_IT")
        df.dateFormat = "dd/MM/yyyy"
        return df
    }()
    let queryFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "yyyy-MM-dd"
        return df
    }()
    
    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                HStack {
                    Button(action: { showFilters.toggle() }) {
                        HStack {
                            Image(systemName: "line.3.horizontal.decrease").foregroundColor(Theme.accademiaMuted)
                            Text("Filtri (\(statoFilter))").foregroundColor(Theme.accademiaText).font(.system(size: 13))
                        }.padding(8).background(Theme.accademiaInput).cornerRadius(8)
                    }
                    Spacer()
                }.padding(16)
                
                if showFilters {
                    VStack(alignment: .leading) {
                        Text("Filtro Stato").font(.system(size: 12)).foregroundColor(Theme.accademiaMuted)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack {
                                ForEach(stati, id: \.self) { stato in
                                    Text(stato).font(.system(size: 12)).padding(.horizontal, 12).padding(.vertical, 8)
                                        .background(statoFilter == stato ? Theme.accademiaRed : Theme.accademiaCard)
                                        .foregroundColor(Theme.accademiaText).cornerRadius(16)
                                        .onTapGesture { statoFilter = stato }
                                }
                            }
                        }
                    }.padding(16).background(Theme.accademiaInput).cornerRadius(12).padding(.horizontal, 16)
                }
                
                registroListContent
            }
        }
        .task(id: statoFilter) { await fetchRegistro() }
        .sheet(item: $editingLezione) { lezione in
            ModalEventoDialog(
                lezione: lezione, schoolId: schoolId, alunniList: alunniList, tipiLezioniList: tipiLezioniList,
                onDismiss: { editingLezione = nil },
                onSave: { Task { await fetchRegistro(); editingLezione = nil } }
            )
        }
    }
    
    @ViewBuilder
    private var registroListContent: some View {
        if loading {
            Spacer(); ProgressView().progressViewStyle(CircularProgressViewStyle(tint: Theme.accademiaRed)); Spacer()
        } else if lezioni.isEmpty {
            Spacer(); Text("Nessuna lezione trovata.").foregroundColor(Theme.accademiaMuted); Spacer()
        } else {
            ScrollView {
                VStack(spacing: 8) {
                    ForEach(lezioni, id: \.id) { l in
                        registroRow(for: l)
                    }
                }.padding(16)
            }
        }
    }
    
    private func registroRow(for l: LezioneCompleta) -> some View {
        let datePrefix = String(l.data_lezione.prefix(10))
        let safeDate = queryFormatter.date(from: datePrefix) ?? Date()
        let todayStr = queryFormatter.string(from: Date())
        let isPastOrToday = datePrefix <= todayStr
        let isPendingDelete = l.richiesta_eliminazione == true
        
        return Button(action: { editingLezione = l }) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text("\(displayFormatter.string(from: safeDate)) - \(String(l.ora_inizio.prefix(5)))")
                            .font(.system(size: 12, weight: .bold)).foregroundColor(Theme.accademiaMuted)
                        if let comp = l.data_competenza, !comp.isEmpty, let compDate = queryFormatter.date(from: String(comp.prefix(10))) {
                            Text("Rif: \(displayFormatter.string(from: compDate))")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(Color(hex: 0x60A5FA))
                        }
                    }
                    Text(l.alunni != nil ? "\(l.alunni!.cognome) \(l.alunni!.nome)" : "Attività / Riunione")
                        .font(.system(size: 15, weight: .bold)).foregroundColor(Theme.accademiaText).multilineTextAlignment(.leading)
                    Text(l.tipi_lezioni?.tipo ?? "").font(.system(size: 12)).foregroundColor(Theme.accademiaMuted)
                    HStack(spacing: 8) {
                        if l.docente_sostituito_id != nil {
                            Text("Supplenza")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(Color(hex: 0xF59E0B))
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
                }
                Spacer()
                
                if l.stato_lezione == "Pianificata" && isPastOrToday && !isPendingDelete {
                    HStack(spacing: 8) {
                        Button(action: { updateStato(id: l.id!, stato: "Svolta") }) {
                            Image(systemName: "checkmark").foregroundColor(Color(hex: 0x10B981)).frame(width: 36, height: 36)
                                .background(Color(hex: 0x10B981).opacity(0.2)).cornerRadius(8)
                        }.buttonStyle(PlainButtonStyle())
                        Button(action: { updateStato(id: l.id!, stato: "Alunno Assente") }) {
                            Image(systemName: "xmark").foregroundColor(Theme.accademiaRed).frame(width: 36, height: 36)
                                .background(Theme.accademiaRed.opacity(0.2)).cornerRadius(8)
                        }.buttonStyle(PlainButtonStyle())
                    }
                } else {
                    Text(l.stato_lezione)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(colorForStato(l.stato_lezione))
                }
            }
            .padding(12)
            .background(isPendingDelete ? Color(hex: 0x78350F).opacity(0.22) : Theme.accademiaInput)
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isPendingDelete ? Color(hex: 0xD97706).opacity(0.6) : Color.clear, lineWidth: 1)
            )
        }.buttonStyle(PlainButtonStyle())
    }
    
    func colorForStato(_ stato: String) -> Color {
        switch stato {
        case "Svolta": return Color(hex: 0x10B981)
        case "Pianificata": return Color(hex: 0x60A5FA)
        case "Alunno Assente": return Color(hex: 0xF59E0B)
        default: return Theme.accademiaRed
        }
    }
    
    func fetchRegistro() async {
        loading = true
        do {
            var query = supabase.from("registro")
                .select("id, data_lezione, data_competenza, ora_inizio, durata_minuti, stato_lezione, alunno_id, tipo_lezione_id, docente_id, school_id, importo_saldato, note, docente_sostituito_id, recurrence_group_id, contabilizza_docente, richiesta_eliminazione, motivo_eliminazione, richiesta_eliminazione_at, tipi_lezioni(id, tipo, modalita, colore_hex, durata_minuti), alunni(id, nome, cognome, stato)")
                .eq("docente_id", value: docenteId)
            
            if statoFilter == "Pianificate" {
                query = query.eq("stato_lezione", value: "Pianificata")
            } else if statoFilter == "Elim. in attesa" {
                query = query.eq("richiesta_eliminazione", value: true)
            } else if statoFilter != "Tutti gli stati" {
                query = query.eq("stato_lezione", value: statoFilter)
            }
            
            let result: [LezioneCompleta] = try await query.execute().value
            self.lezioni = Array(result.sorted { ($0.data_lezione + $0.ora_inizio) < ($1.data_lezione + $1.ora_inizio) }.prefix(100))
        } catch { print("Errore fetch registro: \(error)") }
        loading = false
    }
    
    func updateStato(id: String, stato: String) {
        Task {
            do {
                try await supabase.from("registro").update(StatoLezioneUpdate(stato_lezione: stato)).eq("id", value: id).execute()
                await fetchRegistro()
            } catch { print("Errore aggiornamento stato: \(error)") }
        }
    }
}
