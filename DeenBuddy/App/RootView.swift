// DeenBuddy/App/RootView.swift
import DeenBuddyKit
import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var model
    @State private var incomingInvitation: TogetherInvitation?
    @State private var handledInvitations: Set<String> = []

    var body: some View {
        Group {
            if model.isBirthdayPresentationPending {
                BirthdayPresentationView()
                    .preferredColorScheme(.light)
            } else if model.isAppTourPending {
                AppTourView()
                    .id(model.dataGeneration)
                    .preferredColorScheme(model.theme == .nightSanctuary ? .dark : .light)
            } else {
                MainTabView(incomingInvitation: $incomingInvitation)
                    .id(model.dataGeneration)
                    .preferredColorScheme(model.theme == .nightSanctuary ? .dark : .light)
            }
        }
        .tint(DBColor.plum)
        .onOpenURL { url in
            guard TogetherHTTP.configuredEndpoint != nil,
                  let invite = TogetherInvitation.parse(url, host: TogetherInvitationLinks.host,
                    allowDevelopment: TogetherInvitationLinks.development),
                  !handledInvitations.contains(invite.code) else { return }
            incomingInvitation = invite
            model.selectedTab = .together
        }
        .onChange(of: incomingInvitation) { old, new in
            if new == nil, let old { handledInvitations.insert(old.code) }
        }
        .onChange(of: model.dataGeneration) { _, _ in
            incomingInvitation = nil
            handledInvitations.removeAll()
        }
    }
}
