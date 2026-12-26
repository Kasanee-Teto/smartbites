# SmartBites Integration Contract & State Architecture (Step 2)

This document serves as the official integration contract between team members **Louis**, **Jessica**, **Gilbert**, and **Edbert**. It establishes a shared approach for parallel feature development intended to avoid merge conflicts, without third-party state-management dependencies, while adhering closely to the HTML designs in `stitch_smartbites_meal_budget_planner/`.

---

## 1. State Architecture: Single Source of Truth

Following the PRD principles and the project's technical constraints:

- All shared application state is managed exclusively within `_MainNavigationState` (`lib/navigation/main_navigation.dart`) using standard Flutter `setState()`.
- Data is passed to child screens through constructor parameters (**constructor injection**).
- Child screens request data changes through **typed callbacks** passed down by the parent (`ValueChanged<T>`, `VoidCallback`, etc.).
- Destructive mutations and logging operations are handled through the `_applyWithUndo(String message, VoidCallback apply, VoidCallback revert)` helper, which displays a floating `SnackBar` with an Undo action labeled “Urungkan.”

---

## 2. Table 1: Screen Integration Contract

| Screen | Owner | Design File (HTML Reference) | Parameters Passed In | Callbacks Passed In | State Fields Read |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **HomeScreen** | Louis | PRD v1.2 Beranda IA | `UserProfile profile`, `String userName`, `List<Meal> todayMeals`, `List<PlannedMeal> todayEntries`, `List<ExternalMealLog> todayExternalMeals`, `List<PantryItem> pantryItems`, `int totalWeeklyBudget`, `int currentSpent` (actual weekly spend: grocery + external + eaten buy meals), `int weeklyExternalSpend`, `int weeklyGrocerySpend` (included in `currentSpent`), `int remainingDays`, `int todayWaterMl`, `int todayWasteCount`, `int monthlyWasteLoss`, `bool noWasteMarkedToday`, `int streakDays`, `int streakLevel`, `int streakNextTarget`, `int streakProgress`, `bool isLoggedToday`, `bool isStreakBroken`, `bool streakFreezeActive`, `bool streakFreezeAvailable`, `DateTime? today`, `DateTime? now` | `VoidCallback? onOpenAchievements`, `onOpenMealPlan`, `onOpenInsight`, `onOpenWater`, `onOpenFoodWaste`, `onOpenPantry`, `onOpenProfile`; `ValueChanged<Meal>? onOpenMealDetail`; `void Function(PlannedMeal entry, {required bool eaten})? onToggleMealEaten`; `ValueChanged<PlannedMeal>? onSwapMeal`; `ValueChanged<String>? onDeleteExternalMeal` | `_profile`, `_plan`, `_meals`, `_externalMeals`, `_waterRecords`, `_wasteRecords`, `_pantry`, `_dailyLogs`, `_grocerySpending` |
| **MealCollectionScreen** | Jessica / Louis integration | Updated Menu Pilihan reference | `List<PlannedMeal> entries`, `List<Meal> meals` | `VoidCallback onOpenMealPlan`, `ValueChanged<Meal> onOpenMealDetail` | Same day's plan and catalog |
| **MealPlanScreen** | Jessica | User-supplied planner/calendar/nutrition references and `design.md` | `List<PlannedMeal> entries`, `List<Meal> meals`, `List<String> allergies`, `MealPreferences preferences`, optional `List<PantryItem> pantry`, `Map<Nutrient, double> goals`, `Widget Function(Map<Nutrient, double>) nutritionGoalsBuilder`, `NutritionFocus focus`, `int weeklyBudget`, optional `DateTime initialDate` | `ValueChanged<PlannedMeal> onSave`, `ValueChanged<String> onDelete`, `ValueChanged<Map<Nutrient, double>> onGoalsChanged`, `ValueChanged<NutritionFocus> onFocusChanged`, `void Function(Meal, double) onAddToGrocery`, `VoidCallback? onOpenPantry`, `VoidCallback? onScanMeal` | `_plan`, `_meals`, `_nutritionGoals`, `_nutritionFocus`, `_profile`, `_pantry` |
| **MealDetailScreen** | Jessica | User-supplied recipe/nutrition references and `design.md` | `Meal meal`, `List<String> userAllergies` | optional `void Function(Meal, double) onAddToGrocery`, `void Function(Meal, double) onPlan`, `VoidCallback onBack`; optional `double initialServings` and `List<Widget> actions` for an existing planned entry | Read-only meal; portion selection stays local |
| **GroceryScreen** | Gilbert | `smartbites_belanja_pantry/code.html` | `List<GroceryItem> items`, `int weeklyBudget`, optional `Widget? pantryView` | `ValueChanged<String>? onToggleItem`, `ValueChanged<GroceryItem>? onAddItem`, `ValueChanged<String>? onDeleteItem`, `VoidCallback? onClearChecked`, optional `Future<void> Function(List<GroceryItem> checked)? onConfirmCheckout` (opens `GroceryExpirySheet` to confirm per-item expiry dates before moving to Pantry) | `_grocery`, `_profile.weeklyBudget` |
| **PantryScreen** | Gilbert | Visual inventory | `List<PantryItem> items`, `DateTime? today`, `List<PantryRecipeSuggestion> suggestions`, `PantryExpiryFilter initialExpiryFilter` | `VoidCallback? onOpenWaste`, `PantryDiscardCallback? onDiscardItem`, `VoidCallback? onScan`, recipe suggestion callbacks | `_pantry` |
| **WaterTrackerScreen** | Edbert | Dedicated pushed route `/water-tracker` from Home | `int dailyTargetMl`, `List<WaterRecord> records`, `HydrationReminder reminder` | `void Function(DrinkCategory, int)? onAddDrink`, `ValueChanged<WaterRecord>? onEditDrink`, `ValueChanged<String>? onDeleteRecord`, `ValueChanged<HydrationReminder>? onReminderChanged`, `ValueChanged<int>? onGoalChanged`, `VoidCallback? onScan` | `_waterRecords`, `_profile.waterTargetMl`, `_drinkReminder` |
| **FoodWasteScreen** | Edbert | Dedicated pushed route `/food-waste` from Home & QuickLog | `List<WasteRecord> records`, optional `List<PantryItem> pantryItems`, `List<Meal> recentMeals`, `bool noWasteMarked` | `ValueChanged<WasteRecord>? onAddRecord`, `ValueChanged<String>? onDeleteRecord`, optional `VoidCallback? onMarkNoWaste`, `void Function(WasteRecord, String)? onAddPantryRecord`, `VoidCallback? onManagePantry`, `Future<({String name, int? price})?> Function()? onScan` | `_wasteRecords`, `_pantry`, `_dailyLogs` |
| **ProfileScreen** | Edbert | `smartbites_profil_pencapaian/code.html` | `UserProfile profile` | `ValueChanged<UserProfile>? onUpdateProfile`, `VoidCallback? onResetData`, `VoidCallback? onOpenAchievements` | `_profile` |
| **AchievementsScreen** | Edbert | `smartbites_profil_pencapaian/code.html` | `List<Achievement> achievements`, `int currentStreak` | `VoidCallback? onBack` | `_achievements`, `_dailyLogs` |
| **InsightScreen** | Gilbert | `smartbites_beranda/code.html` | `int currentSpent`, `int weeklyBudget` | `VoidCallback? onBack` | `_plan`, `_meals`, `_externalMeals`, `_profile.weeklyBudget` |
| **QuickLogSheet** | Louis | PRD v1.2 Option B (2 off-screen actions) | `int initialTab`, `List<PantryItem> pantryItems`, `List<({String name, int basePrice})> pantryEntries`, `String? replacingPlannedMealId`, `String? replacingMealName` | `ExternalMealLogCallback onLogExternalMeal` (`(name, cost, {replacedPlannedMealId})`), `void Function(String itemName, String portion, int estimatedLoss) onLogWaste` (inline unit-accurate pantry stepper/input + collapsible non-pantry waste form), `VoidCallback onNoWaste`, `VoidCallback? onOpenWasteForm`, `VoidCallback? onClose` | `_externalMeals`, `_wasteRecords`, `_pantry`, `_dailyLogs` |
| **LoginScreen** | Louis | PRD v1.2 Option B Local Demo Auth | `LocalAuthService authService` | `ValueChanged<LocalAuthSession> onAuthenticated` | Local auth session (UI-only, no backend) |
| **RegisterScreen** | Louis | PRD v1.2 Option B Local Demo Auth | `LocalAuthService authService` | Pops `LocalAuthSession` on success | Local auth accounts (salted hash, no plaintext) |

---

## 2.1 Quick Log Callbacks & Unified Typedefs (Step 5–7 - FR-30..36)

Unified callback signatures wired into `_MainNavigationState`:
- `typedef WaterLogCallback = void Function(int amountMl);`
- `typedef MealMarkEatenCallback = void Function(PlannedMeal plannedMeal);`
- `typedef WasteLogCallback = void Function(String itemName, String portion, int estimatedLoss);`
- `typedef NoWasteCallback = VoidCallback;`
- `typedef OpenWasteFormCallback = VoidCallback;`
- `typedef ToggleMealEatenCallback = void Function(int slotIndex, bool eaten);`
- `typedef TabNavigationCallback = void Function(int tabIndex);`
- `typedef RecipeGroceriesCallback = void Function(Meal meal, double servings);`

Delivered and wired handlers in `_MainNavigationState`:
- `_handleLogWater`: updates `_waterRecords` and today's `DailyLog.waterMl`, reversible via `_applyWithUndo`.
- Drink add, edit, and delete operations update the same list by record ID and support undo. Legacy `WaterRecord` instances default to `DrinkCategory.water`. Beranda, Catat Cepat, and the legacy activity log count plain water. Air and its statistics use the signed hydration score from all categories. The score is an application metric based on the requested weights.
- Air uses the profile's daily goal and passes reminder settings to `_MainNavigationState`. The local timer checks inactivity, active hours, the goal, and snooze. Web delivery uses browser permission and a service worker for notifications and available action buttons. Scheduling runs while the app is open. Drink and reminder state are session-local.
- `_handleQuickMarkMealEaten`: fully wired to Jessica's `_savePlannedMeal(plannedMeal.copyWith(isEaten: true))`, updating `_plan` and `DailyLog.mealsEaten`.
- `_handleQuickLogWaste`: logs `WasteRecord` and syncs `DailyLog.wasteLogged = true`, reversible via `_applyWithUndo`.
- `_handleQuickNoWaste`: sets `DailyLog.noWasteMarked = true` (+1 streak SDG 12.3), reversible via `_applyWithUndo`.

## 2.2 Step 7 Home Integration & Single Source of Truth
In Step 7, Home integrated the delivered feature widgets. The updated Beranda reference now uses feature-owned `BudgetOverviewCard`, `WaterOverviewCard`, `NextMealCard`, and `PantryPriorityCard`; see [Home design](home_design.md). The earlier integration used:
- `_buildMealItem` was replaced by Jessica's delivered `MealCard` (`lib/features/meals/widgets/meal_card.dart`).
- `_buildWaterCard` was replaced by Edbert's delivered `WaterProgressCard` (`lib/features/hydration/widgets/water_progress_card.dart`).
- Direct single source of truth in `_MainNavigationState` guarantees zero duplicated lists, zero out-of-sync states, and full undo consistency across all features.


---

## 3. Table 2: Shared Components and Widgets

| Widget | Built By | Used On | Description and Purpose |
| :--- | :--- | :--- | :--- |
| **SmartBitesAppBar** | Louis | Main tabs except Home, which owns its reference greeting header | A consistent top app bar with an SVG/PNG logo, SDG 3 and 12 pill badges, a streak counter chip, a notification button, and a profile avatar. |
| **AppLogo** | Louis | `SmartBitesAppBar`, `WelcomeScreen`, `OnboardingScreen` | Application logo widget with an asset fallback and configurable size (`size`). |
| **SectionTitle** | Louis | `HomeScreen`, `MealPlanScreen`, `ProfileScreen`, etc. | A section heading using standard M3 typography, with an optional trailing action. |
| **StatusBadge** | Louis | `BudgetCard`, `MealCard`, `GroceryItemTile`, `PantryItemTile` | Consistent status badges: `.hemat()`, `.pas()`, `.melebihi()`, and `.alergen()`. |
| **ResponsiveLayout** | Louis | Root containers across all screens | Adaptive `LayoutBuilder` breakpoints: compact (<600 dp), medium (600–839 dp), and expanded (≥840 dp). |
| **PageDots** | Louis (Step 3) | `OnboardingScreen`, `HealthTipCard` (Step 10) | Material 3 pagination dots with accessibility `Semantics` and smooth transition animations (addition to PRD 9.1). |
| **SdgBadge** | Louis (Step 3) | `WelcomeScreen`, `OnboardingScreen`, `SmartBitesAppBar` | A badge representing the project's SDG 3 (Good Health) and SDG 12 (Zero Food Waste) aspirations, with regular and compact modes. |
| **AssetImageWithFallback** | Louis (Step 3) | `OnboardingScreen`, `HomeScreen`, `MealCard` | A local asset-image component with a safe, theme-based `errorBuilder` fallback when an image file has not yet been downloaded. |
| **BudgetCard** | Louis (Step 5) | `HomeScreen`, `MealPlanScreen` | A weekly budget summary card with a linear gauge bar and status badge. |
| **StreakCard** | Louis (Step 6) | `HomeScreen`, `AchievementsScreen` | `StreakCard({required int streak, required int level, required int nextTarget, required int progress, VoidCallback? onTap, bool isLoggedToday = true, bool isBroken = false, super.key})`. A consecutive-day streak card with flame icon, level milestone pill, and navigation. In `smartbites_profil_pencapaian/code.html`, the HTML shows an inline compact stat chip under profile (`Level 2 • 5 Hari Streak Aktif`), not the full card; Edbert can reuse `StreakCard` on top of Achievements or inline. |
| **QuickLogSheet** | Louis (Step 4) | Global FAB (`Catat Cepat`, meaning Quick Log) | A modal bottom sheet with multiple actions for logging water, marking lunch as eaten, and recording food waste with one tap. |
| **MealCard** | Jessica (Step 6) | `HomeScreen`, `MealPlanScreen` | A meal card with a photo, calories, price, allergen tags, and a checkbox for marking the meal as eaten. |
| **GroceryItemTile** | Gilbert (Step 7) | `GroceryScreen` | A grocery-list item with a checkbox, quantity, estimated price, and swipe-to-delete interaction. |
| **PantryItemTile** | Gilbert (Step 7) | `PantryScreen`, Home expiry preview | Read-only ingredient photo, quantity, recorded expiry and stock value. |
| **WaterProgressCard** | Edbert (Step 8) | `HomeScreen` | A daily plain-water visualization with +150 ml, +250 ml, and +500 ml quick-add buttons. |
| **WasteItemTile** | Edbert (Step 8) | `FoodWasteScreen` | A food-waste history card showing estimated financial loss in Rupiah and the reason for the waste. |

---

## 4. Table 3: Data Model Gaps (HTML vs. PRD 9.2)

Based on the comparative audit of eight HTML screens against the PRD 9.2 specification:

| Field Shown in the HTML Design | Screens | Status in PRD 9.2 | Proposed Owner | Notes and Suggested Solution |
| :--- | :--- | :--- | :--- | :--- |
| `name` (“Rani”), `age` (20), `role` (“Active Student Living in a Boarding House”), `avatarAsset` | Home, Profile | Not yet included in `UserProfile` | **Edbert** | Propose adding personal profile fields to `UserProfile`, or retain them as fallback placeholders. |
| `dailyCalorieTarget` (1,800 kcal) | Home, Meals | Not yet included in `UserProfile` | **Edbert** | Needed for comparison with the daily calorie total (`1000 / 1800 kcal`). |
| `scheduledTime` (“07:30”, “12:30”, “19:00”) | Home, Meals | Not yet included in `Meal` | **Jessica** | Meal times can be derived from the slot index (0 = Breakfast at 07:30, 1 = Lunch at 12:30, 2 = Dinner at 19:00) without changing the `Meal` fields. |
| `tags` (“Budget-Friendly”, “High Protein”) | Meals | Not yet included in `Meal`; only `category` exists | **Jessica** | Propose adding `List<String> tags` to `Meal` for the pill-shaped filter bar. |
| `category` (“Protein”, “Vegetables”, “Seasonings”) | Shopping | Not yet included in `GroceryItem` | **Gilbert** | Propose adding `String category` to `GroceryItem` for grocery-list grouping. |
| `storeName` (“Traditional Market”, “Convenience Store”) | Shopping | Not yet included in `GroceryItem` | **Gilbert** | Needed if Gilbert chooses to display the least expensive purchase location. |
| `unitPrice` / `price` | Pantry | Included in `PantryItem` | **Gilbert** | Cost per stock unit and derived value of remaining quantity. |
| Container labels (“1 Cup”, “1 Glass”, “1 Bottle”) | Home, Water | Not yet included in `WaterRecord` | **Edbert** | Can be handled in the UI presentation layer: 150 ml → Cup, 250 ml → Glass, 500 ml → Bottle. |
| `badgeEmoji` | Profile, Achievements | Not yet included in `Achievement` | **Edbert** | Can be mapped in a UI helper using the achievement ID. |
| Dynamic Streak Count and Level | Home, Profile | Calculated from `DailyLog` | **Louis** | Calculate using a pure function over the `DailyLog` list; no new hardcoded field is needed. |

## 5. Cook and Buy Meal Options

`MealSource` separates `cook` ("Masak Sendiri") from `buy` ("Beli Siap Makan").
The category is one of Sarapan, Makan Siang, or Makan Malam.
A dish can have separate cook and buy entries with distinct IDs, portions, and
sample prices.

- `Meal(...)` creates a cook option with ingredients, cooking steps, and a cooking
  duration.
- `Meal.buy(...)` creates a ready-to-eat option. Ingredients describe an estimated serving composition; cooking steps are empty. Cooking time is zero because the user does not cook it; it does not
  describe queue or travel time.
- `price` is a sample cost per serving: an estimated cooking cost for a cook
  option, or an estimated purchase price for a buy option. Calories and allergen
  tags are sample information. An empty allergen list is not an allergen-free
  guarantee; vendor recipes and sauces can vary.
- `mockCookMeals` contains recipes, `mockBuyMeals` contains purchase options, and
  `mockMeals` combines them for the existing `_MainNavigationState` initializer.
  The seed week retains meal IDs and initializes dated `PlannedMeal` records once.

The planner filters the parent's catalog by `source`, category, name, sample price,
cooking duration, profile allergen tags, and an optional per-serving cholesterol
cap. Unknown cholesterol is excluded when that cap is active. Details offer recipe
steps and grocery actions only for cook options. Venue names in meal titles are
examples, not verified businesses or ordering/payment integrations.

The existing dashboard spending figure still sums checked grocery items. These
fixtures do not implement purchased-meal expense logging or include purchases in
that spending total. The planner shows the selected week's estimated cost using each entry's
portion count and its catalog price. This is separate from actual spending.

## 6. Per-Serving Nutrition Estimates

Both meal constructors require `NutritionFacts nutrition`. `Meal.calories`
remains the single calorie value, in kcal for the same serving. Nutrition amounts
are per `servingSize` and `servingSizeGrams`, not per 100 g or per recipe batch.

| Fields | Units | Availability |
| --- | --- | --- |
| `servingSize`, `servingSizeGrams` | Indonesian description, g | Required |
| `totalFatGrams`, `saturatedFatGrams` | g | Required |
| `transFatGrams` | g | Nullable |
| `cholesterolMilligrams`, `sodiumMilligrams` | mg | Cholesterol nullable; sodium required |
| `carbohydrateGrams`, `fiberGrams`, `totalSugarsGrams` | g | Required |
| `addedSugarsGrams` | g, included in total sugars | Nullable |
| `proteinGrams` | g | Required |
| `vitaminDMicrograms` | mcg | Nullable |
| `calciumMilligrams`, `ironMilligrams`, `potassiumMilligrams` | mg | Nullable |

The nutrient selection follows the user's supplied Nutrition Facts image and the
[FDA label explanation](https://www.fda.gov/food/nutrition-facts-label/how-understand-and-use-nutrition-facts-label).
That reference establishes field meanings, not the meal fixture amounts.

All current fixtures use `isEstimate: true` (the default). Amounts, serving
weights, calories, and prices are invented illustrative estimates for the local
prototype. They were not calculated from ingredient analysis, measured, or
verified with vendors. Unknown trans fat, added sugars, cholesterol, and
micronutrients stay null; null must display as "Belum tersedia", not zero.
No daily-value percentages, automatic dietary prescriptions, supplement doses,
or clinical recommendations are implemented. Personal daily targets and limits
are optional values explicitly entered by the user.

Meal details label these values "Estimasi contoh per porsi" and show serving
size and portion scaling. Unknown totals retain their coverage count and do not
appear as meeting a personal limit. Buy fixtures include sample snack prices starting at Rp5.000 and
larger meal portions up to Rp24.000. Compare prices together with their serving
descriptions; these are demonstration values, not an affordability guarantee.

## 7. Calendar and Nutrition Tracker

`_MainNavigationState` owns `_plan`, `_nutritionGoals`, and `_nutritionFocus`.
`mockWeekPlan` and `mockEaten` are seed inputs only; they are not a second mutable
plan. `seedMealPlan` anchors the example week to the device's current Monday.
`PlannedMeal` stores a stable ID, meal ID, local `scheduledAt`, 0.25-10 servings,
and `isEaten`. Calendar day changes use date construction rather than adding
24-hour durations, so month/year boundaries follow local calendar dates.

The screen owns selected date, day/week view, search filters, and open panels.
Day and week navigation, the month date picker, rescheduling, and snacks work
across weeks. Multiple entries at the same time remain separate records. Native
Material date/time pickers use Indonesian in the app. No Google Calendar or
Teams account, API, or calendar synchronization is involved.

The parent applies add/edit/delete/logging and personal goal changes with
`SnackBar` undo. Logging a future calendar date is rejected. Replacing a meal in
the editor resets its eaten flag; changing portions recalculates its contribution.
Deleting, moving, or undoing a consumed entry recomputes affected daily meal-log
IDs while preserving water and waste fields. Home constructor data is derived
from today's entries. Plan and goals are session state and reset on app restart.

Gizi summarizes entries marked eaten today. Every total
multiplies the catalog amount by servings. `NutrientTotal` keeps a known count and
an entry count: a partial sum is shown with a lower-bound marker and coverage;
an entirely unknown nutrient displays "Belum tersedia". Targets are optional;
no default calorie or medical nutrient target is assigned. The seven-day chart
shows only logged consumed calorie estimates.

"Fokus kolesterol" prioritizes saturated fat in catalog sorting and displays
saturated/trans fat, cholesterol, fiber, and sodium. "Fokus jantung" sorts by sodium
and highlights sodium, saturated fat, fiber, cholesterol, and potassium. These
are comparison tools, not diagnoses or declarations that a dish is appropriate
for a disease. Their nutrient emphasis is informed by the
[American Heart Association's food guidance](https://www.heart.org/en/healthy-living/healthy-eating/healthy-food-facts).
Mock nutrient amounts cannot establish individual suitability. User-entered goals
should follow the user's own needs or professional advice.

Adding ingredients from a recipe scales parsable quantities, including fractions,
and omits plain water. Bought meals generate no groceries. Ingredient names with
no amount retain one recipe portion as the base quantity. New shopping rows
match the sample grocery catalog by ingredient name or known alias, copy its
bundled image, and estimate the total price for the scaled recipe amount. The
estimates use metric conversions and approximate ingredient-specific package
sizes and household measures. All current cook recipes have catalog coverage;
unmatched future ingredients or unsupported units retain the zero-price sentinel
and display "Harga belum diisi". Previously saved recipe rows fill missing
prices and images on load and preserve any price already entered. Grocery undo
removes only the newly added rows.

The implemented scope includes the planner, diary, catalog, nutrition goals,
trends, meal details, and allergy-tag comparison. Food scanning, external AI,
weight-loss prediction, diagnosis, clinical meal prescriptions, and external
ordering are not implemented.

The meal workspace uses three compact sections: Rencana, Gizi, and Resep. Rencana
has a week selector and date picker; Gizi uses the current local day.
Focus selection opens a separate sheet. Secondary catalog filters and additional
nutrients expand on request. Large layouts show a nutrition sidebar and the full
week calendar; smaller week views scroll horizontally. The global quick-log FAB
is hidden in this workspace because inline add/log actions remain available.

Focus also sorts scheduled meal cards: Umum restores time order, Kolesterol uses
ascending saturated fat, and Jantung uses ascending sodium, scaled by planned
servings. Ties use time then entry ID; missing meal data sorts last in nutrient
views. Hemat uses price and Tinggi Protein uses descending protein. The day agenda
uses this order, and the diary uses chronological time. Weekly calendar entries
are sorted only within their original date/time band. Changing focus reranks
upcoming uneaten recipes while preserving scheduled times and eaten entries.

Catalog source options use icon cards; category and focus options use decorative
Material icons with text labels and selected states. `OptionIcon` is a shared
visual marker, not a separate interaction. The full nutrition summary groups
energy/macros into rings and wellness nutrients into expandable rows. Rings use
only positive, finite personal goals; unset goals show an empty track and
"Tanpa target". Incomplete nutrient data shows coverage and an empty ring rather
than a fabricated percentage. The compact sidebar remains a row summary.

## 8. Meal preferences

`UserProfile.mealPreferences` holds immutable `MealPreferences` (nullable
`MealDiet? diet`, `int? maxPrice`, and `int? maxCookMinutes`). Profile allergies
remain in `UserProfile.allergies`; profile preference chips contribute to
`planningPreferences`. `_MainNavigationState` owns the profile
and applies updates with undo through `_updateProfile`.

`MealPreferencesSheet` receives initial allergies/preferences and a typed
`onSave(List<String>, MealPreferences)` callback. It owns only a draft.
ProfileScreen opens it. Closing cancels; reset edits the draft;
Save validates and updates the parent. Profile updates preserve weekly budget,
water target and theme flags. Food preference changes update uneaten meal slots
and undo restores the previous profile and plan together. Eaten history is preserved.

Catalog search, category, source, allergen, diet, budget, and cooking time
combine using AND. Allergens are always excluded according to
the selected profile tags. Budget/time controls now live in the preference
sheet, rather than a second set of local catalog controls. Zero is valid (free
items or no cooking); blank removes a limit. Whole-number limits are 0–10,000,000
Rupiah and 0–1,440 minutes. Bought meals have zero cooking time, not zero wait time.

`Meal.diet` is optional explicit mock metadata. Vegan matches both Vegan and
Vegetarian; untagged, non-vegetarian and unverified meals do not match either dietary filter.
All 82 mock entries carry explicit diet tags, estimated nutrient information,
ingredients and a recipe reference. See [meal data sources](meal_data_sources.md).
Tags describe sample recipes and do not establish vendor certification, allergen safety, or medical suitability.

## Ingredient images (Grocery and Pantry)

Grocery displays the bundled product catalog alongside custom and recipe items.
Search and the cart filter are local view state. Selected products can increase
or decrease their pack count; `quantity` and `price` represent totals for the
selected packs. Checkout transfers selected records with their image and cost
per unit, and records weekly grocery spending in local storage. Purchase undo
restores the shopping list, pantry, weekly grocery spending, and plan. Pantry
prices are read-only in Pantry; legacy records use matching
sample prices where possible. Catalog products remain available after checkout.

`GroceryItem` and `PantryItem` accept an optional `String imageAsset` (default
`''`). Their `copyWith` methods preserve it when toggling checked state or
changing quantity. Grocery-to-pantry transfer carries the override into the new
pantry record; undo restores the original records, including their image paths.
Shared feature state remains owned by `_MainNavigationState`.

Both tiles resolve empty overrides through `ingredientImageAsset`: lowercase
item name, replace runs of non-ASCII-alphanumeric characters with underscores,
trim leading/trailing underscores, then load
`assets/images/ingredients/<name>.png`. Missing or undecodable assets display a
fallback icon through the existing `AssetImageWithFallback` widget. Thumbnails
are decorative; the adjacent item name supplies accessible identification.

Catalog images are declared in `pubspec.yaml`. The scan workflow previews a
user-selected photo locally and continues using catalog images for stored rows.

## Pantry disposal, photo scanning and drink nutrition

- Pantry's `Kelola bahan` selects `PantryExpiryFilter.expired`, clears other
  filters and scrolls to `Bahan tersimpan`. `onDiscardItem` is supplied for
  all inventory states. `DiscardItemSheet` allows cancellation or confirmation
  with optional repurchase. The shared mutation removes the specific batch,
  records its quantity and sample loss in Food Waste, updates the plan, and
  supports Undo for all affected records.
- `FoodWasteScreen.onAddPantryRecord` records a user-selected fraction of the
  named pantry stock and deducts that fraction from its batches. The screen
  identifies when pantry stock will be deducted. The manual logging path is
  available for prepared meals or waste outside the inventory. Its pantry
  management action opens the expired stock filter. QuickLog uses the same
  inventory deduction and Undo for its pantry waste selections.
- `PhotoScanSheet` receives typed catalog candidates and returns the food,
  confirmed quantity and optional confirmed date. Pantry's `onScan` stores a
  confirmed ingredient batch, `MealPlanScreen.onScanMeal` records a confirmed
  eaten meal, `WaterTrackerScreen.onScan` records a confirmed drink, and
  `FoodWasteScreen.onScan` fills the waste form for further confirmation.
  These callbacks use the existing shared state, undo and local persistence.
- Android and iOS use the bundled, general-purpose ML Kit image labeler and
  the device camera or photo picker. The bundled MobileNet V3 image embedder
  ranks visually similar catalog photos, alongside matches to detected labels.
  Reference embeddings are cached for the current app session. The user can
  search and confirm an item when photo suggestions are uncertain.
  Photos are processed on the device, and the app stores confirmed catalog
  records instead of uploading photos. Other platforms support manual catalog
  selection. The general model has limited coverage of Indonesian dishes.
  [ML Kit image labeling](https://developers.google.com/ml-kit/vision/image-labeling/)
  [MobileNet V3 model](https://huggingface.co/litert-community/MediaPipe-ImageEmbedder-MobileNet-V3-Small)
- To verify on-device recognition locally, run
  `flutter test -d <android-device-id> integration_test/photo_scan_device_test.dart`.
  This test passes actual photographs through the native models, including
  independent examples outside the reference catalog, and confirms nutrition
  and stock-check information on the scan sheet. Photo credits are in
  `assets/images/scan_photo_credits.md`.
  Android release builds retain ML Kit's reflectively constructed component
  registrars through `android/app/proguard-rules.pro`.
- Ingredient dates are suggested stock-check reminders by ingredient group,
  and users can edit them to reflect the package date and storage history.
  Refrigerated prepared meals use a three-day check reminder. Freshly prepared
  drinks show a one-day stock-check reminder; packaged drinks without a
  suggested date direct users to their package label. A photo cannot
  establish spoilage or actual expiry. For refrigerated foods, the date guidance
  assumes refrigeration at or below 4°C. [Cold Food Storage Chart](https://www.foodsafety.gov/food-safety-charts/cold-food-storage-charts)
- Meal nutrition comes from the existing sample catalog. Common ingredients
  and drink categories use local illustrative nutrient values scaled to the
  confirmed quantity. The Hydration summary shows sample energy, sugar,
  protein and caffeine for today's logged drinks. Unknown ingredient nutrient
  values remain unavailable. No beverage's actual composition is inferred
  directly from its image.

## 9. Budget Data Consistency and Badge Contract Helpers (FR-04, FR-13, FR-37)

### Single Source of Truth
Budget and meal planning data maintain a strict single source of truth inside `_MainNavigationState`:
1. `_profile.weeklyBudget`: The single weekly budget amount in Rupiah, modified through `_updateProfile` (e.g. from the budget input in `ProfileScreen`).
2. `_plan`: The single calendar meal plan list (`List<PlannedMeal>`), updated through `_savePlannedMeal` and `_deletePlannedMeal`.
3. `_meals`: The master catalog of cook recipes and buy meals.

### Dynamic Totals and Immediate Synchronization
- Totals are dynamically derived on every build of `_MainNavigationState._buildScreens()`, never stored as duplicate mutable counters.
- `weeklyTotal(weekEntries, _meals)`: Computes the current weekly meal plan cost.
- Synchronized views in `IndexedStack`:
  - **Beranda (`HomeScreen`)**: `BudgetCard` receives `budget: _profile.weeklyBudget` and `spent: weeklyPlanCost`.
  - **Perencana Makan (`MealPlanScreen`)**: Receives `weeklyBudget: _profile.weeklyBudget` and `entries: _plan`.
  - **Profil (`ProfileScreen`)**: Displays and modifies `_profile.weeklyBudget` via `Slider`.
- Changing the slider in `ProfileScreen` invokes `_updateProfile`, causing `_MainNavigationState.setState()` to immediately rebuild all tabs without any screen reload. The budget status on `BudgetCard` immediately flips between `Hemat` and `Perlu Hemat` as the budget changes.
- Adding or removing a meal in `MealPlanScreen` or `HomeScreen` immediately updates `_plan`, keeping weekly totals consistent across both screens. SnackBar "Urungkan" (Undo) reliably restores the previous plan and exact totals.

### Edge Case Guarantees
- **Budget 0 / Negative**: Handled safely via `budgetStatus(spent, budget) -> BudgetStatus.belumDiatur`. Progress indicator clamps safely to 0 without division by zero.
- **Empty Plan**: `weeklyTotal([], meals)` safely returns `0`.
- **Missing Meal ID**: Any meal ID not found in the catalog is gracefully ignored (`+ 0`).
- **Price 0 or Negative**: Free meals (`price: 0`) and anomalous prices are clamped and handled without exceptions.

### Badge Contract Helpers (Edbert's `BadgeRules` Integration)
Pure helper functions in `lib/features/meals/logic/budget_status.dart` expose the values required for badge evaluations without modifying Edbert's `badge_rules.dart`:
- **Dompet Aman (`safeWallet`)**: `isBudgetSafe(int planTotal, int weeklyBudget)` returns `true` when `weeklyBudget > 0 && planTotal > 0 && planTotal <= weeklyBudget`.
- **Perencana Handal (`masterPlanner`)**: `isMealPlanFull(List<List<String>> weekPlan)` returns `true` when all 7 days have $\ge 3$ non-empty meal slots (all 21 slots filled).

## Feature-first source ownership

`lib/navigation/main_navigation.dart` still owns all shared session state and
constructor/callback wiring. Composite fixtures live in
`lib/navigation/data/mock_data.dart`; Core contains no feature dependencies.
Models, screens, model-aware cards, and rules live under their owning
`lib/features/<feature>/` directory. Feature-level dependencies remain acyclic.

`MealPlanScreen.nutritionGoalsBuilder` is supplied by navigation with Profile's
`NutritionGoalsSheet`. The screen retains the same modal route, options, result
handling, and `onGoalsChanged` callback. This lets Profile own editable targets
while continuing to consume Meals' nutrient and preference types.

Insights owns `DailyLog`, active-day, longest-run, and current-streak calculations.
`BadgeRules` forwards its existing public helpers to Insights. Badge evaluation
continues to use the longest recorded run, while the dashboard uses the current
run ending today or yesterday; these distinct semantics are preserved.

Hydration's notification facade and native/web implementations move together to
`lib/features/hydration/services/`; the conditional export, JS bindings, and
platform behavior are unchanged. Localization remains in `lib/i18n/` with the
existing generation configuration.

## Updated Beranda navigation

See [the Home component, token, data, and route specification](home_design.md).
The shell retains state and undo ownership. The new Home composition replaces its
previous streak/zero-waste cards and inline logging controls with the supplied
reference sections. Streaks/achievements remain available from Profile, and meal,
water, and waste quick logging remain available through Catat Cepat and their
feature screens. Main tabs preserve their IndexedStack state. Pantry navigation
uses the same read-only inventory as the embedded pantry. Stock changes through
grocery transfers and meal consumption or undo; unit prices come from recorded
purchases and sample fixture values.
Quick waste logging lists ingredients with positive stock and their bundled
photos. It combines matching pantry batches by name and uses the remaining
stock value in both Quick Log and the detailed waste form. Older records can
fall back to matching sample prices. If a batch lacks a price, the combined
value is unavailable until it is recorded; quick logging uses zero estimated
loss in that case. Logging waste records an estimate without changing inventory.

## Next meal and avatar contract

Home derives one upcoming, uneaten, valid entry from today's plan, replacing its
former grid/filter duplicate of the collection. `now` optionally fixes the clock
for tests; regular builds use the current time. See [Home design](home_design.md).

`UserProfile.avatarAsset` is an optional bundled-image path (default empty).
`copyWith` preserves it unless explicitly replaced or cleared. Home and
`SmartBitesAppBar.avatarAsset` pass the image to the model-independent
`ProfileAvatar`, which circularly clips it and falls back to an initial on errors.
The asset root is already declared; no dependency or storage contract changes.

The Home `FeaturedCarousel` presents Menu Pilihan, Target Gizi, and Tantangan
Streak in a horizontal scroll with the next card visible. `onOpenCollection`
keeps the existing collection route. Optional `onOpenNutritionGoals` opens the
existing target sheet, saving through the same state and undo callback as Gizi.
Optional `onOpenAchievements` opens Achievements, with the current `streakDays`
derived by the shell. Nutrition and streak imagery are original generated
stock-style photographs stored under `assets/images/banners/`; the first card
uses the current day's bundled meal photo. The full collection banner is retained.

## Rencana workspace

The Menu workspace uses Rencana, Gizi and Resep tabs. The weekly overview derives
planned cost from `weeklyTotal` for the selected Monday–Sunday range and uses the
profile budget as its denominator. The calendar retains individual date selection,
a date picker and day/week navigation. `Urutan` selects time, price, calories or
the nutrient focus and can switch between day and week layouts. `Fokus` also
offers price and protein ordering with consistent focus tiles. Rencana reads
preferences directly from Profil. Changing focus recalculates upcoming planned
recipes and totals; dates and portions remain intact. Undo restores the previous plan.

Uneaten planned entries are adapted to recorded allergens and dietary constraints,
using matching recipes in the original category. Automatic weekly planning
fills missing breakfast, lunch, and dinner slots at 07.00, 12.00, and 19.00.
If a category has no compatible recipe, its empty slot remains visible for
manual planning. Hemat, Tinggi Protein, and Rendah Kalori rank available recipes by
relative price, protein and calories. Rencana displays compatible planned meals
and consumed history. The add editor lists recipes matching current
`MealPreferences` and recorded allergy tags, starting with the category for the
current local time when adding today, or lunch when adding another day. An
existing incompatible entry remains editable through its detail actions.
The catalog follows the selected focus. Gizi always derives today's nutrition
summary from consumed entries and shows today's planned and eaten meals with
checkboxes. An in-app reminder appears for the most recent due, unlogged meal;
a compatible alternative, when available, opens the existing editor for that slot.

Pantry-aware planning ranks profile-compatible recipes by estimated ingredient
coverage before using profile preferences and the selected focus to rank recipes.
Within each week it rotates through up to seven of the highest-ranked eligible
recipes per category before repeating, counting consumed history toward variety.
Stock must be positive and its recorded expiry date must not precede the meal
date. Matching ingredient names and compatible units (including kg/g and l/ml)
contribute to coverage; unknown unit conversions contribute a partial match.
Recipe choices without stock matches retain profile-based ordering. The pantry
is passed to the planner's add-menu flow as well. Stock is not reserved or
deducted by scheduling, and coverage is evaluated per meal.

Moving checked groceries to Pantry or consuming a planned recipe replans
today's and future uneaten slots. Grocery-transfer undo restores grocery items,
pantry items and the previous plan together. Consumed entries are preserved.

Marking a cooked meal as eaten deducts its measured ingredient quantities,
scaled by portions, from matching positive pantry batches (earliest recorded
expiry first). Only compatible units are deducted, up to available stock;
unmeasured ingredients, incompatible units, and bought meals do not create
estimated deductions. MainNavigation records the amount deducted from each
batch for the meal ID. Undo, canceling an eaten entry, editing its portions or
deleting its log reconcile the recorded deductions and refresh remaining
planned meals. Existing mock consumed entries have no retroactive deductions.

Rencana cards use a compact `MealCard` variant. Tapping opens `/meal-detail`
with the planned portion; the detail action menu exposes editing, logging and
deleting through the parent's existing callbacks. `Bahan hari ini` opens `/pantry`.
The shell passes the real streak to Achievements, the bell to
`/hydration-settings`, and the avatar to Profile; the configured image asset
is `assets/images/pfp/pfp.png`. The same shell owns the bottom bar and rail.

Visual tokens reuse the editorial palette (forest `#0D5A27`, warm sage `#F7FAF5`,
white, hairline `#E2E8E0`), Playfair 24 dp section heading and sans 12–24 dp
metadata/values. Cards use 16 dp radius, 12 dp padding and 72 dp square images.
The phone has 16 dp horizontal margins; wider layout has 24 dp and an 840 dp
maximum width. The app shell switches at 600 dp. Date tiles have 48 dp minimum
width and scroll horizontally when seven targets cannot fit.

## 10. PRD v1.2 Contract Delta (Louis's Scope)

### Navigation Restructure (4 Tabs + Dedicated Pushed Routes)
- `MainNavigation` renders **4 tabs**: `Beranda` (0), `Menu` (1), `Belanja` (2), `Profil` (3) via `NavigationBar` (`< 600 dp`) and `NavigationRail` (`>= 600 dp`).
- `WaterTrackerScreen` (`/water-tracker`) and `FoodWasteScreen` (`/food-waste`) are launched as dedicated pushed routes from Home's 1-tap `Air Minum` and `Sisa Makanan` summary cards (and `QuickLogSheet` for Sisa Makanan). Both wrap Edbert's unmodified screen widgets in `ValueListenableBuilder<int>` driven by `_stateRevision` so live updates and Undo reflect immediately.

### Option B Local Demo Auth (`lib/features/auth/`)
- Replaces the 3-slide `WelcomeScreen` + `OnboardingScreen`.
- `LocalAuthService` provides UI-only local demo auth with **no backend**:
  - Pre-seeded demo account: `rani@smartbites.id` / `smartbites123` (`Rani`).
  - Passwords are stored as a salted local digest in `shared_preferences` (`smartbites_auth_accounts_v1`), never plaintext.
  - Session key (`smartbites_auth_session_v1`) is cleared on Logout only; app state (`smartbites_app_state_v1`) stays intact.
  - Reset Data Demo restores pre-filled mock data in `smartbites_app_state_v1` without logging the user out.

### Persistence (`LocalStorageService`) & `DailyLog` / `ExternalMealLog`
- `LocalStorageService` persists `AppStateSnapshot` under `smartbites_app_state_v1` with `schemaVersion = 1`.
- Corrupted JSON, invalid field types, or mismatched schema versions clear the entry and fall back cleanly to seeded demo data with a non-blocking Indonesian `SnackBar`.
- `DailyLog` normalizes UTC timestamps to local calendar days (`YYYY-MM-DD`, `dateKey`) and adds optional `externalMealsCount` and `externalSpend` fields.
- `ExternalMealLog` tracks off-plan snacks/dining out and optional `replacedPlannedMealId` slot swaps; replaced slots are excluded from `weeklyTotal(...)` so swaps do not double-count budget spend.
- `evaluateStreak(...)` implements the low-commitment streak rule (any 1 log: planned meal eaten, external/swapped meal, water, waste, or zero-waste) and the optional 1-day grace period (streak freeze, FR-40).
- `_MainNavigationState` observes `WidgetsBindingObserver.didChangeAppLifecycleState(resumed)` to roll over UI/streaks when the local calendar date changes overnight.

### Repurposed Quick Log (`QuickLogSheet`)
- Removed duplicate water and planned-meal tabs.
- Strictly 2 off-screen actions (<= 2 taps):
  1. `Jajan / Makan di Luar` (`onLogExternalMeal(name, cost, {replacedPlannedMealId})`)
  2. `Sisa Makanan` (`onNoWaste`, `onLogWaste(itemName, portion, estimatedLoss)`, `onOpenWasteForm`)
     The pantry preview shows three ingredients; opening the full list enables
     name search. Only the selected ingredient displays portion actions (25%,
     50%, or 100%) and any available estimated loss. The detailed waste form
     remains available from the same sheet.

### Cross-Feature Hardening Contracts (Louis -> Jessica, Gilbert, Edbert)
- `enum BudgetPeriod { daily, weekly }` & `typedef UpdateBudgetCallback = bool Function(int amountRupiah, {BudgetPeriod period})`:
  - Parent guards `weeklyBudget` inside `[0, MainNavigation.maxWeeklyBudget]` (`10_000_000` Rp). Daily input multiplies by 7. Rejects `<= 0` or out-of-range values with `false`.
- `class GroceryTransferInput({GroceryItem item, DateTime expiryDate, String category = 'Lainnya'})` & `typedef MoveGroceriesToPantryCallback = void Function(List<GroceryTransferInput> transfers)`:
  - Existing `GroceryScreen.onClearChecked` delegates to `_moveGroceriesToPantry(...)` with default `+7 days` / `'Lainnya'` so Gilbert's screen keeps compiling unchanged.
- `typedef RestockSuggestionCallback = void Function(List<PantryItem> depletedItems)`:
  - After cooking/marking a meal eaten (`consumeMealStock`), any Pantry item crossing from `> threshold` to `<= threshold` is queued in `_restockSuggestions` and surfaced on `HomeScreen` (`'Stok menipis setelah memasak: ...'`) with Undo-safe `'Tambah ke Belanja'` and `'Abaikan'` actions without clobbering the meal Undo SnackBar.
- `MainNavigation.clock` (`DateTime Function()?`): optional test seam for deterministic midnight/lifecycle rollover verification.
