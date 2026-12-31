import SwiftUI
import Supabase

struct ChangePasswordSheet: View {
    var isForced: Bool = false
    var onSuccess: () -> Void = {}
    var onLogout: (() -> Void)? = nil

    @Environment(\.dismiss) private var dismiss

    @State private var newPassword = ""
    @State private var confirmPassword = ""
    @State private var showNewPassword = false
    @State private var showConfirmPassword = false
    @State private var saving = false
    @State private var loggingOut = false
    @State private var authPasswordUpdated = false
    @State private var errorMessage: String? = nil
    @State private var showSuccessAlert = false
    @State private var successMessage = "La tua password è stata aggiornata correttamente."

    private var hasNonEmptyPassword: Bool {
        !newPassword.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var isPasswordTooShort: Bool {
        !newPassword.isEmpty && newPassword.count < 6
    }

    private var isMismatch: Bool {
        !confirmPassword.isEmpty && newPassword != confirmPassword
    }

    private var isFormValid: Bool {
        if authPasswordUpdated { return true }
        return hasNonEmptyPassword && newPassword.count >= 6 && newPassword == confirmPassword
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.accademiaDark.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {
                        VStack(spacing: 10) {
                            Image(systemName: isForced ? "lock.shield.fill" : "key.fill")
                                .font(.system(size: 34))
                                .foregroundColor(isForced ? Color(hex: 0xF59E0B) : Theme.accademiaRed)
                                .frame(width: 68, height: 68)
                                .background((isForced ? Color(hex: 0xF59E0B) : Theme.accademiaRed).opacity(0.15))
                                .clipShape(Circle())

                            Text(isForced ? "Aggiornamento Password Richiesto" : "Cambia Password")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(Theme.accademiaText)
                                .multilineTextAlignment(.center)

                            Text(
                                isForced
                                    ? "Per continuare ad accedere all'app è necessario scegliere una nuova password personale (minimo 6 caratteri)."
                                    : "Inserisci la nuova password personale per il tuo account PentamiX. La modifica varrà anche per l'accesso web e per tutti i profili collegati alla tua email."
                            )
                            .font(.system(size: 13))
                            .foregroundColor(Theme.accademiaMuted)
                            .multilineTextAlignment(.center)
                        }
                        .padding(.top, 12)

                        if let err = errorMessage {
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundColor(Color(hex: 0xF87171))
                                Text(err)
                                    .font(.system(size: 13))
                                    .foregroundColor(Color(hex: 0xFECACA))
                                    .multilineTextAlignment(.leading)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(hex: 0x7F1D1D).opacity(0.35))
                            .cornerRadius(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(Color(hex: 0xEF4444).opacity(0.5), lineWidth: 1)
                            )
                        }

                        VStack(spacing: 16) {
                            passwordField(
                                label: "NUOVA PASSWORD",
                                placeholder: "Minimo 6 caratteri",
                                text: $newPassword,
                                isVisible: $showNewPassword,
                                disabled: saving || loggingOut || authPasswordUpdated
                            )

                            if isPasswordTooShort {
                                Text("La password deve contenere almeno 6 caratteri.")
                                    .font(.system(size: 11))
                                    .foregroundColor(Color(hex: 0xF59E0B))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.top, -8)
                            }

                            passwordField(
                                label: "CONFERMA NUOVA PASSWORD",
                                placeholder: "Ripeti la nuova password",
                                text: $confirmPassword,
                                isVisible: $showConfirmPassword,
                                disabled: saving || loggingOut || authPasswordUpdated
                            )

                            if isMismatch {
                                Text("Le password non coincidono.")
                                    .font(.system(size: 11))
                                    .foregroundColor(Color(hex: 0xF87171))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.top, -8)
                            }

                            Button(action: {
                                Task { await savePassword() }
                            }) {
                                HStack(spacing: 8) {
                                    if saving {
                                        ProgressView()
                                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                            .scaleEffect(0.85)
                                    } else {
                                        Image(systemName: authPasswordUpdated ? "arrow.clockwise" : "checkmark.shield.fill")
                                    }
                                    Text(
                                        saving
                                            ? "SALVATAGGIO..."
                                            : (authPasswordUpdated ? "RIPROVA CONFERMA" : "AGGIORNA PASSWORD")
                                    )
                                    .font(.system(size: 15, weight: .bold))
                                }
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 52)
                                .background(isFormValid && !saving && !loggingOut ? Theme.accademiaRed : Color.gray.opacity(0.4))
                                .cornerRadius(10)
                            }
                            .disabled(saving || loggingOut || !isFormValid)
                            .padding(.top, 6)
                        }
                        .padding(20)
                        .background(Theme.accademiaCard)
                        .cornerRadius(16)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color(hex: 0x374151), lineWidth: 1)
                        )
                    }
                    .padding(20)
                }
            }
            .navigationTitle(isForced ? "Nuova Password" : "Sicurezza Account")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    if isForced {
                        if onLogout != nil {
                            Button(loggingOut ? "Uscita..." : "Esci") {
                                Task { await performLogout() }
                            }
                            .foregroundColor(Theme.accademiaMuted)
                            .disabled(saving || loggingOut)
                        }
                    } else {
                        Button("Annulla") { dismiss() }
                            .foregroundColor(Theme.accademiaMuted)
                            .disabled(saving || loggingOut)
                    }
                }
            }
            .alert("Password Aggiornata", isPresented: $showSuccessAlert) {
                Button("OK") {
                    onSuccess()
                    if !isForced {
                        dismiss()
                    }
                }
            } message: {
                Text(successMessage)
            }
        }
        .interactiveDismissDisabled(isForced || saving || loggingOut)
        .preferredColorScheme(.dark)
        .tint(Theme.accademiaRed)
    }

    @ViewBuilder
    private func passwordField(
        label: String,
        placeholder: String,
        text: Binding<String>,
        isVisible: Binding<Bool>,
        disabled: Bool
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(Theme.accademiaMuted)

            HStack {
                Group {
                    if isVisible.wrappedValue {
                        TextField(placeholder, text: text)
                    } else {
                        SecureField(placeholder, text: text)
                    }
                }
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .textContentType(.newPassword)
                .foregroundColor(Theme.accademiaText)
                .disabled(disabled)

                Button(action: { isVisible.wrappedValue.toggle() }) {
                    Image(systemName: isVisible.wrappedValue ? "eye.slash.fill" : "eye.fill")
                        .foregroundColor(Theme.accademiaMuted)
                }
                .disabled(disabled)
            }
            .padding(14)
            .background(Theme.accademiaInput)
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color(hex: 0x374151), lineWidth: 1)
            )
        }
    }

    func savePassword() async {
        errorMessage = nil

        if !authPasswordUpdated {
            guard hasNonEmptyPassword else {
                errorMessage = "Inserisci una nuova password valida."
                return
            }
            guard newPassword.count >= 6 else {
                errorMessage = "La password deve contenere almeno 6 caratteri."
                return
            }
            guard newPassword == confirmPassword else {
                errorMessage = "Le password non coincidono."
                return
            }
        }

        saving = true
        defer { saving = false }

        if !authPasswordUpdated {
            do {
                _ = try await supabase.auth.update(user: UserAttributes(password: newPassword))
                authPasswordUpdated = true
            } catch {
                let msg = error.localizedDescription
                if msg.lowercased().contains("different from the old password") {
                    errorMessage = "La nuova password deve essere diversa da quella attuale."
                } else {
                    errorMessage = "Impossibile aggiornare la password: \(msg)"
                }
                return
            }
        }

        do {
            let user = try await supabase.auth.session.user
            try await supabase.from("utenti")
                .update(MustChangePasswordUpdate(must_change_password: false))
                .eq("id", value: user.id.uuidString.lowercased())
                .execute()

            successMessage = "La tua password è stata aggiornata correttamente."
            showSuccessAlert = true
        } catch {
            if isForced {
                errorMessage = "La password è stata aggiornata, ma non è stato possibile aggiornare il flag del profilo: \(error.localizedDescription)\n\nTocca \"Riprova conferma\" oppure esci e rientra con la nuova password."
            } else {
                successMessage = "Password aggiornata correttamente (nota: sincronizzazione flag profilo non riuscita, ma la nuova password è già attiva)."
                showSuccessAlert = true
            }
        }
    }

    func performLogout() async {
        loggingOut = true
        UserDefaults.standard.removeObject(forKey: "accademia_active_role")
        try? await supabase.auth.signOut()
        loggingOut = false
        onLogout?()
    }
}