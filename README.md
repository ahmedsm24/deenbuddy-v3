Deen Buddy

Deen Buddy is a privacy-focused Islamic lifestyle application for iOS, combining Quran reading and recitation, prayer management, personal reflection, offline artificial intelligence, and optional shared experiences.

The application follows a local-first architecture. Core personal functionality is designed to operate without external accounts, paid APIs, subscriptions, or cloud-based AI inference.

Features

* Quran reading with all 114 surahs and 6,236 verses.
* Arabic text, English translation, search, bookmarks, and reading progress.
* Quran recitation with independent listening progress.
* Location-aware prayer calculations, reminders, and prayer tracking.
* Qibla direction, Duas, and Dhikr.
* Personal journal, reflections, and daily encouragement.
* Customizable personal spaces and appearance.
* Offline AI companion with Quran-grounded retrieval and optional personal memory.
* Optional Together functionality with mutual consent and configurable sharing.

Technical Architecture

Component	Technology
Mobile application	Swift, SwiftUI
Minimum deployment target	iOS 17
Application architecture	Modular Swift packages
AI model	Qwen3-0.6B Q4_K_M
Local inference	llama.cpp
Knowledge retrieval	SQLite FTS5
Prayer calculations	Local astronomical calculations
Device services	Core Location, UserNotifications
Audio	AVFoundation
Optional backend	Cloudflare Workers
Shared data persistence	Cloudflare D1
Optional authentication	Sign in with Apple
Testing	XCTest, Swift package tests, backend tests

Offline AI Companion

The AI companion uses a locally bundled, quantized language model. Inference takes place on the device without requiring an external AI service.

The companion supports general conversation, personal reflection, Quran references, and user-approved personal memory.

Quran references are resolved against the packaged Quran dataset. Generated explanations are distinct from the original religious text.

The companion is not a religious authority. Generated responses may contain inaccuracies, and comprehensive Hadith and Tafsir knowledge bases are not currently included.

Current Development Status

The native application and its core modules have been implemented. The project remains under active development and requires additional device-level validation before general production distribution.

Component	Status
Native application foundation	Implemented
Quran reading and search	Implemented
Quran bookmarks and progress	Implemented
Quran recitation	Implemented; playback validation pending
Prayer calculations and tracking	Implemented
Qibla, Duas, and Dhikr	Implemented
Journal and personal spaces	Implemented
Offline AI inference	Implemented; further device validation required
Quran-grounded retrieval	Implemented
Personal AI memory	Implemented
Together client and backend	Implemented; live integration pending
Invitation and consent workflows	Implemented; two-device validation pending
iPhone 13 series compatibility	Targeted; validation pending
Production distribution	Pending

Remaining Development

AI Companion

* Improve conversational quality and contextual consistency.
* Expand evaluation of religious knowledge and citation accuracy.
* Reduce irrelevant or unsupported responses.
* Profile inference latency, memory consumption, and thermal performance.
* Evaluate additional verified Islamic knowledge sources and their redistribution permissions.

Quran and Audio

* Validate recitation playback and offline audio availability.
* Verify playback recovery, interruptions, and background behavior.
* Expand reciter availability where licensing permits.

Prayer and Qibla

* Validate prayer calculations across geographic locations and calculation methods.
* Verify compass accuracy and location-permission handling.
* Test notification scheduling and timezone changes.

Together

* Configure and deploy the optional backend.
* Complete production authentication and invitation-link configuration.
* Validate pairing, synchronization, consent, revocation, and disconnection on two physical devices.
* Complete backend security and privacy validation.

Application Quality

* Complete physical-device testing across supported iPhone models.
* Improve accessibility, artwork quality, and interface consistency.
* Perform final security, dependency, and licensing reviews.
* Establish a reproducible production build and distribution process.

Installation

Requirements:

* macOS with Xcode 26 or later.
* An iPhone running iOS 17 or later.
* An Apple account configured for application signing.

Download the complete source package, including the offline model assets.

Open DeenBuddy.xcodeproj, configure the signing team, select a compatible device, and build the application.

The offline AI model must be included in the application bundle. It is distributed separately from ordinary Git-tracked source files because of its size.

Together is optional and requires separate backend configuration. Personal functionality does not depend on enabling Together.

Privacy

Personal information is stored locally by default. AI inference does not require transmitting conversations to an external AI provider.

Persistent AI memory is optional and user-controlled. Together requires explicit participation and configurable consent.

Network-dependent functionality, including external audio sources and optional shared experiences, is separate from the local AI inference architecture.

Testing

The repository includes Swift package tests, application UI tests, backend tests, and development validation documentation.

Automated test results do not replace physical-device verification. Production readiness remains subject to the outstanding validation requirements documented above.

Distribution

The repository contains the application source code, supporting packages, configuration templates, tests, and technical documentation.

Large model assets and complete buildable source packages are distributed through release artifacts.

Project Status

Active development. Production validation and distribution remain pending.