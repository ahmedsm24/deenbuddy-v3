// DeenBuddy/Features/Dhikr/DhikrView.swift
import DeenBuddyKit
import SwiftUI

struct DhikrView: View {
    @Environment(AppModel.self) private var model
    private struct Guide {
        let title: String
        let steps: [String]
        let source: String
    }

    private let guides = [
        Guide(title: "Forgiveness after salah", steps: [
            "أَسْتَغْفِرُ اللَّهَ\nAstaghfirullah · I ask Allah for forgiveness · 3 times",
            "اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ\nAllahumma anta as-salam wa minka as-salam, tabarakta ya dhal-jalali wal-ikram.\nO Allah, You are Peace and from You comes peace. Blessed are You, Possessor of majesty and honor."
        ], source: "Sahih Muslim 591"),
        Guide(title: "Tasbih after salah", steps: [
            "سُبْحَانَ اللَّهِ\nSubhanallah · Glory be to Allah · 33 times",
            "الْحَمْدُ لِلَّهِ\nAlhamdulillah · All praise is for Allah · 33 times",
            "اللَّهُ أَكْبَرُ\nAllahu Akbar · Allah is greatest · 33 times",
            "لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ\nLa ilaha illa Allah wahdahu la sharika lah, lahu al-mulku wa lahu al-hamdu wa huwa ‘ala kulli shay’in qadir.\nThere is no deity but Allah alone, without partner. His is the kingdom and praise, and He has power over all things."
        ], source: "Sahih Muslim 597a"),
        Guide(title: "Daily remembrance", steps: [
            "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ\nSubhanallahi wa bihamdihi · Glory and praise be to Allah · 100 times"
        ], source: "Sahih al-Bukhari 6405"),
        Guide(title: "Dua for good provision after Fajr", steps: [
            "اللَّهُمَّ إِنِّي أَسْأَلُكَ عِلْمًا نَافِعًا وَرِزْقًا طَيِّبًا وَعَمَلًا مُتَقَبَّلًا\nAllahumma inni as’aluka ‘ilman nafi‘an, wa rizqan tayyiban, wa ‘amalan mutaqabbalan.\nO Allah, I ask You for beneficial knowledge, good provision, and accepted deeds."
        ], source: "Sunan Ibn Majah 925"),
        Guide(title: "Musa’s dua for goodness", steps: [
            "رَبِّ إِنِّي لِمَا أَنْزَلْتَ إِلَيَّ مِنْ خَيْرٍ فَقِيرٌ\nRabbi inni lima anzalta ilayya min khayrin faqir.\nMy Lord, I am in need of whatever good You send me."
        ], source: "Quran 28:24"),
        Guide(title: "Good in this life and the Hereafter", steps: [
            "رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ\nRabbana atina fi ad-dunya hasanatan wa fi al-akhirati hasanatan wa qina ‘adhab an-nar.\nOur Lord, give us good in this life and in the Hereafter and protect us from the punishment of the Fire."
        ], source: "Quran 2:201"),
        Guide(title: "Sayyid al-Istighfar", steps: [
            "اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلَّا أَنْتَ خَلَقْتَنِي وَأَنَا عَبْدُكَ وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ وَأَبُوءُ لَكَ بِذَنْبِي فَاغْفِرْ لِي فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ",
            "Allahumma anta rabbi la ilaha illa anta, khalaqtani wa ana ‘abduka, wa ana ‘ala ‘ahdika wa wa‘dika ma istata‘tu. A‘udhu bika min sharri ma sana‘tu. Abu’u laka bini‘matika ‘alayya wa abu’u laka bidhanbi, faghfir li fa-innahu la yaghfiru adh-dhunuba illa anta.",
            "O Allah, You are my Lord. There is no deity but You. You created me and I am Your servant. I keep my covenant and promise to You as best I can. I seek refuge in You from the evil of what I have done. I acknowledge Your blessings on me and confess my sin. Forgive me, for You alone forgive sins."
        ], source: "Sahih al-Bukhari 6306")
    ]

    @State private var guideIndex: Int?
    @State private var guideCount = 0
    @State private var progress = DhikrProgress()
    @State private var ready = false
    @State private var error: String?
    @State private var pendingTarget: DhikrTarget?
    @State private var confirmReset = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DBSpacing.lg) {
                SectionHeader(title: "Dhikr", subtitle: "Take a moment for remembrance.")
                if let error {
                    VStack(alignment: .leading, spacing: DBSpacing.sm) {
                        Text(error)
                        if !ready { Button("Retry", action: load).buttonStyle(.dbSecondary) }
                    }
                    .dbCard(background: DBColor.peach)
                }
                Picker("Remembrance", selection: $guideIndex) {
                    Text("Free counting").tag(Int?.none)
                    ForEach(guides.indices, id: \.self) { index in
                        Text(guides[index].title).tag(Optional(index))
                    }
                }
                .onChange(of: guideIndex) { _, _ in guideCount = 0 }
                if let guideIndex {
                    guided(guides[guideIndex], index: guideIndex)
                } else {
                    ViewThatFits(in: .horizontal) {
                        HStack { presets }
                        VStack(alignment: .leading) { presets }
                    }
                    Button {
                        update { $0.increment() }
                    } label: {
                        VStack(spacing: DBSpacing.sm) {
                            Text(progress.count.formatted())
                                .font(DBFont.display()).monospacedDigit()
                            Text("of \(progress.target.rawValue)")
                            Text(progress.count == progress.target.rawValue ? "Session complete" : "Tap to count")
                                .font(.footnote)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, DBSpacing.xxl)
                    }
                    .buttonStyle(.dbPrimary)
                    .accessibilityLabel("Count a repetition")
                    .accessibilityIdentifier("dhikr.count")
                    .accessibilityValue("\(progress.count) of \(progress.target.rawValue)")
                    .disabled(!ready || progress.count == progress.target.rawValue)
                    ProgressView(value: Double(progress.count), total: Double(progress.target.rawValue))
                        .accessibilityLabel("Session progress")
                    Text("Completed sessions: \(progress.completedSessions)")
                        .foregroundStyle(DBColor.textSecondary)
                    Button("Reset counter") { confirmReset = true }
                        .buttonStyle(.dbSecondary)
                        .disabled(!ready || progress.count == 0)
                }
            }
            .padding(DBSpacing.lg)
        }
        .background(DBColor.ivory.ignoresSafeArea())
        .navigationTitle("Dhikr")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: load)
        .confirmationDialog("Reset this count?", isPresented: $confirmReset) {
            Button("Reset", role: .destructive) { update { $0.reset() } }
        }
        .confirmationDialog("Change target and reset this count?", isPresented: Binding(
            get: { pendingTarget != nil },
            set: { if !$0 { pendingTarget = nil } }
        ), presenting: pendingTarget) { target in
            Button("Change target and reset", role: .destructive) { update { $0.selectTarget(target) } }
        }
    }

    private func guided(_ guide: Guide, index: Int) -> some View {
        let targets = [[3, 1], [33, 33, 33, 1], [100]]
        let counts = index < targets.count ? targets[index] : []
        let total = counts.reduce(0, +)
        let step = counts.indices.first { guideCount < counts.prefix($0 + 1).reduce(0, +) }
        return VStack(alignment: .leading, spacing: DBSpacing.md) {
            if counts.isEmpty {
                ForEach(guide.steps, id: \.self) { Text($0).textSelection(.enabled) }
            } else if let step {
                let left = counts.prefix(step + 1).reduce(0, +) - guideCount
                Text(guide.steps[step]).textSelection(.enabled)
                Button("Count a repetition · \(left) left") { guideCount += 1 }
                    .buttonStyle(.dbPrimary)
            } else {
                Text("Session complete")
                Button("Start again") { guideCount = 0 }.buttonStyle(.dbSecondary)
            }
            if total > 0 {
                ProgressView(value: Double(guideCount), total: Double(total))
            }
            Text(guide.source).font(.footnote).foregroundStyle(DBColor.textSecondary)
        }
        .dbCard()
    }

    private var presets: some View {
        ForEach(DhikrTarget.allCases) { target in
            Button(target.rawValue.formatted()) {
                if progress.count > 0 && progress.count < progress.target.rawValue {
                    pendingTarget = target
                } else {
                    update { $0.selectTarget(target) }
                }
            }
            .buttonStyle(.dbSecondary)
            .accessibilityLabel("Target \(target.rawValue)")
            .accessibilityAddTraits(progress.target == target ? .isSelected : [])
            .disabled(!ready || progress.target == target)
        }
    }

    private func load() {
        do {
            progress = try model.personalStore.load(DhikrProgress.self) ?? DhikrProgress()
            ready = true
            error = nil
        } catch {
            ready = false
            self.error = "Saved dhikr progress is unavailable. The original data is kept."
        }
    }

    private func update(_ edit: (inout DhikrProgress) -> Void) {
        guard ready else { return }
        var next = progress
        edit(&next)
        do {
            try model.personalStore.save(next)
            progress = next
            error = nil
        } catch {
            self.error = "Dhikr progress couldn’t be saved. Try again when storage is available."
        }
    }
}
