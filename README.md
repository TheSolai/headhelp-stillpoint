<div align="center">

# Stillpoint

### A private mental-health workbook studio that runs entirely on your Mac.

[![macOS](https://img.shields.io/badge/macOS-26%2B-000000?style=flat-square&logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Swift](https://img.shields.io/badge/Swift-6.2-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![License: MIT](https://img.shields.io/badge/license-MIT-2ea44f?style=flat-square)](LICENSE)
[![On-device](https://img.shields.io/badge/AI-on--device-0f9d76?style=flat-square)](#the-ai-runs-on-your-mac)
[![No account](https://img.shields.io/badge/account-none%20required-7c5cff?style=flat-square)](#privacy)

**Stillpoint** is a native macOS app for the work that happens *between* therapy appointments —
grounding, journalling, noticing patterns, and staying with hard material without falling apart.

It ships with a full evidence-based curriculum, an encrypted journal, a guided writing studio,
a searchable reading room with annotations, and an AI companion that answers from **your own
books on your own hardware**. Nothing is uploaded. There is no account. There is no telemetry.

[Build it yourself](#build-it-yourself) · [Watch](#watch) · [Showcase](https://thesolai.github.io/headhelp-stillpoint/) · [Report a bug](https://github.com/TheSolAI/headhelp-stillpoint/issues)

</div>

---

## Get it

**£5** — the built app, in one download: [amrree.gumroad.com/l/stillpoint](https://amrree.gumroad.com/l/stillpoint)

[Store page](https://thesolai.github.io/store/stillpoint/) · [See it running](https://thesolai.github.io/headhelp-stillpoint/)

The download is `Stillpoint-1.0.0.zip`: the built app, the complete source, and a
`START-HERE.md`. The build is ad-hoc signed rather than notarised, so the first launch needs one
extra click — **right-click `Stillpoint.app` → Open → Open**.

The source is **MIT licensed and free on GitHub**, and the download carries it.
£5 buys the built app, an install that puts it where you want it, and an email
address when it breaks — not access to the code. If you would rather build it
yourself, the source is right here, MIT-licensed, and
[builds in about a minute](#build-it-yourself). You do not need to buy anything.

---

## The problem

Almost every mental-health app asks for the most private thing you have and then sends it
somewhere else. You type the worst thing that happened this year into a box, and it travels to a
cluster, gets logged, gets retained under a policy you have never read, and is one subpoena away
from a legal hold.

Stillpoint takes the opposite position. **Your vault never leaves your Mac.** Not "we don't sell
it" — it is never transmitted. Every journal entry, every mood check-in, every highlighted
paragraph is encrypted with a key that lives in your login Keychain, and the only place it is
decrypted is in memory on your machine.

That constraint shaped everything else: the AI runs on-device through Apple Intelligence, the
embeddings are computed locally with `NLContextualEmbedding`, the retrieval index is an on-disk
BM25 index, and the backups are AES-256-GCM containers you move between machines yourself.

---

## What is inside

| | |
|---|---|
| 🧠 **10 evidence-based courses, 45 guided modules** | CBT, somatic therapy, trauma-informed stabilisation, complex PTSD, mindfulness & self-compassion, art therapy, DBT distress tolerance, ACT, trauma-informed sleep therapy, and creative writing. Around 12 hours of structured material, built in. |
| 📓 **Encrypted rich-text journal** | Native `NSTextView` editing, headings, lists, bold and italic, mood tracking, somatic emotion chips, `#tag` pills, and rotating reflection prompts. |
| 🖊 **Guided writing studio** | 12 clinical writing templates and 6 creative-writing forms — *Your Story, Safely Told*, *Letter to Your Younger Self*, *Values Compass*, *Compassionate Letter*, *Post-Traumatic Growth* and more — with milestone tracking and distress checks between prompts. |
| 📚 **Reading room & annotation studio** | Read any PDF, EPUB or text document chapter by chapter. Five semantic highlight colours, personal notes, in-book semantic search, one-click chapter explanations, and a private chat scoped to that single book. |
| 🤝 **RAG-grounded companion** | Ask a question and get an answer that cites the passage it came from — `[1]`, `[2]`, right there in the reply. Deterministic crisis detection, rolling context compaction, and one-click regulation practices. |
| 🧭 **Self-discovery** | 12 structured assessments — Enneagram, attachment style, strengths, values — that build a portrait the companion then uses to pitch its support to you. |
| 📝 **Homework tracker** | Practice assigned automatically when you finish a module. Due dates, streaks, repetition counts, and helpfulness/difficulty feedback so you can see what actually helps. |
| 📈 **Progress analytics** | Mood and distress trends over 30 days, per-framework completion, practice minutes, therapeutic word count, and recent session history with before/after distress. |

Plus **15 quick-regulation exercises** pinned straight into the sidebar — grounding, breathwork,
body scan, PMR, safe place, containment — reachable in two clicks when you need something now.

---

## The free library

The app ships with a shelf of books you can read and keep. Nothing here is behind a paywall,
nothing is copyrighted material offered without permission, and nothing is fetched from anywhere
but the publisher's own site.

![The Free Library catalogue](screenshots/12-free-library.png)

**Four texts ship inside the app** — public domain, released under CC0, and installable with one
click from **Library → `⋯` → Free Library…**:

| | |
|---|---|
| *Pragmatism* — William James | The book that made "pragmatic" a household word. |
| *The Varieties of Religious Experience* — William James | On how people actually experience the sacred. |
| *A Pluralistic Universe* — William James | Reality as many-layered rather than single. |
| *Meditations* — Marcus Aurelius | A Roman emperor's private notebook. |

**Five World Health Organization guides** download in-app, straight from WHO's own repository:
*Doing What Matters in Times of Stress*, *Problem Management Plus (PM+)*, *Self-Help Plus (SH+)*,
*Group Interpersonal Therapy for Depression*, and *Group Problem Management Plus (Group PM+)*.
WHO publishes these under **CC BY-NC-SA 3.0 IGO**, so they are fetched on request rather than
bundled — which keeps the commercial licence of this app clean.

**Eight more classics** are one click away: *The Hindu Yogi Science of Breath* (Ramacharaka),
*The Psychology of Man's Possible Evolution* (Ouspensky), *Raja Yoga* (Vivekananda),
*Thought-Forms* (Besant & Leadbeater), *The Psychological Types* (Jung), *The Story of My
Experiments with Truth* (Gandhi), *The Story of My Life* (Helen Keller) and *The Practice of
Autosuggestion* (Coué) — all public domain.

**Your own books** work exactly the same way: point Stillpoint at a folder, or drop files in from
the Library tab. They are extracted, chunked and embedded on your Mac, and nothing is uploaded.

---

## Watch

<div align="center">

[![Stillpoint — a private mental-health workbook studio for macOS](docs/stillpoint-promo.mp4)](docs/stillpoint-promo.mp4)

*Stillpoint 1.0 — under a minute, no voiceover, no fluff.*

</div>

If the player above does not render, the file is at
[`docs/stillpoint-promo.mp4`](docs/stillpoint-promo.mp4).

---

## The screens

| | |
|---|---|
| ![Today dashboard](screenshots/01-today-dashboard.png) | ![Courses](screenshots/02-courses-catalog.png) |
| **Today** — the next right thing, not a dashboard of metrics. | **Courses** — ten frameworks, each broken into guided modules. |
| ![Companion](screenshots/04-therapeutic-companion.png) | ![Journal](screenshots/05-encrypted-journal.png) |
| **Companion** — answers that cite the passage they came from. | **Journal** — rich text, mood, somatic tags, encrypted at rest. |
| ![Reader](screenshots/03-book-reader.png) | ![Progress](screenshots/10-progress-analytics.png) |
| **Reader** — chapter by chapter, with semantic highlights and notes. | **Progress** — mood, distress and practice over time. |
| ![Writing studio](screenshots/06-writing-studio.png) | ![Library](screenshots/09-knowledge-library.png) |
| **Writing studio** — guided prompts with pacing checks. | **Library** — your own books, indexed locally. |
| ![Free library](screenshots/12-free-library.png) | ![Contact](screenshots/11-contact-support.png) |
| **Free library** — 17 public-domain and openly-licensed titles. | **Contact** — email Annemarie straight from the app. |

<sub>All screenshots are generated from the real app by
[`Scripts/capture-screenshots.sh`](Scripts/capture-screenshots.sh), running against a throwaway
vault seeded with invented demo content. No real journal or personal data is ever captured.</sub>

---

## Privacy & encryption

This is the part that matters most, so it is worth being specific.

**Your content is encrypted with AES-256-GCM.** The 256-bit master key is generated with
`CryptoKit` and stored *only* in your login Keychain, with
`kSecAttrAccessibleWhenUnlockedThisDeviceOnly` — meaning it never syncs to iCloud, never lands in
a backup, and never leaves this Mac.

**Every file gets its own subkey.** Keys are derived per-file with HKDF-SHA256, with the file's
purpose bound in as Additional Authenticated Data. A journal entry's key cannot decrypt a
conversation file even inside the app's own process.

**Writes are atomic and self-healing.** Every write goes to a temporary file and is renamed into
place, and the previous good copy is kept as a `.bak`. If a container fails authentication on
read, Stillpoint silently restores the last known-good version instead of handing you a corrupt
vault.

**Portable backups are passphrase-encrypted.** Export produces a `.spbackup` encrypted with
PBKDF2-HMAC-SHA256 at 310,000 rounds plus AES-256-GCM. Move it to another Mac, unlock it there.

**The AI is local by default.** Apple Intelligence via `FoundationModels.SystemLanguageModel`.
No key, no endpoint, no request leaves the device. There is an *optional* MiniMax cloud mode for
people who want a larger model — it is off by default, requires explicit consent, and its key is
stored in the Keychain, never in preferences.

**There is no account and no analytics.** Stillpoint has no signup, no server, and no telemetry
endpoint. The only outbound links in the entire product are the buttons you press yourself.

### The AI runs on your Mac

Stillpoint's companion is grounded in a hybrid retrieval engine that runs entirely locally:

- **Extraction** — native `PDFKit` for PDFs, a dependency-free ZIP/DEFLATE + OPF/NCX/XHTML parser
  for EPUBs, and plain-text/Markdown/HTML/RTF/DOCX extractors with header and boilerplate stripping.
- **Chunking** — sentence-aware sliding windows (`NLTokenizer`) of roughly 170 words with 35-word
  overlap, preserving chapter titles and page labels.
- **Embeddings** — Apple `NLContextualEmbedding` and `NLEmbedding.sentenceEmbedding`, accelerated
  with `vDSP_mmul`.
- **Retrieval** — an Okapi BM25 inverted index fused with dense vectors via Reciprocal Rank
  Fusion, then diversified with Maximal Marginal Relevance.

The result is that the companion answers from *your* library and shows you the passage. No
retrieval service, no embedding API, no per-token bill.

---

## Build it yourself

Stillpoint is a Swift package, not a binary blob. Clone it and build it in about a minute.

**Requirements:** macOS 26 or later, Xcode 27 or the Swift 6.2 toolchain, and an Apple Silicon Mac
with Apple Intelligence enabled if you want the on-device model.

```bash
git clone https://github.com/TheSolAI/headhelp-stillpoint.git
cd headhelp-stillpoint

# Run the test suite
swift test

# Build the .app bundle
./Scripts/build-app.sh
open build/Stillpoint.app
```

The app is ad-hoc signed for local use. To run it with a real identity and notarise it, sign it
with your own Developer ID and add the resulting `.app` to your own distribution pipeline.

### Adding your own books

Stillpoint ships with **no third-party content** — the curriculum, the exercises and the writing
templates are original, and the reading room is populated with books *you* own.

1. Put your books anywhere on disk — PDF, EPUB, TXT, Markdown, HTML, RTF or DOCX.
2. Open **Settings → Library** and add that folder, or add individual files from the **Library** tab.
3. Stillpoint extracts, chunks and embeds them locally, then makes them searchable and citable.

By default Stillpoint scans `~/Documents/Stillpoint Library`. Anything else is added deliberately,
so the app never spends hours indexing a folder you did not mean it to.

### Regenerating the marketing assets

The screenshots and the promo video are generated from the real app, so they cannot drift from
the product:

```bash
./Scripts/capture-screenshots.sh ./screenshots
```

---

## Project layout

```
Sources/
  StillpointCore/          # The domain layer — no UI, fully testable
    AI/                    # Therapeutic companion, personas, resources
    Curriculum/            # Courses, modules, exercises, writing templates
    Ingestion/             # PDF/EPUB/text extraction, chunking, library resolution
    Models/                # User profile, journal, chat, book interaction models
    RAG/                   # Embeddings, BM25 index, knowledge base, fusion
    Safety/                # Deterministic crisis detection & regional resources
    Security/              # Keychain access, SPV1 vault crypto
    Services/              # Progress analytics
    Storage/               # Encrypted file store, atomic writes, snapshot backups
    Support/               # Support links & contact mail composition
  Stillpoint/              # The SwiftUI app
    Views/                 # Every screen
    Capture/               # Screenshot harness & demo seed
Tests/StillpointCoreTests/ # 13 tests covering crypto, RAG, safety, curriculum, library
Scripts/                   # build-app.sh, capture-screenshots.sh
```

`StillpointCore` deliberately contains no SwiftUI. All of the clinical logic, the encryption, the
retrieval engine and the safety layer are testable in isolation — which is how the test suite
runs in about two seconds.

---

## Safety

Stillpoint is a self-reflection and psychoeducation tool. **It is not a medical device. It does
not diagnose, and it does not replace care from a qualified clinician.**

It does, however, take safety seriously: the companion runs deterministic crisis detection on
every message, and the crisis resources in **Settings → About Stillpoint** are localised by
region. If you are in crisis, please contact your local emergency number or a crisis line — the
app's built-in resources are there to help you find the right one.

---

## Status

This is **v1.0**. It is a complete, usable product rather than a prototype, and it is released
under the MIT licence so you can read it, run it, and fork it.

Things that are still to come, in rough order of how likely they are:

- Signed and notarised release builds for non-technical installs
- More self-discovery instruments and a richer portrait
- Plain-text export for the writing studio
- Localisation of the curriculum
- A plugin point for community-written exercises

---

## Licence

MIT — see [LICENSE](LICENSE).

Copyright © 2026 Annemarie Lee.

---

## Support the project

Stillpoint is free to download and MIT-licensed, so the only thing keeping it alive is people
choosing to chip in. If it has been useful to you:

**[Donate with Monzo →](https://monzo.me/annemarielee)**

One tap in Monzo, no account needed to read the link. Every penny goes back into the next
release — more instruments, better exports, a signed build.

There is also a **Support the Project** button inside the app, under
**Settings → About Stillpoint**, and in the **Help** menu.

---

## Get in touch

Questions, bug reports, corrections to a crisis contact, or a feature you'd like:

**[amrree@icloud.com](mailto:amrree@icloud.com)**

The fastest route to a bug fix is [an issue on GitHub](https://github.com/TheSolAI/headhelp-stillpoint/issues/new) —
it carries the app version, the platform, and steps to reproduce.

- Source code — [github.com/TheSolAI/headhelp-stillpoint](https://github.com/TheSolAI/headhelp-stillpoint)
- Showcase site — [thesolai.github.io/headhelp-stillpoint](https://thesolai.github.io/headhelp-stillpoint/)
- More projects — [@TheSolAI](https://github.com/TheSolAI)
