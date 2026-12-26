# SmartBites

## About the Project

Everyday food decisions involve several connected questions: what to eat, how much to spend, which ingredients are available, and what needs to be purchased. SmartBites offers information easier for management and review.

This mobile application provides a shared experience for planning meals, checking budget information, managing grocery and pantry lists, and recording routine activities. 

Lightweight streaks and achievements support engagement with the application.

### Sustainability Alignment

| Goal | Intended connection to SmartBites |
| --- | --- |
| [SDG 3: Good Health and Well-Being](https://sdgs.un.org/goals/goal3) | Support awareness of everyday meal choices and hydration through planning and logging. |
| [SDG target 12](https://sdgs.un.org/goals/goal12) | Support awareness of consumer food waste through pantry visibility, grocery planning, and food-waste records. |

These connections describe the project's intended direction. They do not establish United Nations endorsement or demonstrate health improvements, actual savings, or measured food-waste reduction.

## Features

The following table describes the project feature scope. Implementation and completion should be checked against the current source code and functional requirements.

| Area | Scope |
| --- | --- |
| Welcome and onboarding | Introduce the application and its planning experience. |
| Home dashboard | Editorial meal collection, budget/water summaries, the next planned meal, pantry priorities, and planning/shopping tips. |
| Meal planning | Organize meal plans and view individual meal details. |
| Budget visibility | Present sample food costs and budget information for planning. |
| Grocery list | Manage items needed for shopping and their list status. |
| Pantry tracking | Keep available ingredients and associated item information visible. |
| Water tracker | Record water intake and view progress based on the application's configured values. |
| Food-waste records | Record food waste for later review and awareness. |
| Insights | Present summaries derived from available application data. |
| Profile | Display and manage profile-related information within the local prototype. |
| Achievements and streaks | Provide lightweight recognition for recorded activity. |
| Quick logging and undo | Support frequent actions with short interaction paths and existing undo behavior. |
| Theme and responsive layout | Keep the interface consistent across supported themes and phone/tablet layouts. |

## Tech Stack

| Concern | Project choice |
| --- | --- |
| UI framework | [Flutter](https://flutter.dev/) |
| Programming language | [Dart](https://dart.dev/) |
| UI components and styling | [Material Design for Flutter](https://docs.flutter.dev/ui/design/material) |
| State updates | Flutter `StatefulWidget` and `setState()` |
| Data flow | Constructor parameters and typed callbacks |
| Sample data | `lib/navigation/data/mock_data.dart` |
| Static analysis | `flutter analyze` |
| Source control | Git with member branches and pull requests |

Use `pubspec.yaml` as the source of truth for SDK constraints, declared dependencies, and registered assets. 

This README does not prescribe an unverified Flutter or Dart version.

## Project Architecture

SmartBites uses a straightforward widget-based architecture. Shared feature state is lifted to a common owner, while screens and reusable widgets receive the data and callbacks they need.

The feature-first structure separates application startup, app-level configuration, shared feature state, feature-owned screens/models/rules, shared UI, and local sample data. It does not require additional state-management frameworks or a backend layer.

### Responsibilities

| Part | Location | Responsibility |
| --- | --- | --- |
| Entry point | `lib/main.dart` | Application startup. |
| App shell | `lib/app.dart` | App-level configuration and ownership of theme state. |
| Shared feature state | `lib/navigation/main_navigation.dart` | `_MainNavigationState` owns data shared across features and coordinates updates. |
| Feature screens | `lib/features/` | Present feature interfaces and forward user actions through typed callbacks. |
| Shared UI | `lib/core/widgets/` | Feature-agnostic widgets and responsive layout. Feature cards and quick logging stay with their owning features. |
| Data models | `lib/features/` | Define the typed objects used by features. |
| Local sample data | `lib/navigation/data/mock_data.dart` | Supply mock records for the prototype. |
| Theme definitions | `lib/core/theme/app_theme.dart` | Keep shared theme definitions consistent. |
| Core | `lib/core/` | Shared theme, colors, constants, formatting, responsive helpers, and feature-agnostic UI. Core does not import features. |

### State Ownership

| State category | Owner | Rule |
| --- | --- | --- |
| Shared feature data | `_MainNavigationState` | Keep one authoritative value for data used by multiple screens. |
| App-level theme state | App shell | Pass theme settings and change callbacks to the UI that needs them. |
| Temporary UI state | Relevant screen, sheet, or widget | Keep transient input and local interaction state close to its UI when no other feature needs it. |
| Mock seed data | `mock_data.dart` as a data source | Use sample data to initialize the experience; keep mutable shared feature state with its designated owner. |

Avoid independently maintained copies of the same shared records in different screens. 

Meal fixtures distinguish "Masak Sendiri" recipes from "Beli Siap Makan" options
for warteg, restaurants, and street stalls. The shared catalog combines both;
the Menu tab provides a date-based planner, recipe details, and nutrition diary. See the
[meal option contract](docs/integration_contract.md#5-cook-and-buy-meal-options)
for fields, sample price meanings, and integration limits.

Cook and buy meals also contain per-serving sample nutrition amounts beyond
calories. See the
[nutrition contract](docs/integration_contract.md#6-per-serving-nutrition-estimates)
for units and estimate limitations.

The meal calendar supports day/week views, date selection, meal times, snacks,
portion changes, and undo. Nutrition separates planned and eaten amounts, offers
optional personal daily targets/limits, and compares cholesterol/heart-related
nutrients without diagnosing conditions or prescribing diets. Plans and targets
are held locally for the current app session.


Budget summaries, insights, streaks, and achievements should use the authoritative feature data relevant to them.

### Design and Responsive Layout

- Keep theme definitions in `app_theme.dart` and shared color definitions in `app_colors.dart`.
- Use `responsive_breakpoints.dart` and `responsive_layout.dart` consistently when adapting layouts.
- Verify compact phone layouts and medium/expanded tablet layouts.
- Preserve Indonesian labels, validation messages, empty states, and action feedback.
- Preserve quick routine logging and the existing undo interactions.

Use the repository's breakpoint values as the source of truth; do not introduce competing width thresholds in individual screens without a clear need.

## Project Structure and Ownership

The project groups behavior by feature. Shared state remains in the navigation shell.

| Directory | Contents |
| --- | --- |
| `lib/navigation/` | App navigation, shared state integration, and composite mock fixtures in `data/mock_data.dart`. |
| `lib/core/` | App-wide constants, theme/colors, general formatters, responsive helpers, and feature-agnostic widgets. No feature imports. |
| `lib/features/` | Home, meals, hydration, pantry, grocery, food_waste, insights, achievements, profile, and onboarding. Each adds only the models, screens, widgets, logic, or services it needs. |
| `lib/i18n/` | Indonesian, English, and Chinese ARB resources and generated localization; see the [translation guide](lib/i18n/README.md). |
| `test/features/` | Tests grouped by the feature whose behavior they verify. |
| `test/core/` | Shared foundation and widget tests. |
| `test/app/` | Startup, localization, navigation, cross-feature state, and undo tests. |

Home assembles feature-owned cards. Meals owns meal preferences, nutrition facts,
planning, and meal-budget logic; Profile owns the editable nutrition-target sheet.
The navigation shell injects that sheet's builder into `MealPlanScreen`, keeping
feature dependencies acyclic. Insights owns `DailyLog` and streak calculations;
Achievements consumes those results and retains its public forwarding helpers.
Hydration keeps its notification facade and native/web conditional export together
in `services/`. `QuickLogSheet` belongs to Home; `SdgBadge` and `OptionIcon` remain
model-independent Core widgets. Composite seed data stays with navigation because
it imports models from several features.

### File Ownership and Functional Requirements

`FR` identifies a functional requirement. The mappings below preserve the team's ownership allocation; an FR reference does not by itself confirm implementation or test completion.

| File / Module | Owner | FR Coverage |
| --- | --- | --- |
| `lib/main.dart` | Louis | FR-01..03 |
| `lib/app.dart` | Louis | FR-01, FR-03 |
| `lib/core/theme/app_theme.dart` | Louis | FR-03 |
| `lib/core/theme/app_colors.dart` | Louis | FR-03 |
| `lib/core/constants/app_constants.dart` | Louis | FR-04, FR-22, FR-26 |
| `lib/core/utils/responsive_breakpoints.dart` | Louis | FR-02 |
| `lib/features/insights/models/daily_log.dart` | Louis | FR-05, FR-36, FR-40 |
| `lib/features/onboarding/screens/welcome_screen.dart` | Louis | FR-01 |
| `lib/features/onboarding/screens/onboarding_screen.dart` | Louis | FR-01 |
| `lib/features/home/screens/home_screen.dart` | Louis | FR-04..06, FR-36 |
| `lib/core/widgets/app_logo.dart` | Louis | FR-01 |
| `lib/features/meals/widgets/budget_card.dart` | Louis | FR-04 |
| `lib/core/widgets/section_title.dart` | Louis | FR-04, FR-05 |
| `lib/navigation/main_navigation.dart` | Louis | FR-02, FR-29, FR-30 |
| `lib/core/widgets/responsive_layout.dart` | Louis | FR-02 |
| `lib/features/home/widgets/quick_log_sheet.dart` | Louis | FR-30 |
| `lib/features/insights/widgets/streak_card.dart` | Louis | FR-36, FR-40 |
| `lib/features/meals/models/meal.dart` | Jessica | FR-08, FR-09, FR-11, FR-12 |
| `lib/features/meals/models/nutrition_facts.dart` | Jessica | Per-serving sample nutrition for meals |
| `lib/features/meals/models/planned_meal.dart` | Jessica | Dated meal plan and diary entries |
| `lib/features/meals/logic/meal_planning.dart` | Jessica | Calendar, portions, nutrition aggregation, and recipe groceries |
| `lib/features/meals/screens/meal_plan_screen.dart` | Jessica | FR-08..10, FR-13 |
| `lib/features/meals/screens/meal_detail_screen.dart` | Jessica | FR-11, FR-12 |
| `lib/features/meals/widgets/meal_card.dart` | Jessica | FR-08, FR-11, FR-12, FR-32 |
| `lib/features/meals/widgets/meal_catalog.dart`, `lib/features/meals/widgets/meal_editor_sheet.dart` | Jessica | Search, filters, scheduling, and meal logging |
| `lib/features/meals/widgets/nutrition_summary.dart`, `lib/features/profile/widgets/nutrition_goals_sheet.dart` | Jessica | Nutrition snapshot, coverage, trends, and personal goals |
| `lib/core/widgets/option_icon.dart` | Jessica | Decorative icons for meal choices, focus, and nutrition |
| `lib/features/meals/models/meal_preferences.dart`, `lib/features/meals/widgets/meal_preferences_sheet.dart` | Jessica, Edbert | Shared dietary, allergen, budget, and time preferences |
| `lib/features/grocery/models/grocery_item.dart` | Gilbert | FR-14..17 |
| `lib/features/pantry/models/pantry_item.dart` | Gilbert | FR-18..21 |
| `lib/features/grocery/screens/grocery_screen.dart` | Gilbert | FR-14..17 |
| `lib/features/pantry/screens/pantry_screen.dart` | Gilbert | FR-18..21 |
| `lib/features/insights/screens/insight_screen.dart` | Gilbert | FR-07 |
| `lib/features/grocery/widgets/grocery_item_tile.dart` | Gilbert | FR-14, FR-16 |
| `lib/features/pantry/widgets/pantry_item_tile.dart` | Gilbert | FR-18..21 |
| `lib/features/hydration/models/water_record.dart` | Edbert | FR-22, FR-23 |
| `lib/features/food_waste/models/waste_record.dart` | Edbert | FR-24, FR-25, FR-33, FR-34 |
| `lib/features/profile/models/user_profile.dart` | Edbert | FR-26..28 |
| `lib/features/achievements/models/achievement.dart` | Edbert | FR-37..39 |
| `lib/features/achievements/logic/badge_rules.dart` | Edbert | FR-37 |
| `lib/features/hydration/screens/water_tracker_screen.dart` | Edbert | FR-22, FR-23, FR-31 |
| `lib/features/food_waste/screens/food_waste_screen.dart` | Edbert | FR-24, FR-25, FR-33, FR-34 |
| `lib/features/profile/screens/profile_screen.dart` | Edbert | FR-26..28 |
| `lib/features/achievements/screens/achievements_screen.dart` | Edbert | FR-37..39 |
| `lib/features/hydration/widgets/water_progress_card.dart` | Edbert | FR-22, FR-31 |
| `lib/features/food_waste/widgets/waste_item_tile.dart` | Edbert | FR-24, FR-25 |
| `lib/features/achievements/widgets/badge_tile.dart` | Edbert | FR-37, FR-38 |
| `lib/navigation/data/mock_data.dart` | Shared | FR-01..40 |

Coordinate changes to another member's module with its owner. Shared models, constructor contracts, callbacks, constants, and mock data deserve particular attention because other features may depend on them.

## Getting Started

### Prerequisites

- Install the [Flutter SDK](https://docs.flutter.dev/install) with a version compatible with `pubspec.yaml`.
- Install Git if you will clone the repository or contribute changes.
- Configure an emulator or connect a physical device for the target platform.
- Use an editor with Flutter and Dart support, such as Android Studio or Visual Studio Code.

Check your development environment:

```bash
flutter doctor
```

Resolve any reported issues that block your selected target platform.

### Installation

Clone or download this repository, then open its project root: the directory containing `pubspec.yaml`.

Install dependencies:

```bash
flutter pub get
```

### Run Locally

Run static analysis:

```bash
flutter analyze
```

Start an emulator or connect a device, then launch the application:

```bash
flutter run
```

If several devices are available, list them and select one:

```bash
flutter devices
flutter run -d <device-id>
```

Replace `<device-id>` with an identifier returned by `flutter devices`.

### Contribution Workflow

1. Update your local view of the repository and work on your assigned branch.
2. Coordinate changes that affect another owner's files or a shared interface.
3. Keep changes focused on the assigned feature or fix.
4. Run `flutter analyze` and resolve all reported issues.
5. Test the affected flow on a compact phone emulator and medium/expanded tablet emulator layouts.
6. Open a pull request targeting `main` with a clear description and validation results.
7. Merge through the pull-request workflow after the required checks and review.

**Do not commit directly to `main`.** Changes reach `main` through pull requests only.

### Pull Request Description

Include the problem or requirement addressed, the resulting behavior, relevant FR identifiers, and the validation performed. Call out shared model or callback changes so other members can assess integration effects.

Report the actual emulator sizes tested and the actual analysis result. Do not mark a check as passed if it was not run.

## Validation and Testing

### Required Merge Checks

- `flutter analyze` completes with **0 issues**.
- The changed flow has been exercised on a **compact phone emulator**.
- The changed flow has been exercised on **medium and expanded tablet emulator layouts**.

During manual verification, check layout overflow, readable text, reachable actions, navigation, cross-screen state consistency, and the existing undo behavior affected by the change.

### Automated Tests

If automated tests are present, run the relevant suite:

```bash
flutter test
```

### Android APK releases

The Build workflow runs Flutter analysis and tests, builds the debug and release
APKs, and uploads both as downloadable workflow artifacts. Pushing a version
tag such as `v1.0.0` also publishes the release APK to GitHub Releases after
the build succeeds. Version tags with a suffix such as `v1.0.0-rc.1` publish
prereleases.

The project's release APK currently uses Android debug signing for testing.
The version tag supplies the Android version name without the leading `v`.
Update `pubspec.yaml` with the new app version and an increased build number
before tagging. CI checks the version name and build number inside both APKs
before uploading them.

## Development Priorities

The current priority is a coherent local planning and routine-tracking experience. The following are quality goals, not verified completion claims:

- [ ] Keep shared records and derived summaries consistent across screens.
- [ ] Make compact, medium, and expanded layouts usable throughout the core flow.
- [ ] Keep frequent logging actions quick and easy to reverse.
- [ ] Improve Indonesian copy, input validation, and empty-state guidance.
- [ ] Check that streak and achievement feedback reflects the relevant records.
- [ ] Document validation evidence for the functional requirements used in the assessment.

Backends, AI services, payments, cloud synchronization, and other major scope expansions are not implied by this list.

## Team

| Member | Primary responsibility |
| --- | --- |
| Louis | App foundation, theme, responsive layout, home, navigation, quick logging, and streak UI. |
| Jessica | Meal models, meal planning, meal details, and meal cards. |
| Gilbert | Grocery and pantry features, related models and tiles, and insights. |
| Edbert | Water tracking, food-waste records, profile, achievements, and badge rules. |
| All members | Shared mock data and feature integration. |

### Font assets

Large titles and headings in the shared light and dark themes use [Playfair from Google Fonts](https://github.com/google/fonts/tree/main/ofl/playfair).
Body text, controls, and numbers retain the platform sans-serif font for readability.
Normal and italic variable TrueType files are bundled in `assets/fonts/playfair/`
and declared in `pubspec.yaml`; no runtime font download is needed.
Playfair is licensed under the SIL Open Font License 1.1; its copyright notice
and full license are included in [OFL.txt](assets/fonts/playfair/OFL.txt).

### Ingredient photos

Grocery and pantry rows support bundled ingredient photos. Add your files using
the filenames in the [ingredient image guide](docs/ingredient_images.md).
Missing photos display fallback icons.

### Meal preferences

Open **Ubah preferensi makan** from Profil. Allergy/ingredient choices, dietary preference, maximum price per
portion, and maximum cooking time filter the catalog together. Save applies the
draft with undo; closing the sheet cancels. Rencana applies the profile automatically.
Uneaten planned slots are adapted to the profile; consumed meals remain in the diary.
Rencana also prioritizes recipes whose ingredients are recorded in Pantry. Moving
checked groceries to Pantry or changing stock quantities refreshes today's and
future meal slots; undoing a grocery transfer restores the previous plan.
Stock coverage is a recipe-ranking estimate. Marking a cooked planned meal as
eaten deducts quantities for compatible ingredient units and logged portions;
undo or canceling the log restores the quantities actually deducted. Breakfast,
lunch and dinner slots are maintained for the active week.
Weekly planning rotates among the highest-ranked eligible recipes, using the
selected focus, profile preferences and pantry stock. Gizi shows current-day
logged intake, meal checklists, a consumed-energy trend and an in-app reminder
for scheduled meals that have not been marked eaten.
These preferences are session-only, matching the current shared state model.

All 82 main-meal mock entries have explicit diet tags, ingredient composition,
allergen tags and estimated nutrition. Vegan recipes also match Vegetarian.
Unverified vendor dishes and non-vegetarian meals are excluded from plant-based
preferences. See [meal data sources](docs/meal_data_sources.md) for references,
calculation assumptions and limitations. Allergy tags do not certify an allergen-free meal.

### Updated Beranda and Menu Pilihan

The editorial Home and collection layouts use current session data, existing meal
photos, bundled Playfair headings, and platform sans-serif body text. See the
[component/token and navigation specification](docs/home_design.md) for ownership,
responsive behavior, data meanings, and accessibility adaptations.

The Home Unggulan carousel links to the meal collection, nutrition target
editor and achievements. Its nutrition and streak photographs are original
generated stock-style assets bundled under `assets/images/banners/`.
