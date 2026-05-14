import SwiftUI

struct AuthView: View {
    @EnvironmentObject private var auth: AuthViewModel

    @State private var isLogin = true
    @State private var email = ""
    @State private var password = ""
    @State private var name = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 32) {
                // Logo
                VStack(spacing: 8) {
                    Text("🐾")
                        .font(.system(size: 64))
                    Text("PawFund")
                        .font(.largeTitle.bold())
                    Text("Apoya albergues cerca de ti")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 60)

                // Formulario
                VStack(spacing: 16) {
                    if !isLogin {
                        TextField("Tu nombre", text: $name)
                            .textContentType(.name)
                            .textInputAutocapitalization(.words)
                            .pawFundField()
                    }

                    TextField("Correo electrónico", text: $email)
                        .textContentType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.emailAddress)
                        .pawFundField()

                    SecureField("Contraseña", text: $password)
                        .textContentType(isLogin ? .password : .newPassword)
                        .pawFundField()

                    if let error = auth.errorMessage {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 4)
                    }

                    Button {
                        Task {
                            if isLogin {
                                await auth.signIn(email: email, password: password)
                            } else {
                                await auth.signUp(email: email, password: password, name: name)
                            }
                        }
                    } label: {
                        Group {
                            if auth.isLoading {
                                ProgressView().tint(.white)
                            } else {
                                Text(isLogin ? "Iniciar sesión" : "Crear cuenta")
                                    .fontWeight(.semibold)
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(canSubmit ? Color.green : Color.green.opacity(0.4))
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .disabled(!canSubmit || auth.isLoading)
                }
                .padding(.horizontal)

                // Toggle login / registro
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isLogin.toggle()
                        auth.errorMessage = nil
                    }
                } label: {
                    Group {
                        if isLogin {
                            Text("¿No tienes cuenta? \(Text("Créala gratis").foregroundColor(.green).bold())")
                        } else {
                            Text("¿Ya tienes cuenta? \(Text("Inicia sesión").foregroundColor(.green).bold())")
                        }
                    }
                    .font(.subheadline)
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private var canSubmit: Bool {
        let emailOk = email.contains("@") && email.contains(".")
        let passOk  = password.count >= 6
        let nameOk  = isLogin || !name.trimmingCharacters(in: .whitespaces).isEmpty
        return emailOk && passOk && nameOk
    }
}


#Preview {
    AuthView()
        .environmentObject(AuthViewModel())
}
