import AuthenticationServices
import DesignSystem
import SwiftData
import SwiftUI

/// C4 + U1 Welcome screen: Apple HIG sign-in buttons, remembered last-used provider shown first,
/// immediate Email Continue enablement on valid email, and Keychain-persisted sessions.
struct AuthWelcomeView: View {
    @Environment(\.modelContext) private var context
    @State private var email = ""
    @State private var code = ""
    @State private var codeSent = false
    @State private var resendCooldown = OtpResendCooldown()
    @State private var busy = false
    @State private var statusMessage: String?
    @State private var isError = false
    @State private var googleCoordinator = GoogleAuthCoordinator()
    @State private var auth = AuthManager.shared

    private let config = SupabaseConfig.current
    private let client = AuthClient()

    private var orderedMethods: [SignInMethod] {
        SignInMethod.ordered(lastUsed: auth.lastSignInMethod, includeApple: config.appleSignInEnabled)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s24) {
                if codeSent {
                    EmailOtpCodeView(
                        email: email.trimmingCharacters(in: .whitespacesAndNewlines),
                        busy: busy,
                        errorMessage: isError ? statusMessage : nil,
                        cooldown: resendCooldown,
                        code: $code,
                        onVerify: { Task { await verifyCode() } },
                        onResend: { Task { await sendCode() } },
                        onChangeEmail: {
                            codeSent = false
                            code = ""
                            statusMessage = nil
                            isError = false
                        }
                    )
                } else {
                    welcomeContent
                }
            }
            .padding(MonoSpacing.s24)
        }
        .monoScreen()
    }

    private var welcomeContent: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s24) {
            VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                MonoLabel(text: "MONOLITH", color: MonoColor.primary)
                MonoHeading(text: "Sign in to your account", size: MonoTypeSize.display2)
                Text("Sign in once to keep your program, workouts, and body metrics backed up and private.")
                    .font(MonoFont.body(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.secondary)
            }

            VStack(spacing: MonoSpacing.s16) {
                ForEach(Array(orderedMethods.enumerated()), id: \.element) { index, method in
                    if index == 1 { orDivider }
                    providerView(for: method, isLastUsed: auth.lastSignInMethod == method)
                }
            }

            if let statusMessage {
                Text(statusMessage)
                    .font(MonoFont.body(MonoTypeSize.label1))
                    .foregroundStyle(isError ? Color.red.opacity(0.9) : MonoColor.primary)
            }

            if !config.isConfigured {
                VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                    Text("Cloud sign-in isn't configured in this build yet. You can continue locally on this device.")
                        .font(MonoFont.body(MonoTypeSize.label1))
                        .foregroundStyle(MonoColor.secondary)
                    SecondaryButton(title: "Continue locally →") {
                        auth.skippedAuthForLocalMode = true
                        auth.requiresReauthentication = false
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func providerView(for method: SignInMethod, isLastUsed: Bool) -> some View {
        switch method {
        case .google:
            GoogleHigSignInButton(busy: busy, isLastUsed: isLastUsed) {
                Task { await signInWithGoogle() }
            }
        case .email:
            EmailHigSignInSection(email: $email, busy: busy, isLastUsed: isLastUsed) {
                Task { await sendCode() }
            }
        case .apple:
            AppleHigSignInSection(isLastUsed: isLastUsed) { result in
                Task { await handleAppleResult(result) }
            }
        }
    }

    private var orDivider: some View {
        HStack(spacing: MonoSpacing.s12) {
            Rectangle().fill(MonoColor.outlineGhost).frame(height: 1)
            Text("OR").font(MonoFont.mono(MonoTypeSize.label3)).foregroundStyle(MonoColor.secondary)
            Rectangle().fill(MonoColor.outlineGhost).frame(height: 1)
        }
    }

    private func sendCode() async {
        busy = true; statusMessage = nil; isError = false
        defer { busy = false }
        do {
            try await client.signInWithOtp(email: email)
            codeSent = true
            resendCooldown = OtpResendCooldown(cooldownSeconds: 60, sentAt: .now)
        } catch let error as AuthError {
            isError = true; statusMessage = error.userMessage
        } catch {
            isError = true; statusMessage = "Couldn't send login code. Check your connection and try again."
        }
    }

    private func verifyCode() async {
        busy = true; statusMessage = nil; isError = false
        defer { busy = false }
        do {
            let session = try await client.verifyOtp(email: email, code: code)
            await auth.setSignedIn(session, method: .email, context: context)
        } catch let error as AuthError {
            isError = true; statusMessage = error.userMessage
        } catch {
            isError = true; statusMessage = AuthError.invalidOrExpiredCode.userMessage
        }
    }

    private func signInWithGoogle() async {
        busy = true; statusMessage = nil; isError = false
        defer { busy = false }
        do {
            let authURL = try client.googleOAuthURL()
            let callbackURL = try await googleCoordinator.start(url: authURL)
            let session = try await client.completeOAuthCallback(url: callbackURL)
            await auth.setSignedIn(session, method: .google, context: context)
        } catch let error as AuthError {
            isError = true; statusMessage = error.userMessage
        } catch {
            isError = true; statusMessage = "Google sign-in didn't complete. Try again or use an email code."
        }
    }

    private func handleAppleResult(_ result: Result<ASAuthorization, Error>) async {
        guard case .success(let authResult) = result,
              let credential = authResult.credential as? ASAuthorizationAppleIDCredential,
              let tokenData = credential.identityToken,
              let idToken = String(data: tokenData, encoding: .utf8) else {
            isError = true; statusMessage = "Apple sign-in was cancelled."
            return
        }
        busy = true
        defer { busy = false }
        do {
            let session = try await client.signInWithApple(idToken: idToken, nonce: "")
            await auth.setSignedIn(session, method: .apple, context: context)
        } catch {
            isError = true; statusMessage = "Couldn't complete Sign in with Apple."
        }
    }
}
