# Data model (Checkpoint 1)

## Domains (section 8)

| | Domain A: Private | Domain B: Shared |
|---|---|---|
| Swift marker type | `PrivateDomain` | `SharedDomain` |
| Record protocol | `PrivateRecord` | `SharedRecord` |
| Directory | `<root>/Private/` | `<root>/Shared/` |
| iOS file protection | complete (unreadable while locked) | complete until first unlock after restart, so future background sync can read it |
| May leave the device | never, except in device backups and an export she makes herself | only through `SharedOutbound`, after both participants authorize it (Checkpoint 3) |

`<root>` is `Application Support/DeenBuddy` in the app's container. App data is
included in iPhone backups (the iOS default), and no code may exclude it (approved
decision 8).

Separation is enforced in several independent places, so a single mistake cannot move
private data into the shared domain:

1. **Types.** Each record type is bound to one domain. `DomainStore<PrivateDomain>`
   only accepts private records and `DomainStore<SharedDomain>` only shared ones; the
   compiler rejects anything else.
2. **Directories.** Each domain has its own directory, and deleting one domain's data
   leaves the other untouched.
3. **Envelope.** Every file records its domain and record key; a file copied into the
   other domain's directory, or renamed to another record's file name, is rejected on
   load.
4. **Data categories.** Every record type declares which section 8 categories it holds
   (`DataCategoryCatalog`). Stores refuse records that declare a category from the
   other domain.
5. **Outbound serialization.** `SharedOutbound.encode` accepts only `SharedRecord`
   types and refuses any that declare a private category. Nothing calls it yet; partner
   sync must use it when it is built.

`DataDomainSeparationTests` covers items 2 to 5, including a check that private values
never appear in shared files or outbound bytes. Item 1 is a compile-time guarantee,
recorded as step 1 of `docs/evidence/checkpoint-1/negative-checks.log`: a throwaway
file that saved `NamePreference` into the shared store, saved `TogetherLedger` into
the private store, and passed `NamePreference` to `SharedOutbound.encode` failed to
compile with one error per line. The file is not kept in the repository.

## File format

One JSON file per record, written atomically, named `<recordKey>.json`:

```json
{
  "domain" : "private",
  "format" : "deenbuddy.record",
  "payload" : { "choice" : "fullName" },
  "recordKey" : "personalization.display-name",
  "savedAt" : "2026-11-04T18:00:00Z",
  "schemaVersion" : 1
}
```

Loading distinguishes a missing file (returns nothing) from a file that exists but
cannot be read (`unreadable`), is not a valid record (`corrupted`), belongs to another
domain or record, or has a newer schema version. Loading never writes, so a damaged
file is never silently overwritten by defaults. Timestamps have whole-second precision.

## Records

| Record | Domain | Key | Contents | Categories | Written by the app yet |
|---|---|---|---|---|---|
| `NamePreference` | private | `personalization.display-name` | choice (`shortName`, `fullName`, `custom`) and the custom name | personal preferences | yes |
| `BirthdayPresentationRecord` | private | `onboarding.birthday-presentation` | outcome (`finished` or `skipped`) and time | personal preferences | yes |
| `ExperiencePreference` | private | `personalization.experience` | the chosen experience | personal preferences | no |
| `ExcusalLog` | private | `tracking.excusals` | excused days and pauses, below | excused days | no |
| `TogetherLedger` | shared | `together.ledger` | all Together state, below | every shared category | no |

`RecordRegistry` lists exactly these five. `DataControlTests` fails if a record type
declared in the sources is missing from it.

The defaults are the short name "Hamna" and "presentation not yet shown". A custom name
is normalized (whitespace collapsed, control characters removed, zero-width joiners kept
for emoji and Urdu or Persian spellings) and limited to 40 characters.

The birthday presentation is shown only while no presentation record exists. If the
record exists but cannot be read, the presentation is not shown, so the attribution is
never repeated.

## Excused days and pauses (approved decision 3)

An `Excusal` has a scope (prayer tracking, or one shared habit), a first and last day
(at most 366 days), and an optional note in her own words of up to 280 characters.
Excusals are stored only in the private `ExcusalLog`.

What a partner can ever receive is a `HabitPauseNotice`: an ID, the habit, the
participant, the first and last day, and a version. The type has no field for a
reason, a note, or whether the days were excused, so none of that can be sent.
`Excusal.pauseNotice(from:)` returns nothing for prayer excusals, and excusing prayer
does not pause a shared habit. No code creates an excusal from tracking data.
`ExcusalTests` checks these rules, including that a private note never appears in
shared files or outbound bytes.

The app does not use any of this yet: prayer tracking is Checkpoint 2, and pauses in
partner sync and streaks are Checkpoint 3.

## Experiences (approved decision 1)

`Experience` lists the five experiences of section 5: Sanctuary, Deen Buddy (the
default), Together, Focus, and Personal Studio. The choice is the only data an
experience owns, stored as one private `ExperiencePreference`; every other record is
shared by all five, so switching cannot erase data or change what is shared. The app
does not write the preference yet and always behaves as Deen Buddy.

## Shared-domain models (defined, not yet used by the app)

`TogetherLedger` holds all Domain B state for the single partner connection. The app
never writes it in Checkpoint 1; tests round-trip it through the shared store.

| Type | Purpose |
|---|---|
| `PartnerConnection` | Connection ID, both participants' random IDs, the partner's chosen display name, and when it was established. |
| `SharedHabitDefinition` | Name, summary, kind, schedule (daily or chosen weekdays), start day, completion and pause rules, visibility (completion status only), suggested reminder time, status (`proposed`, `active`, `declined`, `paused`), revision, and proposer. New habits start as `proposed` (section 7.3). |
| `HabitCompletionEvent` | Event ID, habit ID and revision, participant, logical day, time recorded, time-zone identifier, and version. Nothing else: no notes, counts, or location. |
| `HabitPauseNotice` | The reason-free pause described above. |
| `SharedChallenge` | Title, goal, habits, duration (7, 30, or 2 to 365 days), start day, status. |
| `EncouragementMessage` | One of six predefined messages, the sender, and the time. No free text. |
| `LogicalDay` | A calendar day both partners agree on, encoded as `YYYY-MM-DD`; day arithmetic is done in UTC so daylight-saving changes cannot shift it. |
| `ParticipantID` | A random UUID, never derived from names, contacts, or device identifiers. |

`TogetherDashboardSnapshot` is what the Together screen displays. In Checkpoint 1 its
only source is `example(today:)`, which is labelled as an example on screen. It is not a
record type, so it cannot be saved or sent to a partner.

Not in Checkpoint 1: invitations, pairing, authentication, synchronization, streak
calculation (including how pauses affect streaks), and habit or challenge editing.

## Data control (approved decisions 8, 12, and 13)

These are package functions with tests and no screen yet; the Privacy & Data Control
Center that uses them is Checkpoint 2.

- `LocalDataStack.inventory()` lists every file under the data root with its size,
  domain, and record type, including files it does not recognize, so nothing stored is
  hidden.
- `LocalDataStack.exportDocument(exportedAt:)` returns one JSON document
  (`"format": "deenbuddy.export"`, `"formatVersion": 1`) holding every file: records
  exactly as stored, and the Base64 bytes of anything that is not JSON.
- `LocalDataStack.deleteAllData()` deletes everything under the data root.
- `AppModel.eraseAllData()` deletes everything and then, if the birthday presentation
  had already been shown, records it again with its original outcome and time, so
  erasing never brings the attribution back. If it had not been shown, it stays
  pending. The name returns to the default.
- All persistence must go through the data stack, or inspection, export, and deletion
  would miss it. `DataControlTests` scans the package and app sources and fails on
  other storage: `@AppStorage`, `@SceneStorage`, `UserDefaults.standard.set`, iCloud
  key-value storage, Keychain writes, Core Data, SwiftData, `createFile(`, a
  `.write(to:` outside `DomainStore.swift`, or excluding files from backup.

The Debug-only UI-test namespaces (`-DeenBuddyStorageNamespace`) put the data root in
the temporary directory instead; Release builds ignore the argument.

### Offline companion exception

AI chat is stored in `Private/OnDevice/` with complete iOS file protection. The directory is excluded from backups before writing. Inspection, explicit export, and deletion still apply. Other records keep their existing backup policy.
