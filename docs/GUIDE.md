# The Stillpoint Guide

**Stillpoint** is a native macOS app for the work that happens *between* therapy appointments —
grounding, journalling, noticing patterns, and staying with hard material without falling apart.

This guide walks through every part of the app, in the order you are likely to meet it. It is
also the manual: everything here works offline, on your Mac, with nothing uploaded.

---

## Contents

1. [What Stillpoint is](#1-what-stillpoint-is)
2. [Installing it](#2-installing-it)
3. [Your first five minutes](#3-your-first-five-minutes)
4. [Today](#4-today)
5. [Courses](#5-courses)
6. [The Reader](#6-the-reader)
7. [The Companion](#7-the-companion)
8. [The Journal](#8-the-journal)
9. [The Writing Studio](#9-the-writing-studio)
10. [Discover & Quizzes](#10-discover--quizzes)
11. [Homework](#11-homework)
12. [The Library & the Free Library](#12-the-library--the-free-library)
13. [Progress](#13-progress)
14. [Settings](#14-settings)
15. [Privacy, encryption and backups](#15-privacy-encryption-and-backups)
16. [Keyboard shortcuts](#16-keyboard-shortcuts)
17. [Troubleshooting](#17-troubleshooting)
18. [A suggested four-week plan](#18-a-suggested-four-week-plan)
19. [A note on scope](#19-a-note-on-scope)

---

## 1. What Stillpoint is

Stillpoint is a **workbook**, not a therapist. It gives you structure for the things that
actually move the needle between appointments, and it keeps track of what you did so you can
see the pattern instead of guessing at it.

Four ideas run through the whole app:

- **Body first.** Most of the material is somatic. Noticing that your jaw is clenched changes
  more than arguing yourself out of it does.
- **Distress is data.** Subjective Units of Distress (SUDs, 0–10) are recorded before and after
  every session, so you can see what actually helped rather than what you remember helping.
- **Your own words.** The journal, the writing studio and the highlights you save all feed back
  into the Companion's context. You are not talking to a chatbot about your life in the abstract.
- **Nothing leaves the machine.** There is no account, no server, and no telemetry. The only
  outbound links in the app are buttons you press on purpose.

**Stillpoint is not a medical device.** It does not diagnose and it does not replace care from a
qualified clinician. It is a self-reflection and psychoeducation tool. If you are in crisis,
use the crisis contacts in **Settings → About Stillpoint**.

---

## 2. Installing it

### Getting the app

There are three ways to get Stillpoint, and all three give you the same thing:

| | |
|---|---|
| **Buy the bundle — £5, pay what you want** | [amrree.gumroad.com/l/stillpoint](https://amrree.gumroad.com/l/stillpoint) — `Stillpoint-1.0.0.zip` with the built app, the full source and this guide. |
| **Download from GitHub** | [github.com/TheSolAI/headhelp-stillpoint/releases/tag/v1.0.0](https://github.com/TheSolAI/headhelp-stillpoint/releases/tag/v1.0.0) — the same archive, free. |
| **Build it yourself** | MIT-licensed source, below. |

The app is ad-hoc signed rather than notarised, so the first launch needs one extra click:
right-click `Stillpoint.app` and choose **Open**. After that it opens normally every time.

The source is MIT-licensed either way — paying for the bundle buys you a convenience, not a
restriction.

### Building from source

Stillpoint is a Swift package. You need macOS 26 or later, Xcode 27 or the Swift 6.2 toolchain,
and an Apple Silicon Mac. Apple Intelligence must be enabled in **System Settings → Apple
Intelligence & Siri** if you want the on-device companion.

```bash
git clone https://github.com/TheSolAI/headhelp-stillpoint.git
cd headhelp-stillpoint

swift test                 # 13 tests, runs in about two seconds
./Scripts/build-app.sh     # produces build/Stillpoint.app
open build/Stillpoint.app
```

The build is ad-hoc signed, which is enough to run it on your own Mac. macOS will ask for
permission the first time you open it — right-click the app and choose **Open**.

### Where your data lives

Everything Stillpoint knows is in one directory:

```
~/Library/Application Support/Stillpoint/
├── Vault/        # journals, moods, conversations, progress — encrypted
├── Knowledge/    # the search index over your books — encrypted
└── Backups/      # rolling encrypted snapshots
```

Nothing else is written. There is no `~/Library/Preferences` entry, no cache in
`~/Library/Caches`, and no support directory. If you want to see exactly what exists, that
folder is the whole of it.

---

## 3. Your first five minutes

1. **Open Stillpoint.** It asks nothing and creates no account.
2. **Today** opens. It has one job: tell you the next right thing. If a module is half-finished
   it says so; if you have not checked in, it asks.
3. **Do a mood check-in.** Press `⇧⌘M`. Rate mood 1–10, distress 0–10, energy, and pick any
   sensations in the body. This is the raw material for everything in **Progress** later — a
   single check-in is noise, a month of them is a trend.
4. **Go to Courses** and pick *Foundations of Safety*. It is the right place to start: it teaches
   the window of tolerance and how to stabilise, before it asks you to go anywhere near the hard
   material.
5. **Open the Free Library** (Library tab → `⋯` → **Free Library…**) and hit **Install All
   Bundled**. Four public-domain books are installed into your local index so the Companion has
   something to cite from the first minute.

That is the whole setup. There is no onboarding wall.

---

## 4. Today

The Today screen is a dashboard with one opinion: it tells you what to do next, not how you are
failing. It shows:

- **A session banner** — the current focus for the day (morning anchor, evening wind-down, or
  whatever your course has scheduled).
- **A window-of-tolerance gauge** — where you are right now relative to your own baseline, with
  a matching regulation practice.
- **Your streak, this week, guided modules completed, and the 7-day mood/SUDs average.**
- **Next course module**, **Continue reading**, and **Continue writing** — the three things
  actually in progress.
- **A quick somatic & mood check-in** right on the page.
- **Personalised recommendations** drawn from your course progress, your homework, and the
  reflection prompt for the day.

Everything in the sidebar under **Quick Regulation** is one click away: grounding, extended
exhale breathing, five-minute body scan, butterfly hug. Those exist for the moment when you need
something *now* and do not have the headroom for a module.

---

## 5. Courses

Ten frameworks, forty-five guided modules, about twelve hours of material.

| Framework | Course | Focus |
|---|---|---|
| CBT | *Thinking Patterns* | Thoughts, evidence, behaviour, reappraisal |
| Somatic | *Body Wisdom* | Interoception, breath as anchor, pendulation, discharge |
| Trauma-informed | *Foundations of Safety* | Stabilisation, grounding, containment, pacing |
| Mindfulness | *Mindful Presence* | Attention, self-compassion, non-judgement |
| Complex PTSD | *Living with Complex PTSD* | Emotional flashbacks, inner critic, boundaries |
| Creative | *Creative Healing* | Drawing, image work, art-therapy exercises |
| DBT | *Distress Tolerance & Crisis Skills* | TIPP, STOP, radical acceptance, crisis planning |
| ACT | *Psychological Flexibility* | Defusion, values, present moment, self-as-context |
| Sleep | *Restorative Sleep & Calm Nights* | Sleep hygiene, nightmare imagery rehearsal |
| Creative writing | *Creative Writing & Poetry Therapy* | Metaphor, fictionalisation, poetic form |

Each module is a *session*, not a lecture. A session runs through:

1. **Pre-check-in** — mood and distress before you start.
2. **Psychoeducation** — the idea behind the exercise, in plain language.
3. **Practice** — a timed exercise with animated breathing pacers, or a drawing canvas for the
   art-therapy steps.
4. **Worksheet** — structured fields you fill in. These become part of your progress record.
5. **Live citations** — passages pulled from your own library, if you have one.
6. **Post-check-in** — mood and distress again, so you can see the delta.

Modules you complete are recorded, and the framework track shows your progress. **Homework** is
assigned automatically at the end of a module that includes one.

---

## 6. The Reader

The Reader is where your own books live. It handles PDF, EPUB, plain text, Markdown, HTML, RTF
and DOCX.

**Reading.** A three-pane layout: chapter list on the left, the text in the middle, and your
notes and highlights on the right. Adjustable serif typography, line spacing and measure, so the
page can be made comfortable for a long session or for a tired one. Reading progress is saved per
book.

**Highlighting.** Five semantic colours, and they mean something:

| Colour | Meaning |
|---|---|
| 🟠 Amber | Key insight |
| 🟢 Emerald | Somatic / practice |
| 🔵 Sky | Concept / theory |
| 🌹 Rose | Personal resonance |
| 🟣 Lavender | Question to explore |

Highlight a paragraph or a custom phrase, add a note, filter by colour, or send any highlight
straight to the encrypted Journal.

**Explain.** One click on **Explain** for a paragraph, or **Explain Chapter** in the toolbar,
produces a structured explanation — *Core Meaning*, *Clinical / Therapeutic Significance*, *Key
Takeaways*, *Cross-References* — that keeps the surrounding chapter in context.

**Book Chat.** Each book has its own encrypted conversation thread. It retrieves and cites only
from that book, and every citation is a jump-to-passage link.

---

## 7. The Companion

The Companion answers questions about your material, in a grounded way.

**How it works.** When you send a message, Stillpoint searches your indexed books — a hybrid of
a local BM25 keyword index and on-device neural embeddings, fused with Reciprocal Rank Fusion
and diversified with MMR — and builds a prompt containing the most relevant passages. The reply
cites them inline as `[1]`, `[2]`, and each citation expands to the passage it came from.

**On-device by default.** The model is Apple Intelligence via
`FoundationModels.SystemLanguageModel`. Nothing is sent anywhere and no API key is needed.

**Optional cloud mode.** If you want a larger model, **Settings → AI & MiniMax** lets you add a
MiniMax key. It is off by default, needs explicit consent, and the key goes in the macOS
Keychain — never in preferences. When it is on, Stillpoint tells you clearly before each turn
that goes to the cloud.

**Safety.** Every message is checked by a deterministic crisis detector. If something is flagged,
the reply leads with a safety message and regional crisis resources, and the content is
de-escalated rather than answered straight.

**Suggested exercises.** Where a reply points at a practice, Stillpoint offers the matching
exercise as a one-click follow-up.

**Memory.** Long conversations are compacted automatically. A rolling summary carries the thread
so the model does not lose the plot, and older turns are summarised rather than dropped.

---

## 8. The Journal

The journal is a rich-text editor, not a plain text box.

- **Formatting** — headings, bold, italic, underline, bullet lists, via the native macOS text
  system.
- **Mood** — a 1–10 value on every entry, so the journal and the Progress charts agree.
- **Somatic emotion chips** — pick what you feel in the body.
- **Tags** — `#practice`, `#somatic`, `#values`. They are searchable.
- **Reflection prompts** — a rotating prompt sits at the top of a new entry. It is a suggestion,
  not a homework assignment; ignore it if it is not useful today.
- **AI reflection** — Stillpoint can offer a reflection on what you wrote, on-device.

Entries are encrypted with AES-256-GCM before they touch the disk. Deleted entries go to a
30-day recovery bin rather than vanishing, and you can restore them.

---

## 9. The Writing Studio

Twelve clinical writing templates, and six creative-writing forms.

**Clinical templates** — *Your Story, Safely Told*, *Letter to Your Younger Self*, *Values
Compass*, *Compassionate Letter*, *Strengths & Survival Inventory*, *Post-Traumatic Growth*, and
six more. Each is a sequence of prompts with milestones.

**Creative forms** — free writing, the letter, the elegy, the metaphor, the haiku, and one more.
These are for the writing itself, not for the therapy.

**Pacing.** Between prompts, Stillpoint checks your distress (SUDs). If it has climbed, the app
suggests a grounding practice before you continue. It does not block you.

**Tracking.** Word count, time focused, which milestone you have reached, and distress logged
across the session. All of it feeds the Progress tab.

---

## 10. Discover & Quizzes

Twelve structured assessments: Enneagram type, attachment style, strengths, values, and more.
Each produces a result that goes into your profile.

The point is not the label. It is that the Companion uses the results — your profile's
personality context, your stance, your frameworks — to pitch its support differently. A person
who responds to structure gets structure; a person who responds to images gets images.

Results can be deleted and retaken at any time.

---

## 11. Homework

Practice assigned when you finish a module.

- **Due dates and overdue state**, so a list does not quietly become a wall.
- **Frequency** — once, daily or weekly — and a repetition count, so you can see the streak.
- **Feedback** — rate each exercise for helpfulness and difficulty (1–5). Stillpoint uses this
  to surface what is actually working for you.
- **Reminders** — optional, per assignment.

---

## 12. The Library & the Free Library

### Your own books

Three ways to add material:

1. **Import Books…** in the Library toolbar — pick individual files (PDF, EPUB, TXT, Markdown,
   HTML, RTF, DOCX).
2. **Scan Folder for PDFs & EPUBs…** — point at a folder and take everything in it.
3. **Settings → Library** — register a folder, and Stillpoint indexes it on every launch. This
   is the "always up to date" option for a library you maintain.

Nothing is copied out of your folder and nothing is uploaded. Stillpoint reads the file, extracts
the text, chunks it, computes local embeddings, and stores an encrypted index. Your originals
stay where they are.

### The Free Library

Library tab → `⋯` → **Free Library…**

Everything in the catalogue is either public domain or published under an open licence. Nothing
is behind a paywall.

**Bundled — ships inside the app, public domain (CC0 1.0):**

- *Pragmatism* — William James
- *The Varieties of Religious Experience* — William James
- *A Pluralistic Universe* — William James
- *Meditations* — Marcus Aurelius

**Downloadable — fetched from the World Health Organization's own repository (CC BY-NC-SA 3.0
IGO):**

- *Doing What Matters in Times of Stress* — the illustrated guide to grounding, unhooking,
  values and making room
- *Problem Management Plus (PM+)* — eight sessions of problem-solving and behavioural activation
- *Self-Help Plus (SH+)* — a group stress-management course
- *Group Interpersonal Therapy for Depression*
- *Group Problem Management Plus (Group PM+)*

**Linked — free classics at their publisher:**

- *The Hindu Yogi Science of Breath* — Yogi Ramacharaka
- *The Psychology of Man's Possible Evolution* — P. D. Ouspensky
- *Raja Yoga* — Swami Vivekananda
- *Thought-Forms* — Annie Besant & Charles Leadbeater
- *The Psychological Types* — C. G. Jung
- *The Story of My Experiments with Truth* — Mahatma Gandhi
- *The Story of My Life* — Helen Keller
- *The Practice of Autosuggestion* — Émile Coué

**Install All Bundled** installs the four public-domain texts in one go. The WHO guides download
on click, straight from WHO's IRIS repository, so their licence terms are honoured exactly as
WHO intended. The linked classics open at the publisher; download the file there and add it with
**Import Books…**.

### Search tuning

The `⋯` menu also has **Search Tuning (RAG)**: the balance between semantic and keyword
matching, how diverse the results should be, and how many passages to pull per book. If the
Companion's answers feel too generic, raise diversity; if they feel scattered, raise the
keyword weight.

---

## 13. Progress

- **Mood & distress trend over 30 days** — your own chart, computed from your own check-ins.
- **Course completion by framework** — progress through each of the ten.
- **Therapeutic words** — journal, clinical writing and creative writing counted together.
- **Creative 5-D average** — the deterministic evaluator's score on your creative pieces.
- **Self-discovery completion** — which assessments are done.
- **Recent sessions** — with the before-and-after distress for each, so you can see at a glance
  which modules moved the needle.

---

## 14. Settings

**AI & MiniMax.** AI mode (on-device or MiniMax), response length (brief ~90 words, balanced
~170, detailed ~280), Apple Intelligence availability, the MiniMax key, model and base URL,
cloud consent, and token-usage tracking.

**Encryption & Vault.** Where the vault is, an explanation of the scheme, an integrity check that
verifies every container, the rolling-snapshot list with restore, the 30-day recovery bin,
passphrase-encrypted backup export and import, and the danger zone.

**Library.** Register a library folder, re-index on demand, and see the conventional folders
Stillpoint looks in.

**About Stillpoint.** Version, the **Contact & Support** panel, **Support the Project**
(Monzo donations), the crisis-resource region picker, and the scope note.

### Contact & Support

Five buttons, each opening your mail app with the right subject and a skeleton message:

- **Feedback**
- **Bug Report**
- **Question**
- **Crisis Resource Correction** — if a crisis contact is out of date, this is the fastest way to
  get it fixed
- **Partnership**

There is also a direct link to the source code and to the issue tracker. A GitHub issue is the
fastest route to a fix, because it carries the app version, the platform and the steps to
reproduce.

---

## 15. Privacy, encryption and backups

### The master key

A 256-bit key generated with `CryptoKit`, stored **only** in your login Keychain with
`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`. It does not sync to iCloud, does not appear in
any backup, and does not leave the machine.

### Per-file keys

Each file derives its own key with HKDF-SHA256, with the file's **purpose** bound in as AES-256-GCM
Additional Authenticated Data. A journal entry's key cannot decrypt a conversation file, even
inside the app's own process.

### Writes

Atomic — content goes to a temporary file and is renamed into place — with the last known-good
copy kept as a `.bak`. If a container fails authentication on read, Stillpoint silently restores
the previous good version instead of handing you a corrupt vault.

### Backups

- **Automatic snapshots** every five minutes on changes, and on quit, keeping the twelve most
  recent. Encrypted, in `~/Library/Application Support/Stillpoint/Backups`.
- **Portable backup** — **Settings → Encryption & Vault → Export Encrypted Backup…** produces a
  `.spbackup` encrypted with PBKDF2-HMAC-SHA256 (310,000 rounds) plus AES-256-GCM. Move it to
  another Mac and import it there with the passphrase.

### Moving to another Mac

1. On the old Mac, export an encrypted backup and remember the passphrase.
2. Copy the `.spbackup` across.
3. Install Stillpoint on the new Mac.
4. **Settings → Encryption & Vault → Restore from Backup…**

Your library of books is not in the backup by design — you keep the originals, and you register
the folder again on the new machine.

---

## 16. Keyboard shortcuts

| Shortcut | Action |
|---|---|
| `⌘K` | Quick command palette — jump to anything |
| `⌘N` | New journal entry |
| `⇧⌘N` | New companion conversation |
| `⌘1`…`⌘9`, `⌘0` | Jump to a tab |
| `⌘R` | Start the recommended session |
| `⇧⌘M` | Mood & somatic check-in |
| `⌘,` | Settings |

---

## 17. Troubleshooting

**"Apple Intelligence is unavailable."**
Stillpoint runs on Apple Silicon with macOS 26 and Apple Intelligence enabled. Check
**System Settings → Apple Intelligence & Siri**. The app still works without it — the companion
needs it, the courses and the journal do not.

**The Companion gives generic answers.**
It is answering from an empty or thin library. Install the bundled free texts
(**Library → `⋯` → Free Library… → Install All Bundled**) and add your own books. Citations
appear only when there is something to cite.

**A book failed to index.**
Open it and check it is a real text document. Scanned image-only PDFs have no text to extract and
need OCR first — Stillpoint says so explicitly rather than indexing an empty book. Password-
protected files cannot be read either.

**Indexing a large folder is slow.**
Extraction, chunking and embedding happen locally and take time. Start with a smaller folder,
or add books individually while you work.

**The sidebar looks odd / the app is unresponsive after a big import.**
Embedding is CPU-bound. Stillpoint stays responsive, but the progress of each book is shown in
the Library tab.

**I lost the passphrase for a backup.**
A passphrase-encrypted backup cannot be recovered. The vault itself, however, is still readable
on the original machine — the key is in the Keychain.

**Something is wrong with a crisis contact.**
Please report it: **Settings → About Stillpoint → Crisis Resource Correction**. That is the
fastest path to getting it fixed, and it matters more than almost anything else you could send.

---

## 18. A suggested four-week plan

This is not a treatment protocol. It is a reasonable way to get the most out of the app.

**Week one — stabilise.**
*Foundations of Safety*, one module every other day. Daily check-in, even if it is two taps.
One journalling entry of three sentences. Nothing else.

**Week two — start noticing.**
*Body Wisdom*, one module a week. Add the interoception exercises to the end of your check-in.
Begin the Quick Regulation exercises as a floor, not a goal — three minutes when it is bad.

**Week three — write.**
Pick one writing template. *Values Compass* is a good first one. Do one prompt a week, not the
whole thing. Let the pacing checks do their job.

**Week four — look back.**
Open **Progress**. Find the module where the distress delta was biggest. Find the week it was
worst. Read the journal entries from both. That comparison is the thing the app is for.

After that, go where the gaps are.

---

## 19. A note on scope

Stillpoint is a self-reflection and psychoeducation tool. It is not a medical device, it does not
diagnose, and it does not replace care from a qualified clinician.

If you are in crisis, please contact your local emergency number or a crisis line. The regional
crisis contacts in **Settings → About Stillpoint** are there to help you find the right one, and
they are kept current by the person who maintains this project.

---

*Stillpoint is MIT licensed. If it helped and you want to support the work, there is a Monzo
link in **Settings → About Stillpoint** and in the Help menu.*
