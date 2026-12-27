# PropMap – Real Estate Finder · Development Summary

Flutter semester project, Mobile Application Development, UET Taxila.
Design reference: Assignment 01 Figma file (13 screens, exported to `design/figma/`).

---

## Phase 1 – Project inspection

- Project folder was empty (no Flutter project yet).
- Toolchain: Flutter 3.35.6 stable, Android SDK 36.1, Android Studio, `Pixel_6` emulator.
  `flutter doctor` warned "Android license status unknown"
  (fix: `flutter doctor --android-licenses`).
- Figma file read through the Figma connector. Screens found:
  Splash, 3× Onboarding, Sign in, Create account, Forgot password, Home,
  Search, Property details, Favorites, Favorites (empty), Profile.

## Phase 2 – Architecture, assets and theme

### Implemented
- Flutter Android project `propmap` (package `com.propmap.propmap`).
- Theme from Figma: brand colours, Inter font, 16 px rounded inputs/buttons,
  20 px rounded cards, 56 px field/button height.
- `Property` and `UserProfile` models; Pakistani price formatting
  (Crore / Lakh / per month).
- 12 sample properties across Islamabad, Lahore, Karachi, Rawalpindi,
  Faisalabad (houses, apartments, plots; buy and rent).
- `FavoritesService` and `ProfileService` (Provider + shared_preferences),
  so favorites/profile persist after closing the app.
- Reusable widgets: `PropertyCard`, `FavoriteButton`, `CustomButton`,
  `CustomTextField` (with show/hide password), `AppLogo`,
  `AppBottomNavigation` (rounded floating bar).
- Temporary component preview screen (`lib/screens/dev/`), removed in Phase 3.

### Files created / modified
| File | Purpose |
|---|---|
| `pubspec.yaml` | packages + `assets/images/` |
| `lib/main.dart` | loads saved data, starts app (replaced counter template) |
| `lib/app.dart` | providers, theme, MaterialApp |
| `lib/theme/app_colors.dart`, `app_theme.dart` | design system |
| `lib/models/property_model.dart`, `user_model.dart` | data models |
| `lib/data/sample_properties.dart`, `app_images.dart` | local data + asset paths |
| `lib/services/favorites_service.dart`, `profile_service.dart` | state + persistence |
| `lib/widgets/*.dart` | reusable widgets |
| `lib/screens/dev/component_preview_screen.dart` | temporary preview |
| `test/widget_test.dart` | unit tests (replaced counter test) |
| `assets/images/*` | logo + photos exported from Figma |

### Packages added
| Package | Why |
|---|---|
| `provider` | Simple, beginner-friendly state management so favorites/profile update on every screen. |
| `shared_preferences` | Saves favorites and profile on the device (local persistence). |
| `google_fonts` | Inter font used in the Figma design. Downloads the font on first run (needs internet once), then caches it. |

### Commands executed
```
flutter create --org com.propmap --project-name propmap --platforms android .
flutter pub add provider shared_preferences google_fonts
flutter pub get
flutter analyze
flutter test
```

### Test results (actually executed)
- `flutter analyze`: **No issues found.**
- `flutter test`: **5/5 passed** (price formatting, sample data count/cities/images,
  favorites add/remove + persistence).

### Note
- Debug APK built successfully (`flutter build apk --debug`, ~8.7 min first build).
  App installed and launched on the Pixel_6 emulator, but the emulator window was
  closed before a screenshot, so on-device visuals are **not yet verified**.

---

## Phase 3 – Splash, Onboarding and Authentication

### Implemented
- **Splash**: logo, "PropMap", "Find Your Perfect Home", fade/zoom animation,
  spinner; after 2.2 s goes to Onboarding (first launch), Main (logged in) or Login.
- **Onboarding**: 3 swipeable pages with Figma illustrations, animated page
  indicator, Skip / Back / Next, Get Started on the last page. Shown only once.
- **Login**: email + password validation, show/hide password, Forgot Password
  link, loading spinner, clear error messages, demo account hint.
- **Sign Up**: full name, email, Pakistani phone, password, confirm password,
  Terms checkbox (required) with Terms/Privacy dialogs; saves the profile.
- **Forgot Password**: email validation, "check your email" dialog clearly
  labelled as demo (no e-mail is sent), back navigation.
- **Google / Facebook buttons**: clearly labelled demo — tapping shows
  "Demo version: … sign-in is not connected".
- Named routes (`lib/routes/app_routes.dart`).

### Demo authentication (local only)
- Built-in account: `demo@propmap.pk` / `demo1234`.
- Sign Up stores one account on the device (shared_preferences, plain text —
  acceptable for a classroom demo only, never for a real app).

### Files created / modified
| File | Change |
|---|---|
| `lib/services/auth_service.dart` | new – local demo auth, onboarding flag |
| `lib/utils/validators.dart` | new – form validators |
| `lib/routes/app_routes.dart` | new – named routes |
| `lib/screens/splash/splash_screen.dart` | new |
| `lib/screens/onboarding/onboarding_screen.dart` | new |
| `lib/screens/authentication/login_screen.dart`, `sign_up_screen.dart`, `forgot_password_screen.dart` | new |
| `lib/screens/authentication/widgets/auth_widgets.dart` | new – shared auth layout, social buttons, divider |
| `lib/main.dart`, `lib/app.dart` | load AuthService, use routes |
| `lib/widgets/custom_button.dart` | `trailingIcon`, overflow-safe label |
| `lib/widgets/custom_text_field.dart` | `fillColor` option |
| `lib/data/app_images.dart` | illustration + logo paths |
| `lib/screens/dev/component_preview_screen.dart` | temporary Logout button (main placeholder until Phase 4) |
| `assets/images/` | onboarding ×3, forgot-password illustration, Google/Facebook logos (from Figma) |
| `test/auth_test.dart`, `test/auth_flow_widget_test.dart` | new tests |

No new packages.

### Test results (actually executed)
- `flutter analyze`: **No issues found.**
- `flutter test`: **18/18 passed**, including widget tests that drive the real
  screens: splash → onboarding → Get Started → login; empty-login validation;
  demo login reaches main screen; sign-up password mismatch + terms required.
- Widget tests found a real bug (text overflow in social buttons, footer and
  long button labels on narrow screens / large fonts) — fixed.
- Not yet checked on the emulator in this phase.

---

## Phase 4 – Home screen, property cards, main navigation

### Implemented
- **Main shell** (`MainShell`): 4 tabs in an `IndexedStack` (keeps each tab's
  state) + rounded floating bottom navigation. Android Back on another tab
  returns to Home first.
- **Home**: logo header + notification bell (opens an honest "no notifications
  in this demo" sheet), "Welcome, {first name}", title/subtitle, search field +
  Search button, Buy/Rent toggle, Houses/Apartments/Plots categories,
  Featured Properties carousel with page dots, "View all".
- Buy/Rent and categories filter the carousel instantly; tapping the selected
  category again shows all types; empty state with "Show all types".
- Search button / View all → opens the Search tab with the same filters.
- Card tap → Property Details pushed over the shell (Back returns to same tab).
- `SearchFilters` model holds all filter logic (shared by Home and Search).
- Interim tabs (finished in Phases 5–7): Search results list, Favorites list,
  Profile with working Logout; basic Property Details.
- Removed the temporary component preview screen.

### Files created / modified
| File | Change |
|---|---|
| `lib/models/search_filters.dart` | new – filter logic |
| `lib/services/search_service.dart`, `main_tab_controller.dart` | new – shared search + tab state |
| `lib/screens/main/main_shell.dart` | new |
| `lib/screens/home/home_screen.dart`, `home/widgets/category_selector.dart`, `featured_carousel.dart` | new |
| `lib/screens/search/…`, `favorites/…`, `profile/…`, `property_details/…` | new (interim) |
| `lib/widgets/purpose_toggle.dart`, `empty_state.dart`, `square_icon_button.dart`, `tab_header.dart` | new reusable widgets |
| `lib/widgets/property_card.dart` | specs always one line (equal card heights) |
| `lib/routes/app_routes.dart` | main → MainShell, `openPropertyDetails()` |
| `lib/screens/authentication/forgot_password_screen.dart` | uses `SquareIconButton` |
| `lib/screens/dev/` | deleted |
| `test/test_helpers.dart`, `test/home_test.dart` | new |

### Test results (actually executed)
- `flutter analyze`: **No issues found.**
- `flutter test`: **28/28 passed** (filter logic; Home renders; Rent toggle
  changes cards; Rent+Plots empty state; Home search opens Search tab with
  Karachi results; card → details → back; heart → Favorites tab).
- Bug found by tests and fixed: carousel cards could be cut off at the bottom
  (row height was guessed); now measured from a real card.

---

## Phase 5 – Search and filters

### Implemented
- Full **Search Properties** screen (Figma): text search, city chips
  (All cities, Islamabad, Lahore, Karachi, Rawalpindi, Faisalabad),
  Buy/Rent toggle, property-type dropdown, min/max price (PKR).
- **Apply Filters** applies the draft; keyboard search key also applies.
- **Clear Filters** resets everything (button under Apply + in the empty state).
- Price fields accept digits only and show the amount in Lakh/Crore underneath;
  max < min shows a validation error and the filter is not applied.
- Results header "Properties for you · N results", property cards, empty state.
- Filter icon in the header hides/shows the form.
- Searches started on Home appear here with the form filled in.

### Files created / modified
| File | Change |
|---|---|
| `lib/screens/search/search_screen.dart` | rewritten (full screen) |
| `lib/screens/search/widgets/search_filter_form.dart` | new |
| `lib/utils/price_formatter.dart` | new – shared PKR formatting |
| `lib/models/property_model.dart` | uses PriceFormatter |
| `lib/services/search_service.dart` | Clear resets all filters |
| `test/search_test.dart` | new |

### Test results (actually executed)
- `flutter analyze`: **No issues found.**
- `flutter test`: **36/36 passed** (default 8 buy results; Islamabad + Rent → 1;
  type Plots → 2; price 3–4 crore → 2 + helper text; max < min error;
  "Quetta" → empty state → Clear resets; filter panel hide/show).

---

## Phase 6 – Property Details

### Implemented
- Header: square Back button, "Property Details", square favorite heart
  (adds/removes; state shared with every other screen).
- **Gallery**: swipeable photos, "1 / 3" counter, tappable thumbnails.
- Summary: "HOUSE FOR SALE", "Added N days ago", title, full location, PKR price.
- Specs boxes: Bedrooms / Bathrooms / Area (plots: Type / Purpose / Area).
- About this home, **Features & amenities** grid with matching icons,
  owner row (initials avatar + name).
- Fixed **Contact Owner** button → bottom sheet with owner, phone number
  (Copy works), enquiry message with validation; clearly labelled demo —
  sending shows "Demo version: enquiry not sent".
- Owner names/numbers and listing age added to the sample data (fictional).

### Files created / modified
| File | Change |
|---|---|
| `lib/screens/property_details/property_details_screen.dart` | rewritten (full screen) |
| `lib/screens/property_details/widgets/property_gallery.dart`, `spec_boxes.dart`, `feature_grid.dart`, `contact_owner_sheet.dart` | new |
| `lib/models/property_model.dart` | ownerName, ownerPhone, listedDaysAgo, helpers |
| `lib/data/sample_properties.dart` | owner + listing data for 12 properties |
| `test/details_test.dart` | new; `test/widget_test.dart` updated |

### Test results (actually executed)
- `flutter analyze`: **No issues found.**
- `flutter test`: **42/42 passed** (all sections render; thumbnail → "3 / 3";
  heart add/remove; favorite from details appears in Favorites tab;
  Contact Owner sheet: number shown, empty message rejected, demo notice).

---

## Phase 7 – Favorites and Profile

### Implemented
- **My Favorites** (Figma): "Your saved properties" + "N saved" badge, cards,
  remove by heart **or swipe** (with **Undo**), hint text, Figma empty state
  ("Your next home starts here" + Explore Properties → Search tab).
  Favorites persist on the device (shared_preferences).
- **My Profile** (Figma): avatar, name, email, Edit Profile, Personal
  information, Settings card (Notifications switch saved on device — labelled
  demo; About PropMap dialog with licenses), Logout with confirmation.
  Header icon scrolls to Settings.
- **Edit Profile**: name/email/phone with Sign-Up validation rules, Save /
  Cancel; changing email also updates the local demo login email.

### Files created / modified
| File | Change |
|---|---|
| `lib/screens/favorites/favorites_screen.dart` | rewritten (full screen) |
| `lib/screens/profile/profile_screen.dart` | rewritten (full screen) |
| `lib/screens/profile/edit_profile_screen.dart` | new |
| `lib/services/profile_service.dart` | notifications setting |
| `lib/services/auth_service.dart` | `updateAccountEmail()` |
| `test/favorites_profile_test.dart` | new |

### Test results (actually executed)
- `flutter analyze`: **No issues found.**
- `flutter test`: **51/51 passed** (empty favorites → Explore → Search; count
  badge + heart removal; swipe + Undo; persistence; profile + About dialog;
  notifications switch saved; edit-profile validation + save; logout confirm →
  login; changed email still logs in).

---

## Phase 8 – Navigation, state management and Android polish

### State management (Provider)
| Service | Scope | Holds | Saved on device |
|---|---|---|---|
| `AuthService` | whole app | onboarding seen, logged in, demo account | yes |
| `FavoritesService` | whole app | favorite property IDs | yes |
| `ProfileService` | whole app | name, email, phone, notifications switch | yes |
| `MainTabController` | main shell | selected bottom tab | no |
| `SearchService` | main shell | current search filters | no |

### Navigation
- Named routes for Splash, Onboarding, Login, Sign Up, Forgot Password, Main.
- `pushReplacement` / `pushNamedAndRemoveUntil` so Back never returns to
  Splash or Login after signing in, or to the app after logout.
- Bottom tabs in an `IndexedStack`; Details and Edit Profile pushed on top.
- Android Back on Search/Favorites/Profile → Home first.

### Implemented in this phase
- App name **PropMap** on the launcher (AndroidManifest label).
- Launcher icon generated from the Figma logo (all densities).
- Fixed the logo: the first Figma export had a white box and was missing the
  white house; the logo is now redrawn from the Figma vector paths
  (transparent PNG with the house).
- Portrait lock; transparent status bar with dark icons.
- Full user-journey test.

### Files created / modified
| File | Change |
|---|---|
| `android/app/src/main/AndroidManifest.xml` | label "PropMap" |
| `android/app/src/main/res/mipmap-*/ic_launcher.png` | PropMap icon |
| `assets/images/logo.png` | redrawn with the house, transparent |
| `lib/main.dart`, `lib/theme/app_theme.dart` | orientation + status bar |
| `test/user_journey_test.dart` | new |

### Test results (actually executed)
- `flutter analyze`: **No issues found.**
- `flutter test`: **52/52 passed**, including the journey: splash → onboarding
  skip → sign up → Home greets "Sara" → Rent + Apartments + "Islamabad" search
  → 1 result → details → favorite → Back stays on Search → Favorites "1 saved"
  → Profile shows email → Android Back → Home.

---

## Phase 9 – Testing and Figma comparison

### Commands executed
```
flutter analyze
flutter test
flutter build apk --debug
adb -s emulator-5554 install …   # Pixel_6 emulator (booted)
adb -s R58N35628SH install -r build/app/outputs/flutter-apk/app-debug.apk
adb -s R58N35628SH shell am start -n com.propmap.propmap/.MainActivity
```

### Results (actually executed)
- `flutter analyze`: **No issues found.**
- `flutter test`: **52/52 passed** (unit, widget and full-journey tests).
- `flutter build apk --debug`: **built** `build/app/outputs/flutter-apk/app-debug.apk`.
- **Samsung Galaxy A71 (SM-A715F, physical phone):** installed and launched.
  Checked by screenshot: splash → Login screen renders correctly; demo login
  (`demo@propmap.pk`) signs in and Home renders (greeting, search, Buy/Rent,
  categories, Featured); notification bell opens the demo sheet. Phone font
  scale is 110% and the layout handled it without overflow.
- Pixel_6 emulator booted; on-device walk-through of every screen was not
  completed there (the phone was used instead).

### Figma comparison
| Screen | Matches Figma | Intentional differences |
|---|---|---|
| Splash, Onboarding ×3 | Logo, texts, illustrations, dots, buttons | – |
| Sign in / Create account / Forgot password | Layout, fields, social buttons, illustration | Demo-login hint box on Sign in |
| Home | Header, search, toggle, categories, carousel | "Welcome, {name}" line (brief asked for a welcome message) |
| Search | Fields, chips, toggle, dropdown, prices, Apply, results | Clear Filters button (brief), Lakh/Crore helper under prices |
| Property details | Gallery, summary, specs, description, features, owner, Contact Owner | Contact Owner opens a demo sheet |
| Favorites / empty | Count badge, cards, empty illustration + Explore | Swipe-to-remove with Undo |
| Profile | Avatar, info fields, Edit Profile, Settings | Logout card + confirmation (brief) |
| Bottom navigation | Icons, labels, light-green active pill | **Rounded floating bar** (brief requirement) instead of flat bar |

### Not manually verified on a device
- Every screen individually on the phone (Search, Details, Favorites, Profile,
  Sign Up, Forgot Password). These are covered by the automated widget tests,
  which drive the real screens, but were not walked through by hand.

---

## Extra – More property photos

- Unsplash blocks automated downloads (HTTP 403), so photos were taken from
  **Openverse** (openverse.org), filtered to **CC0** licences only, preferring
  StockSnap / Rawpixel / Flickr uploads marked CC0.
- Added 8 photos: 2 plots, 2 apartment buildings, 1 modern house, 2 bedrooms,
  1 kitchen. Each checked visually and verified as a valid image, resized to
  ≤1200 px. Credits in [IMAGE_CREDITS.md](IMAGE_CREDITS.md).
- Every listing now has a matching cover (plots show land) and a 1–4 photo gallery.
- New tests: every image path exists on disk; plots use plot photos.
- `flutter analyze`: no issues · `flutter test`: **54/54 passed** ·
  APK rebuilt and installed on the Samsung (`adb install -r` → Success).

| File | Change |
|---|---|
| `assets/images/*.jpg` (8 new) | CC0 photos |
| `lib/data/app_images.dart` | new image constants |
| `lib/data/sample_properties.dart` | new galleries per property |
| `IMAGE_CREDITS.md` | new |
| `test/widget_test.dart`, `test/details_test.dart` | image tests, gallery counts |

---

## Phase 10 – Firebase backend (real accounts and online data)

The demo login and on-device storage were replaced with Firebase.

### Firebase project
- Project **PropMap** (`propmap-real-estate`), apps: Android
  (`com.propmap.propmap`), iOS (`com.propmap.propmap`), Web.
- Firestore database `(default)` in **asia-south1** (Mumbai, closest to Pakistan).
- Authentication: **Email/Password** turned on (via `firebase deploy --only auth`).
  `localhost` added to authorized domains for local Web testing.
- Debug SHA-1/SHA-256 fingerprints registered for the Android app.
- Security rules (`firestore.rules`): listings read-only for signed-in users;
  each user can only read/write their own profile and favorites; enquiries can
  only be created, and only for the user's own id.
- 12 starter listings uploaded with `tool/seed_firestore.js`.

### Commands executed
```
firebase projects:create propmap-real-estate --display-name "PropMap"
firebase apps:create ANDROID|IOS|WEB ...
flutter create --platforms ios,web --org com.propmap --project-name propmap .
flutterfire configure --project=propmap-real-estate --platforms=android,ios,web ...
firebase apps:sdkconfig IOS ... --out ios/Runner/GoogleService-Info.plist
firebase firestore:databases:create "(default)" --location asia-south1
firebase deploy --only auth,firestore
flutter pub add firebase_core firebase_auth cloud_firestore
dart run tool/export_properties.dart && node tool/seed_firestore.js
flutter analyze && flutter test && flutter build apk --debug && flutter build web
```

### Code changes
| File | Change |
|---|---|
| `lib/services/backend/` (new) | `AuthBackend` + `FirebaseAuthBackend`, `AppDatabase` + `FirestoreDatabase` |
| `lib/services/auth_service.dart` | Firebase sign up / sign in / Google / Facebook / reset / logout; no demo account |
| `lib/services/profile_service.dart` | profile + notification setting in `users/{uid}` |
| `lib/services/favorites_service.dart` | favorites in `users/{uid}/favorites` |
| `lib/services/property_service.dart` (new) | listings from Firestore, loading / error states |
| `lib/services/session.dart` (new) | loads the signed-in user's data, clears it on logout |
| Screens | demo hint and "Demo version" texts removed; real reset e-mail; real enquiries; email read-only in Edit Profile; initials avatar; loading/error with "Try again" |
| `lib/data/cities.dart` (new) | city list for Search |
| `android/` | google-services plugin; Kotlin plugin 2.1.0 → 2.3.0 (needed by firebase_auth 7) and `compilerOptions` |
| `ios/` | new platform; `GoogleService-Info.plist` added to Runner; iOS 15 minimum; sign-in URL scheme |
| `web/` | new platform |
| `test/fakes.dart` (new) | in-memory Auth and database used by all tests |

### Why the old demo code was removed
The brief said real Google/Facebook login must not be claimed without a
provider. Now a real provider (Firebase) exists, so the local demo account
(`demo@propmap.pk`) and the plain-text password storage were deleted. The
Figma profile photo is no longer shown to every user; each user gets an
initials avatar instead.

### Results (actually executed)
- `flutter analyze`: **No issues found.**
- `flutter test`: **66/66 passed** (in-memory fakes; no real accounts created).
- `flutter build apk --debug`: built. `flutter build web`: built; opened in the
  browser, onboarding shows with no console errors.
- **Live Firebase check** (REST, temporary account, deleted afterwards):
  sign up 200, sign in 200, wrong password 400, read listings 200 (12 docs),
  read listings signed-out 403, edit listing 403, save own profile 200,
  write another user's profile 403, add favorite 200, send enquiry 200,
  read enquiries 403, password-reset e-mail 200.
- Samsung phone: not connected at the time; install pending.
- iOS: config is in place, but it was not built (needs a Mac with Xcode).

### Google sign-in turned on
- `firebase.json` → `auth.providers.googleSignIn` (display name "PropMap",
  support e-mail = project owner), deployed with `firebase deploy --only auth`.
- Refreshed `google-services.json` (now has OAuth clients) and
  `GoogleService-Info.plist`; added `iosClientId` to `firebase_options.dart`
  and the reversed client ID URL scheme to `ios/Runner/Info.plist`.
- Friendly messages added for `popup-blocked` and `unauthorized-domain`.
- Checked: Google provider reports enabled; Firebase returns a real
  `accounts.google.com` sign-in link; the web button opens the Firebase sign-in
  pop-up. A full Google sign-in was not completed by me (it needs a person's
  own Google account) — try it yourself.
- analyze clean, 66/66 tests, APK and web rebuilt.

---

## Phase 11 – Transitions and animations

Goal: make the app feel premium without changing the Figma layout.
No packages were added; everything uses Flutter's own animation widgets.

| File | What it does |
|------|--------------|
| `lib/theme/app_motion.dart` (new) | Shared durations/curves; `PremiumPageTransitionsBuilder` (fade + slide in, old page scales to 95 %); iOS keeps Cupertino slide for swipe-back |
| `lib/widgets/animations.dart` (new) | `FadeSlideIn` (staggered entrance, no timers), `PressableScale` (press feedback), `SmoothSwitcher` (cross-fade) |
| `lib/theme/app_theme.dart` | Uses the new page transitions |
| `lib/widgets/property_card.dart` | Press feedback, optional `heroTag` on the photo, bouncing heart |
| `lib/widgets/custom_button.dart` | Press feedback |
| `lib/routes/app_routes.dart`, details screen, gallery | Pass the card's `heroTag` so the photo flies into the gallery |
| Home, carousel, Search, Favorites, Profile, Details, Auth, Onboarding | Staggered entrances and cross-fades |
| `lib/screens/main/main_shell.dart` | `_TabFade`: fade-and-rise when switching tabs |

Hero tags use a prefix per list (`home-`, `search-`, `favorites-`) because all
four tabs live in one screen; two identical tags there would crash Flutter.
Animations are skipped when the system "Remove animations" option is on.

`dart format` was run on `lib/`, which re-wrapped long lines in many files
(spacing only). It exposed 7 single-line `if` statements, now given braces.

### Results (actually executed)
- `flutter analyze`: **No issues found.**
- `flutter test`: **72/72 passed** (6 new: `test/animations_test.dart` and a
  Hero test in `details_test.dart`).
- `flutter build apk --debug` and `flutter build web`: built.
- Installed on the Samsung SM-A715F: app opens on the Login screen, no app
  errors in the log; Google sign-in opens Google's account chooser.

## Phase 12 – Advanced features

Requested: property comparison, advanced filters, recently viewed, image
gallery, Contact Owner inquiry form, dark mode, plus a **Buy / Rent** option.
Decisions taken with the user: keep Firebase (inquiries and requests go to the
user's Firestore data; theme and history stay on the phone), and Buy/Rent is a
**purchase request** – no payment is taken anywhere.

| Feature | Main files |
|---|---|
| Services wiring | `lib/services/session.dart` (`AppServices` creates every service; used by `main.dart` and tests) |
| Compare (max 3) | `services/compare_service.dart`, `widgets/compare_button.dart`, `screens/compare/compare_screen.dart`, floating "Compare (n)" button in `main_shell.dart` |
| Advanced filters | `models/search_filters.dart` (`filter()` / `apply()` with sort), `screens/search/widgets/advanced_filters_sheet.dart`; `PropertyType.commercial` and 2 new listings (p13, p14) |
| Recently viewed | `services/recently_viewed_service.dart` (shared_preferences, per account, max 10), `screens/home/widgets/recently_viewed_section.dart`, `screens/recently_viewed/` |
| Gallery | `screens/property_details/widgets/full_screen_gallery.dart`, `widgets/property_image.dart` (placeholder for missing photos) |
| Inquiries | `models/inquiry_model.dart`, `services/inquiry_service.dart`, `contact_owner_sheet.dart` (rewritten), `screens/profile/my_inquiries_screen.dart` |
| Buy / Rent request | `models/purchase_request_model.dart`, `services/purchase_request_service.dart`, `purchase_request_sheet.dart`, `screens/profile/my_requests_screen.dart`, button on `property_card.dart` and details page |
| Dark mode | `theme/app_palette.dart` (light + dark colours as a `ThemeExtension`), `theme/app_theme.dart`, `services/theme_service.dart`; screens use `context.colors` instead of fixed colours |

Firestore: `firestore.rules` now lets a user read only their own enquiries and
adds `purchaseRequests` (create own with checked fields, read own, only change
allowed is status → "Cancelled"). Deployed, then checked against the live
database with two temporary accounts (13 allow/deny checks, all as expected;
accounts and documents deleted afterwards). Listings re-uploaded (14).

Existing tests changed only where the screens changed (Contact Owner form,
the extra "Buy" text on cards, the longer Profile page, new listing counts).

### Results (actually executed)
- `flutter pub get`: OK. `flutter analyze`: **No issues found.**
- `flutter test`: **103/103 passed** (31 new: `test/features_test.dart` –
  compare, filters, sorting, recently viewed incl. restart and bad data,
  inquiries, requests, theme; `test/features_screens_test.dart` – compare
  screen, 4th-item message, full-screen gallery and zoom, missing photo,
  buy request + cancel, dark-mode switch, recently viewed on Home).
- `flutter build apk --debug` and `flutter build web`: built.
- Not installed on the phone this time: no device was connected.

### Phase 12b – Splash and onboarding from the PDF designs
- Splash and onboarding now follow `PropMap splash.pdf`, `Search by location.pdf`
  and `Save your favorite properties.pdf`: white page with a soft green corner
  glow (`lib/widgets/intro_background.dart`), PDF text sizes and colours.
- These two screens always use the light design, even in dark mode.
- Splash fills the whole screen (it was only as wide as its text in dark mode).
- Onboarding is shown every time the app opens while signed out; signed-in
  users go straight to Home.
- The 3 onboarding pictures had a solid white background; the white around
  each picture was made transparent so the corner glow shows through.
- Results: `flutter analyze` no issues; `flutter test` 102/102 passed; checked
  in the browser at phone size; APK installed on the Samsung.

## Phase 13 – Account role screen and Seller panel

Built from the Figma seller frames (02 – 30) and the "How will you use
PropMap?" screen. The buyer app was kept as it was; changes to it are small
and listed below.

### Flow
Splash → Onboarding → **Role screen (Buyer / Seller)** → Login / Sign Up →
buyer app (unchanged) or **Seller panel**. The role is saved on the phone
(`RoleService`, shared_preferences). It only chooses which panel opens:
what a seller may change is enforced by Firestore security rules.

### New files
- `lib/screens/role/role_selection_screen.dart`
- `lib/screens/seller/` – `seller_shell.dart` (5 tabs), `seller_dashboard_screen.dart`,
  `my_properties_screen.dart`, `listing_form_screen.dart` (Add/Edit + validation),
  `listing_published_screen.dart`, `seller_property_details_screen.dart`,
  `buyer_inquiries_screen.dart`, `inquiry_details_screen.dart`,
  `purchase_requests_screen.dart`, `request_details_screen.dart`,
  `seller_profile_screen.dart`, `seller_edit_profile_screen.dart`,
  `seller_settings_screen.dart`, `seller_navigation.dart`, and
  `widgets/` (`seller_ui.dart`, `seller_cards.dart`, `listing_actions.dart`)
- `lib/services/role_service.dart`, `lib/services/seller_service.dart`
- `lib/models/listing_draft.dart`
- Tests: `test/seller_test.dart` (13), `test/seller_screens_test.dart` (9)

### Changes to existing code (and why)
- `Property`: optional `ownerId`, `status` (active/sold/rented), `code`,
  `address`. Starter listings have none of these and stay Active.
- `Inquiry` / `PurchaseRequest`: `sellerId` so the seller can find them;
  new statuses Reviewed/Responded and Accepted/Rejected/Unavailable.
- `AppDatabase` + `FirestoreDatabase`: seller operations (publish, edit,
  status, delete, photos, seller inquiries/requests).
- `PropertyImage` also shows uploaded photos (`photo:<id>`), cached in memory.
  `PropertyCard` now uses it (same look, also shows seller photos).
- `AppBottomNavigation`: takes a list of tabs (buyer tabs are the default,
  unchanged) so the Seller panel uses the same rounded floating bar.
- Routing: onboarding goes to the role screen; after sign-in
  `AppRoutes.openHome` opens the buyer app or the Seller panel; buyer Logout
  now returns to the role screen instead of Login.
- Buyer side (small): Sold/Rented listings show that status on the card and
  a disabled button; details show "This property has been sold" instead of
  Contact Owner / Buy; My Requests shows the seller's answer.
- Photos: Firebase Storage needs the paid Blaze plan, so photos are resized
  on the phone (max 1024 px JPEG) and stored as bytes in a `photos`
  collection (max 750 KB each, checked by the rules).
- New package `image_picker` (gallery). iOS `Info.plist` got the photo
  library usage text that Apple requires.
- `firestore.rules`: owner-only listing writes, photo rules, seller access to
  their inquiries/requests, no requests/inquiries for Sold/Rented listings.
  Deployed with `firebase deploy --only firestore:rules`.

### Bugs found by the new tests and fixed
- Purpose/Type/City dropdowns overflowed on phone width (long names like
  "Commercial") → `isExpanded: true`.
- The Add property form used a lazy `ListView`, so fields off-screen were
  not validated, and showing the red banner reset field errors → the form is
  now a `SingleChildScrollView`, and the banner/photo error keep a fixed slot.
- "Add photos" tile overflowed at one-third width → label scales down.

### Results (actually executed)
- `flutter analyze`: no issues.
- `flutter test`: 124/124 passed (102 earlier + 22 new).
- `flutter build web`: built. Role screen checked in the browser at phone
  size; Seller panel screens (dashboard, listings, listing actions, edit,
  requests, accept request, profile) checked in the browser with in-memory
  sample data (a temporary preview build, removed afterwards).
- Firestore rules: compiled and deployed. Live check against the real
  Firebase project with two temporary accounts (seller + buyer): **44/44
  checks passed** (owner-only listing edits, photo size/type, seller-only
  accept/reject, no requests on Sold listings, etc.). The temporary accounts
  and every test document were deleted afterwards.
- Release APK installed on the Samsung (SM-A715F).

## Phase 14 – Buyer ↔ seller chat

Buyers and sellers can now talk about a deal inside the app.

### How it works
- One conversation per buyer and listing, stored in Firestore at
  `chats/{propertyId}_{buyerId}`, with its messages in a `messages`
  sub-collection. Firestore's live updates (`snapshots()`) deliver new
  messages instantly – no extra package was needed.
- **Buyer:** new **Messages** tab (Home, Search, Messages, Favorites,
  Profile); a chat button on the details page of listings published by a
  seller account. Starter listings have no seller, so no chat button.
- **Seller:** new **Messages** tab (6 tabs now); **Message {buyer}** button
  on inquiry and purchase-request details.
- Unread: each conversation remembers when the buyer / seller last read
  it; unread chats get a green dot, a "1 new" chip and a red badge on the
  Messages tab. Opening the chat clears it.
- Safety note in every chat: PropMap does not handle payments.

### New files
- `lib/models/chat_model.dart` (ChatThread, ChatMessage)
- `lib/services/chat_service.dart`
- `lib/screens/chat/messages_screen.dart`, `lib/screens/chat/chat_screen.dart`
- `lib/screens/seller/widgets/message_buyer_button.dart`
- `test/chat_test.dart` (9 tests)

### Changes to existing code (and why)
- `AppBottomNavigation`: Messages tab for buyers, optional `badges`, and
  slightly smaller labels when there are 6 tabs (Seller panel).
- `MainTab` / `SellerTabs`: tab numbers after Messages moved up by one
  (code uses the names, not the numbers).
- `Inquiry` / `PurchaseRequest`: `buyerId` (read from the existing `userId`
  field) so the seller can start a chat with that buyer.
- Property details: chat button; the "Contact Owner" label becomes
  "Contact" when the chat button is shown, so it fits on one line.
- Seller inquiry texts no longer say "contact the buyer yourself".
- `firestore.rules`: chat rules – only the two people can read or write;
  a buyer can only start a chat about an available listing; the seller in
  the chat must really own the listing; messages are 1–1000 characters,
  sent in the sender's own name, and cannot be edited or deleted.

### Results (actually executed)
- `flutter analyze`: no issues. `flutter test`: 133/133 passed.
- Checked in the browser at phone size with in-memory sample data
  (temporary preview build, removed afterwards): buyer Messages tab with
  badge, conversation screen, sending, badge clearing, seller 6-tab bar,
  seller Messages and chat, chat button on the property page.
- Firestore rules deployed; live check with temporary accounts: **68/68
  checks passed** (24 of them for chat). Temporary accounts and documents
  were deleted afterwards.

## Phase 15 – Property map (OpenStreetMap)

The Home and Search screens now have a map card (as in the Figma mockups);
tapping it opens a full map of the matching listings.

### Map provider
Google Maps needs a Google Cloud **billing account** and an API key, and
this project has no billing. With your agreement the map uses
**OpenStreetMap** through the `flutter_map` package instead: free, no key,
same pins / zoom / drag. The required "© OpenStreetMap contributors" credit
is shown on every map.

### How it works
- **Home:** card under the search bar shows all listings of the chosen
  Buy / Rent. Tap → full map with those filters.
- **Search:** card under the search field shows the current results and the
  chosen city. Tap → full map with all the applied Search filters.
- **Property map screen:** city chips and Buy/Rent on top, +/- zoom, the
  camera fits all pins, tap a pin → photo, price, title, area and
  **View details** (opens the normal details page). Empty state when nothing
  matches.
- **Pin positions:** listings store a city and an area name, not GPS
  coordinates, so `PropertyLocations` looks up known area centres (e.g. DHA
  Phase 6 Lahore, F-7 Islamabad) or the city centre, plus a small fixed
  offset so pins in the same area do not overlap. Pins are therefore
  approximate; the map says so.

### New packages
- `flutter_map` – draws the map. `latlong2` – latitude/longitude values.

### New files
- `lib/utils/property_locations.dart`
- `lib/widgets/property_map.dart` (map view, pin, map card)
- `lib/screens/map/property_map_screen.dart`
- `test/map_test.dart` (9 tests)

### Changes to existing code (and why)
- `home_screen.dart`, `search_screen.dart`, `search_filter_form.dart`
  (optional `map` slot): add the map card. Nothing removed.
- `AndroidManifest.xml`: INTERNET permission written explicitly (map
  pictures and Firebase).
- `test/test_helpers.dart`: map pictures switched off in tests (no
  internet), and the test phone made taller (2400 → 2800 px) because the
  map card pushes the listings further down.

### Results (actually executed)
- `flutter analyze`: no issues. `flutter test`: **142/142 passed**.
- Checked in the browser at phone size with sample data (temporary preview
  build, removed afterwards): Home and Search map cards with real
  OpenStreetMap pictures, full map with 9 Buy pins across Pakistan, Lahore
  filter (2 pins in DHA), tapping a pin shows the property card.
- Release APK built.

---

## Phase 16 – Exact map pin for seller listings

Sellers can now drop an exact pin when adding or editing a property.

### How it works
- Add / Edit property form: new **Map pin (optional)** under Full address.
  **Drop pin on map** opens a full map with a pin fixed in the middle; the
  seller drags the map (or taps a spot) until the pin is on the property and
  taps **Use this location**. Live coordinates are shown while moving.
- The picker starts at the existing pin, else the typed area (e.g. Gulberg,
  Lahore), else the chosen city, else all of Pakistan. It cannot leave
  Pakistan.
- After choosing: small map preview, "Pin set · lat, lng", **Move pin** and
  **Remove pin**. A warning appears if the pin is more than 60 km from the
  chosen city (it does not block saving).
- The pin is optional. Without it, the buyer map uses the area as before.
- Buyer property map: pinned listings sit on the exact spot; the property
  card says **Exact location** or **Approximate area**.

### Data and rules
- Property documents get optional `latitude` / `longitude` numbers (null =
  no pin; Edit writes null to remove a pin).
- `firestore.rules`: a pin must be both numbers inside Pakistan
  (lat 23.5–37.5, lng 60.5–77.5), or none.

### New files
- `lib/screens/seller/location_picker_screen.dart`
- `lib/screens/seller/widgets/pin_location_field.dart`
- `test/pin_location_test.dart` (7 tests)

### Changes to existing code (and why)
- `Property`, `ListingDraft`: optional latitude / longitude.
- `PropertyLocations`: uses the exact pin when there is one; new
  `areaCenter()` and Pakistan bounds.
- `property_map.dart`: the OpenStreetMap credit widget is now public
  (`MapAttribution`) so the picker can use it.
- `listing_form_screen.dart`: the pin field. `property_map_screen.dart`:
  Exact / Approximate label and updated hint text.

### Results (actually executed)
- `flutter analyze`: no issues. `flutter test`: **149/149 passed**.
- Rules deployed; live check with temporary accounts: **77/77 passed**
  (9 new pin checks: no pin, valid pin, outside Pakistan, only latitude,
  text instead of numbers, buyer moving a seller's pin, set / remove).
  Temporary accounts and 12 documents deleted afterwards.
- Browser check at phone size (temporary preview, removed): pin field,
  picker with OpenStreetMap, dragging updates coordinates, confirmed pin
  preview, Remove pin, picker starting at the typed area (Gulberg).
- Release APK built, installed and opened on the Samsung (SM-A715F).
- **Build problem found and fixed:** the first Phase 15/16 APKs did not
  contain the map – Flutter's Android build cache
  (`.dart_tool/flutter_build/<id>`) had not been rebuilt since 21 Dec and
  was reused, although `flutter build apk` said "Built". That cache folder
  was deleted and the APK rebuilt (57.1 MB); the map text was confirmed
  inside the APK and the map was checked on the phone (Home card, full
  map). Tip: if a change does not show up on the phone, run
  `flutter clean` and build again.

---

## Remaining limitations and future improvements
- Starter listings have no exact pin (they show their area).
- No push notifications for new chat messages: the badge updates while the
  app is open.
- Inquiries and Buy/Rent requests on the **starter** listings have no real
  owner, so nobody answers them; listings published by sellers do get answers.
- The Buyer/Seller choice is saved per phone, not per account.
- Facebook sign-in: needs a Facebook developer app (App ID + secret) entered in
  the Firebase console.
- No push notifications yet; the setting is saved for a future version.
- Only 12 distinct photos for 12 listings (see IMAGE_CREDITS.md).
- Inter font is downloaded on first launch (needs internet once).
- Future ideas: exact map locations, photos in Firebase Storage (needs the Blaze plan),
  push notifications to sellers (Firebase Cloud Messaging).
