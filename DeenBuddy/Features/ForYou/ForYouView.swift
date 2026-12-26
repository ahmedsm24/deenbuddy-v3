// DeenBuddy/Features/ForYou/ForYouView.swift
import DeenBuddyKit
import MessageUI
import SwiftUI
import UIKit

struct ForYouView: View {
    @Environment(AppModel.self) private var app
    @State private var compose = false
    @State private var fallback = false
    @State private var copied = false
    private let recipient = "ahmedabdulnaoman@gmail.com"
    private let reflections: [(String, String, String)] = [
        ("Sabr", "Give yourself permission to take one steady step at a time.", "Quran 2:153"),
        ("Shukr", "Pause for one small thing you are grateful for today.", "Quran 14:7"),
        ("Tawakkul", "Do the next thing you can, then give yourself a moment to rest.", "Quran 65:3"),
        ("Hope", "Make room for the possibility that today can still hold something gentle.", "Quran 94:5–6"),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DBSpacing.lg) {
                Color.clear.frame(height: 175)
                    .overlay { ArtworkImage(slot: .messagesHeader) }
                    .clipShape(RoundedRectangle(cornerRadius: DBRadius.hero))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: DBSpacing.md) {
                    SectionHeader(title: "A Little Space, Just for You 🌷",
                        subtitle: "Encouragement for sabr, shukr, tawakkul, hope, and the days in between.")
                    if !app.displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text("\(app.displayName), this space is yours to make your own.")
                    } else {
                        Text("This space is yours to make your own.")
                    }
                    Text("Whether it’s something that brings you peace, a little joy, or simply makes your day easier, I’d love for this corner of Deen Buddy to reflect you.")
                    Text("Whenever you feel like it, tell me what you’d love to see here. No rush, no expectations. 🤍")
                    Button("Share an idea", systemImage: "envelope", action: share)
                        .buttonStyle(.dbSecondary)
                        .accessibilityIdentifier("forYou.shareIdea")
                    if fallback {
                        Text("Apple Mail isn’t set up. You can copy the address and write in your own email app.")
                            .font(.footnote)
                        Text(recipient).textSelection(.enabled).font(.footnote)
                        Button(copied ? "Address copied" : "Copy email address") {
                            UIPasteboard.general.string = recipient
                            copied = true
                        }
                    }
                }
                .dbCard()
                ForEach(reflections.indices, id: \.self) { index in
                    let (theme, reflection, source) = reflections[index]
                    VStack(alignment: .leading, spacing: DBSpacing.sm) {
                        Text(theme).font(DBFont.heading())
                        Text(reflection)
                        Text("Reflection inspired by \(source)").font(.caption).foregroundStyle(DBColor.textSecondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .dbCard(background: DBColor.lavender)
                }
            }
            .foregroundStyle(DBColor.textPrimary)
            .padding(DBSpacing.lg)
        }
        .background(DBColor.ivory.ignoresSafeArea())
        .navigationTitle("For You")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $compose) { IdeaDraft(recipient: recipient) }
    }

    private func share() {
        if MFMailComposeViewController.canSendMail() { compose = true }
        else { fallback = true }
    }
}

private struct IdeaDraft: UIViewControllerRepresentable {
    let recipient: String
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let composer = MFMailComposeViewController()
        composer.mailComposeDelegate = context.coordinator
        composer.setToRecipients([recipient])
        composer.setSubject("An idea for Deen Buddy")
        return composer
    }

    func updateUIViewController(_ controller: MFMailComposeViewController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator { dismiss() } }

    final class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        let close: () -> Void
        init(close: @escaping () -> Void) { self.close = close }
        func mailComposeController(_ controller: MFMailComposeViewController, didFinishWith result: MFMailComposeResult, error: Error?) {
            close()
        }
    }
}
