// DeenBuddy/Features/Together/TogetherLiveView.swift
import AuthenticationServices
import DeenBuddyKit
import SwiftUI

@MainActor
struct TogetherLiveView: View {
    @StateObject private var model: TogetherController
    @Environment(\.scenePhase) private var scenePhase
    @State private var invitation = ""
    @State private var enrollment = ""
    @Binding private var incoming: TogetherInvitation?
    @State private var peerCode = ""
    @State private var proposalTitle = ""
    @State private var proposalLength = 0
    @State private var confirmDisconnect = false
    @State private var confirmErase = false
    @State private var confirmDiscard = false

    init(endpoint: URL, app: AppModel, incoming: Binding<TogetherInvitation?>) {
        _incoming = incoming
        _model = StateObject(wrappedValue: TogetherController(endpoint: endpoint, app: app))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DBSpacing.xl) {
                    TogetherHeader()
                    if let notice = model.notice {
                        Text(notice).font(.subheadline).dbCard(background: DBColor.peach)
                    }
                    if model.busy { ProgressView("Updating Together") }
                    if let incoming { invitationReview(incoming) }
                    if model.session == nil {
                        signIn
                    } else if let pair = model.pair {
                        pairing(pair)
                    } else {
                        invitationForm
                    }
                    SharingBoundaryCard()
                }
                .padding(DBSpacing.lg)
            }
            .background(DBColor.ivory.ignoresSafeArea())
            .navigationTitle("Together")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if model.session != nil {
                    Button("Refresh Together", systemImage: "arrow.clockwise") { Task { await model.refresh() } }
                        .disabled(model.busy)
                }
            }
            .refreshable { await model.refresh() }
            .task { await model.load() }
            .task(id: scenePhase) {
                guard scenePhase == .active else { return }
                while !Task.isCancelled {
                    do { try await Task.sleep(for: .seconds(15)) } catch { break }
                    if model.session != nil, model.pair != nil, !model.busy { await model.refresh() }
                }
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { Task { await model.refresh() } }
            }
            .confirmationDialog("Disconnect from your partner?", isPresented: $confirmDisconnect) {
                Button("Disconnect", role: .destructive) { Task { await model.disconnect() } }
            } message: {
                Text("This clears your local shared space immediately. Server access ends once the request reaches Together. Copies already received cannot be recalled.")
            }
            .alert("Erase your shared history?", isPresented: $confirmErase) {
                Button("Erase my shared events", role: .destructive) { Task { await model.eraseSharedHistory() } }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This removes your events from the service. Your partner may still have copies already received.")
            }
            .alert("Discard changes waiting to sync?", isPresented: $confirmDiscard) {
                Button("Discard pending changes", role: .destructive) { Task { await model.discardPending() } }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    private var signIn: some View {
        VStack(alignment: .leading, spacing: DBSpacing.md) {
            SectionHeader(title: TogetherHTTP.usesAppleSignIn ? "Sign in for Together" : "Set up Together")
            Text("You can use the rest of Deen Buddy without setting up Together.")
            if !TogetherHTTP.usesAppleSignIn {
                Text("On your first connection, enter the private setup code. After that, this iPhone can reconnect with its own key.")
                    .font(.footnote).foregroundStyle(DBColor.textSecondary)
                SecureField("Setup code (first time)", text: $enrollment)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .textFieldStyle(.roundedBorder)
                    .onChange(of: enrollment) { _, value in
                        if value.count > 80 { enrollment = String(value.prefix(80)) }
                    }
                Button("Continue on this iPhone") {
                    let code = enrollment.trimmingCharacters(in: .whitespacesAndNewlines)
                    enrollment = ""
                    Task { await model.signInOnThisPhone(enrollment: code) }
                }
                .buttonStyle(.dbPrimary)
                .disabled(model.busy)
            } else if let nonce = model.challenge {
                SignInWithAppleButton(.signIn) { request in
                    request.nonce = nonce
                } onCompletion: { result in
                    guard case let .success(auth) = result,
                          let credential = auth.credential as? ASAuthorizationAppleIDCredential,
                          let token = credential.identityToken.flatMap({ String(data: $0, encoding: .utf8) }),
                          let code = credential.authorizationCode.flatMap({ String(data: $0, encoding: .utf8) }) else {
                        model.signInCancelled()
                        return
                    }
                    Task { await model.finishSignIn(identityToken: token, code: code) }
                }
                .frame(minHeight: 44)
                .disabled(model.busy)
            } else {
                Button("Prepare Apple sign-in") { Task { await model.prepareSignIn() } }
                    .buttonStyle(.dbPrimary)
                    .disabled(model.busy)
            }
        }
        .dbCard()
    }

    private var invitationForm: some View {
        VStack(alignment: .leading, spacing: DBSpacing.md) {
            SectionHeader(title: "Connect with one person")
            Button("Invite Partner") { Task { await model.invite() } }
                .buttonStyle(.dbPrimary)
            TextField("Invitation code", text: $invitation)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .textFieldStyle(.roundedBorder)
            Button("Review invitation") {
                let code = TogetherInvitation(invitation)
                let link = URL(string: invitation.trimmingCharacters(in: .whitespacesAndNewlines))
                    .flatMap { TogetherInvitation.parse($0, host: TogetherInvitationLinks.host,
                        allowDevelopment: TogetherInvitationLinks.development) }
                incoming = code ?? link
                if incoming != nil { invitation = "" }
            }
            .buttonStyle(.dbSecondary)
            .disabled(invitation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            Button("Sign out", role: .destructive) { Task { await model.signOut() } }
        }
        .dbCard()
        .disabled(model.busy)
    }

    private func invitationReview(_ invite: TogetherInvitation) -> some View {
        VStack(alignment: .leading, spacing: DBSpacing.md) {
            SectionHeader(title: "Review Together invitation")
            Text("Together is optional. Accepting starts a device check. Shared activity stays off until both people enable it.")
            if model.session == nil {
                Text("Sign in to accept or decline this invitation on the service.")
                Button("Dismiss") { incoming = nil }
            } else if model.pair == nil {
                Button("Accept invitation") {
                    Task {
                        await model.acceptInvitation(invite.code)
                        if model.pair != nil { incoming = nil }
                    }
                }
                .buttonStyle(.dbPrimary)
                Button("Decline invitation", role: .destructive) {
                    Task { if await model.declineInvitation(invite.code) { incoming = nil } }
                }
                Button("Close review") { incoming = nil }
            } else {
                Text("You already have a pairing or a pending invitation.")
                Button("Dismiss") { incoming = nil }
            }
        }
        .disabled(model.busy)
        .dbCard()
    }

    @ViewBuilder
    private func pairing(_ pair: TogetherPair) -> some View {
        if model.state?.pendingDisconnect == true {
            VStack(alignment: .leading, spacing: DBSpacing.md) {
                SectionHeader(title: "Disconnect pending")
                Text("Your local shared space is clear. Reconnect to finish revoking access on the service.")
                Button("Retry disconnect") { Task { await model.refresh() } }
                    .buttonStyle(.dbPrimary)
                    .disabled(model.busy)
            }
            .dbCard()
        } else {
            switch pair.state {
            case .invited:
                VStack(alignment: .leading, spacing: DBSpacing.md) {
                    SectionHeader(title: "Waiting for your partner")
                    if let code = model.invitation {
                        if let invite = TogetherInvitation(code),
                           let url = invite.shareURL(host: TogetherInvitationLinks.host, allowDevelopment: TogetherInvitationLinks.development) {
                            ShareLink(item: url) { Label("Share invitation", systemImage: "square.and.arrow.up") }
                        }
                        ShareLink(item: code) { Label("Share invitation code", systemImage: "number") }
                        Text("Only send this single-use invitation to the person you want to pair with. It expires in ten minutes.")
                    } else {
                        Text("If you no longer have the code, cancel this pairing and create a new invitation.")
                    }
                }
                .dbCard()
            case .verifying:
                verification
            case .active:
                if model.canRelay {
                    consentCard(pair)
                    activityCards(pair)
                } else {
                    Text("The peer key on this iPhone cannot verify this pair. Disconnect and pair again.")
                        .dbCard()
                }
            case .revoked:
                EmptyView()
            }
            Button(pair.state == .active ? "Disconnect" : "Cancel pairing", role: .destructive) { confirmDisconnect = true }
                .disabled(model.busy)
        }
    }

    private var verification: some View {
        VStack(alignment: .leading, spacing: DBSpacing.md) {
            SectionHeader(title: "Verify your partner")
            if let code = model.safetyCode {
                Text("Ask your partner to read or send their safety code through a separate trusted channel. Compare it with the code on this iPhone.")
                Text(code)
                    .font(.footnote.monospaced())
                    .textSelection(.enabled)
                    .accessibilityLabel("Your safety code: \(code)")
                if model.pair?.verified == true {
                    Text("Waiting for your partner to verify.")
                } else {
                    TextField("Code received from your partner", text: $peerCode)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .textFieldStyle(.roundedBorder)
                    Button("Verify partner code") {
                        Task { await model.verifyPeer(code: peerCode) }
                    }
                    .buttonStyle(.dbPrimary)
                    .disabled(model.busy || peerCode.isEmpty)
                }
            } else {
                Text("This iPhone could not verify the device keys. Cancel and pair again.")
            }
        }
        .dbCard()
    }

    private func consentCard(_ pair: TogetherPair) -> some View {
        VStack(alignment: .leading, spacing: DBSpacing.md) {
            SectionHeader(title: "Sharing permissions")
            Text("Each category is off until you both enable it. Turning it off clears that category from the service.")
            ForEach(TogetherCategory.allCases, id: \.self) { category in
                Toggle(isOn: Binding(
                    get: { pair.myConsent.contains(category) },
                    set: { enabled in
                        var categories = Set(pair.myConsent)
                        if enabled { categories.insert(category) } else { categories.remove(category) }
                        Task { await model.setConsent(categories) }
                    }
                )) {
                    VStack(alignment: .leading) {
                        Text(category.title)
                        Text(pair.effectiveConsent.contains(category) ? "Shared by both" : "Off for the pair")
                            .font(.caption).foregroundStyle(DBColor.textSecondary)
                    }
                }
            }
            Button("Erase my shared events", role: .destructive) { confirmErase = true }
        }
        .dbCard()
        .disabled(model.busy)
    }

    @ViewBuilder
    private func activityCards(_ pair: TogetherPair) -> some View {
        if model.shareCount > 0 || model.needsDiscard {
            VStack(alignment: .leading, spacing: DBSpacing.sm) {
                Text("\(model.shareCount) changes waiting to sync")
                if model.needsDiscard {
                    Button("Review discarding pending changes", role: .destructive) { confirmDiscard = true }
                }
            }
            .dbCard()
        }

        if pair.effectiveConsent.contains(.habits) || pair.effectiveConsent.contains(.challenges) {
            VStack(alignment: .leading, spacing: DBSpacing.md) {
                SectionHeader(title: "Shared practices")
                Text("Check-ins use the same UTC calendar on both phones.")
                    .font(.footnote).foregroundStyle(DBColor.textSecondary)
                ForEach(model.activity.items) { item in practice(item) }
                proposalForm(pair)
            }
            .dbCard()
            .disabled(model.busy)
        }

        if pair.effectiveConsent.contains(.encouragement) {
            VStack(alignment: .leading, spacing: DBSpacing.md) {
                SectionHeader(title: "Encouragement")
                ForEach(Array(model.activity.encouragement.suffix(5).reversed()), id: \.id) { event in
                    if case let .encouragement(template) = event.action {
                        Text(template.text)
                            .accessibilityLabel((event.authorId == model.session?.accountId ? "You sent: " : "Partner sent: ") + template.text)
                    }
                }
                Menu("Send encouragement") {
                    ForEach(EncouragementTemplate.allCases, id: \.rawValue) { template in
                        Button(template.text) { Task { await model.submit(.encouragement(template)) } }
                    }
                }
                .disabled(model.busy)
            }
            .dbCard()
        }
    }

    private func practice(_ item: TogetherActivity.Item) -> some View {
        VStack(alignment: .leading, spacing: DBSpacing.xs) {
            Text(item.title).font(.headline)
            if item.accepted {
                if let days = item.days { Text("\(item.jointDays) of \(days) days completed together") }
                Text("Shared streak: \(item.streak(through: model.today)) days")
                if let account = model.session?.accountId, item.canCheckIn(model.today) {
                    let done = item.checkedIn(account, on: model.today)
                    if !done, let pair = model.pair,
                       let partner = account == pair.ownerId ? pair.peerId : pair.ownerId,
                       item.checkedIn(partner, on: model.today) {
                        Text("Your partner checked in. If you have a moment today, you’re welcome to join in.")
                            .font(.footnote).foregroundStyle(DBColor.textSecondary)
                    }
                    Button(done ? "Checked in today" : "Check in today") {
                        Task { await model.submit(.checkIn(proposalId: item.id, category: item.category, day: model.today)) }
                    }
                    .buttonStyle(.dbSecondary)
                    .disabled(done)
                }
            } else if item.authorId != model.session?.accountId {
                Button("Accept \(item.title)") {
                    Task { await model.submit(.accept(proposalId: item.id, category: item.category, day: model.today)) }
                }
                .buttonStyle(.dbSecondary)
            } else {
                Text("Waiting for your partner to accept.")
            }
        }
    }

    private func proposalForm(_ pair: TogetherPair) -> some View {
        let options = (pair.effectiveConsent.contains(.habits) ? [0] : [])
            + (pair.effectiveConsent.contains(.challenges) ? [7, 30] : [])
        let selection = Binding(get: { options.contains(proposalLength) ? proposalLength : options.first ?? 0 },
                                set: { proposalLength = $0 })
        return VStack(alignment: .leading, spacing: DBSpacing.sm) {
            TextField("Name to share with your partner", text: $proposalTitle)
                .textFieldStyle(.roundedBorder)
            if pair.effectiveConsent.contains(.challenges) {
                Menu("Ideas for time together") {
                    ForEach(["Make time for coffee together", "Share dinner together", "Set aside time for a walk together"], id: \.self) { idea in
                        Button(idea) {
                            proposalTitle = idea
                            proposalLength = 7
                        }
                    }
                }
                Text("Pick something you’ll both enjoy. Your partner chooses whether to accept.")
                    .font(.footnote).foregroundStyle(DBColor.textSecondary)
            }
            Picker("Practice type", selection: selection) {
                ForEach(options, id: \.self) { days in
                    Text(days == 0 ? "Daily habit" : "\(days)-day challenge").tag(days)
                }
            }
            Button("Propose to partner") {
                let title = proposalTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                let days = selection.wrappedValue
                Task {
                    if await model.submit(.proposal(title: title, category: days == 0 ? .habits : .challenges,
                                                    starts: model.today, days: days == 0 ? nil : days)) {
                        proposalTitle = ""
                    }
                }
            }
            .buttonStyle(.dbSecondary)
            .disabled(proposalTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || proposalTitle.count > 60 || proposalTitle.utf8.count > 240)
        }
    }
}
