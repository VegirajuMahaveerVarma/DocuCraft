# DocuCraft

**Your Complete Document Workspace.**

DocuCraft is an offline-first Android document productivity application. It brings document scanning, PDF management, OCR, document organization, and optional AI assistance into one polished, privacy-focused experience.

## Product principles

- **Accessible core tools:** aim to keep everyday document workflows usable without requiring a subscription, subject to operating, licensing, and maintenance costs.
- **Offline-first direction:** keep document processing on-device wherever practical; network-dependent features must be clearly identified.
- **Privacy by default:** documents stay on-device unless the user explicitly chooses an optional cloud service.
- **Quality over quantity:** ship reliable, tested functionality instead of presenting unfinished features as complete.

## Primary platform

- Android first
- Flutter and Dart
- Kotlin for Android-native integrations

## Technology direction

| Area | Planned technology |
| --- | --- |
| Mobile UI | Flutter, Dart, Material 3 |
| State management | Riverpod |
| Navigation | GoRouter |
| Android integration | Kotlin, CameraX, Storage Access Framework |
| Image processing | OpenCV |
| OCR | Tesseract OCR and/or Google ML Kit |
| Local database | SQLite with Drift |
| Local storage | Android application-managed storage |
| Optional backend | Python, FastAPI, PostgreSQL |
| Optional AI | Modular local or explicitly consented cloud AI |

Dependencies must be checked for Android compatibility, maintenance, performance, and license compatibility before adoption. Avoid paid SDKs and services that make core features dependent on subscriptions.

## Planned application areas

1. Home dashboard
2. Document scanner and image enhancement
3. Multi-page document editor
4. PDF toolkit: convert, organize, optimize, edit, and secure
5. Offline OCR and searchable documents
6. Local document library and folders
7. Specialized ID, receipt, book, business-card, and QR scanning
8. Optional DocuCraft AI assistant
9. Activity history and settings

## Architecture

Use Clean Architecture principles with feature-based modular organization. Keep presentation, business logic, data access, and document-processing engines separated without adding unnecessary abstractions.

Suggested top-level structure:

```text
docucraft/
├── android/
├── assets/
├── lib/
│   ├── app/
│   │   ├── router/
│   │   └── theme/
│   ├── core/
│   │   ├── constants/
│   │   ├── database/
│   │   ├── errors/
│   │   ├── services/
│   │   ├── storage/
│   │   ├── utils/
│   │   └── widgets/
│   ├── features/
│   │   ├── home/
│   │   ├── scanner/
│   │   ├── image_editor/
│   │   ├── pdf_editor/
│   │   ├── pdf_tools/
│   │   ├── ocr/
│   │   ├── documents/
│   │   ├── id_scanner/
│   │   ├── receipt_scanner/
│   │   ├── ai_assistant/
│   │   ├── activity/
│   │   └── settings/
│   └── shared/
├── test/
├── integration_test/
├── docs/
├── README.md
└── pubspec.yaml
```

## Development roadmap

| Phase | Scope | Exit criteria |
| --- | --- | --- |
| 1. Foundation | Flutter setup, Android configuration, architecture, initial dependencies | Stable app foundation |
| 2. UI/UX | Five destinations, design system, themes, responsive states | Polished navigable interface |
| 3. Scanner | Camera, document detection, capture, crop, perspective correction, filters | Tested scanning workflow |
| 4. PDF generation | Multi-page capture, PDF creation, preview, save, share | Valid PDFs from scans |
| 5. PDF toolkit | Merge, split, compress, rotate, extract, convert, protect | Tested PDF operations |
| 6. OCR | Text extraction, searchable PDFs, language support | Useful offline OCR |
| 7. Document management | Folders, search, favorites, sorting, batch actions | Reliable local library |
| 8. Advanced features | ID, receipt, book, business-card scanning and signatures | Individually tested modules |
| 9. AI assistant | Ask PDF, summaries, translation, extraction, classification | Consent-aware AI features |
| 10. Production release | Performance, security, compatibility, automated tests, release build | Verified production candidate |

## Engineering standards

- Inspect existing code before modifying it.
- Work phase by phase; do not generate the entire app as one code dump.
- Use null safety and avoid deprecated APIs.
- Validate dependency compatibility and licensing.
- Never hardcode secrets or API keys.
- Do not use mock behavior as a substitute for real functionality.
- Clearly identify incomplete features and external dependencies.
- Handle malformed files, permission denial, low storage, and interrupted operations.
- Keep expensive processing off the UI thread.
- Test meaningful user workflows and run static analysis regularly.
- Never claim a feature is complete or that the app builds without actually verifying it.
- Preserve originals and obtain confirmation before destructive changes.

## Initial setup

Application name: `docucraft`  
Organization: `com.docucraft`  
Android application ID: `com.docucraft.docucraft`

Start by inspecting the available Flutter, Dart, Android SDK, Java/Kotlin, and device environment. Then establish Phase 1, implement the design tokens and navigation, and document verification results.

## Current implementation

Implemented in the Flutter Android app:

- Material 3 navigation with Home, Documents, Tools, Activity, and Settings destinations.
- Local document import, private app storage, search, type filters, sorting, rename, share, delete, file details, favorites, and folders.
- In-app PDF viewing.
- Android ML Kit document scanner integration with multi-page PDF output and gallery import.
- Images-to-PDF conversion.
- PDF merge, page-range split, lossless optimization, rotation, custom page ordering, text watermarking, and page-to-PNG export.
- GitHub Actions workflow for formatting, static analysis, widget tests, and debug APK artifacts.

Some listed workflows still require validation on physical Android devices and with a range of real-world PDFs. OCR, password protection, digital signing, and additional editor functions remain planned rather than shipped.

## Project status

**Current stage:** Android MVP feature development and integration testing.  
**Latest verified build:** see the GitHub Actions workflow runs for the exact commit and artifact status.  
**Next milestone:** consolidate feature checks, test document edge cases, and improve the scanner and PDF editing experience.

---

DocuCraft aims to be a polished, privacy-conscious document workspace with a useful set of accessible core tools.