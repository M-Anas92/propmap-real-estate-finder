# PropMap – Real Estate Finder

A Flutter app (Android, iOS and Web) for finding homes, apartments and plots to
**buy or rent** across Pakistan. Semester project for **Mobile Application
Development, UET Taxila**.

The UI follows the PropMap Figma design (Assignment 01). Screens exported from
Figma are in [`design/figma/`](design/figma/) for side-by-side comparison.

**Backend:** Firebase project `propmap-real-estate`.
Accounts use **Firebase Authentication** (email + password). Listings, profiles,
favorites and enquiries are stored in **Cloud Firestore**. Starter listings are
sample data uploaded by the project owner; **sellers can publish their own
listings** from the Seller panel.

## Features

| Area | What works |
|---|---|
| Splash & Onboarding | Animated splash, 3 onboarding pages (Skip / Back / Next / Get Started), shown while signed out |
| Account role | "How will you use PropMap?" – choose **Buyer** or **Seller** before Login / Sign Up. The choice is saved on the phone; after sign-in a buyer opens the normal app and a seller opens the Seller panel |
| Authentication | Sign Up, Login and Forgot Password (real reset e-mail) with Firebase Auth; validated forms; stays signed in |
| Home | Greeting, search, **map card**, Buy/Rent toggle, Houses/Apartments/Plots, Featured carousel (from Firestore) |
| Search | Text search, **map card of the current results**, city chips, Buy/Rent, property type (incl. Commercial), min/max PKR price, result count, empty state |
| **Property map** | Tap the map card on Home or Search to open a full **OpenStreetMap** map with a green pin for every matching listing. Change city (All cities, Islamabad, Lahore, …) and Buy/Rent on the map; zoom with fingers or +/-; tap a pin to see the photo, price and location, then **View details**. Listings whose seller dropped a pin show the **exact spot** ("Exact location"); others show their area ("Approximate area"). Needs internet for the map pictures; no API key or billing |
| Advanced filters | Bedrooms (Any/1+…4+), bathrooms (Any/1+…3+), min/max area (sq ft, shown in Marla), sort (newest, lowest/highest price, largest area), active-filter chips, Clear All |
| Property Details | Swipeable photo gallery with counter; full-screen viewer with pinch / double-tap zoom; price, specs, features, owner; favorite and compare buttons |
| Contact Owner | Inquiry form (name, email, phone, message) with validation; saved to Firestore with status "Submitted"; listed in **Profile → My Inquiries** |
| Buy / Rent request | **Buy** / **Rent** button on every card and on the details page: offer price, payment plan, visit date, note; saved with status "Pending" in **Profile → My Requests**, can be cancelled. **No payment is taken** — it is a request only |
| Compare | Up to 3 properties side by side (price, city, type, beds, baths, area, amenities); best value highlighted; remove / Clear All |
| Recently Viewed | Last 10 opened properties (newest first, no duplicates) on Home and in its own screen; saved on the phone |
| Dark mode | Switch in Profile; whole app uses one light and one dark theme; choice saved on the phone |
| Favorites | Add/remove from any screen, swipe to remove with Undo; saved to the user's account |
| Profile | Name, email, phone and notification setting saved to the account; Edit Profile; About; Logout |
| Navigation | Rounded floating bottom navigation (Home, Search, Messages, Favorites, Profile) with an unread badge on Messages |
| **Buyer ↔ seller chat** | Live chat about one listing. Buyers tap the chat button on a seller's listing; sellers tap **Message buyer** on an inquiry or purchase request. Both panels have a **Messages** tab with the conversation list, unread dots and a red badge. Messages update instantly (Firestore live updates). Starter listings have no seller account, so they have no chat button. PropMap never takes payments in chat |
| **Seller panel** | Own 6-tab floating navigation: **Overview** (welcome card, seller ID, listing counts, quick actions, recent requests), **Listings** (My properties with All / Active / Under Offer / Sold / Rented filters), **Inquiries**, **Requests**, **Messages**, **Profile** |
| Publish a listing | Add / Edit property form (title, description, Buy/Rent, type, city, area, address, **optional exact map pin**, price, size, rooms, amenities) with validation and photos from the gallery (first photo = cover). Published listings appear in buyer Home and Search immediately |
| Manage availability | Listing actions: view, edit, Mark as Sold / Rented / Active, delete – each with a confirmation sheet. Sold/Rented listings stay visible to buyers, but their Buy/Rent and Contact Owner buttons are disabled; pending offers become "Unavailable" |
| Offers and inquiries | The seller sees Buy/Rent requests and Contact Owner messages for their own listings; can **Accept** / **Reject** a pending offer and mark an inquiry **Reviewed** / **Responded**. Buyers see the answer in My Requests / My Inquiries. Accepting is not a sale and no message or e-mail is sent |
| Seller profile | Profile photo from the gallery, name and phone, Settings (Light/Dark), Logout (back to the role screen) |

There is no demo account: create an account with **Sign Up**.

**Continue with Google** works (Firebase Google provider is on). On the web it
opens a Google pop-up; on Android/iOS it opens a Google sign-in browser page.
**Continue with Facebook** calls Firebase too, but the Facebook provider is not
turned on yet, so it shows "This sign-in method is not turned on for PropMap yet."

## Run it

Requirements: Flutter 3.35+, internet, and an Android phone/emulator, Chrome
(Web) or a Mac with Xcode (iOS).

```bash
flutter pub get
flutter run                 # Android phone or emulator
flutter run -d chrome       # Web
```

iOS must be built on a Mac: `cd ios && pod install`, then `flutter run`.

Run the checks:

```bash
flutter analyze
flutter test
```

Build an installable APK: `flutter build apk --debug` →
`build/app/outputs/flutter-apk/app-debug.apk`.

## Firebase setup (already done for this project)

| Item | Where |
|---|---|
| Android, iOS, Web apps registered | Firebase console → Project settings |
| Config files | `lib/firebase_options.dart`, `android/app/google-services.json`, `ios/Runner/GoogleService-Info.plist` |
| Authentication: Email/Password on | `firebase.json` → `auth` (deployed with `firebase deploy --only auth`) |
| Firestore database (asia-south1) + security rules | `firestore.rules` (deployed with `firebase deploy --only firestore`) |
| Starter listings | `dart run tool/export_properties.dart` then `node tool/seed_firestore.js` |

Firestore layout:

```
properties/{id}                  listings: everyone signed in can read; a seller
                                 creates listings with ownerId = their uid and
                                 only the owner can edit / delete them
photos/{id}                      seller photos (small JPEG bytes, max 750 KB)
users/{uid}                      fullName, email, phone, notificationsEnabled
users/{uid}/favorites/{id}       one document per saved property
enquiries/{autoId}               Contact Owner messages (+ sellerId); the
                                 seller may set Reviewed / Responded
purchaseRequests/{autoId}        Buy / Rent offers (+ sellerId); buyer may
                                 cancel, seller may accept / reject
chats/{propertyId}_{buyerId}     one conversation per buyer and listing;
                                 only the buyer and the seller can read it
chats/{id}/messages/{autoId}     messages (max 1000 characters); cannot be
                                 edited or deleted
```

The API keys inside the config files are normal Firebase client identifiers,
not secrets. Access is protected by the security rules in `firestore.rules`.

## Project structure

```
lib/
├── main.dart              # starts Firebase, creates services, runs the app
├── app.dart               # providers, theme, routes
├── firebase_options.dart  # generated by `flutterfire configure`
├── data/                  # starter listings (seed + tests), cities, image paths
├── models/                # Property, UserProfile, SearchFilters
├── routes/                # named routes + openPropertyDetails()
├── screens/               # one folder per screen (+ its private widgets)
├── services/              # state (Provider ChangeNotifiers)
│   └── backend/           # Firebase Auth + Firestore code behind 2 interfaces
├── theme/                 # colours, sizes, Material theme
├── utils/                 # validators, PKR price formatter
└── widgets/               # reusable widgets (PropertyCard, CustomButton…)
test/                      # unit, widget and user-journey tests (in-memory fakes)
tool/                      # scripts that upload the starter listings
```

## Packages

| Package | Why |
|---|---|
| [`firebase_core`](https://pub.dev/packages/firebase_core) | Connects the app to the Firebase project |
| [`firebase_auth`](https://pub.dev/packages/firebase_auth) | Real accounts: sign up, sign in, password reset, Google/Facebook |
| [`cloud_firestore`](https://pub.dev/packages/cloud_firestore) | Online database for listings, profiles, favorites, enquiries |
| [`provider`](https://pub.dev/packages/provider) | Simple state management: data updates on every screen |
| [`shared_preferences`](https://pub.dev/packages/shared_preferences) | Remembers on the device the theme, Recently Viewed and the Buyer/Seller choice |
| [`flutter_map`](https://pub.dev/packages/flutter_map) | Draws the OpenStreetMap map (map pictures, pins, zoom and drag). Free, no API key |
| [`latlong2`](https://pub.dev/packages/latlong2) | Latitude / longitude values used by `flutter_map` for pin positions |
| [`image_picker`](https://pub.dev/packages/image_picker) | Lets sellers choose listing photos and a profile photo from the phone's gallery (resized to max 1024 px before saving) |
| [`google_fonts`](https://pub.dev/packages/google_fonts) | Inter font from the Figma design (downloaded once, then cached) |

## Design system

Primary `#166534` · Secondary `#DCFCE7` · Background `#F8FAFC` ·
Text `#1E293B` · White `#FFFFFF` · Font: Inter · Rounded cards (20 px) and
inputs/buttons (16 px).

## Animations

All animations use Flutter's built-in tools (no extra packages) and are
turned off automatically when the phone's "Remove animations" setting is on.
Shared timings live in `lib/theme/app_motion.dart`; reusable widgets in
`lib/widgets/animations.dart`.

| Where | Animation |
|-------|-----------|
| Every screen change | New page fades in and slides from the right; the old page shrinks slightly (iOS keeps its native swipe-back slide) |
| Property card → Details | The card photo flies into the details gallery (Hero) |
| Home, Profile, Details, Sign in/up | Content slides up and fades in, one part after another |
| Featured carousel | Cards glide in from the right |
| Search results / Favorites | Cards appear one after another; new results animate when filters change |
| Bottom navigation tabs | Short fade-and-rise when switching tabs |
| Cards and main buttons | Shrink slightly while pressed, spring back on release |
| Favorite heart | Pops with a small bounce |
| Loading → content | Cross-fade instead of an instant switch |
| Onboarding | Illustration zooms in, title and text follow |

## Limitations / future work

- Listings without a seller pin (including all starter listings) use their area centre (with a small offset), not the exact address.
- The map uses OpenStreetMap instead of Google Maps, because Google Maps needs a Google Cloud billing account and API key.
- Inquiries and Buy/Rent requests are saved in Firestore, but listing owners
  are fictional, so nobody replies and request status stays "Pending" until
  the user cancels it. A real version would notify owners.
- Buy/Rent is a request form only; there is no payment (by design).
- No push notifications yet (the setting is saved for later use).
- Facebook sign-in needs a Facebook developer app (App ID + secret) before it
  can be switched on in Firebase.
- 12 distinct photos are shared across 12 listings (Figma photos + CC0 photos, see [IMAGE_CREDITS.md](IMAGE_CREDITS.md)).

See [DEVELOPMENT_SUMMARY.md](DEVELOPMENT_SUMMARY.md) for the phase-by-phase log,
commands and test results.
