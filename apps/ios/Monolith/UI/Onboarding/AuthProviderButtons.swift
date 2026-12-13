import AuthenticationServices
import DesignSystem
import SwiftUI

/// Native Apple HIG-styled sign-in buttons and email input card for U1.
struct GoogleHigSignInButton: View {
    let busy: Bool
    let isLastUsed: Bool
    let action: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            if isLastUsed {
                MonoLabel(text: "LAST USED", color: MonoColor.primary)
            }
            Button(action: action) {
                HStack(spacing: MonoSpacing.s12) {
                    Text("G")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(Color(red: 0.26, green: 0.52, blue: 0.96))
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(Color.black.opacity(0.06)))
                    Text(busy ? "Connecting to Google..." : "Continue with Google")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color.black)
                }
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(isLastUsed ? MonoColor.primary : Color.white.opacity(0.15), lineWidth: isLastUsed ? 2 : 1)
                )
            }
            .buttonStyle(.plain)
            .disabled(busy)
            .accessibilityLabel("Continue with Google")
        }
    }
}

struct EmailHigSignInSection: View {
    @Binding var email: String
    let busy: Bool
    let isLastUsed: Bool
    let onContinue: () -> Void

    private var canContinue: Bool {
        !busy && AuthClient.isValidEmail(email)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            HStack {
                Label("Continue with Email", systemImage: "envelope.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(MonoColor.textPrimary)
                Spacer()
                if isLastUsed {
                    MonoLabel(text: "LAST USED", color: MonoColor.primary)
                }
            }

            TextField("you@example.com", text: $email)
                .textContentType(.emailAddress)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.continue)
                .onSubmit { if canContinue { onContinue() } }
                .font(MonoFont.body())
                .foregroundStyle(MonoColor.textPrimary)
                .padding(.horizontal, MonoSpacing.s16)
                .frame(minHeight: 50)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(MonoColor.surfaceContainer)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(isLastUsed ? MonoColor.primary.opacity(0.6) : MonoColor.outlineGhost, lineWidth: 1)
                )

            Button(action: onContinue) {
                Text(busy ? "Sending 6-digit code..." : "Continue")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(canContinue ? MonoColor.onPrimary : MonoColor.secondary)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(canContinue ? MonoColor.primary : MonoColor.surfaceContainer)
                    )
            }
            .buttonStyle(.plain)
            .disabled(!canContinue)
            .accessibilityLabel("Continue with Email")
        }
    }
}

struct AppleHigSignInSection: View {
    let isLastUsed: Bool
    let onCompletion: (Result<ASAuthorization, Error>) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            if isLastUsed {
                MonoLabel(text: "LAST USED", color: MonoColor.primary)
            }
            SignInWithAppleButton(.continue) { request in
                request.requestedScopes = [.fullName, .email]
            } onCompletion: { result in
                onCompletion(result)
            }
            .signInWithAppleButtonStyle(.white)
            .frame(height: 50)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }
}
