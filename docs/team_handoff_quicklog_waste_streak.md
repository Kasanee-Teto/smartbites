# Team Handoff: Quick Log, Sisa Makanan, Streak Logic & Undo SnackBar

**From:** Louis
**To:** Edbert, Gilbert, Jessica
**Date:** 2026-12-21
**Base Commit:** `ea7914b` (includes PR #15 & PR #16)
**Scope Note:** Louis implemented changes **strictly in Louis's scope** (`quick_log_sheet.dart`, `main_navigation.dart`, `widget_test.dart`). No teammate source files or `mock_data.dart` were modified.

---

## Already Shipped in PR #16 (`ea7914b`) — Acknowledged

- **Gilbert:** `PantryItem.unitPrice`, `pantryStockValues()`, `DiscardItemSheet`, and updated pantry expiry integration are already merged.
- **Edbert:** `FoodWasteScreen` now uses `pantryStockValues(widget.pantryItems)` and `onAddPantryRecord`; `water_tracker_test.dart` was updated for the 4-tab layout.
- **Louis (`QuickLogSheet` upstream in PR #16):** Searchable `Sisa bahan pantry` list (3 visible items, `'Lihat semua N bahan'`, `'Cari bahan pantry'`, photos, expandable fraction buttons).

---

## Summary of 4 Findings & Louis-Side Fixes (Applied on top of `ea7914b`)

| # | Issue Raised | Root Cause Found in Code | Fix Applied (Louis's Scope) |
|---|---|---|---|
| 1 | `Jajan / Makan di Luar` felt locked to 4 fixed presets with optional manual input below | `QuickLogSheet` placed 4 one-tap auto-submitting presets above the manual form (`quick_log_sheet.dart`). Users could not edit name/price before logging or reuse their own recent snacks. | Redesigned Tab 0 to **custom-first**: editable `Nama makanan / jajan` and `Biaya` fields at the top, quick-nominal chips (`Rp 5.000`–`Rp 25.000`), and `'Isi cepat'` suggestion chips merging the user's recent `ExternalMealLog` entries + default kos suggestions (tapping **prefills**, never locks or auto-submits). |
| 2 | `Sisa Makanan` only had vague `Sedikit` / `Setengah` / `Semua` labels without metrics or editable Rupiah estimate | `QuickLogSheet` only offered `Sedikit` / `Setengah` / `Semua` buttons with no `Jumlah + Satuan` input or editable `Rp` loss field. In addition, `MainNavigation._addWasteRecord()` called `WastePortions.fractionOf(record.portion)`, which falls back to `1.0` for non-enum strings like `'150 g'` (would wipe an entire pantry batch!). | Kept PR #16's searchable `Sisa bahan pantry` list AND added a **metric form** (`Nama makanan / bahan`, numeric `Jumlah`, `Satuan` dropdown: `porsi/g/kg/pcs/butir/ml/ikat`, editable `Estimasi kerugian (Rp)`). Expanded pantry rows keep `Sedikit/Setengah/Semua` **plus** an `'Atur jumlah'` button that prefills the metric form with proportional `Rp` estimation. Updated `_addWasteRecord()` to deduct exact matching `<qty> <unit>` instead of defaulting to `100%`. |
| 3 | Streak still shows active/checked even when food waste is logged — is this intended? | **Yes, by design** for the **overall logging streak**: `hasActivity()` in `streak_logic.dart` follows the low-commitment rule (any 1 honest daily log—planned meal eaten, external/swapped meal, water, waste logged, or zero-waste confirmed—keeps the main streak alive so users aren't punished for honestly logging leftovers). **Real bug found:** `_recompute()` and `_addWasteRecord()` allowed `wasteLogged: true` and `noWasteMarked: true` on the same day! | **Kept** `wasteLogged: true` counting toward the main logging streak (honesty-friendly). **Fixed mutual exclusion** in `main_navigation.dart`: logging waste today clears `noWasteMarked = false`, `_handleQuickNoWaste()` blocks zero-waste when waste already exists today (floating SnackBar `'Sudah ada catatan sisa makanan hari ini.'`), and `QuickLogSheet` disables `'Catat tanpa sisa'` via `hasWasteToday`. |
| 4 | `Urungkan` SnackBar stays stuck on screen until swiped down | Flutter **3.47.4** defaults `SnackBar.persist` to `persist ?? action != null` (`packages/flutter/lib/src/material/snack_bar.dart:303`), so SnackBars with an `Undo` action stay visible indefinitely until swiped or replaced. | Set `persist: false` in `_applyWithUndo()` (`main_navigation.dart`), using Flutter's 4-second default auto-dismiss while keeping swipe-dismiss and TalkBack/VoiceOver support (`accessibleNavigation`). |

---

## Remaining Action Items per Team Member

### Edbert (`food_waste`, `achievements`, `hydration`) — Priority: High

1. **Optional typed metrics on `WasteRecord` & `FoodWasteScreen` (backward-compatible):**
   - `lib/features/food_waste/models/waste_record.dart` still stores `portion` only as a `String`, and `WastePortions.fractionOf()` returns `1.0` for metric strings like `'150 g'`.
   - Suggested additive fields (keep `portion` and `estimatedLoss`):
     ```dart
     final double? quantity; // e.g., 150
     final String? unit;     // e.g., 'g', 'kg', 'pcs', 'porsi', 'ml', 'butir', 'ikat'
     ```
   - In `FoodWasteScreen`, consider adding `Jumlah` + `Satuan` fields alongside the existing `Sedikit / Setengah / Semua` chips so the dedicated screen matches `QuickLogSheet`.
   - Note: if you add `cookedAt` / `safeHours` for cooked-food safety tracking, coordinate with Louis to persist them in `LocalStorageService`.

2. **Disable `"Tidak ada yang terbuang hari ini"` in `FoodWasteScreen` when today already has waste:**
   - Currently `MainNavigation._handleQuickNoWaste()` blocks it with a SnackBar, and `QuickLogSheet` disables its icon button via `hasWasteToday`. Matching that disabled state visually inside `FoodWasteScreen` avoids confusing users.

3. **Verify `BadgeRules` (`lib/features/achievements/logic/badge_rules.dart`):**
   - `streak_3` / `streak_7` use `streaks.activeDays(logs)` (includes honest waste logging — **intended**).
   - `anti_waste_hero` uses `l.noWasteMarked` only — now guaranteed accurate because `wasteLogged` clears `noWasteMarked = false` on the same day.

4. **SnackBar Undo UX on Flutter 3.47+:**
   - Any direct `SnackBar` with a `SnackBarAction` inside your screens will stick indefinitely unless you pass `persist: false`.

---

### Gilbert (`pantry`, `grocery`, `insights`) — Priority: Medium

1. **Keep `PantryItem.unit` naming standardized across seeds & transfers:**
   - `MainNavigation._addWasteRecord()` now deducts metric waste strings (e.g. `'150 g'`, `'2 pcs'`) by matching `item.name` and `item.unit` case-insensitively across batches.
   - Using consistent units (`g`, `kg`, `pcs`, `butir`, `ml`, `ikat`, `porsi`) ensures both dropdown matching in `QuickLogSheet` and exact batch deduction work reliably.

---

### Jessica (`meals`) — Priority: Low (Awareness)

1. **Slot-swap (`Ganti`) compatibility verified:**
   - Home's `Ganti` button opens `QuickLogSheet` Tab 0 (`Jajan / Makan di Luar`) with `replacingPlannedMealId` and `replacingMealName`. The new custom-first form makes swapping to any real meal name and exact Rupiah price smoother while excluding the replaced slot from `weeklyTotal(...)`.
2. **SnackBar Undo UX on Flutter 3.47+:**
   - Any direct `SnackBar` with a `SnackBarAction` inside Meal Planner/Detail screens should also specify `persist: false` so it auto-dismisses cleanly.

---

## Copy-Paste Group Chat Message

> Guys, update dari hasil cek Quick Log, Sisa Makanan, Streak, & SnackBar `Urungkan` di atas PR #16 (`ea7914b`, file kalian tetap aman nggak aku ubah — detailnya di `docs/team_handoff_quicklog_waste_streak.md`):
> 1. **Jajan / Makan di Luar** sekarang custom-first (nama + harga langsung di atas, ada chip nominal & isi cepat dari riwayat/preset yang tinggal diedit).
> 2. **Sisa Makanan** di Quick Log sekarang menggabungkan list pantry searchable dari PR #16 **plus** form metrik `Jumlah + Satuan` (`porsi/g/kg/pcs/butir/ml/ikat`) + estimasi `Rp` yang bisa diedit (tombol `Atur jumlah` di setiap item pantry). Pemotongan stok pantry di `_addWasteRecord()` juga udah aman buat format `'150 g'` (nggak bakal dianggap `100%` lagi). **@Edbert** boleh tambah `quantity` & `unit` opsional di `WasteRecord` & `FoodWasteScreen`, plus **@Gilbert** mohon jaga konsistensi satuan `PantryItem`.
> 3. **Streak saat ada sisa makanan:** memang **sengaja tetap dihitung** di streak utama (aturan komitmen rendah: jujur mencatat = tetap aktif), sedangkan badge `Pahlawan Anti-Waste` cuma ngitung `noWasteMarked`. Bug yang bikin `wasteLogged` & `noWasteMarked` bisa sama-sama `true` di hari yang sama udah aku fix. **@Edbert** boleh sekalian disable tombol "Tidak ada yang terbuang" di `FoodWasteScreen` kalau hari itu udah ada waste.
> 4. **SnackBar `Urungkan` nyangkut:** default Flutter 3.47.4 bikin SnackBar yang punya `action` otomatis `persist: true`. Udah aku set `persist: false` (auto-tutup 4 detik) di `_applyWithUndo`. Kalau kalian bikin SnackBar pakai tombol aksi sendiri, tambahin `persist: false` juga ya.
