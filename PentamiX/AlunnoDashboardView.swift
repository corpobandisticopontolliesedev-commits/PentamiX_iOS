import SwiftUI
import Supabase

// MARK: - Modelli di Supporto DB (Sicuri JSON)
struct ADUtenteAlunno: Codable { let alunno_id: String }
struct ADScuolaDB: Codable { let nome: String?; let logo_url: String? }
struct ADAlunnoQuery: Codable, Identifiable, Hashable {
    let id: String
    let nome: String?
    let cognome: String?
    let numero_tessera: String?
    let data_nascita: String?
    let stato: String?
    let school_id: String?
}
struct ADAnnoRes: Codable {
    let anno: String
    let quota_iscrizione: Double?
    let school_id: String?
    let is_current: Bool?
}
struct ADDocenteDB: Codable { let id: String; let nome: String?; let cognome: String? }
struct ADTipoLezioneDB: Codable { let id: String?; let tipo: String?; let modalita: String? }
struct ADRegistroDB: Codable, Identifiable {
    let id: String
    let alunno_id: String?
    let docente_id: String?
    let data_lezione: String
    let data_competenza: String?
    let ora_inizio: String?
    let durata_minuti: Int?
    let importo_saldato: Double?
    let stato_lezione: String?
    let tipo_lezione_id: String?
    let tipi_lezioni: ADTipoLezioneDB?
    let note: String?
    let school_id: String?
}
struct ADTariffaDB: Codable { let tipo_lezione: String; let costo: Double?; let school_id: String? }
struct ADPacchettoRuleDB: Codable {
    let id: String?
    let nome_pacchetto: String?
    let tipo_pacchetto: String?
    let tipo_lezione: String?
    let tipo_lezione_a: String?
    let tipo_lezione_b: String?
    let numero_lezioni: Int?
    let num_lezioni_totali: Int?
    let lezioni_totali: Int?
    let lezioni_pagate: Int?
    let costo_pacchetto: Double?
    let sconto_percentuale: Double?
    let sconto: Double?
    let school_id: String?
    let descrizione: String?
}
struct ADPagamentoDB: Codable {
    let id: String
    let alunno_id: String?
    let docente_id: String?
    let importo: Double?
    let tipologia: String?
    let metodo_pagamento: String?
    let data_pagamento: String?
    let data_inizio_validita_pacchetto: String?
    let note: String?
    let stato: String?
    let anno_accademico: String?
    let pacchetto_id: String?
}
struct ADDettaglioPagDB: Codable { let pagamento_id: String; let registro_id: String; let importo_coperto: Double? }
struct ADUtenteDashboardData: Codable {
    let id: String?
    let ruolo: String?
    let school_id: String?
    let link_docente_id: String?
    let link_alunno_id: String?
}
struct ADRuoloDisponibileAlunno: Identifiable, Hashable { let id: String; let label: String; let type: String }

// MARK: - Modelli Contabili UI
let AD_MESI_COLONNE: [(val: Int, label: String)] = [
    (9, "SET"), (10, "OTT"), (11, "NOV"), (12, "DIC"),
    (1, "GEN"), (2, "FEB"), (3, "MAR"), (4, "APR"),
    (5, "MAG"), (6, "GIU"), (7, "LUG")
]
let AD_NOMI_MESI_ESTESI: [Int: String] = [
    0: "Iscrizione", 1: "Gennaio", 2: "Febbraio", 3: "Marzo",
    4: "Aprile", 5: "Maggio", 6: "Giugno", 7: "Luglio",
    8: "Agosto", 9: "Settembre", 10: "Ottobre", 11: "Novembre", 12: "Dicembre"
]

struct ADCellaContabile { var dovuto: Double = 0.0; var pagato: Double = 0.0 }

struct ADPacchettoInfoUI: Identifiable {
    let nome: String
    let corrente: Int
    let totale: Int
    let isOmaggio: Bool
    var chiave: String = ""
    var id: String { chiave.isEmpty ? nome : chiave }
}

struct ADDocenteRiepilogoUI: Identifiable {
    let id: String
    let nome: String
    var mesi: [Int: ADCellaContabile] = [:]
    var totale: ADCellaContabile = ADCellaContabile()
}

struct ADBorsellinoDettaglioUI { let pagamentoId: String; let importoCoperto: Double }

struct ADEventoElaboratoUI {
    let id: String
    let alunno_id: String?
    let docente_id: String?
    let data_lezione: String
    let data_competenza: String?
    let ora_inizio: String?
    var durata_minuti: Int = 60
    let stato_lezione: String?
    let tipo_lezione: String?
    var modalita: String? = nil
    var importo_saldato_db: Double = 0.0
    let note: String?
    let school_id: String?
    var is_virtual: Bool = false
    var costo_calcolato: Double = 0.0
    var descrizione_sconto: String? = nil
    var dettaglio_settimana: String? = nil
    var is_coperta_pacchetto: Bool = false
    var pacchetto_info: ADPacchettoInfoUI? = nil
    var is_coperta_borsellino: Bool = false
    var importo_borsellino: Double = 0.0
    var sconto_borsellino: Double = 0.0
    var borsellino_dettagli: [ADBorsellinoDettaglioUI] = []
    var saldato_effettivo: Double = 0.0
}

struct ADDettaglioModalItemUI: Identifiable {
    let id = UUID()
    let dataRaw: String
    let dataDisplay: String
    let desc: String
    var note: String? = nil
    let docenteNome: String
    var statoLezione: String? = nil
    let importoCalcolato: Double
    let importoSaldatoCalc: Double
    var isDiscount: Bool = false
    var isVirtual: Bool = false
    var isCopertaPacchetto: Bool = false
    var pacchettoInfo: ADPacchettoInfoUI? = nil
    var isCopertaBorsellino: Bool = false
    var importoBorsellino: Double = 0.0
    var abbuonoApplicato: Double = 0.0
}

struct ADContabilitaRisultato {
    var elaborati: [ADEventoElaboratoUI] = []
    var credito: Double = 0.0
    var iscrizione = ADCellaContabile()
    var mesi: [Int: ADCellaContabile] = [:]
    var totale = ADCellaContabile()
    var saldo: Double = 0.0
    var pacchettiAttivi: [ADPacchettoInfoUI] = []
    var docenti: [ADDocenteRiepilogoUI] = []
}

// MARK: - Helper
func adGetCurrentAcademicYear() -> String {
    let cal = Calendar.current
    let now = Date()
    let year = cal.component(.year, from: now)
    let month = cal.component(.month, from: now)
    let startYear = month >= 9 ? year : (year - 1)
    return "\(startYear)/\(startYear + 1)"
}

func adFormatAmount(_ val: Double) -> String {
    let formatter = NumberFormatter()
    formatter.locale = Locale(identifier: "it_IT")
    formatter.numberStyle = .decimal
    formatter.minimumFractionDigits = 2
    formatter.maximumFractionDigits = 2
    return formatter.string(from: NSNumber(value: val)) ?? String(format: "%.2f", val)
}

func adFormatDateIT(_ dateStr: String?) -> String {
    guard let s = dateStr, !s.isEmpty, s != "-" else { return "-" }
    let prefix10 = String(s.prefix(10))
    let inFmt = DateFormatter()
    inFmt.locale = Locale(identifier: "en_US_POSIX")
    inFmt.dateFormat = "yyyy-MM-dd"
    guard let d = inFmt.date(from: prefix10) else { return prefix10 }
    let outFmt = DateFormatter()
    outFmt.locale = Locale(identifier: "it_IT")
    outFmt.dateFormat = "dd/MM/yyyy"
    return outFmt.string(from: d)
}

func adFormatDayMonth(_ dateStr: String?) -> String {
    guard let s = dateStr, !s.isEmpty, s != "-" else { return "-" }
    let prefix10 = String(s.prefix(10))
    let inFmt = DateFormatter()
    inFmt.locale = Locale(identifier: "en_US_POSIX")
    inFmt.dateFormat = "yyyy-MM-dd"
    guard let d = inFmt.date(from: prefix10) else { return prefix10 }
    let outFmt = DateFormatter()
    outFmt.locale = Locale(identifier: "it_IT")
    outFmt.dateFormat = "dd/MM"
    return outFmt.string(from: d)
}

func adDataRif(_ dataLezione: String, _ dataCompetenza: String?) -> String {
    if let comp = dataCompetenza, !comp.trimmingCharacters(in: .whitespaces).isEmpty {
        return comp
    }
    return dataLezione
}

func adDataDisplay(_ data: String, _ comp: String?) -> String {
    var s = adFormatDateIT(data)
    if let c = comp, !c.trimmingCharacters(in: .whitespaces).isEmpty {
        s += " (Rif: \(adFormatDateIT(c)))"
    }
    return s
}

/// Allineato a JavaScript Math.round(v * 100) / 100
func adRound2(_ v: Double) -> Double {
    return floor(v * 100.0 + 0.5) / 100.0
}

func adMese(_ dateStr: String, defaultValue: Int = 1) -> Int {
    guard dateStr.count >= 7 else { return defaultValue }
    let start = dateStr.index(dateStr.startIndex, offsetBy: 5)
    let end = dateStr.index(dateStr.startIndex, offsetBy: 7)
    return Int(dateStr[start..<end]) ?? defaultValue
}

func adStatoAttivo(_ s: String?) -> Bool {
    return s == "Svolta" || s == "Alunno Assente" || s == "Saldato"
}

func adIsAbbuonoPayment(_ p: ADPagamentoDB?) -> Bool {
    guard let p = p else { return false }
    let tipoOrig = p.tipologia ?? ""
    if tipoOrig == "Sconto Iscrizione" { return false }
    let tipoLow = tipoOrig.lowercased()
    let metodoLow = (p.metodo_pagamento ?? "").lowercased()
    return tipoOrig == "Abbuono / Sconto" || tipoLow.contains("abbuono") || tipoLow.contains("sconto") || metodoLow.contains("abbuono")
}

func adIsPagamentoLezioni(_ p: ADPagamentoDB) -> Bool {
    if p.stato == "Pending" { return false }
    let t = (p.tipologia ?? "").lowercased()
    return (t == "lezioni" || t == "lezione") && p.pacchetto_id == nil
}

func adResolveCost(_ ev: ADEventoElaboratoUI, _ prezzi: [String: Double]) -> Double {
    if ev.is_virtual { return ev.costo_calcolato }
    guard let tipo = ev.tipo_lezione else { return 0.0 }
    if let sid = ev.school_id, !sid.isEmpty, let c = prezzi["\(sid)_\(tipo)"] { return c }
    return prezzi[tipo] ?? 0.0
}

func adImportoEvento(_ ev: ADEventoElaboratoUI, _ prezzi: [String: Double]) -> Double {
    if ev.is_virtual { return ev.costo_calcolato }
    if ev.stato_lezione == "Pianificata" || ev.stato_lezione == "Docente Assente" { return 0.0 }
    if ev.is_coperta_pacchetto && ev.pacchetto_info?.isOmaggio == true { return 0.0 }
    return adResolveCost(ev, prezzi)
}

struct ADIsoWeekInfo { let weekKey: String; let weekNumber: Int }

func adIsoWeekInfo(_ dateStr: String) -> ADIsoWeekInfo {
    let p10 = String(dateStr.prefix(10))
    let cal = Calendar(identifier: .iso8601)
    let fmt = DateFormatter()
    fmt.locale = Locale(identifier: "en_US_POSIX")
    fmt.timeZone = cal.timeZone
    fmt.dateFormat = "yyyy-MM-dd"
    guard let d = fmt.date(from: p10) else { return ADIsoWeekInfo(weekKey: p10, weekNumber: 1) }
    let week = cal.component(.weekOfYear, from: d)
    let year = cal.component(.yearForWeekOfYear, from: d)
    return ADIsoWeekInfo(weekKey: String(format: "%04d-W%02d", year, week), weekNumber: week)
}

func adSortStabile(_ arr: [ADEventoElaboratoUI]) -> [ADEventoElaboratoUI] {
    return arr.enumerated().sorted { a, b in
        if a.element.data_lezione != b.element.data_lezione { return a.element.data_lezione < b.element.data_lezione }
        return a.offset < b.offset
    }.map { $0.element }
}

func adNuovoDocenteUI(id: String, nome: String) -> ADDocenteRiepilogoUI {
    var d = ADDocenteRiepilogoUI(id: id, nome: nome)
    for m in AD_MESI_COLONNE { d.mesi[m.val] = ADCellaContabile() }
    return d
}

// MARK: - Motore Contabile (allineato 100% a DashboardAlunno.jsx + financeManager.js)

// 1. Regole "quantita" (pacchetti prepagati)
func adApplicaRegoleQuantita(_ lezioni: inout [ADEventoElaboratoUI], pacchetti: [ADPacchettoRuleDB], pagamenti: [ADPagamentoDB]) {
    let regole = pacchetti.filter { $0.tipo_pacchetto == "quantita" }
    for regola in regole {
        guard let regolaId = regola.id else { continue }
        let pagPacchetto = pagamenti
            .filter { $0.pacchetto_id == regolaId && $0.stato != "Pending" }
            .sorted { ($0.data_pagamento ?? "") < ($1.data_pagamento ?? "") }
        let numTot = regola.num_lezioni_totali ?? 0

        for pag in pagPacchetto {
            var rawStart = pag.data_pagamento ?? ""
            if let s = pag.data_inizio_validita_pacchetto, !s.trimmingCharacters(in: .whitespaces).isEmpty { rawStart = s }
            let startPrefix = String(rawStart.prefix(10))
            var coperte = 0

            var disponibili: [Int] = []
            for (i, l) in lezioni.enumerated() {
                if l.tipo_lezione == regola.tipo_lezione_a && !l.is_coperta_pacchetto && adStatoAttivo(l.stato_lezione) {
                    disponibili.append(i)
                }
            }
            disponibili.sort { a, b in
                if lezioni[a].data_lezione != lezioni[b].data_lezione { return lezioni[a].data_lezione < lezioni[b].data_lezione }
                return a < b
            }

            for idx in disponibili {
                if coperte >= numTot { break }
                if String(lezioni[idx].data_lezione.prefix(10)) < startPrefix { continue }
                lezioni[idx].is_coperta_pacchetto = true
                lezioni[idx].pacchetto_info = ADPacchettoInfoUI(
                    nome: regola.descrizione ?? "Pacchetto \(numTot) lez.",
                    corrente: coperte + 1,
                    totale: numTot > 0 ? numTot : 1,
                    isOmaggio: false
                )
                coperte += 1
            }
        }
    }
}

// 2. Regole "volume_settimanale" e "combo" (settimana ISO + minuti reali)
struct ADWeekBucket { let info: ADIsoWeekInfo; var lezioni: [ADEventoElaboratoUI] }

func adGeneraSconti(lezioni: [ADEventoElaboratoUI], pacchetti: [ADPacchettoRuleDB]) -> [ADEventoElaboratoUI] {
    var sconti: [ADEventoElaboratoUI] = []
    var used = Set<String>()
    var weeks: [String: ADWeekBucket] = [:]

    for lez in lezioni {
        let info = adIsoWeekInfo(adDataRif(lez.data_lezione, lez.data_competenza))
        if weeks[info.weekKey] == nil { weeks[info.weekKey] = ADWeekBucket(info: info, lezioni: []) }
        weeks[info.weekKey]?.lezioni.append(lez)
    }

    let regoleCombo = pacchetti.filter { $0.tipo_pacchetto == nil || $0.tipo_pacchetto == "combo" }
    let regoleVolume = pacchetti.filter { $0.tipo_pacchetto == "volume_settimanale" }

    for weekKey in weeks.keys.sorted() {
        guard let bucket = weeks[weekKey] else { continue }
        let sortedLessons = adSortStabile(bucket.lezioni)
        var volumeApplied = false

        for regola in regoleVolume {
            if volumeApplied { continue }
            let validi = sortedLessons.filter { l in
                !used.contains(l.id) && !l.is_coperta_pacchetto && adStatoAttivo(l.stato_lezione) && l.modalita != "Collettiva"
            }
            let totalMin = validi.reduce(0) { $0 + $1.durata_minuti }
            let soglia = (regola.num_lezioni_totali ?? 5) * 60
            if let first = validi.first, totalMin >= soglia {
                volumeApplied = true
                for v in validi { used.insert(v.id) }
                let dateRif = adDataRif(first.data_lezione, first.data_competenza)
                let ore = String(format: "%.1f", Double(totalMin) / 60.0)
                sconti.append(ADEventoElaboratoUI(
                    id: "sconto-vol-\(weekKey)-\(first.alunno_id ?? "")",
                    alunno_id: first.alunno_id,
                    docente_id: first.docente_id,
                    data_lezione: dateRif,
                    data_competenza: nil,
                    ora_inizio: nil,
                    stato_lezione: nil,
                    tipo_lezione: "SCONTO",
                    note: nil,
                    school_id: first.school_id,
                    is_virtual: true,
                    costo_calcolato: -abs(regola.sconto ?? 0.0),
                    descrizione_sconto: regola.descrizione ?? "Sconto Volume Settimanale",
                    dettaglio_settimana: "Sett. \(bucket.info.weekNumber) (\(ore)h indiv. totali)"
                ))
            }
        }

        if volumeApplied { continue }

        for regola in regoleCombo {
            var matchFound = true
            while matchFound {
                let candA = sortedLessons.first { l in
                    !used.contains(l.id) && l.tipo_lezione == regola.tipo_lezione_a && !l.is_coperta_pacchetto && adStatoAttivo(l.stato_lezione)
                }
                var candB: ADEventoElaboratoUI? = nil
                if let a = candA {
                    candB = sortedLessons.first { l in
                        l.id != a.id && !used.contains(l.id) && l.tipo_lezione == regola.tipo_lezione_b && !l.is_coperta_pacchetto && adStatoAttivo(l.stato_lezione)
                    }
                }
                if let a = candA, let b = candB {
                    used.insert(a.id)
                    used.insert(b.id)
                    let ref = a.data_lezione <= b.data_lezione ? a : b
                    let dateRif = adDataRif(ref.data_lezione, ref.data_competenza)
                    let dA = adFormatDayMonth(a.data_lezione)
                    let dB = adFormatDayMonth(b.data_lezione)
                    sconti.append(ADEventoElaboratoUI(
                        id: "sconto-cmb-\(weekKey)-\(a.id)-\(b.id)",
                        alunno_id: a.alunno_id,
                        docente_id: ref.docente_id,
                        data_lezione: dateRif,
                        data_competenza: nil,
                        ora_inizio: nil,
                        stato_lezione: nil,
                        tipo_lezione: "SCONTO",
                        note: nil,
                        school_id: a.school_id,
                        is_virtual: true,
                        costo_calcolato: -abs(regola.sconto ?? 0.0),
                        descrizione_sconto: regola.descrizione ?? "Sconto Combo",
                        dettaglio_settimana: "Sett. \(bucket.info.weekNumber) (Lez: \(dA) e \(dB))"
                    ))
                } else {
                    matchFound = false
                }
            }
        }
    }
    return sconti
}

// 3. Borsellino virtuale FIFO
struct ADBorsellinoSlot { let pagamentoId: String; let docenteId: String?; var credito: Double }

func adScontoNonConsumato(_ sconto: ADEventoElaboratoUI, _ residui: [String: Double]) -> Bool {
    var matches = 0
    var hasUnpaid = false
    for (id, residuo) in residui {
        if sconto.id.contains("-\(id)-") || sconto.id.hasSuffix("-\(id)") {
            matches += 1
            if residuo > 0.01 { hasUnpaid = true }
        }
    }
    return matches > 0 ? hasUnpaid : true
}

func adApplicaBorsellino(_ elaborati: inout [ADEventoElaboratoUI], pagamenti: [ADPagamentoDB], dettagli: [ADDettaglioPagDB], prezzi: [String: Double]) -> Double {
    var allocato: [String: Double] = [:]
    for d in dettagli { allocato[d.pagamento_id, default: 0.0] += (d.importo_coperto ?? 0.0) }

    var slotsTmp: [(offset: Int, pag: ADPagamentoDB, credito: Double)] = []
    for (i, p) in pagamenti.enumerated() {
        if !adIsPagamentoLezioni(p) { continue }
        let credito = adRound2((p.importo ?? 0.0) - (allocato[p.id] ?? 0.0))
        if credito > 0.01 { slotsTmp.append((offset: i, pag: p, credito: credito)) }
    }
    slotsTmp.sort { a, b in
        let dA = a.pag.data_pagamento ?? ""
        let dB = b.pag.data_pagamento ?? ""
        if dA != dB { return dA < dB }
        return a.offset < b.offset
    }
    var slots: [ADBorsellinoSlot] = slotsTmp.map {
        ADBorsellinoSlot(pagamentoId: $0.pag.id, docenteId: $0.pag.docente_id, credito: $0.credito)
    }

    var residui: [String: Double] = [:]
    for ev in elaborati where !ev.is_virtual {
        var costo = adResolveCost(ev, prezzi)
        if ev.stato_lezione == "Pianificata" || ev.stato_lezione == "Docente Assente" || ev.is_coperta_pacchetto { costo = 0.0 }
        residui[ev.id] = max(0.0, adRound2(costo - ev.importo_saldato_db))
    }

    var scontoDisp = 0.0
    for i in 0..<elaborati.count {
        if elaborati[i].is_virtual {
            if adScontoNonConsumato(elaborati[i], residui) { scontoDisp += abs(elaborati[i].costo_calcolato) }
            continue
        }
        var ev = elaborati[i]
        let costoBase = adResolveCost(ev, prezzi)
        let isAttiva = adStatoAttivo(ev.stato_lezione)
        let saldatoDB = ev.importo_saldato_db

        ev.importo_borsellino = 0.0
        ev.sconto_borsellino = 0.0
        ev.borsellino_dettagli = []

        if !isAttiva || ev.is_coperta_pacchetto {
            ev.saldato_effettivo = (ev.is_coperta_pacchetto && isAttiva) ? costoBase : saldatoDB
            elaborati[i] = ev
            continue
        }

        var residuo = max(0.0, adRound2(costoBase - saldatoDB))
        if residuo > 0.01 && !slots.isEmpty {
            let docId = ev.docente_id
            var compatibili: [Int] = []
            for si in slots.indices {
                if slots[si].credito > 0.009 && (slots[si].docenteId == nil || slots[si].docenteId == docId) {
                    compatibili.append(si)
                }
            }
            if !compatibili.isEmpty {
                if scontoDisp > 0.009 {
                    let usato = min(scontoDisp, residuo)
                    residuo = adRound2(residuo - usato)
                    scontoDisp = adRound2(scontoDisp - usato)
                    ev.sconto_borsellino = usato
                }
                for si in compatibili {
                    if residuo <= 0.009 { break }
                    let prelievo = adRound2(min(slots[si].credito, residuo))
                    if prelievo > 0.0 {
                        slots[si].credito = adRound2(slots[si].credito - prelievo)
                        residuo = adRound2(residuo - prelievo)
                        ev.importo_borsellino = adRound2(ev.importo_borsellino + prelievo)
                        ev.borsellino_dettagli.append(ADBorsellinoDettaglioUI(pagamentoId: slots[si].pagamentoId, importoCoperto: prelievo))
                    }
                }
            }
        }
        ev.saldato_effettivo = min(costoBase, adRound2(saldatoDB + ev.importo_borsellino + ev.sconto_borsellino))
        ev.is_coperta_borsellino = ev.importo_borsellino > 0.009
        elaborati[i] = ev
    }

    var erogato: [String: Double] = [:]
    for ev in elaborati {
        for bd in ev.borsellino_dettagli {
            erogato[bd.pagamentoId, default: 0.0] += bd.importoCoperto
        }
    }

    var creditoResiduo = 0.0
    for p in pagamenti where adIsPagamentoLezioni(p) {
        let imp = p.importo ?? 0.0
        let giaInDB = allocato[p.id] ?? 0.0
        let nonAllocatoDB = max(0.0, adRound2(imp - giaInDB))
        let erogatoFIFO = min(nonAllocatoDB, adRound2(erogato[p.id] ?? 0.0))
        creditoResiduo = adRound2(creditoResiduo + max(0.0, adRound2(nonAllocatoDB - erogatoFIFO)))
    }
    return creditoResiduo
}

// 4. Riepilogo mesi / docenti (identico a DashboardAlunno.jsx)
func adCostruisciRiepilogo(
    elaborati: [ADEventoElaboratoUI],
    pagamenti: [ADPagamentoDB],
    dettagli: [ADDettaglioPagDB],
    lezioniById: [String: ADRegistroDB],
    docMap: [String: String],
    prezzi: [String: Double],
    quota: Double,
    credito: Double
) -> ADContabilitaRisultato {
    var iscr = ADCellaContabile(dovuto: quota, pagato: 0.0)
    var mMap: [Int: ADCellaContabile] = [:]
    for m in AD_MESI_COLONNE { mMap[m.val] = ADCellaContabile() }
    var docMapUI: [String: ADDocenteRiepilogoUI] = [:]
    var pacchettiMap: [String: ADPacchettoInfoUI] = [:]

    var pagamentiById: [String: ADPagamentoDB] = [:]
    for p in pagamenti { pagamentiById[p.id] = p }

    for evento in elaborati {
        if evento.is_coperta_pacchetto, let pInfo = evento.pacchetto_info {
            let key = evento.tipo_lezione ?? pInfo.nome
            if pInfo.corrente == pInfo.totale {
                pacchettiMap.removeValue(forKey: key)
            } else {
                var p = pInfo
                p.chiave = key
                pacchettiMap[key] = p
            }
        }
        let mese = adMese(adDataRif(evento.data_lezione, evento.data_competenza))
        let docenteId = evento.is_virtual ? "sconti" : (evento.docente_id ?? "sconosciuto")
        if docMapUI[docenteId] == nil {
            let nome = docenteId == "sconti" ? "Sconti Applicati" : (docMap[docenteId] ?? "Docente Rimosso")
            docMapUI[docenteId] = adNuovoDocenteUI(id: docenteId, nome: nome)
        }
        let importoEvento = adImportoEvento(evento, prezzi)
        var pagatoDelta = 0.0
        if evento.is_coperta_pacchetto && importoEvento > 0.0 {
            pagatoDelta = importoEvento
        } else if evento.importo_borsellino > 0.0 {
            pagatoDelta = evento.importo_borsellino
        }

        mMap[mese]?.dovuto += importoEvento
        mMap[mese]?.pagato += pagatoDelta
        docMapUI[docenteId]?.mesi[mese]?.dovuto += importoEvento
        docMapUI[docenteId]?.mesi[mese]?.pagato += pagatoDelta
    }

    for pag in pagamenti {
        let tipOrig = pag.tipologia ?? ""
        let tipoLow = tipOrig.lowercased()
        let isScontoIscr = tipOrig == "Sconto Iscrizione"
        let isIscr = tipoLow.contains("iscrizione") && !isScontoIscr
        let isLezioni = tipoLow == "lezioni" || tipoLow == "lezione" || tipoLow.contains("pacchetto")
        let isAbb = adIsAbbuonoPayment(pag)
        let isExtra = !isIscr && !isScontoIscr && !isLezioni && !isAbb
        let imp = pag.importo ?? 0.0

        if isScontoIscr {
            iscr.dovuto -= imp
        } else if !isAbb {
            if isIscr {
                iscr.pagato += imp
            } else if isExtra {
                var mese = adMese(pag.data_pagamento ?? "")
                if mese == 8 { mese = 7 }
                mMap[mese]?.dovuto += imp
                mMap[mese]?.pagato += imp
                if docMapUI["extra"] == nil { docMapUI["extra"] = adNuovoDocenteUI(id: "extra", nome: "Eventi Extra") }
                docMapUI["extra"]?.mesi[mese]?.dovuto += imp
                docMapUI["extra"]?.mesi[mese]?.pagato += imp
            }
        }
    }

    var abbuonoAllocato: [String: Double] = [:]
    for det in dettagli {
        guard let lez = lezioniById[det.registro_id] else { continue }
        let pag = pagamentiById[det.pagamento_id]
        let mese = adMese(adDataRif(lez.data_lezione, lez.data_competenza))
        let imp = det.importo_coperto ?? 0.0

        if adIsAbbuonoPayment(pag) {
            abbuonoAllocato[det.pagamento_id, default: 0.0] += imp
            mMap[mese]?.dovuto -= imp
            if let d = lez.docente_id { docMapUI[d]?.mesi[mese]?.dovuto -= imp }
            continue
        }
        mMap[mese]?.pagato += imp
        if let d = lez.docente_id { docMapUI[d]?.mesi[mese]?.pagato += imp }
    }

    // Fallback abbuoni / sconti senza righe in dettagli_pagamento
    for pag in pagamenti {
        if !adIsAbbuonoPayment(pag) { continue }
        let residuo = adRound2((pag.importo ?? 0.0) - (abbuonoAllocato[pag.id] ?? 0.0))
        if residuo > 0.01 {
            var mese = adMese(pag.data_pagamento ?? "")
            if mese == 8 { mese = 7 }
            mMap[mese]?.dovuto -= residuo
            if docMapUI["sconti"] == nil { docMapUI["sconti"] = adNuovoDocenteUI(id: "sconti", nome: "Sconti Applicati") }
            docMapUI["sconti"]?.mesi[mese]?.dovuto -= residuo
        }
    }

    var totDov = iscr.dovuto
    var totPag = iscr.pagato
    for m in AD_MESI_COLONNE {
        totDov += mMap[m.val]?.dovuto ?? 0.0
        totPag += mMap[m.val]?.pagato ?? 0.0
    }
    let totPagConCredito = totPag + credito

    for key in Array(docMapUI.keys) {
        var dov = 0.0
        var pag = 0.0
        for m in AD_MESI_COLONNE {
            dov += docMapUI[key]?.mesi[m.val]?.dovuto ?? 0.0
            pag += docMapUI[key]?.mesi[m.val]?.pagato ?? 0.0
        }
        docMapUI[key]?.totale = ADCellaContabile(dovuto: dov, pagato: pag)
    }

    var res = ADContabilitaRisultato()
    res.elaborati = elaborati
    res.credito = credito
    res.iscrizione = iscr
    res.mesi = mMap
    res.totale = ADCellaContabile(dovuto: totDov, pagato: totPagConCredito)
    res.saldo = totDov - totPagConCredito
    res.pacchettiAttivi = pacchettiMap.values.sorted { $0.nome < $1.nome }
    res.docenti = docMapUI.values.sorted { a, b in
        let wA = a.id == "sconti" ? 1 : (a.id == "extra" ? 2 : 0)
        let wB = b.id == "sconti" ? 1 : (b.id == "extra" ? 2 : 0)
        if wA != wB { return wA < wB }
        return a.nome.localizedCaseInsensitiveCompare(b.nome) == .orderedAscending
    }
    return res
}

func adCalcolaContabilita(
    lezioni: [ADRegistroDB],
    pagamenti: [ADPagamentoDB],
    dettagli: [ADDettaglioPagDB],
    pacchetti: [ADPacchettoRuleDB],
    prezzi: [String: Double],
    docMap: [String: String],
    quotaDovuta: Double
) -> ADContabilitaRisultato {
    var lezioniWork: [ADEventoElaboratoUI] = lezioni.map { l in
        ADEventoElaboratoUI(
            id: l.id,
            alunno_id: l.alunno_id,
            docente_id: l.docente_id,
            data_lezione: l.data_lezione,
            data_competenza: l.data_competenza,
            ora_inizio: l.ora_inizio,
            durata_minuti: l.durata_minuti ?? 60,
            stato_lezione: l.stato_lezione,
            tipo_lezione: l.tipi_lezioni?.tipo,
            modalita: l.tipi_lezioni?.modalita,
            importo_saldato_db: l.importo_saldato ?? 0.0,
            note: l.note,
            school_id: l.school_id,
            saldato_effettivo: l.importo_saldato ?? 0.0
        )
    }

    adApplicaRegoleQuantita(&lezioniWork, pacchetti: pacchetti, pagamenti: pagamenti)
    let sconti = adGeneraSconti(lezioni: lezioniWork, pacchetti: pacchetti)

    let combined = lezioniWork + sconti
    var elaborati: [ADEventoElaboratoUI] = combined.enumerated().sorted { a, b in
        let dA = adDataRif(a.element.data_lezione, a.element.data_competenza)
        let dB = adDataRif(b.element.data_lezione, b.element.data_competenza)
        if dA != dB { return dA < dB }
        if a.element.is_virtual != b.element.is_virtual { return a.element.is_virtual }
        return a.offset < b.offset
    }.map { $0.element }

    let credito = adApplicaBorsellino(&elaborati, pagamenti: pagamenti, dettagli: dettagli, prezzi: prezzi)

    var lezioniById: [String: ADRegistroDB] = [:]
    for l in lezioni { lezioniById[l.id] = l }

    return adCostruisciRiepilogo(
        elaborati: elaborati,
        pagamenti: pagamenti,
        dettagli: dettagli,
        lezioniById: lezioniById,
        docMap: docMap,
        prezzi: prezzi,
        quota: quotaDovuta,
        credito: credito
    )
}

// MARK: - View Principale
struct AlunnoDashboardView: View {
    var onLogout: () -> Void
    var onSwitchRole: (String) -> Void = { _ in }

    @State private var selectedTabIndex = 0
    @State private var schoolId: String? = nil
    @State private var schoolData: ADScuolaDB? = nil
    @State private var profiliDisponibili: [ADAlunnoQuery] = []
    @State private var activeAlunnoId: String? = nil
    @State private var loadingProfilo = true
    @State private var activeUserProfiles: [ADRuoloDisponibileAlunno] = []
    @State private var refreshTrigger: Int = 0
    @State private var sharedLoadedAlunnoId: String? = nil
    @State private var sharedLezioni: [ADRegistroDB] = []
    @State private var sharedDocentiMap: [String: String] = [:]
    @State private var annoAccademicoStr: String = ""

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Image("logo_pentamix").resizable().frame(width: 36, height: 36).cornerRadius(8)
                VStack(alignment: .leading) {
                    Text("PentamiX").font(.system(size: 20, weight: .bold)).foregroundColor(Theme.accademiaText)
                    Text(getSubtitle()).font(.system(size: 11)).foregroundColor(Theme.accademiaRed)
                }
                Spacer()
                HStack(spacing: 16) {
                    if activeUserProfiles.count > 1 {
                        Menu {
                            ForEach(activeUserProfiles) { prof in
                                Button("🔄 \(prof.label)") {
                                    UserDefaults.standard.set(prof.type, forKey: "accademia_active_role")
                                    if prof.type == "Alunno" || prof.type == "Genitore" {
                                        refreshTrigger += 1
                                    }
                                    onSwitchRole(prof.type)
                                }
                            }
                        } label: {
                            Image(systemName: "person.2.fill").foregroundColor(Theme.accademiaText).font(.system(size: 20))
                        }
                    }
                    Button(action: { performLogout() }) {
                        Image(systemName: "rectangle.portrait.and.arrow.right").foregroundColor(Theme.accademiaRed).font(.system(size: 20))
                    }
                }
            }
            .padding()
            .background(Theme.accademiaCard)

            if let profiloAlunno = profiliDisponibili.first(where: { $0.id == activeAlunnoId }),
               let nome = profiloAlunno.nome, !nome.isEmpty {
                HStack(spacing: 10) {
                    if let logoStr = schoolData?.logo_url, let url = URL(string: logoStr), !logoStr.isEmpty {
                        AsyncImage(url: url) { phase in
                            switch phase {
                            case .success(let img):
                                img.resizable().scaledToFit().padding(3)
                            default:
                                Image(systemName: "book.closed.fill").foregroundColor(Theme.accademiaMuted).font(.system(size: 16))
                            }
                        }
                        .frame(width: 38, height: 38)
                        .background(Color.white.opacity(0.05))
                        .cornerRadius(8)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(hex: 0x374151), lineWidth: 1))
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Benvenuto, \(nome) \(profiloAlunno.cognome ?? "")")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(Theme.accademiaText)
                        let metaText = buildSchoolMetaSubtitle()
                        if !metaText.isEmpty {
                            Text(metaText)
                                .font(.system(size: 11))
                                .foregroundColor(Theme.accademiaMuted)
                        }
                    }
                    Spacer()
                    if profiliDisponibili.count > 1 {
                        Menu {
                            ForEach(profiliDisponibili) { prof in
                                Button("Allievo: \(prof.nome ?? "") \(prof.cognome ?? "")") {
                                    activeAlunnoId = prof.id
                                }
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "person.2.fill")
                                Text("Cambia Allievo")
                            }
                            .font(.system(size: 12, weight: .medium))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Theme.accademiaCard)
                            .foregroundColor(Theme.accademiaText)
                            .cornerRadius(8)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Theme.accademiaInput)
            }

            ZStack {
                Theme.accademiaDark.ignoresSafeArea()
                if loadingProfilo {
                    ProgressView().progressViewStyle(CircularProgressViewStyle(tint: Theme.accademiaRed))
                } else if let activeId = activeAlunnoId,
                          let profAlunno = profiliDisponibili.first(where: { $0.id == activeId }) {
                    if selectedTabIndex == 0 {
                        ContabilitaCompletaAlunnoView(
                            alunno: profAlunno,
                            schoolId: profAlunno.school_id ?? schoolId,
                            onDataLoaded: { loadedId, lez, docMap, aa, scuola in
                                self.sharedLoadedAlunnoId = loadedId
                                self.sharedLezioni = lez
                                self.sharedDocentiMap = docMap
                                self.annoAccademicoStr = aa
                                if scuola != nil { self.schoolData = scuola }
                            }
                        )
                    } else {
                        RegistroLezioniAlunnoView(
                            alunnoId: activeId,
                            alunnoNome: profAlunno.nome ?? "",
                            schoolId: profAlunno.school_id ?? schoolId,
                            annoCorrente: annoAccademicoStr.isEmpty ? adGetCurrentAcademicYear() : annoAccademicoStr,
                            preloadedAlunnoId: sharedLoadedAlunnoId,
                            preloadedLezioni: sharedLezioni,
                            preloadedDocentiMap: sharedDocentiMap
                        )
                    }
                } else {
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.circle.fill")
                            .font(.system(size: 44))
                            .foregroundColor(Color(hex: 0xEF4444))
                        Text("Nessun dato anagrafico collegato al tuo account.")
                            .font(.system(size: 14))
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                        Button(action: { performLogout() }) {
                            Text("Torna al Login")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(Color(hex: 0x1F2937))
                                .cornerRadius(8)
                        }
                    }
                }
            }

            HStack {
                TabBarItem(icon: "eurosign.circle.fill", title: "Contabilità", isSelected: selectedTabIndex == 0) {
                    selectedTabIndex = 0
                }
                TabBarItem(icon: "calendar", title: "Registro", isSelected: selectedTabIndex == 1) {
                    selectedTabIndex = 1
                }
            }
            .padding(.vertical, 8)
            .background(Theme.accademiaCard)
        }
        .task(id: refreshTrigger) { await fetchProfilo() }
    }

    func performLogout() {
        Task {
            UserDefaults.standard.removeObject(forKey: "accademia_active_role")
            try? await supabase.auth.signOut()
            onLogout()
        }
    }

    func getSubtitle() -> String {
        let base = selectedTabIndex == 0 ? "Situazione Contabile e Mesi" : "Registro Lezioni"
        return annoAccademicoStr.isEmpty ? base : "\(base) • A.A. \(annoAccademicoStr)"
    }

    func buildSchoolMetaSubtitle() -> String {
        var parts: [String] = []
        if let nomeScuola = schoolData?.nome, !nomeScuola.isEmpty {
            parts.append(nomeScuola)
        }
        if !annoAccademicoStr.isEmpty {
            parts.append("A.A. \(annoAccademicoStr)")
        }
        return parts.joined(separator: " • ")
    }

    func fetchProfilo() async {
        loadingProfilo = true
        do {
            let user = try await supabase.auth.session.user
            let profili: [ADUtenteDashboardData] = try await supabase
                .from("utenti")
                .select("id, ruolo, school_id, link_docente_id, link_alunno_id")
                .eq("id", value: user.id.uuidString)
                .execute().value
            guard let profiloBase = profili.first else {
                loadingProfilo = false
                return
            }
            self.schoolId = profiloBase.school_id

            var ruoliList: [ADRuoloDisponibileAlunno] = []
            if let ruolo = profiloBase.ruolo, ["Admin", "Gestore", "Segreteria"].contains(ruolo) {
                ruoliList.append(ADRuoloDisponibileAlunno(id: "admin_base", label: "Area \(ruolo)", type: ruolo))
            }
            if let linkDoc = profiloBase.link_docente_id {
                ruoliList.append(ADRuoloDisponibileAlunno(id: "docente_\(linkDoc)", label: "Area Insegnante", type: "Docente"))
            }
            if let linkAlu = profiloBase.link_alunno_id {
                ruoliList.append(ADRuoloDisponibileAlunno(id: "alunno_\(linkAlu)", label: "Area Allievo", type: "Alunno"))
            }

            let ponte: [ADUtenteAlunno] = (try? await supabase
                .from("utenti_alunni")
                .select("alunno_id")
                .eq("utente_id", value: user.id.uuidString)
                .execute().value) ?? []
            if !ponte.isEmpty {
                ruoliList.append(ADRuoloDisponibileAlunno(id: "genitore_base", label: "Area Famiglia (Genitore)", type: "Genitore"))
            }

            var seenRoleIds = Set<String>()
            let profiliUnivoci = ruoliList.filter { seenRoleIds.insert($0.id).inserted }
            self.activeUserProfiles = profiliUnivoci

            let storedRole = UserDefaults.standard.string(forKey: "accademia_active_role") ?? (profiloBase.ruolo ?? "Alunno")
            let activeProfile = profiliUnivoci.first(where: { $0.type == storedRole }) ?? profiliUnivoci.first
            let activeType = activeProfile?.type ?? storedRole

            var uniqueIds: Set<String> = []
            if activeType == "Alunno", let idAlunno = profiloBase.link_alunno_id {
                uniqueIds.insert(idAlunno)
            } else if activeType == "Genitore" && !ponte.isEmpty {
                for p in ponte { uniqueIds.insert(p.alunno_id) }
            } else {
                if let idAlunno = profiloBase.link_alunno_id { uniqueIds.insert(idAlunno) }
                for p in ponte { uniqueIds.insert(p.alunno_id) }
            }

            if !uniqueIds.isEmpty {
                let datiAlunni: [ADAlunnoQuery] = try await supabase
                    .from("alunni")
                    .select("id, nome, cognome, numero_tessera, data_nascita, stato, school_id")
                    .in("id", values: Array(uniqueIds))
                    .execute().value
                self.profiliDisponibili = datiAlunni.sorted { ($0.nome ?? "") < ($1.nome ?? "") }
                if !self.profiliDisponibili.contains(where: { $0.id == self.activeAlunnoId }) {
                    self.activeAlunnoId = self.profiliDisponibili.first?.id
                }
            } else {
                self.profiliDisponibili = []
                self.activeAlunnoId = nil
            }
        } catch {
            print("Errore fetch profilo: \(error)")
        }
        loadingProfilo = false
    }
}

// MARK: - Card Pacchetti Attivi
struct ADPacchettiAttiviCard: View {
    let pacchetti: [ADPacchettoInfoUI]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "shippingbox.fill").font(.system(size: 12)).foregroundColor(Color(hex: 0x60A5FA))
                Text("PACCHETTI ATTIVI").font(.system(size: 12, weight: .bold)).foregroundColor(Color(hex: 0x60A5FA))
            }
            ForEach(pacchetti) { p in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(p.nome.uppercased()).font(.system(size: 12, weight: .bold)).foregroundColor(Color(hex: 0x60A5FA))
                        Spacer()
                        Text("\(p.corrente) / \(p.totale)")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(Color(hex: 0x93C5FD))
                    }
                    HStack(spacing: 4) {
                        ForEach(0..<p.totale, id: \.self) { i in
                            RoundedRectangle(cornerRadius: 3)
                                .fill(i < p.corrente ? Color(hex: 0x3B82F6) : Color(hex: 0x1F2937))
                                .frame(width: 12, height: 12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 3)
                                        .stroke(i < p.corrente ? Color(hex: 0x60A5FA) : Color(hex: 0x4B5563), lineWidth: 1)
                                )
                        }
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(hex: 0x1E3A8A).opacity(0.35))
                .cornerRadius(8)
            }
        }
        .padding(16)
        .background(Color(hex: 0x1E3A8A).opacity(0.2))
        .cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color(hex: 0x1E40AF).opacity(0.6), lineWidth: 1))
    }
}

// MARK: - TAB 1: Contabilità
struct ContabilitaCompletaAlunnoView: View {
    let alunno: ADAlunnoQuery
    let schoolId: String?
    var onDataLoaded: (String, [ADRegistroDB], [String: String], String, ADScuolaDB?) -> Void

    @State private var loading = true
    @State private var annoCorrente = adGetCurrentAcademicYear()
    @State private var saldoDaSaldare: Double = 0.0
    @State private var creditoBorsellino: Double = 0.0
    @State private var iscrizioneCell = ADCellaContabile()
    @State private var mesiAlunno: [Int: ADCellaContabile] = [:]
    @State private var totaleAlunno = ADCellaContabile()
    @State private var docentiRiepilogo: [ADDocenteRiepilogoUI] = []
    @State private var pacchettiAttivi: [ADPacchettoInfoUI] = []
    @State private var selectedDocenteFilter: String? = nil
    @State private var showSospeso = false
    @State private var fetchError: String? = nil

    @State private var rawEventiElaborati: [ADEventoElaboratoUI] = []
    @State private var rawPagamenti: [ADPagamentoDB] = []
    @State private var rawDettagliPag: [ADDettaglioPagDB] = []
    @State private var rawLezioniMap: [String: ADRegistroDB] = [:]
    @State private var rawDocentiMap: [String: String] = [:]
    @State private var rawPrezziMap: [String: Double] = [:]
    @State private var rawQuotaBase: Double = 0.0

    @State private var showDetailModal = false
    @State private var detailModalTitle = ""
    @State private var detailModalType = "dovuto"
    @State private var detailModalItems: [ADDettaglioModalItemUI] = []

    var activeDocenteObj: ADDocenteRiepilogoUI? {
        docentiRiepilogo.first(where: { $0.id == selectedDocenteFilter })
    }

    var body: some View {
        ZStack {
            if loading {
                ProgressView().progressViewStyle(CircularProgressViewStyle(tint: Theme.accademiaRed))
            } else {
                ScrollView {
                    VStack(spacing: 16) {
                        if let err = fetchError {
                            Text(err)
                                .font(.system(size: 11))
                                .foregroundColor(Color(hex: 0xFECACA))
                                .padding(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color(hex: 0x7F1D1D).opacity(0.3))
                                .cornerRadius(8)
                        }

                        // Card Situazione Contabile
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("€").foregroundColor(Theme.accademiaRed).font(.system(size: 20, weight: .bold))
                                Text("Situazione Contabile").foregroundColor(.white).font(.system(size: 18, weight: .bold))
                            }
                            Text("Riepilogo della situazione amministrativa per \(alunno.nome ?? "").")
                                .foregroundColor(Theme.accademiaMuted)
                                .font(.system(size: 13))

                            HStack(alignment: .bottom, spacing: 8) {
                                Text("€ \(adFormatAmount(max(0.0, saldoDaSaldare)))")
                                    .foregroundColor(saldoDaSaldare > 0.01 ? Color(hex: 0xF87171) : Color(hex: 0x4ADE80))
                                    .font(.system(size: 38, weight: .bold, design: .monospaced))
                                Text("DA SALDARE")
                                    .foregroundColor(Theme.accademiaMuted)
                                    .font(.system(size: 12, weight: .bold))
                                    .padding(.bottom, 6)
                            }
                            .padding(.top, 6)

                            if saldoDaSaldare > 0.01 {
                                HStack(alignment: .top, spacing: 8) {
                                    Image(systemName: "exclamationmark.circle.fill").foregroundColor(Color(hex: 0xFCA5A5))
                                    Text("Risulta un importo da saldare. Ti ricordiamo che eventuali pagamenti recenti potrebbero non essere ancora stati contabilizzati. Tocca i dettagli mensili qui sotto per verificare.")
                                        .foregroundColor(Color(hex: 0xFECACA))
                                        .font(.system(size: 12))
                                }
                                .padding(12)
                                .background(Color(hex: 0x7F1D1D).opacity(0.25))
                                .cornerRadius(10)
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color(hex: 0x7F1D1D).opacity(0.6), lineWidth: 1))
                            }

                            if creditoBorsellino > 0.01 {
                                HStack(alignment: .top, spacing: 10) {
                                    Image(systemName: "creditcard.fill").foregroundColor(Color(hex: 0xC084FC)).font(.system(size: 20))
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Borsellino Virtuale: € \(adFormatAmount(creditoBorsellino))")
                                            .foregroundColor(Color(hex: 0xD8B4FE))
                                            .font(.system(size: 14, weight: .bold))
                                        Text("Hai un credito disponibile! Questo importo verrà scalato in automatico a copertura delle tue prossime lezioni.")
                                            .foregroundColor(Color(hex: 0xE9D5FF).opacity(0.85))
                                            .font(.system(size: 11))
                                    }
                                }
                                .padding(14)
                                .background(Color(hex: 0x581C87).opacity(0.25))
                                .cornerRadius(10)
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color(hex: 0x7E22CE).opacity(0.6), lineWidth: 1))
                            }

                            if saldoDaSaldare <= 0.01 && creditoBorsellino <= 0.01 {
                                HStack(spacing: 8) {
                                    Image(systemName: "checkmark.circle.fill").foregroundColor(Color(hex: 0x86EFAC))
                                    Text("Tutti i pagamenti risultano in regola.")
                                        .foregroundColor(Color(hex: 0x86EFAC))
                                        .font(.system(size: 12))
                                }
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color(hex: 0x14532D).opacity(0.25))
                                .cornerRadius(10)
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color(hex: 0x166534).opacity(0.6), lineWidth: 1))
                            }
                        }
                        .padding(20)
                        .background(Theme.accademiaCard)
                        .cornerRadius(16)
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color(hex: 0x1F2937), lineWidth: 1))

                        if !pacchettiAttivi.isEmpty {
                            ADPacchettiAttiviCard(pacchetti: pacchettiAttivi)
                        }

                        // Card Dettaglio Contabile Completo
                        VStack(alignment: .leading, spacing: 0) {
                            HStack {
                                HStack(spacing: 8) {
                                    Text("€").foregroundColor(Theme.accademiaRed).font(.system(size: 18, weight: .bold))
                                    Text("Dettaglio Contabile Completo").foregroundColor(.white).font(.system(size: 16, weight: .semibold))
                                }
                                Spacer()
                                if creditoBorsellino > 0.01 {
                                    HStack(spacing: 4) {
                                        Image(systemName: "creditcard.fill").font(.system(size: 10)).foregroundColor(Color(hex: 0xD8B4FE))
                                        Text("€ \(String(format: "%.0f", creditoBorsellino))")
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundColor(Color(hex: 0xE9D5FF))
                                    }
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color(hex: 0x581C87).opacity(0.6))
                                    .cornerRadius(12)
                                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(hex: 0xA855F7).opacity(0.6), lineWidth: 1))
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .background(Color(hex: 0x111827).opacity(0.6))

                            if !docentiRiepilogo.isEmpty {
                                Text("Seleziona vista (Totale Allievo o dettaglio per Docente):")
                                    .font(.system(size: 11))
                                    .foregroundColor(Theme.accademiaMuted)
                                    .padding(.horizontal, 16)
                                    .padding(.top, 12)

                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 8) {
                                        Button(action: { selectedDocenteFilter = nil }) {
                                            Text("Totale: \(alunno.cognome ?? "") \(alunno.nome ?? "")")
                                                .font(.system(size: 12, weight: .bold))
                                                .padding(.horizontal, 12)
                                                .padding(.vertical, 7)
                                                .background(selectedDocenteFilter == nil ? Theme.accademiaRed : Theme.accademiaInput)
                                                .foregroundColor(.white)
                                                .cornerRadius(8)
                                        }
                                        ForEach(docentiRiepilogo) { doc in
                                            let isSel = selectedDocenteFilter == doc.id
                                            let selCol = doc.id == "sconti" ? Color(hex: 0x166534) : (doc.id == "extra" ? Color(hex: 0x1E40AF) : Theme.accademiaRed)
                                            Button(action: { selectedDocenteFilter = doc.id }) {
                                                Text(doc.nome)
                                                    .font(.system(size: 12, weight: .medium))
                                                    .padding(.horizontal, 12)
                                                    .padding(.vertical, 7)
                                                    .background(isSel ? selCol : Theme.accademiaInput)
                                                    .foregroundColor(isSel ? .white : Theme.accademiaMuted)
                                                    .cornerRadius(8)
                                            }
                                        }
                                    }
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 8)
                                }
                            }

                            Text("Scorri i mesi e tocca D: (Dovuto) o P: (Pagato) per aprire il dettaglio.")
                                .font(.system(size: 11).italic())
                                .foregroundColor(Theme.accademiaMuted)
                                .padding(.horizontal, 16)
                                .padding(.top, 4)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 10) {
                                    if activeDocenteObj == nil {
                                        MeseCardMobileSwiftView(
                                            label: "ISCR.",
                                            cell: iscrizioneCell,
                                            isIscrizione: true,
                                            isTotal: false,
                                            showPlusPrefix: false,
                                            onTapDovuto: { openCellDetail(mese: 0, tipo: "dovuto", docenteId: nil) },
                                            onTapPagato: { openCellDetail(mese: 0, tipo: "pagato", docenteId: nil) }
                                        )
                                    }
                                    ForEach(AD_MESI_COLONNE, id: \.val) { m in
                                        let c = activeDocenteObj != nil
                                            ? (activeDocenteObj?.mesi[m.val] ?? ADCellaContabile())
                                            : (mesiAlunno[m.val] ?? ADCellaContabile())
                                        MeseCardMobileSwiftView(
                                            label: m.label,
                                            cell: c,
                                            isIscrizione: false,
                                            isTotal: false,
                                            showPlusPrefix: false,
                                            onTapDovuto: { openCellDetail(mese: m.val, tipo: "dovuto", docenteId: activeDocenteObj?.id) },
                                            onTapPagato: { openCellDetail(mese: m.val, tipo: "pagato", docenteId: activeDocenteObj?.id) }
                                        )
                                    }
                                    MeseCardMobileSwiftView(
                                        label: "TOTALE",
                                        cell: activeDocenteObj?.totale ?? totaleAlunno,
                                        isIscrizione: true,
                                        isTotal: true,
                                        showPlusPrefix: activeDocenteObj == nil,
                                        onTapDovuto: {},
                                        onTapPagato: {}
                                    )
                                }
                                .padding(16)
                            }
                        }
                        .background(Theme.accademiaCard)
                        .cornerRadius(16)
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color(hex: 0x374151), lineWidth: 1))
                    }
                    .padding(16)
                }
            }
        }
        .task(id: alunno.id) { await fetchContabilitaCompleta() }
        .sheet(isPresented: $showDetailModal) {
            ADModalDettaglioCellaSheet(title: detailModalTitle, modalType: detailModalType, items: detailModalItems)
        }
        .alert("Account Sospeso", isPresented: $showSospeso) {
            Button("Ho capito", role: .cancel) {}
        } message: {
            Text("Il tuo stato attuale risulta Sospeso. Le funzionalità della piattaforma rimangono accessibili per la consultazione, ma per eventuali chiarimenti ti preghiamo di contattare al più presto la Segreteria.")
        }
    }

    func fetchContabilitaCompleta() async {
        loading = true
        selectedDocenteFilter = nil
        fetchError = nil
        showSospeso = false

        do {
            let freshAnagrafica: [ADAlunnoQuery] = (try? await supabase
                .from("alunni")
                .select("id, nome, cognome, numero_tessera, data_nascita, stato, school_id")
                .eq("id", value: alunno.id)
                .execute().value) ?? []
            let activeAnagrafica = freshAnagrafica.first ?? alunno
            showSospeso = (activeAnagrafica.stato == "Sospeso")

            let effectiveSchoolId = activeAnagrafica.school_id ?? schoolId

            var aaQuery = supabase
                .from("anni_accademici")
                .select("anno, quota_iscrizione, school_id, is_current")
                .eq("is_current", value: true)
            if let sid = effectiveSchoolId { aaQuery = aaQuery.eq("school_id", value: sid) }
            let aaList: [ADAnnoRes] = try await aaQuery.execute().value
            let currentAA = aaList.first?.anno ?? adGetCurrentAcademicYear()
            self.annoCorrente = currentAA

            var scuolaInfo: ADScuolaDB? = nil
            if let sid = effectiveSchoolId {
                let scuoleRes: [ADScuolaDB] = (try? await supabase
                    .from("scuole")
                    .select("nome, logo_url")
                    .eq("id", value: sid)
                    .execute().value) ?? []
                scuolaInfo = scuoleRes.first
            }

            let quoteAll: [ADAnnoRes] = try await supabase
                .from("anni_accademici")
                .select("anno, quota_iscrizione, school_id")
                .eq("anno", value: currentAA)
                .execute().value
            var feeMap: [String: Double] = [:]
            for q in quoteAll { feeMap[q.school_id ?? ""] = q.quota_iscrizione ?? 0.0 }
            let feeAlunno = feeMap[activeAnagrafica.school_id ?? ""] ?? 0.0
            let feeSchool = feeMap[schoolId ?? ""] ?? 0.0
            let quotaDovuta = feeAlunno > 0.0 ? feeAlunno : (feeSchool > 0.0 ? feeSchool : (aaList.first?.quota_iscrizione ?? 0.0))
            self.rawQuotaBase = quotaDovuta

            let parts = currentAA.split(separator: "/")
            let defaultStartYear = Calendar.current.component(.year, from: Date())
            let startYear = parts.count == 2 ? (Int(parts[0]) ?? defaultStartYear) : defaultStartYear
            let endYear = parts.count == 2 ? (Int(parts[1]) ?? (startYear + 1)) : (startYear + 1)
            let startDateBuffer = "\(startYear)-08-24"
            let endDateBuffer = "\(endYear)-09-07"

            let docentiData: [ADDocenteDB] = try await supabase
                .from("docenti")
                .select("id, nome, cognome")
                .limit(10000)
                .execute().value
            var docMap: [String: String] = [:]
            for d in docentiData {
                docMap[d.id] = "\(d.cognome ?? "") \(d.nome ?? "")".trimmingCharacters(in: .whitespaces)
            }
            self.rawDocentiMap = docMap

            let lezioniData: [ADRegistroDB] = try await supabase
                .from("registro")
                .select("id, alunno_id, docente_id, data_lezione, data_competenza, ora_inizio, durata_minuti, importo_saldato, stato_lezione, tipo_lezione_id, tipi_lezioni(id, tipo, modalita), note, school_id")
                .eq("alunno_id", value: alunno.id)
                .gte("data_lezione", value: startDateBuffer)
                .lte("data_lezione", value: endDateBuffer)
                .order("data_lezione", ascending: true)
                .order("ora_inizio", ascending: true)
                .limit(10000)
                .execute().value
            onDataLoaded(alunno.id, lezioniData, docMap, currentAA, scuolaInfo)

            var lezMap: [String: ADRegistroDB] = [:]
            for l in lezioniData { lezMap[l.id] = l }
            self.rawLezioniMap = lezMap

            var tariffeQuery = supabase
                .from("tariffe")
                .select("tipo_lezione, costo, school_id")
                .eq("anno_accademico", value: currentAA)
            if let sid = effectiveSchoolId { tariffeQuery = tariffeQuery.eq("school_id", value: sid) }
            var tariffeData: [ADTariffaDB] = []
            do { tariffeData = try await tariffeQuery.limit(10000).execute().value } catch { segnala("tariffe", error) }

            var prezziMap: [String: Double] = [:]
            for t in tariffeData {
                let c = t.costo ?? 0.0
                prezziMap[t.tipo_lezione] = c
                if let s = t.school_id { prezziMap["\(s)_\(t.tipo_lezione)"] = c }
            }
            self.rawPrezziMap = prezziMap

            var pacchettiQuery = supabase
                .from("tariffe_pacchetti")
                .select("*")
                .eq("anno_accademico", value: currentAA)
            if let sid = effectiveSchoolId { pacchettiQuery = pacchettiQuery.eq("school_id", value: sid) }
            let pacchettiData: [ADPacchettoRuleDB] = (try? await pacchettiQuery.limit(10000).execute().value) ?? []

            var pagamentiData: [ADPagamentoDB] = []
            do {
                pagamentiData = try await supabase
                    .from("pagamenti")
                    .select("id, alunno_id, docente_id, importo, tipologia, metodo_pagamento, data_pagamento, data_inizio_validita_pacchetto, note, stato, anno_accademico, pacchetto_id")
                    .eq("alunno_id", value: alunno.id)
                    .eq("anno_accademico", value: currentAA)
                    .neq("stato", value: "Pending")
                    .limit(10000)
                    .execute().value
            } catch {
                segnala("pagamenti", error)
            }
            self.rawPagamenti = pagamentiData

            let payIds = pagamentiData.map { $0.id }
            var dettagliPagamentoData: [ADDettaglioPagDB] = []
            if !payIds.isEmpty {
                do {
                    dettagliPagamentoData = try await supabase
                        .from("dettagli_pagamento")
                        .select("pagamento_id, registro_id, importo_coperto")
                        .in("pagamento_id", values: payIds)
                        .limit(10000)
                        .execute().value
                } catch {
                    segnala("dettagli_pagamento", error)
                }
            }
            self.rawDettagliPag = dettagliPagamentoData

            let risultato = adCalcolaContabilita(
                lezioni: lezioniData,
                pagamenti: pagamentiData,
                dettagli: dettagliPagamentoData,
                pacchetti: pacchettiData,
                prezzi: prezziMap,
                docMap: docMap,
                quotaDovuta: quotaDovuta
            )

            self.rawEventiElaborati = risultato.elaborati
            self.creditoBorsellino = risultato.credito
            self.iscrizioneCell = risultato.iscrizione
            self.mesiAlunno = risultato.mesi
            self.totaleAlunno = risultato.totale
            self.saldoDaSaldare = risultato.saldo
            self.pacchettiAttivi = risultato.pacchettiAttivi
            self.docentiRiepilogo = risultato.docenti
        } catch {
            segnala("dati principali (anno/docenti/registro)", error)
        }
        loading = false
    }

    func segnala(_ step: String, _ error: Error) {
        let dettaglio = String(String(describing: error).prefix(300))
        print("Errore \(step): \(error)")
        let msg = "Errore caricamento \(step): \(dettaglio)"
        if let esistente = fetchError { fetchError = esistente + "\n" + msg } else { fetchError = msg }
    }

    // MARK: Dettaglio celle (allineato 100% a handleCellClick di DashboardAlunno.jsx)
    func openCellDetail(mese: Int, tipo: String, docenteId: String?) {
        let nomeCompleto = "\(alunno.cognome ?? "") \(alunno.nome ?? "")".trimmingCharacters(in: .whitespaces)
        let meseLabel = AD_NOMI_MESI_ESTESI[mese] ?? "Mese"
        detailModalTitle = tipo == "dovuto"
            ? "Dettaglio Dovuto - \(nomeCompleto) - \(meseLabel)"
            : "Dettaglio Pagato - \(nomeCompleto) - \(meseLabel)"
        detailModalType = tipo

        var items: [ADDettaglioModalItemUI]
        if docenteId == "extra" {
            items = itemsExtra(mese: mese)
        } else if tipo == "dovuto" {
            items = itemsDovuto(mese: mese, docenteId: docenteId)
        } else {
            items = itemsPagato(mese: mese, docenteId: docenteId)
        }

        items.sort { a, b in
            let dA = String(a.dataRaw.prefix(10))
            let dB = String(b.dataRaw.prefix(10))
            if dA != dB { return dA < dB }
            return !a.isDiscount && b.isDiscount
        }
        self.detailModalItems = items
        self.showDetailModal = true
    }

    func itemsExtra(mese: Int) -> [ADDettaglioModalItemUI] {
        var items: [ADDettaglioModalItemUI] = []
        for p in rawPagamenti {
            let t = (p.tipologia ?? "").lowercased()
            let isExtra = !t.contains("iscrizione") && t != "lezioni" && t != "lezione" && !t.contains("pacchetto") && !adIsAbbuonoPayment(p) && p.tipologia != "Sconto Iscrizione"
            if !isExtra { continue }
            var pMese = adMese(p.data_pagamento ?? "", defaultValue: 0)
            if pMese == 8 { pMese = 7 }
            if pMese != mese { continue }
            let imp = p.importo ?? 0.0
            var nota = p.metodo_pagamento ?? ""
            if let n = p.note, !n.isEmpty { nota += " - \(n)" }
            items.append(ADDettaglioModalItemUI(
                dataRaw: p.data_pagamento ?? "",
                dataDisplay: adFormatDateIT(p.data_pagamento),
                desc: p.tipologia ?? "Evento Extra",
                note: nota,
                docenteNome: "Segreteria",
                statoLezione: "Saldato",
                importoCalcolato: imp,
                importoSaldatoCalc: imp
            ))
        }
        return items
    }

    func itemsDovuto(mese: Int, docenteId: String?) -> [ADDettaglioModalItemUI] {
        var items: [ADDettaglioModalItemUI] = []

        if mese == 0 {
            items.append(ADDettaglioModalItemUI(
                dataRaw: "\(annoCorrente.prefix(4))-09-01",
                dataDisplay: "-",
                desc: "Quota Iscrizione Base",
                docenteNome: "-",
                importoCalcolato: rawQuotaBase,
                importoSaldatoCalc: iscrizioneCell.pagato
            ))
            for s in rawPagamenti where s.tipologia == "Sconto Iscrizione" {
                items.append(ADDettaglioModalItemUI(
                    dataRaw: s.data_pagamento ?? "",
                    dataDisplay: adFormatDateIT(s.data_pagamento),
                    desc: "Sconto Applicato",
                    note: s.note,
                    docenteNome: "Segreteria",
                    importoCalcolato: -(s.importo ?? 0.0),
                    importoSaldatoCalc: 0.0,
                    isDiscount: true
                ))
            }
            return items
        }

        var pagById: [String: ADPagamentoDB] = [:]
        for p in rawPagamenti { pagById[p.id] = p }
        var abbuonoPerLezione: [String: Double] = [:]
        var abbuonoAllocatoDet: [String: Double] = [:]
        for d in rawDettagliPag {
            if adIsAbbuonoPayment(pagById[d.pagamento_id]) {
                let imp = d.importo_coperto ?? 0.0
                abbuonoPerLezione[d.registro_id] = adRound2((abbuonoPerLezione[d.registro_id] ?? 0.0) + imp)
                abbuonoAllocatoDet[d.pagamento_id] = adRound2((abbuonoAllocatoDet[d.pagamento_id] ?? 0.0) + imp)
            }
        }

        for l in rawEventiElaborati {
            let dRaw = adDataRif(l.data_lezione, l.data_competenza)
            let itemMese = adMese(dRaw, defaultValue: 0)
            if itemMese != mese || l.stato_lezione == "Pianificata" || l.stato_lezione == "Docente Assente" { continue }
            if let dId = docenteId {
                if dId == "sconti" {
                    if !l.is_virtual { continue }
                } else if l.is_virtual || l.docente_id != dId {
                    continue
                }
            }
            let docName = rawDocentiMap[l.docente_id ?? ""] ?? "-"
            let dataDisp = adDataDisplay(l.data_lezione, l.data_competenza)

            if l.is_virtual {
                items.append(ADDettaglioModalItemUI(
                    dataRaw: dRaw,
                    dataDisplay: dataDisp,
                    desc: l.descrizione_sconto ?? "Sconto",
                    note: l.dettaglio_settimana,
                    docenteNome: "Sistema Sconti",
                    importoCalcolato: l.costo_calcolato,
                    importoSaldatoCalc: l.costo_calcolato,
                    isDiscount: true,
                    isVirtual: true
                ))
            } else {
                let abbuonoLez = abbuonoPerLezione[l.id] ?? 0.0
                let baseCost: Double = (l.is_coperta_pacchetto && l.pacchetto_info?.isOmaggio == true) ? 0.0 : adResolveCost(l, rawPrezziMap)
                let costToDisplay = max(0.0, adRound2(baseCost - abbuonoLez))
                let rawSaldato = l.is_coperta_pacchetto ? baseCost : l.saldato_effettivo
                let saldatoToDisplay = l.is_coperta_pacchetto ? costToDisplay : max(0.0, adRound2(rawSaldato - abbuonoLez))
                let tipo = l.tipo_lezione ?? ""
                items.append(ADDettaglioModalItemUI(
                    dataRaw: dRaw,
                    dataDisplay: dataDisp,
                    desc: tipo.isEmpty ? "Lezione" : tipo,
                    note: nil, // Allineato a DashboardAlunno.jsx: le note del registro non vengono mostrate all'alunno
                    docenteNome: docName,
                    statoLezione: l.stato_lezione,
                    importoCalcolato: costToDisplay,
                    importoSaldatoCalc: saldatoToDisplay,
                    isCopertaPacchetto: l.is_coperta_pacchetto,
                    pacchettoInfo: l.pacchetto_info,
                    isCopertaBorsellino: l.is_coperta_borsellino,
                    importoBorsellino: l.importo_borsellino,
                    abbuonoApplicato: abbuonoLez
                ))
            }
        }

        // Abbuoni generici non allocati nel mese
        if docenteId == nil || docenteId == "sconti" {
            for p in rawPagamenti {
                if !adIsAbbuonoPayment(p) { continue }
                let residuo = adRound2((p.importo ?? 0.0) - (abbuonoAllocatoDet[p.id] ?? 0.0))
                if residuo <= 0.01 { continue }
                var pMese = adMese(p.data_pagamento ?? "", defaultValue: 0)
                if pMese == 8 { pMese = 7 }
                if pMese != mese { continue }
                items.append(ADDettaglioModalItemUI(
                    dataRaw: p.data_pagamento ?? "",
                    dataDisplay: adFormatDateIT(p.data_pagamento),
                    desc: p.tipologia ?? "Abbuono / Sconto",
                    note: (p.note?.isEmpty == false) ? p.note : "Abbuono manuale",
                    docenteNome: "Segreteria",
                    importoCalcolato: -residuo,
                    importoSaldatoCalc: 0.0,
                    isDiscount: true
                ))
            }
        }
        return items
    }

    func itemsPagato(mese: Int, docenteId: String?) -> [ADDettaglioModalItemUI] {
        var items: [ADDettaglioModalItemUI] = []

        if mese == 0 {
            for p in rawPagamenti {
                let tLow = (p.tipologia ?? "").lowercased()
                if !(tLow.contains("iscrizione") && p.tipologia != "Sconto Iscrizione") { continue }
                let imp = p.importo ?? 0.0
                items.append(ADDettaglioModalItemUI(
                    dataRaw: p.data_pagamento ?? "",
                    dataDisplay: adFormatDateIT(p.data_pagamento),
                    desc: "Iscrizione (\(p.metodo_pagamento ?? "-"))",
                    note: p.note,
                    docenteNome: "-",
                    importoCalcolato: imp,
                    importoSaldatoCalc: imp
                ))
            }
            return items
        }
        if docenteId == "sconti" { return items }

        var pagMap: [String: ADPagamentoDB] = [:]
        for p in rawPagamenti { pagMap[p.id] = p }

        var matchingLezIds = Set<String>()
        for l in rawLezioniMap.values {
            let lMese = adMese(adDataRif(l.data_lezione, l.data_competenza), defaultValue: 0)
            if lMese == mese && (docenteId == nil || l.docente_id == docenteId) {
                matchingLezIds.insert(l.id)
            }
        }

        var groups: [String: ADPayGroup] = [:]
        for det in rawDettagliPag where matchingLezIds.contains(det.registro_id) {
            guard let pay = pagMap[det.pagamento_id] else { continue }
            if adIsAbbuonoPayment(pay) { continue }
            var grp = groups[pay.id] ?? ADPayGroup(pay: pay)
            grp.details.append(det)
            let lez = rawLezioniMap[det.registro_id]
            grp.docNames.insert(rawDocentiMap[lez?.docente_id ?? ""] ?? "-")
            groups[pay.id] = grp
        }

        for grp in groups.values {
            let p = grp.pay
            var parti: [String] = []
            for d in grp.details {
                let lez = rawLezioniMap[d.registro_id]
                var rif = ""
                if let c = lez?.data_competenza, !c.trimmingCharacters(in: .whitespaces).isEmpty {
                    rif = " [Rif: \(adFormatDateIT(c))]"
                }
                let tipo = lez?.tipi_lezioni?.tipo ?? "Lez."
                parti.append("\(adFormatDateIT(lez?.data_lezione))\(rif) (\(tipo) - €\(adFormatAmount(d.importo_coperto ?? 0.0)))")
            }
            var nota = "Copre: \(parti.joined(separator: ", "))"
            if let n = p.note, !n.isEmpty { nota += " | Note: \(n)" }
            let imp = p.importo ?? 0.0
            items.append(ADDettaglioModalItemUI(
                dataRaw: p.data_pagamento ?? "",
                dataDisplay: adFormatDateIT(p.data_pagamento),
                desc: "\(p.tipologia ?? "Pagamento") (\(p.metodo_pagamento ?? "-"))",
                note: nota,
                docenteNome: grp.docNames.sorted().joined(separator: ", "),
                importoCalcolato: imp,
                importoSaldatoCalc: imp
            ))
        }

        // Allineato a DashboardAlunno.jsx: in Dettaglio Pagato aggiunge le lezioni coperte da pacchetto prepagato
        for l in rawEventiElaborati {
            if !l.is_coperta_pacchetto { continue }
            let dRaw = adDataRif(l.data_lezione, l.data_competenza)
            let lMese = adMese(dRaw, defaultValue: 0)
            if lMese != mese || l.stato_lezione == "Pianificata" || l.stato_lezione == "Docente Assente" { continue }
            if let dId = docenteId, l.docente_id != dId { continue }

            let docName = rawDocentiMap[l.docente_id ?? ""] ?? "-"
            let t = l.tipo_lezione ?? ""
            let baseCost = adResolveCost(l, rawPrezziMap)
            let costDisp = l.pacchetto_info?.isOmaggio == true ? 0.0 : baseCost
            let corr = l.pacchetto_info?.corrente ?? 0
            let tot = l.pacchetto_info?.totale ?? 0
            let dataDisp = adDataDisplay(l.data_lezione, l.data_competenza)

            items.append(ADDettaglioModalItemUI(
                dataRaw: dRaw,
                dataDisplay: dataDisp,
                desc: "Pacchetto prepagato",
                note: "Copre lez. del \(adFormatDateIT(l.data_lezione)) (\(t)) - Lez. \(corr)/\(tot)",
                docenteNome: docName,
                importoCalcolato: costDisp,
                importoSaldatoCalc: costDisp,
                isCopertaPacchetto: true
            ))
        }
        return items
    }
}

struct ADPayGroup {
    let pay: ADPagamentoDB
    var details: [ADDettaglioPagDB] = []
    var docNames: Set<String> = []
}

struct MeseCardMobileSwiftView: View {
    let label: String
    let cell: ADCellaContabile
    let isIscrizione: Bool
    let isTotal: Bool
    let showPlusPrefix: Bool
    let onTapDovuto: () -> Void
    let onTapPagato: () -> Void

    var diff: Double { cell.pagato - cell.dovuto }
    var hasData: Bool {
        if isTotal { return true }
        return isIscrizione ? (cell.dovuto > 0.0 || cell.pagato > 0.0) : (abs(cell.dovuto) > 0.01 || cell.pagato > 0.0)
    }

    var body: some View {
        VStack(spacing: 0) {
            Text(label)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .background(isTotal ? Color(hex: 0x7F1D1D) : Theme.accademiaRed)

            if !hasData {
                Text("-")
                    .font(.system(size: 18))
                    .foregroundColor(Theme.accademiaMuted.opacity(0.3))
                    .frame(height: 92)
            } else {
                VStack(spacing: 6) {
                    Button(action: { if !isTotal { onTapDovuto() } }) {
                        HStack {
                            Text("D:").font(.system(size: 11, weight: .medium)).foregroundColor(Theme.accademiaMuted)
                            Spacer()
                            Text("€ \(adFormatAmount(cell.dovuto))")
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundColor(Color(hex: 0xD1D5DB))
                        }
                        .padding(.horizontal, 6)
                        .padding(.vertical, 4)
                        .background(!isTotal ? Color.white.opacity(0.04) : Color.clear)
                        .cornerRadius(6)
                    }
                    .buttonStyle(PlainButtonStyle())

                    Button(action: { if !isTotal { onTapPagato() } }) {
                        HStack {
                            Text("P:").font(.system(size: 11, weight: .bold)).foregroundColor(.white)
                            Spacer()
                            Text("€ \(adFormatAmount(cell.pagato))")
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundColor(.white)
                        }
                        .padding(.horizontal, 6)
                        .padding(.vertical, 4)
                        .background(!isTotal ? Color.white.opacity(0.04) : Color.clear)
                        .cornerRadius(6)
                    }
                    .buttonStyle(PlainButtonStyle())

                    Divider().background(Color(hex: 0x4B5563))
                    let isOk = isTotal ? (diff >= -0.1) : (diff >= -0.01)
                    let prefix = (isTotal && showPlusPrefix && diff > 0.1) ? "+" : ""
                    Text("\(prefix)€ \(adFormatAmount(abs(diff)))")
                        .font(.system(size: 12, weight: .heavy, design: .monospaced))
                        .foregroundColor(isOk ? Color(hex: 0x22C55E) : Color(hex: 0xEF4444))
                }
                .padding(8)
            }
        }
        .frame(width: 122)
        .background(isTotal ? Color(hex: 0x2C1518) : Theme.accademiaInput)
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(isTotal ? Theme.accademiaRed : Color(hex: 0x374151), lineWidth: 1))
    }
}

// MARK: - Modal Dettaglio Cella
enum ADDialogRow: Identifiable {
    case week(id: String, label: String)
    case entry(item: ADDettaglioModalItemUI)

    var id: String {
        switch self {
        case .week(let id, _): return id
        case .entry(let item): return item.id.uuidString
        }
    }
}

struct ADDettaglioEntryCard: View {
    let item: ADDettaglioModalItemUI
    let isPagamento: Bool

    var bgCol: Color {
        if item.isDiscount { return Color(hex: 0x14532D).opacity(0.18) }
        if item.isCopertaPacchetto { return Color(hex: 0x1E3A8A).opacity(0.18) }
        if item.isCopertaBorsellino { return Color(hex: 0x581C87).opacity(0.18) }
        if item.abbuonoApplicato > 0.009 { return Color(hex: 0x7C2D12).opacity(0.22) }
        return Theme.accademiaInput
    }

    func statoColor(_ st: String) -> Color {
        if st == "Svolta" { return Color(hex: 0x4ADE80) }
        if st == "Pianificata" { return Color(hex: 0x60A5FA) }
        if st == "Alunno Assente" { return Color(hex: 0xFB923C) }
        if st == "Docente Assente" { return Color(hex: 0xF87171) }
        if st == "Saldato" { return Color(hex: 0x60A5FA) }
        return Color(hex: 0x9CA3AF)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(item.dataDisplay)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundColor(Theme.accademiaMuted)
                Spacer()
                if !isPagamento, let st = item.statoLezione, !st.isEmpty {
                    let col = statoColor(st)
                    Text(st.uppercased())
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(col)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(col.opacity(0.15))
                        .cornerRadius(10)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(col.opacity(0.45), lineWidth: 1))
                }
            }

            HStack(spacing: 5) {
                if item.isDiscount {
                    Image(systemName: "tag.fill").font(.system(size: 11)).foregroundColor(Color(hex: 0x22C55E))
                }
                if item.isCopertaPacchetto {
                    Image(systemName: "shippingbox.fill").font(.system(size: 11)).foregroundColor(Color(hex: 0x60A5FA))
                }
                if item.isCopertaBorsellino {
                    Image(systemName: "creditcard.fill").font(.system(size: 11)).foregroundColor(Color(hex: 0xC084FC))
                }
                Text(item.desc)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
            }

            if let n = item.note, !n.isEmpty {
                Text(n)
                    .font(.system(size: 11).italic())
                    .foregroundColor(Theme.accademiaMuted)
            }

            if item.isCopertaPacchetto, let pInfo = item.pacchettoInfo {
                Text("Lez. \(pInfo.corrente) di \(pInfo.totale)\(pInfo.isOmaggio ? " (Lezione sconto pacchetto)" : " (Coperta da Pacchetto)")")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(Color(hex: 0x60A5FA))
            }

            if !isPagamento && item.isCopertaBorsellino {
                Text("Coperta da Borsellino Virtuale")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(Color(hex: 0xC084FC))
            }

            if !isPagamento && item.abbuonoApplicato > 0.009 {
                HStack(spacing: 4) {
                    Image(systemName: "tag.fill").font(.system(size: 10)).foregroundColor(Color(hex: 0xFB923C))
                    Text("Abbuono / Sconto applicato")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(Color(hex: 0xFB923C))
                }
            }

            HStack {
                if item.isDiscount {
                    Text(item.docenteNome.isEmpty ? "Segreteria" : item.docenteNome)
                        .font(.system(size: 11).italic())
                        .foregroundColor(Color(hex: 0x22C55E))
                } else {
                    HStack(spacing: 4) {
                        Image(systemName: "person.fill").font(.system(size: 10)).foregroundColor(Theme.accademiaMuted)
                        Text(item.docenteNome.isEmpty ? "-" : item.docenteNome)
                            .font(.system(size: 11))
                            .foregroundColor(Theme.accademiaMuted)
                    }
                }
                Spacer()
                if isPagamento {
                    Text("Saldato: \(item.isDiscount ? "" : "€ ")\(adFormatAmount(item.importoSaldatoCalc))")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundColor(Color(hex: 0x4ADE80))
                }
            }
            .padding(.top, 4)
        }
        .padding(12)
        .background(bgCol)
        .cornerRadius(10)
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color(hex: 0x374151), lineWidth: 1))
    }
}

struct ADModalDettaglioCellaSheet: View {
    let title: String
    let modalType: String
    let items: [ADDettaglioModalItemUI]
    @Environment(\.dismiss) var dismiss
    var isPagamento: Bool { modalType == "pagato" }

    func weekLabel(_ dateStr: String) -> (key: String, label: String)? {
        if dateStr.isEmpty || dateStr == "-" { return nil }
        let cal = Calendar(identifier: .iso8601)
        let inFmt = DateFormatter()
        inFmt.locale = Locale(identifier: "en_US_POSIX")
        inFmt.timeZone = cal.timeZone
        inFmt.dateFormat = "yyyy-MM-dd"
        guard let d = inFmt.date(from: String(dateStr.prefix(10))) else { return nil }
        guard let interval = cal.dateInterval(of: .weekOfYear, for: d) else { return nil }
        let monday = interval.start
        guard let sunday = cal.date(byAdding: .day, value: 6, to: monday) else { return nil }
        let outFmt = DateFormatter()
        outFmt.locale = Locale(identifier: "it_IT")
        outFmt.timeZone = cal.timeZone
        outFmt.dateFormat = "dd/MM"
        return (key: inFmt.string(from: monday), label: "Settimana \(outFmt.string(from: monday)) - \(outFmt.string(from: sunday))")
    }

    var rows: [ADDialogRow] {
        var list: [ADDialogRow] = []
        var currentWeek: String? = nil
        for (idx, item) in items.enumerated() {
            if !isPagamento, let w = weekLabel(item.dataRaw), w.key != currentWeek {
                currentWeek = w.key
                list.append(.week(id: "wk-\(w.key)-\(idx)", label: w.label))
            }
            list.append(.entry(item: item))
        }
        return list
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(title.uppercased())
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(isPagamento ? Color(hex: 0x4ADE80) : Color(hex: 0xFCA5A5))
                Spacer()
                Button(action: { dismiss() }) {
                    Image(systemName: "xmark.circle.fill").foregroundColor(.white).font(.title3)
                }
            }
            .padding()
            .background(isPagamento ? Color(hex: 0x14532D).opacity(0.6) : Color(hex: 0x7F1D1D).opacity(0.6))

            if items.isEmpty {
                Spacer()
                Text("Nessun dato trovato.")
                    .font(.system(size: 14).italic())
                    .foregroundColor(Theme.accademiaMuted)
                Spacer()
            } else {
                ScrollView {
                    VStack(spacing: 10) {
                        ForEach(rows) { row in
                            switch row {
                            case .week(_, let label):
                                Text(label.uppercased())
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(Theme.accademiaMuted)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 6)
                                    .background(Color(hex: 0x1F2937))
                                    .cornerRadius(6)
                            case .entry(let item):
                                ADDettaglioEntryCard(item: item, isPagamento: isPagamento)
                            }
                        }
                    }
                    .padding(14)
                }
            }

            HStack {
                Spacer()
                Button(action: { dismiss() }) {
                    Text("Chiudi")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color(hex: 0x374151))
                        .cornerRadius(8)
                }
            }
            .padding(12)
            .background(Color(hex: 0x111827).opacity(0.5))
        }
        .background(Theme.accademiaCard.ignoresSafeArea())
    }
}

// MARK: - TAB 2: Registro Lezioni
enum ADRegistroSortKey: String, CaseIterable {
    case data = "data"
    case tipo = "tipo"
    case docente = "docente"
    case stato = "stato"

    var label: String {
        switch self {
        case .data: return "Data e Ora"
        case .tipo: return "Tipo Lezione"
        case .docente: return "Docente"
        case .stato: return "Stato"
        }
    }
}

struct RegistroLezioniAlunnoView: View {
    let alunnoId: String
    let alunnoNome: String
    let schoolId: String?
    let annoCorrente: String
    let preloadedAlunnoId: String?
    let preloadedLezioni: [ADRegistroDB]
    let preloadedDocentiMap: [String: String]

    @State private var lezioni: [ADRegistroDB] = []
    @State private var docentiMap: [String: String] = [:]
    @State private var loading = true
    @State private var filterLezioni = "prossime"
    @State private var sortKey: ADRegistroSortKey = .data
    @State private var sortAscending = true

    let filterOptions: [(key: String, label: String)] = [
        ("prossime", "Prossime Lezioni"),
        ("tutte", "Tutte le Lezioni"),
        ("Svolta", "Solo Svolte"),
        ("Pianificata", "Solo Pianificate"),
        ("assente", "Solo Assenze")
    ]

    func dateSortKey(_ lez: ADRegistroDB) -> String {
        "\(String(lez.data_lezione.prefix(10)))T\(lez.ora_inizio ?? "00:00")"
    }

    func docenteNome(_ lez: ADRegistroDB) -> String {
        docentiMap[lez.docente_id ?? ""] ?? ""
    }

    var lezioniFiltrate: [ADRegistroDB] {
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "en_US_POSIX")
        fmt.dateFormat = "yyyy-MM-dd"
        let todayStr = fmt.string(from: Date())

        let filtered = lezioni.filter { lez in
            switch filterLezioni {
            case "tutte": return true
            case "prossime": return lez.stato_lezione == "Pianificata" && String(lez.data_lezione.prefix(10)) >= todayStr
            case "Svolta": return lez.stato_lezione == "Svolta"
            case "Pianificata": return lez.stato_lezione == "Pianificata"
            case "assente": return lez.stato_lezione == "Alunno Assente" || lez.stato_lezione == "Docente Assente"
            default: return true
            }
        }

        let itLocale = Locale(identifier: "it_IT")
        return filtered.sorted { a, b in
            let dA = dateSortKey(a)
            let dB = dateSortKey(b)
            let cmp: ComparisonResult
            switch sortKey {
            case .data:
                cmp = dA == dB ? .orderedSame : (dA < dB ? .orderedAscending : .orderedDescending)
            case .tipo:
                cmp = (a.tipi_lezioni?.tipo ?? "").compare(b.tipi_lezioni?.tipo ?? "", options: [.caseInsensitive, .diacriticInsensitive], range: nil, locale: itLocale)
            case .docente:
                cmp = docenteNome(a).compare(docenteNome(b), options: [.caseInsensitive, .diacriticInsensitive], range: nil, locale: itLocale)
            case .stato:
                cmp = (a.stato_lezione ?? "").compare(b.stato_lezione ?? "", options: [.caseInsensitive, .diacriticInsensitive], range: nil, locale: itLocale)
            }
            if cmp != .orderedSame {
                return sortAscending ? (cmp == .orderedAscending) : (cmp == .orderedDescending)
            }
            return dA < dB
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 10) {
                HStack {
                    Text("Registro Lezioni (\(alunnoNome))")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                    Spacer()
                    Menu {
                        ForEach(filterOptions, id: \.key) { opt in
                            Button(opt.label) { filterLezioni = opt.key }
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Text(filterOptions.first(where: { $0.key == filterLezioni })?.label ?? "Filtra")
                            Image(systemName: "chevron.down")
                        }
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Theme.accademiaCard)
                        .cornerRadius(8)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(hex: 0x374151), lineWidth: 1))
                    }
                }

                // Controlli ordinamento allineati alle colonne cliccabili della webapp
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(ADRegistroSortKey.allCases, id: \.self) { key in
                            let isActive = sortKey == key
                            Button(action: {
                                if sortKey == key {
                                    sortAscending.toggle()
                                } else {
                                    sortKey = key
                                    sortAscending = true
                                }
                            }) {
                                HStack(spacing: 4) {
                                    Text(key.label)
                                    Image(systemName: isActive ? (sortAscending ? "arrow.up" : "arrow.down") : "arrow.up.arrow.down")
                                        .font(.system(size: 10))
                                        .foregroundColor(isActive ? Theme.accademiaRed : Theme.accademiaMuted)
                                }
                                .font(.system(size: 11, weight: isActive ? .bold : .medium))
                                .foregroundColor(isActive ? .white : Theme.accademiaMuted)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Theme.accademiaCard)
                                .cornerRadius(8)
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(isActive ? Theme.accademiaRed : Color(hex: 0x374151), lineWidth: 1))
                            }
                        }
                    }
                }
            }
            .padding(16)

            if loading {
                Spacer()
                ProgressView().progressViewStyle(CircularProgressViewStyle(tint: Theme.accademiaRed))
                Spacer()
            } else if lezioniFiltrate.isEmpty {
                Spacer()
                Text("Nessuna lezione corrispondente ai criteri trovata.")
                    .font(.system(size: 13).italic())
                    .foregroundColor(Theme.accademiaMuted)
                Spacer()
            } else {
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(lezioniFiltrate) { lez in
                            let stato = lez.stato_lezione ?? "N.D."
                            let stCol = stato == "Svolta"
                                ? Color(hex: 0x4ADE80)
                                : (stato == "Pianificata" ? Color(hex: 0x60A5FA) : Color(hex: 0xF87171))
                            let docName = docentiMap[lez.docente_id ?? ""] ?? "N.D."
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text("\(adFormatDateIT(lez.data_lezione))\(lez.ora_inizio != nil ? " • \(String(lez.ora_inizio!.prefix(5)))" : "")")
                                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                                        .foregroundColor(Theme.accademiaRed)
                                    Spacer()
                                    Text(stato.uppercased())
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundColor(stCol)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(stCol.opacity(0.15))
                                        .cornerRadius(10)
                                }
                                Text(lez.tipi_lezioni?.tipo ?? "N.D.")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundColor(.white)
                                Text("Docente: \(docName)")
                                    .font(.system(size: 13))
                                    .foregroundColor(Theme.accademiaMuted)
                            }
                            .padding(16)
                            .background(Theme.accademiaCard)
                            .cornerRadius(14)
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color(hex: 0x1F2937), lineWidth: 1))
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 20)
                }
            }
        }
        .task(id: "\(alunnoId)_\(preloadedAlunnoId ?? "")_\(preloadedLezioni.count)") {
            await loadRegistro()
        }
    }

    func loadRegistro() async {
        if preloadedAlunnoId == alunnoId {
            self.lezioni = preloadedLezioni
            self.docentiMap = preloadedDocentiMap
            self.loading = false
            return
        }
        loading = true
        do {
            var currentAA = annoCorrente
            if currentAA.isEmpty {
                var aaQuery = supabase
                    .from("anni_accademici")
                    .select("anno, quota_iscrizione, school_id, is_current")
                    .eq("is_current", value: true)
                if let sid = schoolId { aaQuery = aaQuery.eq("school_id", value: sid) }
                let aaList: [ADAnnoRes] = (try? await aaQuery.execute().value) ?? []
                currentAA = aaList.first?.anno ?? adGetCurrentAcademicYear()
            }

            let parts = currentAA.split(separator: "/")
            let defaultStart = Calendar.current.component(.year, from: Date())
            let startYear = parts.count == 2 ? (Int(parts[0]) ?? defaultStart) : defaultStart
            let endYear = parts.count == 2 ? (Int(parts[1]) ?? (startYear + 1)) : (startYear + 1)
            let startDateBuffer = "\(startYear)-08-24"
            let endDateBuffer = "\(endYear)-09-07"

            let docs: [ADDocenteDB] = try await supabase
                .from("docenti")
                .select("id, nome, cognome")
                .limit(10000)
                .execute().value
            var dMap: [String: String] = [:]
            for d in docs {
                dMap[d.id] = "\(d.cognome ?? "") \(d.nome ?? "")".trimmingCharacters(in: .whitespaces)
            }
            self.docentiMap = dMap

            self.lezioni = try await supabase
                .from("registro")
                .select("id, alunno_id, docente_id, data_lezione, data_competenza, ora_inizio, durata_minuti, importo_saldato, stato_lezione, tipo_lezione_id, tipi_lezioni(id, tipo, modalita), note, school_id")
                .eq("alunno_id", value: alunnoId)
                .gte("data_lezione", value: startDateBuffer)
                .lte("data_lezione", value: endDateBuffer)
                .order("data_lezione", ascending: true)
                .order("ora_inizio", ascending: true)
                .limit(10000)
                .execute().value
        } catch {
            print("Errore loadRegistro: \(error)")
        }
        loading = false
    }
}

struct TabBarItem: View {
    let icon: String
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack {
                Image(systemName: icon)
                    .font(.system(size: 20))
                    .foregroundColor(isSelected ? Theme.accademiaText : Theme.accademiaMuted)
                Text(title)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(isSelected ? Theme.accademiaText : Theme.accademiaMuted)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(isSelected ? Theme.accademiaRed.opacity(0.2) : Color.clear)
            .cornerRadius(8)
        }
    }
}
