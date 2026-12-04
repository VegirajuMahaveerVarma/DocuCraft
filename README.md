# DocuCraft

**One workspace for scanning, managing, and working with documents.**

DocuCraft is an Android-first document productivity app built with Flutter. The goal is to bring everyday document workflows—scanning paper, creating PDFs, organizing files, and editing PDFs—into one straightforward app instead of making people jump between several utilities.

> **Project status:** Active MVP development. Features listed as implemented are present in the codebase, but some still need physical-device and real-file validation. This is not yet a production release.

---

## Contents

- [The idea](#the-idea)
- [Vision and product principles](#vision-and-product-principles)
- [Who it is for](#who-it-is-for)
- [Product scope](#product-scope)
- [Current feature status](#current-feature-status)
- [Technology stack](#technology-stack)
- [Architecture and project structure](#architecture-and-project-structure)
- [Development plan](#development-plan)
- [Quality and engineering principles](#quality-and-engineering-principles)
- [Build and run](#build-and-run)
- [CI and APK builds](#ci-and-apk-builds)
- [Known limitations and next priorities](#known-limitations-and-next-priorities)

---

## The idea

Documents are part of everyday life: notes, forms, receipts, identity documents, assignments, invoices, contracts, and books. Handling them often means using separate apps for scanning, cropping, converting, compressing, merging, sharing, and storing.

DocuCraft aims to make those tasks feel like one continuous workflow:

1. **Capture** a paper document or import an existing file.
2. **Improve** the pages by cropping, rotating, and adjusting them.
3. **Create** a clean PDF or convert between supported formats.
4. **Organize** documents with folders, favorites, search, and history.
5. **Work with** PDFs using practical tools.
6. **Understand** document content with OCR and optional AI features as they mature.

The product should be useful for a quick one-page scan as well as larger document workflows.

## Vision and product principles

- **Simple to use:** common actions should be easy to find, with clear labels and helpful empty, loading, and error states.
- **Local-first:** prefer on-device processing and app-managed local storage where technically practical. Clearly disclose when a feature needs a network connection.
- **Privacy-conscious:** do not upload documents without an explicit user action and clear explanation.
- **Useful core tools:** aim to make everyday functionality accessible without requiring a subscription, while recognizing that hosting, maintenance, licensing, and development have real costs.
- **Reliable before extensive:** a feature is not complete just because its button exists. It must work with real files, handle errors, and be tested.
- **Non-destructive by default:** preserve source documents and make it clear when an operation creates a new file or changes an existing one.
- **Honest product claims:** distinguish implemented, in-progress, planned, and experimental functionality.

## Who it is for

The initial focus is on people who regularly handle documents on an Android phone:

- Students scanning notes, assignments, and study material.
- Professionals managing forms, reports, receipts, and work PDFs.
- Small businesses handling invoices, records, and paperwork.
- Anyone who wants a convenient local document library and everyday PDF utilities.

These are intended audiences, not claims that every specialized workflow is already supported.

## Product scope

The long-term product is organized around these areas:

| Area | Purpose |
| --- | --- |
| Home | Quick access to scanning, recent files, and common actions |
| Scanner | Capture multi-page paper documents and create PDFs |
| Image tools | Crop, rotate, enhance, and prepare images for documents |
| PDF tools | Merge, split, reorder, rotate, watermark, optimize, and convert PDFs |
| Documents | Browse, search, sort, favorite, and organize local files |
| OCR | Extract text and make scanned documents searchable |
| Activity | Review recent document actions |
| AI assistant (future) | Ask questions about files, summarize, translate, and extract information with user consent |
| Settings | Manage app preferences and storage-related options |

## Current feature status

Status labels are deliberate: **Implemented** means the feature exists in the current code; it does not mean every device and edge case has been fully validated.

### Implemented in the app

- Flutter Material 3 app with Home, Documents, Tools, Activity, and Settings destinations.
- Import files into app-managed local document storage.
- Browse documents, search by filename, filter by file type, sort, rename, share, select multiple files, apply bulk actions, and manage a recoverable Trash with restore and permanent deletion.
- Mark documents as favorites and organize them into folders.
- View PDFs inside the app.
- Create PDFs from selected images.
- Edit image copies on-device: rotate, center-crop, grayscale, black-and-white threshold, brightness/contrast adjustment, and resize; export as PNG while preserving the original.
- Merge PDF files.
- Split PDFs using page ranges.
- Optimize PDFs using the current PDF processing library.
- Rotate PDF pages and reorder pages.
- Add text watermarks, page numbers, and single-page text notes with selectable corner placement.
- Export PDF pages as PNG images.
- Keep a local activity history for supported document actions.
- View document-library storage usage, including total file count, estimated file size, and PDF/image/other file breakdown.
- Extract text from images and rendered PDF pages using on-device ML Kit OCR; choose Latin, Devanagari, Chinese, Japanese, or Korean recognition scripts on Android; copy the result or save it as a TXT file.
- Create searchable PDFs that retain rendered page images and add a low-visibility OCR text layer for text selection and search (Latin-script OCR).

### Integrated but needs device validation

- Android document scanning through Google ML Kit Document Scanner, including multi-page capture and gallery import.
- Scanner launch and PDF saving should be verified on supported physical Android devices and Google Play services configurations.
- PDF operations need broader testing with encrypted, malformed, unusually large, and mixed-size documents.

### Planned / not yet shipped

- Additional OCR scripts on platforms other than Android, searchable text-layer support for non-Latin scripts, and accuracy validation across real-world scans.
- Password protection and PDF signing.
- Interactive freeform crop selection, straighten/perspective correction, undo/redo, and page enhancement controls.
- Dedicated ID, receipt, book, business-card, and QR workflows.
- AI-powered document questions, summaries, translation, and extraction.
- Production-grade backup/sync options, if introduced with clear privacy controls.

Do not treat planned items as available functionality.

## Technology stack

### Current application stack

| Layer | Technology | Role |
| --- | --- | --- |
| App framework | Flutter | Cross-platform UI framework; Android is the first target |
| Language | Dart | App logic and UI |
| UI | Material 3 / Flutter Material | App components and visual system |
| State management | Riverpod | Reactive state management |
| Navigation | GoRouter | App navigation |
| Android scanner | Google ML Kit Document Scanner plugin | Native document capture workflow |
| PDF creation | `pdf` package | Generate PDFs from images and content |
| PDF viewing | `pdfx` | Render and display PDF documents |
| PDF operations | `pdf_document`, `pdf_manipulator` | Merge, split, optimize, rotate, reorder, watermark, and render |
| Image processing | `image` | Decode, rotate, crop, adjust, resize, and encode images on-device |
| OCR | `google_mlkit_text_recognition` | On-device text recognition for images and rendered PDF pages |
| File selection | `file_picker` | Import documents and images |
| File paths / storage | `path_provider` and Dart file APIs | App-managed local file storage |
| Sharing | `share_plus` | Share generated and imported files |
| Opening files | `open_filex` | Open supported files with other apps |
| CI | GitHub Actions | Format, analyze, test, build, and upload debug APK artifacts |

Package versions and actual dependency declarations are maintained in [pubspec.yaml](pubspec.yaml). Review package maintenance, Android compatibility, transitive dependencies, and licenses before adding or upgrading packages.

### Future technology options (not current dependencies)

These are possible directions, not promises or claims about the current implementation:

| Area | Candidate | When it may be useful |
| --- | --- | --- |
| Structured local database | SQLite with Drift | When metadata and search outgrow the current lightweight local index |
| Image processing | OpenCV or suitable native image libraries | Advanced perspective correction and image enhancement |
| OCR | Tesseract or ML Kit Text Recognition | Offline or on-device text extraction, after accuracy and language evaluation |
| Android camera control | CameraX via a maintained Flutter/native integration | If the integrated scanner does not provide the required capture experience |
| Backend API | Python with FastAPI | Only for features that genuinely require a server |
| Server database | PostgreSQL | For an explicitly opted-in account or sync service |
| AI / retrieval | A modular LLM and document retrieval pipeline | Optional document assistance with clear data handling and consent |

A backend, cloud account, or AI provider is not required for the current local document workflows. Any future cloud feature must explain what data leaves the device, why it is needed, and how the user controls it.

## Architecture and project structure

The codebase is organized by app areas and features. Keep UI, document operations, storage, and platform integrations separated so that one feature can evolve without entangling the rest of the app.

Current high-level structure:

```text
.
├── .github/
│   └── workflows/
│       └── flutter-ci.yml
├── lib/
│   ├── app/
│   │   ├── router/
│   │   └── theme/
│   ├── features/
│   │   ├── activity/
│   │   ├── documents/
│   │   ├── home/
│   │   ├── scanner/
│   │   ├── settings/
│   │   └── tools/
│   └── shared/
├── test/
├── README.md
└── pubspec.yaml
```

As the app grows, new capabilities can be split into focused feature modules such as OCR, image editing, and the optional AI assistant. Avoid creating empty modules or abstractions before there is a real use case.

### Architectural boundaries

- **Presentation:** screens, widgets, navigation, and user interaction.
- **Feature logic:** validation and orchestration for a user-facing workflow.
- **Document engines:** PDF/image processing behind small service interfaces.
- **Storage:** document bytes, metadata, folders, favorites, and activity history.
- **Platform integration:** Android scanner and other native capabilities.

Prefer testable services for file operations. Keep long-running processing away from UI rendering, handle errors at the workflow boundary, and never silently overwrite a user's source file.

## Development plan

The plan is milestone-based. Work should move forward when the current milestone meets its exit criteria, not merely when its screens are present.

| Milestone | Focus | Main work | Exit criteria |
| --- | --- | --- | --- |
| 1. Foundation | App stability | Flutter setup, Android host configuration, navigation, theme, dependency review | App launches reliably; CI is green |
| 2. Scanner reliability | Capture workflow | Scanner launch, permissions / Play services handling, multi-page capture, cancellation, save and reopen PDF | Tested on physical Android devices; errors are understandable |
| 3. Document library | Everyday management | Search, sorting, folders, favorites, metadata integrity, batch actions | Reliable with many files and app restarts |
| 4. PDF toolkit | Core PDF workflows | Merge, split, rotate, reorder, watermark, numbering, optimize, image export | Real-file tests; source preservation; clear failure handling |
| 5. Image and page editing | Better scan quality | Crop, rotate, page reorder/delete, filters, perspective correction | Repeatable page editing with preview and undo/cancel |
| 6. OCR | Searchable content | Text extraction, language support, searchable PDF and text search | Accuracy and offline behaviour measured on sample documents |
| 7. Specialized capture | Document types | ID cards, receipts, books, business cards, QR codes | Each workflow has a defined output and device tests |
| 8. Optional AI | Document understanding | Ask questions, summaries, translation, structured extraction | Consent, privacy controls, quality evaluation, and cost model documented |
| 9. Release readiness | Production quality | Accessibility, performance, security review, compatibility, crash handling, release signing | Release checklist complete; signed release build verified |

### Immediate priorities

1. Complete physical-device scanner validation and fix device-specific issues.
2. Validate PDF and searchable-PDF output with representative real files, including malformed and large documents.
3. Expand automated storage, OCR, and PDF regression tests.
4. Add searchable content indexing to the document library.

### Next development session — pending checklist

The following work is intentionally left open for the next development session. These are follow-up tasks, not completed features.

- [ ] **CI/build:** Check the latest GitHub Actions runs after the recent PDF page-range parser and page-note placement changes. Fix any formatting, analyzer, test, or Android build failures; confirm the APK artifact is uploaded.
- [ ] **Scanner launch:** Investigate the reported issue where tapping **Start Scanning** does not open the scanner. Review the ML Kit scanner integration, Android host activity/manifest configuration, Play services requirements, and error handling. Then verify on a supported physical Android device; a green CI build alone is not sufficient.
- [ ] **PDF annotations:** Continue beyond corner-positioned page notes. Review annotation options and implement useful controls such as font size, opacity, and page selection/ranges where supported by the PDF library. Keep the original PDF unchanged.
- [ ] **PDF regression coverage:** Exercise page deletion, split, merge, rotate, reorder, watermark, page numbering, notes, and export with multi-page, mixed-size, large, malformed, and encrypted PDFs. Document unsupported cases clearly.
- [ ] **Image/page editing:** Continue interactive crop selection, perspective correction, undo/redo, and scan enhancement controls. Verify previews match saved output.
- [ ] **OCR/searchable PDFs:** Test OCR against real scans and multiple scripts. Improve error handling and document the current Latin-only searchable text layer limitation.
- [ ] **Library search:** Plan and implement document-content indexing/search after checking storage, indexing consistency, restart recovery, and performance.
- [ ] **Release readiness:** Once the above is stable, run the full regression suite and verify a fresh Android APK before asking for user-side testing.

**Last development checkpoint:** PDF page-note placement was extended to support all four corners, and the page-range parser regular expression was corrected. The latest CI run must still be checked before treating those changes as verified.

## Quality and engineering principles

- Inspect the existing implementation before changing it.
- Keep changes focused and avoid unrelated rewrites.
- Run Dart formatting, Flutter analysis, automated tests, and an Android build after meaningful changes.
- Test critical flows on physical Android devices; CI cannot prove camera, scanner, storage-provider, or device-specific behaviour.
- Test empty files, unsupported formats, malformed PDFs, large documents, duplicate names, low storage, cancelled pickers, and permission failures.
- Preserve originals. Generated or transformed files should have clear names and destinations.
- Avoid blocking the UI during expensive processing.
- Do not commit API keys, credentials, private documents, or user data.
- Check dependency licenses and maintenance status.
- Clearly label unfinished or network-dependent features.
- Do not claim a feature or build is verified until the relevant checks have actually passed.

## Build and run

### Requirements

- Flutter SDK on the stable channel.
- Dart SDK compatible with the constraint in `pubspec.yaml`.
- Android Studio or Android SDK command-line tools.
- A configured Android emulator or physical Android device.
- For scanner testing: a supported Android device with Google Play services.

### Commands

Clone the repository and enter the project directory:

```bash
git clone https://github.com/VegirajuMahaveerVarma/DocuCraft.git
cd DocuCraft
```

Install dependencies and run static analysis/tests:

```bash
flutter pub get
dart format .
flutter analyze
flutter test
```

Run on a connected Android device or emulator:

```bash
flutter devices
flutter run
```

Build a local debug APK:

```bash
flutter build apk --debug
```

The generated APK is normally located at:

```text
build/app/outputs/flutter-apk/app-debug.apk
```

The repository CI currently generates the Android platform host during its workflow. If the Android platform folder is not present in a local checkout, generate it before running Android commands:

```bash
flutter create --platforms=android --org=com.docucraft --project-name=docucraft .
```

The CI workflow applies the required scanner host activity configuration after generating the Android host. Keep local Android host configuration aligned with the workflow when testing the scanner.

## CI and APK builds

GitHub Actions workflow: [Flutter CI](.github/workflows/flutter-ci.yml)

On pushes and pull requests to `main`, the workflow:

1. Sets up Flutter stable.
2. Generates the Android host project.
3. Installs dependencies.
4. Checks formatting.
5. Runs Flutter static analysis.
6. Runs automated tests.
7. Builds a debug APK.
8. Uploads the APK as the `docucraft-debug-apk` artifact.

Artifacts are temporary CI outputs and expire according to the workflow retention setting. A successful CI build confirms the automated pipeline, not complete physical-device validation or production readiness.

## Known limitations and next priorities

- Android scanner behaviour must be validated on physical devices, including scanner launch, cancellation, gallery import, multi-page capture, and saving.
- PDF processing libraries may behave differently across unusual, encrypted, damaged, or very large PDFs; compatibility needs systematic tests.
- The current document search and organization experience is an MVP and can be expanded. Trash recovery is local metadata-based; permanent deletion removes the stored copy from DocuCraft. The Settings storage summary reports indexed document file sizes; it does not measure the full application footprint or temporary cache.
- OCR text extraction is implemented for images and rendered PDF pages; searchable PDF generation and document-content indexing remain planned. Password protection, digital signing, and AI assistance are not currently shipped.
- The project does not yet claim production-grade cloud sync, backup, or cross-device account support.
- A debug APK is for development/testing and is not a substitute for a signed release build.

---

**DocuCraft's direction:** make document workflows feel like one coherent product—easy to use, careful with privacy, dependable with real files, and transparent about what is ready and what is still being built.
