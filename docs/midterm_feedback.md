# Midterm Feedback (Lecturer Review)

This file records the lecturer's midterm review of SmartBites. AI coding agents and team members can use it as a reference when planning UI, UX, and feature-structure changes.

## How agents should use this file

- This file is **review input**. It tells you what to improve. It does **not** approve new scope. Follow [AGENTS.md](../AGENTS.md), [rules.md](../rules.md), and [PRD_SmartBites.md](../PRD_SmartBites.md) for scope, architecture, and validation.
- The **original feedback** (Indonesian) is the source of truth. The English interpretation and "Direction" notes only help with implementation. If they seem to disagree, go with the original and report the conflict.
- Items marked **Open decision** need a team agreement before you implement them. Do not choose an option on your own. Report the options instead.
- Each item has an ID (for example `HOME-03`). Reference it in commit messages, PRs, and reports.
- Keep product copy in Indonesian. Keep the current approach unless a task explicitly changes it: Material 3, local mock data, `setState`, and shared state in `_MainNavigationState`.

## Cross-cutting principles (apply to every screen)

These principles come up in many feedback items. Check every UI change against them.

1. **Think like a regular user, not a nutritionist or developer.** Show only what an ordinary person needs to decide or act. (GLOBAL-02, MENUD-01, NUTR-01)
2. **Reduce clutter.** There are too many emoji and too much information in one place. Use emoji sparingly or not at all, and prefer one clear icon per idea. (GLOBAL-03, HOME-02)
3. **Group by context and function.** Visually separate sections that do different jobs. Don't pour everything into one card or one scroll area. (HOME-06, MENU-01)
4. **Fewer steps.** Don't add a flow that duplicates an action the user can already do. (HOME-04)
5. **Fit real habits.** Users change meals, shop daily or weekly, and drink things the app may not list. Flows must stay useful without strict commitment. (MENU-03, SHOP-03, WATER-02)
6. **Consistency.** The same concept (for example allergens) must look and behave the same on every screen. (CONS-01)
7. **Use standard patterns.** Use list views for preferences, text inputs for exact numbers, tab bars for sibling views, and cards (not buttons) for status messages. (PROF-01, PROF-02, WATER-01, WATER-03)
8. **Only make integration claims that are true.** Don't use wording that implies store integration, verified prices, or verified nutrition. (SHOP-04; see also the data-integrity rules in AGENTS.md)

---

## Proposal and idea

| ID | Original feedback | Interpretation | Direction |
| --- | --- | --- | --- |
| IDEA-01 | Ide oke meskipun sudah ada beberapa aplikasi serupa. Mungkin dapat digali sedikit keunikannya. | The idea is fine, but similar apps already exist. Find and strengthen what makes SmartBites unique. | **Open decision.** Possible angles are budget-first planning for Indonesian users, local ingredients, and low-effort logging. Discuss these as a team and check them against the PRD before building anything. |

## Beranda (Home)

| ID | Original feedback | Interpretation | Direction |
| --- | --- | --- | --- |
| HOME-01 | SmartBites dan beranda di AppBar dapat dihilangkan saja. Pengguna pasti tahu ini adalah aplikasi SmartBites. Teks Beranda tidak diperlukan karena sudah ada di bawah. | The "SmartBites" and "Beranda" text in the AppBar is redundant. The bottom navigation already shows the current page. | Remove the app name and page title from the Home AppBar, or remove the AppBar if it has no other purpose. |
| HOME-02 | Section streak terlalu banyak apinya, ada yang di avatar, ada yang di emoji. Cukup gunakan yang di avatar saja. | The streak section shows the fire symbol too many times. | Keep only the fire on the avatar and remove the fire emoji. |
| HOME-03 | Section streak sebaiknya diposisikan di atas karena ini bersifat ringkasan. Dilanjutkan dengan budget, air, dsb. | The streak is a summary, so it belongs at the top. | Order the Home sections as: streak summary → budget → water → the rest. |
| HOME-04 | Saya tidak menangkap apa kegunaan menu di sini dan di catat cepat. … ada checkbox untuk menandai makanan yang telah dimakan, jadi untuk apa fitur catat cepat yang justru menambah aksi/langkah yang perlu dilakukan user? | The menu checkbox and "Catat Cepat" both mark meals as eaten. Catat Cepat adds steps without adding value. | **Open decision.** Either remove Catat Cepat for meals, or give it a clearly different purpose (for example logging food that wasn't planned). The result must be one obvious way to mark a meal as eaten. |
| HOME-05 | Hari di samping menu. Ini maksudnya menu khusus hari Kamis atau hari ini adalah hari Kamis? Jika maksudnya hari ini adalah hari Kamis maka penempatannya sebaiknya di atas… | The day label next to the menu is ambiguous: is it Thursday's menu, or is today Thursday? | If it means "today", move the date to the top of Home so it applies to the whole page. If it means "menu for that day", label it explicitly. |
| HOME-06 | Penempatan info di card menu perlu direlayout/redesign. Ini seakan-akan semuanya ditumpahkan di satu card. | The menu card is overloaded. | Redesign the menu card: show the key info (meal name, time/slot, eaten status) and move the details to the detail screen. |

## Pencapaian (Achievements)

| ID | Original feedback | Interpretation | Direction |
| --- | --- | --- | --- |
| ACH-01 | Banyak space kosong, posisi dari item tidak konsisten karena sangat bergantung terhadap item lainnya. | The page has too much empty space, and item positions shift depending on neighboring items. | Use a consistent grid or list where each item has a fixed size and position. Check compact and expanded layouts. |

## Profil (Profile)

| ID | Original feedback | Interpretation | Direction |
| --- | --- | --- | --- |
| PROF-01 | Preferensi makanan tidak perlu menggunakan 2 icon. Cukup 1 judul dengan 1 deskripsi singkat. Kemudian penggunaan button dengan style seperti ini terkesan aneh. Sebaiknya berupa listview saja. | Food preferences use two icons and button-style items that feel odd. | Use a list view where each row has one title and a short description. No double icons and no button styling. |
| PROF-02 | Target yang berupa angka sebaiknya dibuat dalam bentuk input, jangan slider karena cukup sulit membuatnya presisi. | Sliders are imprecise for numeric targets. | Replace the sliders with numeric text inputs. Add validation and Indonesian error messages, and keep the units clear. |

## Menu

| ID | Original feedback | Interpretation | Direction |
| --- | --- | --- | --- |
| MENU-01 | Posisi atau bagian fokus, preferensi makanan, tambah menu, dsb tumpah ruah. Tidak ada pembeda konteks dan fungsi. Pertimbangkan untuk relayout. | Focus, food preferences, add menu, and other sections are mixed together without separation. | Relayout into clearly separated sections, or move settings-type content (preferences) out of the Menu screen. |
| MENU-02 | Keterangan harga di sini sedikit membingungkan dengan keterangan masak sendiri. Saya kira ini adalah makanan beli di warung… | Showing a price next to "masak sendiri" makes it look like food bought at a warung. | Make the price clearly read as an *estimated ingredient cost* for home cooking, or rework how price and preparation type are shown. |
| MENU-03 | Kebiasaan manusia itu terkadang suka berganti makanan. Dengan alur/flow sekarang, sangat membutuhkan komitmen dari penggunanya. Jika tidak, maka semua fitur yang dibuat sia-sia. | The current flow assumes users stick to the plan. Real users change meals often. | **Open decision.** Support easy meal swaps, skipping, or logging what was actually eaten, so budget, shopping, and streaks stay meaningful when the plan changes. |
| MENU-04 | Untuk mingguan redesign. Pisah menjadi perhari saja di mingguan. | The weekly view needs a redesign. | Split the weekly view by day (for example day tabs or per-day sections). |

## Detail Menu and Gizi (Nutrition)

| ID | Original feedback | Interpretation | Direction |
| --- | --- | --- | --- |
| MENUD-01 | Tumpah ruah informasinya. Dapat pertimbangkan untuk menampilkan hanya yang penting-penting saja. Misal serat, vitamin, mineral. Pengguna awam yang mungkin bukan ahli gizi tidak paham juga jika sedetail ini. | Menu detail shows too much nutrition data for a regular user. | Show only a few key, easy-to-understand nutrients (for example fiber, vitamins, minerals). Hide or remove the rest. Keep values labeled as sample information. |
| NUTR-01 | Relayout. Anggap kamu sebagai orang awam saja, kira-kira apa yang ingin kamu targetkan? | The Gizi screen needs a relayout from a regular user's point of view. | Rebuild it around a few simple targets a regular user cares about. Don't present them as medical or prescriptive advice. |

## Konsistensi Menu ↔ Profil

| ID | Original feedback | Interpretation | Direction |
| --- | --- | --- | --- |
| CONS-01 | Kenapa terdapat perbedaan style dan item menu alergen antara kedua halaman? Apa bedanya? | Allergens look different and list different items on Menu and Profile. | Use one allergen list and one component, shared by both screens, or keep allergens in one place only. |

## Belanja (Shopping and Pantry)

| ID | Original feedback | Interpretation | Direction |
| --- | --- | --- | --- |
| SHOP-01 | Tidak perlu terlalu detail… Misal cukup beras, tempe, tahu. Tidak perlu juga ada label pasar tradisionalnya, apalagi berulang di setiap menu. Untuk apa juga satuan kg di sini? | The shopping list is too detailed. | Show simple item names. Remove the repeated "pasar tradisional" labels. Drop units (kg) unless they serve a clear purpose. |
| SHOP-02 | Siapa yang menginput daftar ini, gambar ini? Saya rasa pengguna tidak akan mau jika ribet seperti ini. | Entering items and images by hand is too much work for users. | Generate the list from planned menus where possible, keep manual entry minimal, and don't require images. |
| SHOP-03 | Ini sepertinya diset untuk belanja mingguan. Bagaimana jika ada yang ingin belanja harian? Apakah item tempe/tahu, dsb dapat dicentang 2 kali? | The list assumes weekly shopping, and an item can't be bought twice. | **Open decision.** Support daily and weekly shopping (for example a period filter, or quantities and repeat checks). |
| SHOP-04 | Tersedia di sini maksudnya apa? Apakah aplikasi ini langsung terintegrasi dengan toko? | "Tersedia" suggests a store integration that doesn't exist. | Rename or remove it. The wording must not imply a store connection or live stock. |
| SHOP-05 | Karena daftarnya terlalu panjang, sebaiknya ada opsi untuk melihat yang sudah dipilih secara cepat. | The list is long, and checked items are hard to find. | Add a quick filter or tab for selected (checked) items. |
| SHOP-06 | Di bagian pantry dan stock sebaiknya ada juga opsi untuk melihat yang sudah kadaluarsa secara cepat sehingga dapat langsung dibuang. | Users need to find expired pantry items quickly. | Add a quick filter for expired items. Don't make food-safety claims. |

## Air and Food Waste

| ID | Original feedback | Interpretation | Direction |
| --- | --- | --- | --- |
| WATER-01 | Posisi dan desain opsi air dan food waste aneh. Sebaiknya gunakan tabbar. | The water / food-waste toggle looks odd. | Use a standard tab bar, unless WATER-04 separates the two features completely. |
| WATER-02 | Jenis minuman sudah ditentukan dari awal ya? Bagaimana jika minuman yang diminum pengguna tidak tersedia? | The drink types are fixed. | Let users add or enter a custom drink type. |
| WATER-03 | Style tidak ada yang terbuang hari ini aneh. Sebaiknya design menyerupai card, jangan tombol. | The "nothing wasted today" message looks like a button. | Show it as a card or empty-state style, not a button. |
| WATER-04 | Air dan food waste ini merupakan 2 fitur yang berbeda kegunaannya. Sebaiknya dipisahkan halamannya, bahkan menunya. | Water and food waste are different features. | **Open decision.** Split them into separate pages or navigation destinations. This affects navigation structure and shared state, so agree on it as a team first. |

## Global (Beranda, Menu, Belanja, Air, Profil)

| ID | Original feedback | Interpretation | Direction |
| --- | --- | --- | --- |
| GLOBAL-01 | Beberapa fitur sebaiknya dipisahkan atau dianalisis kembali untuk pengkategorian fiturnya. | Feature grouping across the app needs to be rethought. | **Open decision.** Revisit the information architecture and navigation as a team (see MENU-01, WATER-04, CONS-01). |
| GLOBAL-02 | Beberapa fitur memiliki alur yang tidak lazim. Untuk memperbaikinya silakan kalian menganggap kalian adalah pengguna aplikasi tersebut. | Several flows are unusual. | Walk through each flow as a real user. Remove extra steps and use common mobile patterns. |
| GLOBAL-03 | Terlalu ramai, terlalu banyak emoji yang cukup mengganggu. | The UI is too busy, and the many emoji are distracting. | Reduce emoji across the app and prefer Material icons. Simplify dense screens. |

---

## Open decisions summary

The team needs to agree on these before implementation:

- **IDEA-01**: What is SmartBites' unique angle?
- **HOME-04**: Remove Catat Cepat for meals, or give it a different purpose?
- **MENU-03**: How should meal swapping or skipping work?
- **SHOP-03**: How should daily and weekly shopping both be supported?
- **WATER-04** / **GLOBAL-01**: New navigation structure (split Air and Food Waste? regroup features?)

Once a decision is made, write it down here (or in the PRD) with the date and owner so agents follow the agreed direction.

| ID | Decision | Date | Owner |
| --- | --- | --- | --- |
| | | | |
