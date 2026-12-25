# Baywise

A free UK app that answers one question: **where can I park near here, and what will it cost me?**
iPhone, iOS 26 and later. This folder holds the app only. The parking data is made by a separate project, `uk-parking` (Python). The app just downloads its files.

The owner is an experienced iOS developer. Keep explanations short and direct.

## Rules that never bend

1. **UK-wide.** The app works from the user's location or a search result, anywhere in the UK. No city is special. Never put a town name, coordinate or council in app code. Peterborough is only where we test.
2. **Never guess.** Unknown price, hours or limit is shown as not known. AI never supplies a price or a rule.
3. **"Probably free" is not "free".** It means no council rule was found. Always tell people to check the sign.
4. **No hardcoded text.** See Text.
5. **No hardcoded styling.** See Theme.
6. **No secrets in the repo.** Keys live in GitHub Secrets. Never print them.
7. **Location stays on the phone**, apart from what Apple's map and search need. A shared sign sends only the spot the user confirms.
8. **Ask before** adding a dependency, a paid service, or anything outside version 1.

## Version 1

**Find**
- Opens at the user's location. Without permission, opens on search and a UK map, and stays fully usable.
- Search any UK place, postcode, street or car park, with suggestions while typing.
- "Search this area" appears after the map is moved.
- Map and list, sorted by distance from the chosen point.
- Choose arrival time and length of stay. Costs and street colours follow it.

**See**
- Car parks, UK-wide (34,770 on 25 Dec 2026).
- Streets as coloured lines: permit, charging, no charge at this time, probably free, private road, not known. Dashed when only part of the street has the rule.
- Where we have no street rules: "Street rules not added here yet". Car parks still show.
- Details: cost of this stay, charging hours, time limit, spaces, height limit, source, date checked.
- Directions in Apple Maps, Google Maps or Waze.

**Keep**
- Bookmarks, stored on the phone.
- Parked car: saves the spot, with a local reminder before time runs out.
- Best pick: a plain calculation of cost and distance, with its reason shown. Places with an unknown price are never the best pick.

**Contribute**
- Sign scan, on the phone: says whether you can park now, or "not sure".
- Sharing a sign or reporting a mistake needs Sign in with Apple or Google. Nothing else does.
- Send the sign's text and place, **never the photo** (Firebase photo storage isn't on the free plan).
- Submissions wait for review. They never change the map directly.
- Anyone who signs in can delete their account in the app.

**Not in version 1:** EV chargers, live spaces, payment, paid tier, Android, CarPlay (next; needs Apple's approval), plain-English search.

## App structure

SwiftUI, MVVM, Swift 6 strict concurrency. No TCA. Version 1 uses no third-party code except the Firebase and Google Sign-In SDKs, and those stay behind protocols.

```
Baywise/
  App/            entry point, dependency setup
  Features/       Map, Search, PlaceDetail, StreetDetail, Saved, ParkedCar, SignScan, Report, Settings
  Domain/         models, price and rule engine. Pure Swift: no SwiftUI, MapKit or Firebase
  Data/           area files, cache, search, location, submissions
  DesignSystem/   Theme, tokens, shared components
  Resources/      Localizable.xcstrings, assets
```

- Views hold no logic. View models are `@Observable @MainActor` and take their dependencies through `init`.
- The price and rule engine gets the date and time zone passed in. Always work out rules in `Europe/London`.
- Thousands of street lines can be on screen. Group them by style into as few map overlays as possible, load by visible area, and hide them when zoomed out. Measure on a real phone before choosing SwiftUI `Map` or `MKMapView`.

## Theme

The look **will be changed later**, so it must be possible by editing one place.

- One `Theme` value, read from the SwiftUI environment. It holds colours, type, spacing, corner radius, icons and motion.
- Name tokens by meaning, not look: `street.permit`, `street.charging`, `street.probablyFree`, `text.secondary`, `action.primary`. Never `blue500`.
- Outside `DesignSystem/`: no `Color(...)`, `.blue`, hex values, `.font(.system(size:))`, or bare numbers for spacing and radius.
- Map lines, pins and app icons use the same tokens.
- Take design discipline from good systems such as Spotify and Airbnb: clear type hierarchy, one spacing scale, one accent colour, roomy cards. Don't copy their colours, fonts or layouts.
- Ship one default theme with light and dark. Add a second test theme in previews, to prove that swapping works.

## UI quality

- The map is the main thing. Controls float above it using the system Liquid Glass. Never put glass on content, cards or list rows, and never glass on glass.
- Prefer system sheets, search, tab and toolbar behaviour to custom copies.
- The first thing in a detail sheet is the answer: "£4.20 for 2 hours" or "Permit holders only".
- Never rely on colour alone. Pair it with a line style, icon or words.
- Dynamic Type to the largest size, VoiceOver labels, 44 pt targets, 4.5:1 contrast, Reduce Motion, Reduce Transparency.
- Design every state: loading, empty, offline, no permission, no street data, error.

## Text

- All user-facing text is in `Localizable.xcstrings`, used through its generated symbols. This includes errors, notifications, accessibility labels and permission prompts (`InfoPlist.xcstrings`).
- Keys say where and what: `placeDetail.price.unknown`. Give each a comment for translators.
- Use plural rules, and `FormatStyle` for money, dates, times and distances. Never build a sentence by joining pieces.
- Rule text arrives as data (`permit`, `paid`), and the app turns it into words. Names from councils are shown as they are.
- British English, plain and short.
- Add a check to CI that fails on text literals in views and on raw colours outside `DesignSystem/`.

## Data the app reads

Static JSON on Firebase Hosting: `https://baywise-a515f.web.app` (live). The address belongs in build configuration. Fetch with `URLSession`, not a Firebase SDK. A bundled sample is for tests only.

1. Get `index.json`: `format`, `made`, `licence`, `grid`, `areas`, `streets`, `sources`.
2. Work out grid squares. `grid` is `{south: 49, west: -9, height: 0.2, width: 0.3}`. Row = floor((lat - south) / height), column = floor((lng - west) / width). The ID is `r{row}c{column}`, for example `r15c27`.
3. `areas` and `streets` map each ID to a hash. Get `areas/{id}-{hash}.json` and `streets/{id}-{hash}.json`. The name changes only when the contents do, so keep files until the hash changes. An ID that isn't listed has no data.
4. Refuse a `format` newer than the app knows, and keep using the saved files.

**`areas` file: `places[]`.** Always present: `id`, `lat`, `lng`, `sure`. Everything else can be missing:

| Field | Meaning |
|---|---|
| `sure` | `false` = probably public. Show it as less certain |
| `fee` | `paid` or `free`. Missing = not known |
| `name`, `operator` | Text |
| `spaces` | Number |
| `maxStay` | Minutes |
| `height` | Metres |
| `hours` | OpenStreetMap opening hours, such as `Mo-Sa 08:00-18:00`. If the app can't read one, show it as not known |
| `price` | See below. Only 16 car parks have one so far, so design for a missing price first |

**`price`:** `periods[]` with `days` (1 = Monday), `from`, `to`, and `bands[]` of `{upToMin, pence}`. `outside: "free"` means no charge outside those times. `source` is a key in `sources`. The cost is the first band that covers the stay. Test stays that cross the end of charging, midnight and clock changes. If the rules don't clearly cover a stay, show the price list and no total.

**`streets` file: `bays[]` and `rules{}`.** A bay has `id`, `name`, `rule` and `shape` (`[lat, lng]` points). `rule` is a key in `rules`, which has `fee`, `label`, optional `price`, and `check` when something needs reading on the sign.

**Not published yet: street lines** (whole streets with their rules). The format isn't agreed, so don't invent one. Ask the owner before starting step 6.

Show the credits in `sources` inside the app. It's a licence condition, and the map data is ODbL.

## Backend

- The `uk-parking` project builds the files and Firebase Hosting serves them. Project ID: `baywise-a515f`, free Spark plan, no card.
- Firestore: submissions only. Signed-in users may create their own and read nothing else. Check field types and sizes in the rules, and test the rules.
- Crashlytics for crashes. Analytics is off. Push comes later.
- Free Hosting transfer is about 360 MB a day. Past the limit, Hosting stops, so the app must keep working from saved files.

## Working here

- Write the test first, for the price and rule engine above all.
- Small steps: one feature, build, tests, run in the simulator, then show the owner.
- The owner pushes to GitHub himself.

## Build order

1. Xcode project, `Theme`, String Catalog, CI checks
2. Area files: download, cache, offline
3. Map at the user's location with real car parks
4. Search and "Search this area"
5. List, details, price engine, directions
6. Street lines
7. Bookmarks, parked car, best pick
8. Sign scan, sign-in, sharing, reports
9. Accessibility and speed pass, TestFlight, App Store
