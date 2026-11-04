# UI spec (Checkpoint 1)

Every screen below is implemented in SwiftUI but has **not been compiled or rendered
yet**: Checkpoint 1 was written on Linux without Xcode, so nothing here has been
compared visually with the references (section 4.4). The Mac tasks in `HANDOFF.md`
cover that.

## References

- **Figma "Islamic Lifestyle App UI"** (section 4.1). Only the community page's cover
  image was publicly viewable; individual screens and layers were not. The cover shows
  a dark home screen: a hero greeting over full-bleed artwork, a menu button at the top
  left, a location pill at the top right, five prayer chips with the current prayer
  outlined in gold, a "today's worship flow" timeline, a quote card, a four-tile
  quick-access grid (Tesbih, Quran, Qibla, Calendar), and a verse-of-the-day card.
- **Six-screen reference and the artwork pack with its contact sheet**: not supplied.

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
- **System chrome**: built with the iOS 26 SDK or later, the tab bar, navigation bars,
  sheets, and standard controls are expected to take the system's Liquid Glass
  styling. The app does not opt out, and nobody has seen that styling next to this
  palette yet.
- **Dates**: for example "Wednesday, November 4 · 24 Jumada I 1448 AH". The Hijri part
  comes from Foundation's Umm al-Qura calendar, which can differ by a day from local
  moon sighting, and its English month names are the system's ("Jumada I", not
  "Jumada al-Awwal"). The sample was produced on Linux; iOS may spell months differently.

## Artwork slots

All in `DeenBuddy/Resources/Assets.xcassets/Artwork/`, which provides the `Artwork/`
namespace. All are empty.

| Slot | Used by | Expected pack section |
|---|---|---|
| `BirthdayHero` | Gift page | Home, or a dedicated birthday piece |
| `HomeHero` | Home hero; fallback for `BirthdayHero` | Home |
| `PrayerHeader` | Prayer screen | Prayer |
| `QuranHeader` | Quran screen | Quran |
| `DuasHeader` | Duas screen | Duas |
| `NightModeBackdrop` | Not used yet | Night Mode |
| `SilversCornerHeader` | Silver's Corner screen | Silver's Corner |
| `MessagesHeader` | For You and Moments screens | Messages |
| `TogetherHero` | Together header and Home's Together card | Together |

An empty slot draws a blush, peach, and lavender gradient with a gold sparkle. In Debug
builds, launch with `-DeenBuddyShowAssetSlots YES` to label each placeholder with its
slot name.
Artwork is drawn aspect-fill into fixed frames and clipped, so it is never stretched;
cropping must be checked once the real images are in.

## Accessibility (implemented, not verified)

- Dynamic Type throughout; Home's grid becomes one column at accessibility sizes.
- VoiceOver: artwork is hidden; screen titles are headers; the prayer strip,
  completion marks, and weekly row have spoken summaries; Skip explains that the
  introduction won't appear again.
- Reduce Motion: page slides become cross-fades, and the attribution appears without
  its fade.
- Buttons are at least 44 points tall.
- Completion is shown by shape (filled check or empty ring), not by color alone.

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
