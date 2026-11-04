# Data model (Checkpoint 1)

## Domains (section 8)

| | Domain A: Private | Domain B: Shared |
|---|---|---|
| Swift marker type | `PrivateDomain` | `SharedDomain` |
| Record protocol | `PrivateRecord` | `SharedRecord` |
| Directory | `<root>/Private/` | `<root>/Shared/` |
| iOS file protection | complete (unreadable while locked) | complete until first unlock after restart, so future background sync can read it |
| May leave the device | never | only through `SharedOutbound`, after both participants authorize it (Checkpoint 3) |

`<root>` is `Application Support/DeenBuddy` in the app's container.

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
never appear in shared files or outbound bytes. Item 1 is a compile-time guarantee: a
throwaway file that saved `NamePreference` into the shared store, saved
`TogetherLedger` into the private store, and passed `NamePreference` to
`SharedOutbound.encode` failed to compile with one error per line (checked on Linux,
Swift 6.4.2; the file is not kept in the repository).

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

## Records written in Checkpoint 1

| Record | Domain | Key | Contents | Categories |
|---|---|---|---|---|
| `NamePreference` | private | `personalization.display-name` | choice (`shortName`, `fullName`, `custom`) and the custom name | personal preferences |
| `BirthdayPresentationRecord` | private | `onboarding.birthday-presentation` | outcome (`finished` or `skipped`) and time | personal preferences |

The defaults are the short name "Hamna" and "presentation not yet shown". A custom name
is normalized (whitespace collapsed, control characters removed, zero-width joiners kept
for emoji and Urdu or Persian spellings) and limited to 40 characters.

The birthday presentation is shown only while no presentation record exists. If the
record exists but cannot be read, the presentation is not shown, so the attribution is
never repeated.

## Shared-domain models (defined, not yet used by the app)

`TogetherLedger` (`together.ledger`, shared) holds all Domain B state for the single
partner connection. The app never writes it in Checkpoint 1; tests round-trip it through
the shared store.

| Type | Purpose |
|---|---|
| `PartnerConnection` | Connection ID, both participants' random IDs, the partner's chosen display name, and when it was established. |
| `SharedHabitDefinition` | Name, summary, kind, schedule (daily or chosen weekdays), start day, completion and pause rules, visibility (completion status only), suggested reminder time, status (`proposed`, `active`, `declined`, `paused`), revision, and proposer. New habits start as `proposed` (section 7.3). |
| `HabitCompletionEvent` | Event ID, habit ID and revision, participant, logical day, time recorded, time-zone identifier, and version. Nothing else: no notes, counts, or location. |
| `SharedChallenge` | Title, goal, habits, duration (7, 30, or 2 to 365 days), start day, status. |
| `EncouragementMessage` | One of six predefined messages, the sender, and the time. No free text. |
| `LogicalDay` | A calendar day both partners agree on, encoded as `YYYY-MM-DD`; day arithmetic is done in UTC so daylight-saving changes cannot shift it. |
| `ParticipantID` | A random UUID, never derived from names, contacts, or device identifiers. |

`TogetherDashboardSnapshot` is what the Together screen displays. In Checkpoint 1 its
only source is `example(today:)`, which is labelled as an example on screen. It is not a
record type, so it cannot be saved or sent to a partner.

Not in Checkpoint 1: invitations, pairing, authentication, synchronization, streak
calculation, and habit or challenge editing.
