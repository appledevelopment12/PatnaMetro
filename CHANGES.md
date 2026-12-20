# Update 3 – Explore Patna, 5 languages, new app logo

## What's new
* **App logo**: metro train inside a Blue/Red ring (`Assets.xcassets/AppIcon.appiconset`, light + dark). Same image as `AppLogo` for in-app use.
* **5 languages**: English, हिंदी, मैथिली, भोजपुरी, मगही. Pick on first launch, in Settings, or from the 🌐 button on any header.
  Maithili / Bhojpuri / Magahi: the most visible text is translated (`L.overrides` in `Helper/Localization.swift`); everything else falls back to Hindi.
  ⚠️ First-draft translations — please have a native speaker review them.
* **"Under construction" removed** everywhere → grey **"Coming soon / जल्द"** tag. Routes still mention stations that open soon.
* **New Home**: 2×2 colourful quick actions, Blue/Red line cards, Explore Patna auto-slider, Places to visit, Food & shopping, fares & timings.
* **Tabs**: Home · Plan · Explore · Map · Settings (Stations is now a Home card).
* **Explore Patna**: Places / Food / Shopping / Parking, search, nearest metro + distance for each place; Parking → "Find parking near me" (Apple Maps).
* **Place detail**: photo, about, timings/entry/best time, nearest metro + "Plan metro route to here", map, nearby places, Directions, Share, save ❤.
* **Metro line page**: Blue/Red switch, stats, stations on a rail with Open / Coming soon and "Nearby: Golghar" tags.
* **API**: `AppConfig.baseURL` now points to https://patna-metro-api.vercel.app. Places come from `/api/places` (falls back to the built-in list offline).

## New files
`Controller/Model/PlaceModel.swift`, `Controller/Model/PlacesData.swift`, `Service/PlaceRepository.swift`,
`Controller/View/ExploreComponents.swift`, `ExploreVC.swift`, `PlaceDetailVC.swift`, `LineDetailVC.swift`,
images `place_museum`, `place_food`, `place_shopping`, `place_parking`, `AppLogo`, and the app icon.

## Data to verify before release
Place timings, entry fees (`₹[verify]`) and coordinates are SAMPLES. Edit them in the API's `src/data/places.json`
(and `PlacesData.swift` for the offline copy). Replace pictures in the API's `public/places/` with your own photos (same names).

---

# Update 2 – New UI (from the design) + English / हिंदी

The whole app UI is now built in code, matching the design canvas.
Flow: **animated launch → language picker (first launch only) → 5 tabs** (Home · Plan · Map · Stations · Settings).
`Main.storyboard` is no longer used at launch (you can keep it or delete it).

## New files
| File | What it does |
|---|---|
| `Helper/Localization.swift` | `LanguageManager` (saved choice, instant switch) + all English/Hindi strings (`L.s("key")`) |
| `Helper/Theme.swift` | Colours, fonts, buttons (primary, chip, circle, language toggle), badges, cards |
| `Controller/View/SplashVC.swift` | Animated launch: ring + "M" draw in, text fades up, train slides in. Respects Reduce Motion |
| `Controller/View/LanguageVC.swift` | First-launch language picker |
| `Controller/View/MainTabBarController.swift` | 5 tabs |
| `Controller/View/BannerCarouselView.swift` | Auto-sliding picture banners (3.5 s), loops, pauses on drag, supports remote photo URLs with cache |
| `Controller/View/StationPickerVC.swift` | Searchable station picker (English/Hindi/aliases) |
| `Controller/View/RouteResultVC.swift` | Route result: option tabs, stats, warning, coloured timeline, show stations, map, share |
| `Controller/View/SettingsVC.swift` | Language switch, alerts, bilingual names, update data, clear recents, about |
| `Assets.xcassets/banner_*.imageset` | 5 banner illustrations: metro launch, Golghar, Buddha Smriti Park, Patna Zoo, Ganga / Gandhi Setu |

## Rewritten
`SceneDelegate.swift` (builds UI in code, rebuilds on language change), `HomeVC.swift`, `PlanYourJournyVC.swift`,
`MetroMapVC.swift` (map built in code, filter chips, bottom card instead of callouts, pick mode),
`StationListVC.swift` (Blue/Red tabs, line rail rows), `Helper/AppHelpers.swift` (router without storyboard),
`Info.plist` + project (no main storyboard), `LaunchScreen.storyboard` (navy, blends into the animation).
`RouteFinder.swift` includes the init fix.

## Using real photos in the banners
* Easiest: in Assets, replace the image inside `banner_launch`, `banner_golghar`, `banner_buddha`, `banner_zoo`, `banner_ganga`
  with your own photo (same name, landscape ~ 2.2 : 1, e.g. 1029 × 474). Text stays readable thanks to the dark fade.
* From backend: set `remoteURL` on a `BannerItem` in `HomeVC.makeBanners()`; it downloads and caches.
* Only use photos you have the rights to (your own, PMRCL press kit with permission, or free-licence images).

## Adding / editing text
All text lives in `Helper/Localization.swift` as `"key": ("English", "हिंदी")`.

---

# Patna Metro – functionality update

Open `Patna Metro.xcworkspace` (not .xcodeproj). The project file is already updated,
so new files are included and removed files are gone. You do NOT need to drag anything in.
No storyboard changes were made: all outlets/actions are the same.

## Files

| Status | File | What it does |
|---|---|---|
| NEW | `Patna Metro/Controller/Model/MetroNetworkData.swift` | Offline copy of both lines (correct order), 25 stations, Hindi names, coordinates, aliases, service hours |
| REWRITTEN | `Patna Metro/Controller/Model/MetroModel.swift` | `MetroLine`, `MetroStation`, `StationStatus`, `StationDTO` (matches `/api/stations`), `Journey`, `JourneyLeg`, `Fare`. Old `MetroRouteResponse` kept |
| NEW | `Patna Metro/Service/APIClient.swift` | async/await networking, base URL config (simulator vs device), typed errors, timeout |
| NEW | `Patna Metro/Service/StationRepository.swift` | One source of truth: server > disk cache > bundled. Search (English/हिंदी/aliases), nearest station |
| NEW | `Patna Metro/Service/RouteFinder.swift` | Offline route planner: up to 3 options, fewest interchanges, "towards" direction, time, distance |
| NEW | `Patna Metro/Service/FareCalculator.swift` | Fare slabs in one place (₹15 / ₹30 official; higher slabs are placeholders) |
| NEW | `Patna Metro/Service/LocationService.swift` | One-shot location for "nearest station" |
| NEW | `Patna Metro/Service/NetworkMonitor.swift` | Connectivity watcher; auto-refresh stations when back online |
| NEW | `Patna Metro/Service/RecentSearchStore.swift` | Recent searches (UserDefaults) |
| NEW | `Patna Metro/Helper/AppHelpers.swift` | Hex colours, alerts, service-hours text, distance text, `AppRouter` navigation |
| REWRITTEN | `Patna Metro/Controller/View/PlanYourJournyVC.swift` | Type-to-search, swap, nearest, route options, legs, warnings, recents, show on map |
| REWRITTEN | `Patna Metro/Controller/View/MetroMapVC.swift` | Data-driven map, dashed under-construction, interchange markers, callouts, route highlight, locate me |
| NEW | `Patna Metro/Controller/View/StationListVC.swift` | All stations by line, search, pull-to-refresh (built in code) |
| UPDATED | `Patna Metro/Controller/View/HomeVC.swift` | Status line, Stations + Nearest buttons in nav bar |
| UPDATED | `Patna Metro/AppDelegate.swift` | Starts network monitor + background station refresh |
| UPDATED | `Patna Metro/Info.plist` | Location permission text, local-network ATS exception |
| UPDATED | `Patna Metro.xcodeproj/project.pbxproj` | New files added, empty files removed |
| DELETED | `ViewController.swift`, `CheckNewModel.swift`, `againnewfile.swift`, `NetWorkManager.swift` | Empty / unused |
| UNCHANGED | `RouteVC.swift` | Not used anywhere; it loads `index.html`, which is not in the project |

## Bugs fixed from the old code

1. Map: Patna Junction appeared twice ("Patna Station" on Blue, "Patna Junction" on Red), so the interchange was two separate pins. Same issue with "ISBT"/"Aakashwani"/"Vikash Bhawan" spellings.
2. Map: reused annotation views never got their new `annotation`, so pins could show the wrong station after scrolling.
3. Planner: station list had only 15 stations (no ISBT, Zero Mile, Bhoothnath, Danapur side…) and names didn't match the API.
4. Planner: `textFieldShouldBeginEditing` returned `false`, so typing to search was impossible.
5. Planner: only route #1 was shown; `detailTextLabel` was nil for the storyboard cell style, so line names never appeared.
6. Planner: errors only went to `print`, so the user saw nothing on failure / no internet.
7. Network call ran on a background thread with no timeout, no status-code check and no offline handling.

## Settings you may want to change

* Server URL: `AppConfig.baseURL` in `APIClient.swift`. Simulator uses `http://localhost:3000`; on a real iPhone put your Mac's Wi-Fi IP.
* Fares: `FareCalculator.slabs`.
* Speed / interchange time: `RouteFinder.Settings`.
* Service hours / frequency: `MetroNetworkData.Service`.
* New station opened? Change `status` in your backend; the app picks it up automatically (no app update needed).

## Backend suggestions (`/api/stations`)

* **CNLU station is missing** from the response (it is on the Red Line between Patna Junction and Mithapur). The app includes it offline.
* Optional fields the app already understands if you add them: `"lat"`, `"lng"`, `"aliases": ["ISBT", ...]`.
