# DocuCraft

**Your Complete Document Workspace.**

DocuCraft is an offline-first Android document productivity application. It brings document scanning, PDF management, OCR, document organization, and optional AI assistance into one polished, privacy-focused experience.

## Product principles

- **Free for everyone:** no subscriptions, premium feature locks, watermarks, or artificial scanning limits.
- **Offline-first:** essential scanning, PDF, OCR, and document-management workflows should work without an internet connection.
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

## Project status

**Current repository state:** initial README and project brief.  
**Implementation status:** not yet verified.  
**Next milestone:** Phase 1 — foundation.

---

DocuCraft is intended to be a beautiful, reliable, privacy-focused, completely free document productivity application.