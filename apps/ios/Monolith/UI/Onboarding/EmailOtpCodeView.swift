import DesignSystem
import SwiftUI

/// Pure cooldown state for email OTP resend timer (testable without sleeping).
struct OtpResendCooldown: Equatable, Sendable {
    let cooldownSeconds: Int
    var sentAt: Date

    init(cooldownSeconds: Int = 60, sentAt: Date = .now) {
        self.cooldownSeconds = max(1, cooldownSeconds)
        self.sentAt = sentAt
    }

    func remainingSeconds(at now: Date = .now) -> Int {
        let elapsed = Int(now.timeIntervalSince(sentAt))
        return max(0, cooldownSeconds - max(0, elapsed))
    }

    func canResend(at now: Date = .now) -> Bool {
        remainingSeconds(at: now) == 0
    }
}

/// E1: Dedicated 6-digit email OTP verification screen with visual digit boxes, iOS `.oneTimeCode`
/// AutoFill support, resend countdown timer, and clear error feedback.
struct EmailOtpCodeView: View {
    let email: String
    let busy: Bool
    let errorMessage: String?
    let cooldown: OtpResendCooldown
    @Binding var code: String
    let onVerify: () -> Void
    let onResend: () -> Void
    let onChangeEmail: () -> Void

    @FocusState private var codeFocused: Bool

    private var digits: [Character] { Array(code.filter(\.isNumber).prefix(6)) }

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s24) {
            VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                MonoLabel(text: "Verification code", color: MonoColor.primary)
                MonoHeading(text: "Enter 6-digit code", size: MonoTypeSize.display2)
                Text("We sent a 6-digit login code to \(email). Enter it below to continue.")
                    .font(MonoFont.body(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.secondary)
            }

            ZStack {
                TextField("", text: $code)
                    .keyboardType(.numberPad)
                    .textContentType(.oneTimeCode)
                    .focused($codeFocused)
                    .opacity(0.02)
                    .onChange(of: code) { _, newValue in
                        let filtered = String(newValue.filter(\.isNumber).prefix(6))
                        if filtered != newValue { code = filtered }
                    }

                HStack(spacing: MonoSpacing.s8) {
                    ForEach(0..<6, id: \.self) { index in
                        let char = index < digits.count ? String(digits[index]) : ""
                        let isActive = index == min(digits.count, 5) && codeFocused
                        Text(char)
                            .font(MonoFont.number(MonoTypeSize.display3))
                            .foregroundStyle(MonoColor.textPrimary)
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                            .overlay(
                                Rectangle().stroke(
                                    isActive ? MonoColor.primary : (char.isEmpty ? MonoColor.outlineGhost : MonoColor.primary.opacity(0.5)),
                                    lineWidth: isActive ? 2 : 1
                                )
                            )
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture { codeFocused = true }
            }

            if let errorMessage {
                Text(errorMessage)
                    .font(MonoFont.body(MonoTypeSize.label1))
                    .foregroundStyle(Color.red.opacity(0.9))
            }

            PrimaryButton(
                title: busy ? "Verifying..." : "Verify & continue →",
                enabled: !busy && digits.count == 6,
                action: onVerify
            )

            TimelineView(.periodic(from: .now, by: 1)) { timeline in
                let remaining = cooldown.remainingSeconds(at: timeline.date)
                VStack(spacing: MonoSpacing.s12) {
                    SecondaryButton(
                        title: remaining > 0 ? "Resend code in \(remaining)s" : "Resend 6-digit code",
                        action: onResend
                    )
                    .disabled(busy || remaining > 0)

                    Button("Use a different email", action: onChangeEmail)
                        .font(MonoFont.mono(MonoTypeSize.label2))
                        .foregroundStyle(MonoColor.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.top, MonoSpacing.s4)
                }
            }
        }
        .onAppear { codeFocused = true }
    }
}
