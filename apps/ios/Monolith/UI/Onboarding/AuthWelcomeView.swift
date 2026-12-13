import AuthenticationServices
import DesignSystem
import SwiftData
import SwiftUI

/// C4 Welcome screen shown before onboarding: Email one-time code, Continue with Google,
/// and Sign in with Apple (feature-flagged until paid Apple Developer capability is enabled).
struct AuthWelcomeView: View {
    @Environment(\.modelContext) private var context
    @State private var email = ""
    @State private var code = ""
    @State private var codeSent = false
    @State private var busy = false
    @State private var statusMessage: String?
    @State private var googleCoordinator = GoogleAuthCoordinator()

    private let config = SupabaseConfig.current
    private let client = AuthClient()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s24) {
                VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                    MonoLabel(text: "MONOLITH", color: MonoColor.primary)
                    MonoHeading(text: "Sign in to sync your training", size: MonoTypeSize.display2)
                    Text("Your program, workout logs, and targets stay backed up and private.")
                        .font(MonoFont.body(MonoTypeSize.label1))
                        .foregroundStyle(MonoColor.secondary)
                }

                emailOtpSection

                VStack(spacing: MonoSpacing.s12) {
                    SecondaryButton(title: busy ? "Connecting..." : "Continue with Google") {
                        Task { await signInWithGoogle() }
                    }
                    .disabled(busy || !config.isConfigured)

                    if config.appleSignInEnabled {
                        SignInWithAppleButton(.continue) { request in
                            request.requestedScopes = [.fullName, .email]
                        } onCompletion: { result in
                            Task { await handleAppleResult(result) }
                        }
                        .signInWithAppleButtonStyle(.white)
                        .frame(height: 50)
                    }
                }

                if let statusMessage {
                    Text(statusMessage)
                        .font(MonoFont.body(MonoTypeSize.label1))
                        .foregroundStyle(MonoColor.primary)
                }

                if !config.isConfigured {
                    VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                        Text("Cloud sync isn't configured in this build yet. You can still train locally on this device.")
                            .font(MonoFont.body(MonoTypeSize.label1))
                            .foregroundStyle(MonoColor.secondary)
                        SecondaryButton(title: "Continue locally →") {
                            AuthManager.shared.skippedAuthForLocalMode = true
                        }
                    }
                }
            }
            .padding(MonoSpacing.s24)
        }
        .monoScreen()
    }

    private var emailOtpSection: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            MonoLabel(text: "Email one-time code", color: MonoColor.secondary)
            MonoField(label: "EMAIL", text: $email, keyboard: .emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()

            if codeSent {
                MonoField(label: "6-DIGIT CODE", text: $code, keyboard: .numberPad)
                PrimaryButton(title: busy ? "Verifying..." : "Verify & continue →",
                              enabled: !busy && code.trimmingCharacters(in: .whitespaces).count >= 6) {
                    Task { await verifyCode() }
                }
            } else {
                PrimaryButton(title: busy ? "Sending..." : "Send login code →",
                              enabled: !busy && email.contains("@") && config.isConfigured) {
                    Task { await sendCode() }
                }
            }
        }
    }

    private func sendCode() async {
        busy = true
        statusMessage = nil
        defer { busy = false }
        do {
            try await client.sendEmailCode(email: email.trimmingCharacters(in: .whitespacesAndNewlines))
            codeSent = true
            statusMessage = "Check your email for the one-time login code."
        } catch {
            statusMessage = "Couldn't send login code. Check your connection and try again."
        }
    }

    private func verifyCode() async {
        busy = true
        statusMessage = nil
        defer { busy = false }
        do {
            let session = try await client.verifyEmailCode(
                email: email.trimmingCharacters(in: .whitespacesAndNewlines),
                code: code.trimmingCharacters(in: .whitespacesAndNewlines)
            )
            await AuthManager.shared.setSignedIn(session, context: context)
        } catch {
            statusMessage = "That code didn't match or expired. Try again."
        }
    }

    private func signInWithGoogle() async {
        busy = true
        statusMessage = nil
        defer { busy = false }
        do {
            let authURL = try client.googleOAuthURL()
            let callbackURL = try await googleCoordinator.start(url: authURL)
            let session = try await client.completeOAuthCallback(url: callbackURL)
            await AuthManager.shared.setSignedIn(session, context: context)
        } catch {
            statusMessage = "Google sign-in didn't complete. Try again or use an email code."
        }
    }

    private func handleAppleResult(_ result: Result<ASAuthorization, Error>) async {
        guard case .success(let auth) = result,
              let credential = auth.credential as? ASAuthorizationAppleIDCredential,
              let tokenData = credential.identityToken,
              let idToken = String(data: tokenData, encoding: .utf8) else {
            statusMessage = "Apple sign-in was cancelled."
            return
        }
        busy = true
        defer { busy = false }
        do {
            let session = try await client.signInWithApple(idToken: idToken, nonce: "")
            await AuthManager.shared.setSignedIn(session, context: context)
        } catch {
            statusMessage = "Couldn't complete Sign in with Apple."
        }
    }
}
