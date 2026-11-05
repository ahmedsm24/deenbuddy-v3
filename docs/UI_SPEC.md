# UI spec (Checkpoint 1)

Every screen below has been built with Xcode 27.2, rendered in the iPhone 17 Simulator
(iOS 27.2), and screenshotted; the screenshots are in
`docs/evidence/checkpoint-1/screenshots/`. The principal screens went through the
section 4.4 loop against the palette, the Figma cover, and the artwork pack (see
`HANDOFF.md`). Nobody has yet seen them on a physical iPhone.

## References

- **Figma "Islamic Lifestyle App UI"** (section 4.1). Only the community page's cover
  image was publicly viewable; individual screens and layers were not. The cover shows
  a dark home screen: a hero greeting over full-bleed artwork, a menu button at the top
  left, a location pill at the top right, five prayer chips with the current prayer
  outlined in gold, a "today's worship flow" timeline, a quote card, a four-tile
  quick-access grid (Tesbih, Quran, Qibla, Calendar), and a verse-of-the-day card.
- **Six-screen reference**: not supplied. The Figma page still shows only its cover publicly.
- **Deen Buddy artwork pack** (supplied November 5): 17 of the 20 crops named in its
  manifest, the contact sheet, `manifest.json`, and `README.txt`, kept in
  `Design/ArtworkPack/`. The crops are small, about 160 to 280 pixels wide, because they
  were cut from a 1536 by 1024 collage; the pack's README says so and suggests
  regenerating panels at target size for large backgrounds.

## Home compared with the Figma cover

| Figma cover | Deen Buddy Home | Reason for any difference |
|---|---|---|
| Hero greeting over full-bleed artwork | `HomeHero` artwork band extending under the status bar; the greeting card overlaps its lower edge | The card keeps text contrast independent of the artwork |
| Menu button, top left | Same; opens the All Features menu | Presented as a sheet rather than a side drawer |
| Location pill, top right | Settings button | No location features in Checkpoint 1 |
| Five prayer chips, current one outlined in gold | Five chips, all outlined in gold, labelled "Times coming soon"; tapping opens the Prayer tab | Prayer times arrive in Checkpoint 2; showing invented times would be misleading |
| "Today's worship flow" timeline | Not included | Needs prayer times and tracking (Checkpoint 2) |
| Quote card | "A gentle note for today": one of seven original encouragement lines, changing daily | No religious quotations until verified content arrives (Checkpoint 2) |
| Four-tile grid | "Your spaces": Dhikr, Journal, For You, Silver's Corner | Features with no tab of their own. Qibla comes with Prayer in Checkpoint 2 (approved decision 4); the Hijri date is on Home, and there is no separate calendar |
| Verse-of-the-day card | Not included | Verified Quran content arrives in Checkpoint 2 |
| Dark theme | Light theme in the section 4.3 palette | Night mode comes later |
| Turkish copy | English copy | Section 4.1 |
| (not on the cover) | Together card | Together is a primary feature (section 7) |

## Screens

1. **Birthday presentation** (first launch only, three pages).
   - *Gift*: arch-framed artwork (`BirthdayHero`, falling back to `HomeHero`),
     "A birthday gift", "Deen Buddy", and the attribution, which fades in on two lines:
     "Built for Hamna Tameez" and "by Ahmed Abdul Naoman". Button: "Open your gift".
     Skip at top right.
   - *Welcome*: "A quiet place for your deen" with three promises: "Gentle by design",
     "Private by default", "Together, only if you choose". Button: "Continue". Skip.
   - *Name*: "What should Deen Buddy call you?" with Hamna (suggested), Hamna Tameez
     (full name), or something else (custom field), plus a live greeting preview.
     Button: "Begin", disabled while a custom name is invalid. No Skip here, because
     Begin with the suggested name does the same.
   - Finishing or skipping records completion, and the presentation does not appear
     again in any build: there is no replay option, and erasing all data keeps the
     completion record (approved decision 12).
2. **Home**: hero with today's Gregorian and Hijri dates and the greeting
   "Assalamu Alaikum, <name> 🌷", then the prayer strip, the daily note, "Your spaces",
   the Together card, and a one-line privacy note: "No account, no ads, no analytics.
   What you add stays on this iPhone."
3. **All Features menu**: all nine features, marked "Coming soon" where applicable,
   plus Settings. Features with a tab switch to it; the others open their screen on
   Home.
4. **Settings**: Personalization → My Name (showing the current name), and Privacy:
   "No account, no ads, and no analytics. Deen Buddy keeps what you choose on this
   iPhone and doesn't send anything over the internet." Its footer says the data is
   included in iPhone backups. Inspecting, exporting, and erasing data exist in the
   package but have no screen until the Privacy & Data Control Center (Checkpoint 2).
5. **My Name**: the same picker and preview as the presentation. Save is enabled only
   for a valid choice that differs from the current one; the new greeting applies
   everywhere immediately.
6. **Together**: header artwork; a "Not connected" card whose "Invite a partner" button
   opens an explanation that invitations are not available yet and how they will work;
   "How Together works" in four steps; "Your shared space", tagged **Example**, with a
   shared streak (12 days, longest 21), three habits with You and Partner check marks,
   a seven-day consistency row, a milestone, and a challenge's progress; and a card
   listing "What a partner could see" and what is "Never shared", both rendered from
   `DataCategoryCatalog`. The first list includes "Days a shared habit is paused,
   never why" and the second "Excused days and your reasons for any pause" (approved
   decision 3).
7. **Coming soon**: Prayer, Quran, and Duas (tabs) and Dhikr, For You, Moments, Journal,
   and Silver's Corner (opened from Home): artwork or an icon, "Coming soon", what the
   feature will do, and how its data will be handled. Prayer's text mentions the Qibla
   direction and private excused days.

## Visual system

- **Color**: section 4.3 tokens; `DesignTokenTests` pins the hex values. Text uses
  Charcoal (primary), #625A5D (secondary; derived, because 70% Charcoal fails 4.5:1 on
  Blush), Plum (accent), and Ivory on Plum. Rose and Antique Gold are decorative only;
  the tests confirm both fail 4.5:1 as text on the light surfaces.
- **Type**: the system serif (New York) for display text and headings, SF Pro for
  everything else, all through Dynamic Type text styles. No Arabic text in Checkpoint 1.
- **Shape**: corner radii 28 (hero), 22 (cards), 18 (tiles), 16 (chips); an Islamic arch
  frames the gift artwork.
- Light appearance only (`UIUserInterfaceStyle` is `Light`); portrait iPhone only.
- **System chrome**: built with the iOS 27.2 SDK, the tab bar is a floating Liquid
  Glass capsule and sheets, toolbar buttons, and the back button take the glass
  styling; with the light palette they read as soft ivory. The app does not opt out.
  Home softens content scrolling under the status bar (`scrollEdgeEffectStyle`, iOS 26
  and later).
- **Dates**: for example "Wednesday, November 4 · 24 Jumada I 1448 AH". The Hijri part
  comes from Foundation's Umm al-Qura calendar, which can differ by a day from local
  moon sighting, and its English month names are the system's ("Jumada I", not
  "Jumada al-Awwal"). On iOS 27.2 Home showed "Thursday, November 5 · 25 Jumada I 1448
  AH", which matches the official Umm al-Qura table.

## Artwork slots

All in `DeenBuddy/Resources/Assets.xcassets/Artwork/`, which provides the `Artwork/`
namespace. Each holds one image from `Design/ArtworkPack/`.

| Slot | Used by | Pack image | Pixels | Focus when cropped |
|---|---|---|---|---|
| `BirthdayHero` | Gift page | `home_mosque_balcony` | 251 × 353 | Center |
| `HomeHero` | Home hero; fallback for `BirthdayHero` | `home_mosque_sunrise` | 253 × 353 | Center |
| `PrayerHeader` | Prayer screen | `prayer_mosque_lantern` | 256 × 353 | Center |
| `QuranHeader` | Quran screen | `quran_arch_gold` | 253 × 342 | Top, to keep the arch |
| `DuasHeader` | Duas screen | `duas_lavender_mosque` | 256 × 342 | Center |
| `NightModeBackdrop` | Not used yet | `night_mosque_waterfront` | 259 × 342 | Center |
| `SilversCornerHeader` | Silver's Corner screen | `silver_cat_sleeping` | 166 × 308 | Center |
| `MessagesHeader` | For You and Moments screens | `messages_lavender_flower`, cropped from x = 24 to remove a strip of the neighbouring panel | 187 × 308 | Center |
| `TogetherHero` | Together header and Home's Together card | `together_pink_hearts`, cropped from the contact sheet because the file was not supplied | 154 × 244 | 40% from the top, to keep the hearts |

Artwork is drawn aspect-fill into fixed frames and clipped, so it is never stretched;
`ArtworkSlot.focus` decides which part stays in view. Every image is enlarged on
screen (the Home hero about five times on a 3x display), so the art looks soft up
close; larger source images would fix that without code changes. An empty slot draws
a blush, peach, and lavender gradient with a gold sparkle; in Debug builds,
`-DeenBuddyShowAssetSlots YES` labels each placeholder with its slot name.

## Accessibility

Observed in the Simulator (`AccessibilityUITests`, screenshots 17a to 19):

- Dynamic Type throughout. At Accessibility XXXL, Home's "Your spaces" grid is one
  column, the prayer chips use two columns with whole names (three at XX and XXX
  Large), the "Times coming soon" tag moves under its heading, the circular menu and
  Settings buttons grow with the text, and the name preview shows the whole greeting.
- Xcode's accessibility audit passes on the gift, welcome, and name pages, Home,
  Settings, My Name, and Together, apart from contrast findings and the triaged
  findings listed in the test. The rendered secondary text measures 4.6 to 5.0:1;
  the contrast findings need a person with Accessibility Inspector.

Implemented but not observed (the Simulator has no VoiceOver, and Reduce Motion was
not switched on):

- VoiceOver: artwork is hidden; screen titles are headers; the prayer strip,
  completion marks, and weekly row have spoken summaries; Skip explains that the
  introduction won't appear again; the introduction's primary button announces
  "Page n of 3" and the page dots are hidden.
- Reduce Motion: page slides become cross-fades, and the attribution appears without
  its fade.

Also: buttons are at least 44 points tall, and completion is shown by shape (filled
check or empty ring), not by color alone.

## Accessibility identifiers

Used by `DeenBuddyUITests`.

| Area | Identifiers |
|---|---|
| Birthday presentation | `birthday.attribution`, `birthday.skip`, `birthday.primary` |
| Name picker | `name.option.shortName`, `name.option.fullName`, `name.option.custom`, `name.custom.field`, `name.custom.validation`, `name.preview` |
| Home | `home.greeting`, `home.date`, `home.menu`, `home.settings`, `home.prayers`, `home.encouragement`, `home.tile.<feature>`, `home.together` |
| Menu | `menu.<feature>`, `menu.settings`, `menu.close` |
| Settings | `settings.myName`, `settings.done`, `myName.save` |
| Together | `together.connectionState`, `together.invite`, `together.inviteInfo.title`, `together.invite.done`, `together.example`, `together.sharingBoundary` |
| Other | `upcoming.title`, `storageIssue` |
