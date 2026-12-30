# TripSplit

An offline-first Flutter app for splitting expenses on group trips — no accounts, no login, no cloud sync. Everything stays on your device in SQLite via Drift.

## Current Status

| Stage | Scope | Status |
|---|---|---|
| Stage 1 | Charcoal & Rose theme (Dark & Light), bundled fonts, reusable components | Done |
| Stage 2 | Drift (SQLite) database, integer-paise split/balance/settlement logic, member-deletion guard, expense validation, unit tests | Done |
| Stage 3 | All screens & interactive flows, frosted glass navigation, multi-payer auto-total & inline validation | Done |
| Stage 4 | JSON backup export/import, bundled-font PDF report, PNG image report sharing, app icon & name | Done |

All core features are complete and wired offline.

## Features

- **100% Offline:** Local Drift (SQLite) database starting completely empty (no sample data).
- **Trips & Members:** Create, edit, and delete trips with per-trip currency (`₹ INR` default, plus `$ USD`, `€ EUR`, `£ GBP`, no currency conversion). Add and rename members at any time.
- **Member-Deletion Guard:** Removing a member who appears in any expense or settlement is blocked with an explanation (enforced both in the repository and by SQLite `PRAGMA foreign_keys = ON` + `KeyAction.restrict`). Deleting an entire trip atomically removes all its records.
- **Flexible Expenses:**
  - Single or multiple payers.
  - When several payers are selected and the main **Amount** is empty, it auto-fills from the sum of payer amounts and stays updated.
  - Manually typed or saved totals are never overwritten — shows remaining/over difference with a **Use ₹X as total** action.
  - Split **equally**, by **exact amount**, **percentage** (basis points), or **shares** among any chosen members.
  - Strict validation with field-local error messages that clear immediately when fixed.
  - Warns before discarding unsaved expense or split changes.
- **Exact Money Math:** All amounts are stored strictly as integer minor units (paise/cents). Equal splits distribute remainder paise deterministically; percentage and share splits use the `BigInt` largest-remainder method so totals always match exactly.
- **Balances & Settle Up:** Net balances (`totalPaid - totalShare + settlementsPaid - settlementsReceived`), compact greedy settlement suggestions, **Mark as paid**, and **Undo** via SnackBar or the settled payments list.
- **Backup & Restore:** Export versioned JSON backups and import with strict schema/sum/FK validation, confirmation before replacing existing data, and atomic SQLite restore (leaves current data untouched if import fails).
- **Report Sharing:** Share multi-page PDF reports (using bundled `Manrope` and `Oswald` fonts with crisp `₹` and Unicode names) or Charcoal & Rose PNG report cards containing expenses, balances, and who pays whom.
- **Summaries:** Category breakdown (Stay, Food, Travel, Activities) with an animated donut chart and daily spending bars.

## Design

- **Charcoal & Rose** paired Dark and Light themes with a persistent toggle in Settings.
- **Bundled Fonts (no runtime downloads):**
  - `Manrope` (400, 500, 600, 700) — headings, body, and labels
  - `Oswald` (500, 600, 700) — condensed `tabular-nums` currency numerals
  - OFL license files bundled in `assets/fonts/`.
- **Continuous Corners:** Apple-style `RoundedSuperellipseBorder` throughout cards, hero panels, sheets, inputs, and buttons.
- **Frosted Glass Bottom Bar:** Floating `BackdropFilter` 3-tab bar (`Expenses`, `Balances`, `Summary`) with content scrolling behind it.
- **White Semi-Bold on Rose:** All rose action buttons and badges use white semi-bold text.
- **Keyboard-Safe Forms:** System keyboard only, with focus-aware auto-scroll and sticky bottom Save/Apply buttons.

## Screens

- `My Trips` & `Create / Edit Trip`
- `Trip Shell` (`Expenses` dashboard, `Balances`, `Summary`)
- `Add / Edit Expense` & `Split Options`
- `Expense Detail` & `Member Detail`
- `Settle Up`
- `Settings & Backup`

## Project Structure

```text
lib/
├── main.dart
├── app.dart
├── core/
│   ├── money/            # Currency formatting & pure-string decimal/bps parsers
│   ├── theme/            # Charcoal & Rose Dark/Light tokens, typography, shapes
│   └── utils/            # Date formatters & offline UUID v4 generator
├── data/
│   ├── database/         # Drift schema, migrations, generated code
│   └── repositories/     # Settings & Trip repositories (CRUD + guards)
├── domain/
│   ├── logic/            # Pure-Dart split, balance, settlement & summary math
│   └── models/           # Immutable records, enums & typed exceptions
└── presentation/
    ├── controllers/      # AppSettingsController (theme & default currency)
    ├── screens/          # All app screens & tab views
    └── widgets/          # Reusable design-system components
assets/
└── fonts/                # Bundled Manrope & Oswald TTFs + OFL licenses
test/
├── data/                 # In-memory Drift CRUD, FK RESTRICT & guard tests
├── domain/               # Split, remainder, validation, balance & summary tests
├── add_expense_multi_payer_test.dart
├── screens_smoke_test.dart
└── theme_components_test.dart
```

## Getting Started

Requirements: **Flutter 3.50.4+** (Dart 3.14.4+) using `package:material_ui/material_ui.dart`.

```bash
flutter pub get
dart run build_runner build
flutter analyze
flutter test
flutter run
```

To generate Drift code again after editing `lib/data/database/app_database.dart`:

```bash
flutter pub run build_runner build
```

## License

Bundled font licenses are included at:
- [assets/fonts/Manrope-OFL.txt](assets/fonts/Manrope-OFL.txt)
- [assets/fonts/Oswald-OFL.txt](assets/fonts/Oswald-OFL.txt)
