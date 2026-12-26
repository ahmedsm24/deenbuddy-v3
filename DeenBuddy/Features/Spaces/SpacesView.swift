// DeenBuddy/Features/Spaces/SpacesView.swift
import DeenBuddyKit
import SwiftUI

struct SpacesView: View {
    enum Kind {
        case moments
        case more

        var title: String { self == .moments ? "Moments" : "More" }
        var subtitle: String {
            self == .moments ? "Make a little time for yourself." : "Your tools, preferences, and privacy."
        }
        var features: [Feature] {
            self == .moments ? [.forYou, .journal, .silversCorner, .aiCompanion] : [.prayer, .duas, .dhikr, .qibla]
        }
    }

    let kind: Kind

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DBSpacing.lg) {
                SectionHeader(title: kind.title, subtitle: kind.subtitle)
                if kind == .moments {
                    NavigationLink {
                        PrivateEntriesView(kind: .moment)
                    } label: {
                        row("Saved moments", icon: "heart.text.clipboard")
                    }
                    .accessibilityIdentifier("moments.saved")
                }
                if kind == .more {
                    NavigationLink {
                        SpacesView(kind: .moments)
                    } label: {
                        row("Moments", icon: "sparkles")
                    }
                    .accessibilityIdentifier("more.moments")
                    NavigationLink {
                        PersonalStudioView()
                    } label: {
                        row("Personal Studio", icon: "paintpalette.fill")
                    }
                    .accessibilityIdentifier("more.studio")
                }
                ForEach(kind.features) { feature in
                    NavigationLink {
                        FeatureDestination(feature: feature)
                    } label: {
                        row(feature.title, icon: feature.systemImage, upcoming: !feature.isAvailable)
                    }
                    .accessibilityIdentifier("\(kind == .moments ? "moments" : "more").\(feature.rawValue)")
                }
                if kind == .more {
                    NavigationLink {
                        SettingsView()
                    } label: {
                        row("Settings", icon: "gearshape.fill")
                    }
                    .accessibilityIdentifier("more.settings")
                    NavigationLink {
                        PrivacyDataView()
                    } label: {
                        row("Privacy & Data", icon: "lock.shield")
                    }
                    .accessibilityIdentifier("more.privacy")
                    NavigationLink {
                        ReminderSettingsView()
                    } label: {
                        row("Notifications", icon: "bell.badge")
                    }
                    .accessibilityIdentifier("more.notifications")
                }
            }
            .buttonStyle(.plain)
            .padding(DBSpacing.lg)
        }
        .background(DBColor.ivory.ignoresSafeArea())
        .navigationTitle(kind.title)
    }

    private func row(_ title: String, icon: String, upcoming: Bool = false) -> some View {
        HStack(spacing: DBSpacing.md) {
            IconBadge(systemImage: icon, tint: DBColor.lavender)
            VStack(alignment: .leading, spacing: DBSpacing.xs) {
                Text(title).font(.headline).foregroundStyle(DBColor.textPrimary)
                if upcoming {
                    Text("Coming soon").font(.caption).foregroundStyle(DBColor.textSecondary)
                }
            }
            Spacer(minLength: DBSpacing.sm)
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(DBColor.textAccent)
                .accessibilityHidden(true)
        }
        .dbCard()
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
