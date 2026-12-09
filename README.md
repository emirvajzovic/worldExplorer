# World Explorer

This is my solution to the World Explorer task: an iOS app that lists the world's countries from the REST Countries API, with live search, a detail screen with tappable neighbors, favorites, and saved data for when you're offline.

It's Swift 6 and SwiftUI, targets iOS 17, and uses Apple frameworks only. I built it with Xcode 27.1.

## Running it

Open `worldExplorer.xcodeproj`, pick the **worldExplorer** scheme and a simulator, and run. That's all it needs to build and launch.

### API key

The app uses the current version of the REST Countries API, and that one needs a key on every request. Without a key the app runs on the API's public demo key, which answers every request with a single sample country. To see the real list:

1. Create a free key at https://restcountries.com/sign-up.
2. Copy `.env.example` to `.env` in the repository root.
3. Set `REST_COUNTRIES_API_KEY` in it to your key, and build again.

`.env` is git-ignored, and the build reads it through `Config/Project.xcconfig`.

## What I completed

All three groups of acceptance criteria are done.

**Country list**

- All countries in a scrollable list. The API returns 100 per page, so I fetch page by page and show each page as it arrives.
- Each row has the flag (as an emoji), the common name and the region.
- Loading, empty and error states, with a retry button. There's also pull to refresh, and if a refresh fails the list stays where it is and a banner says why.

**Search and details**

- Live search as you type. The list you already have is filtered immediately, and after a 400 ms pause the text goes to the API. Whatever the API finds is added to the results.
- The detail screen shows the flag, common and official name, population, capitals, region, subregion, currencies, languages and bordering countries.
- Bordering countries show their name and flag. Tapping one opens its detail, and you can keep going from there (Germany → France → Germany works).

**Favorites and offline**

- The star on the detail screen marks and unmarks a favorite, and the list has a Favorites filter.
- Countries are saved with SwiftData and favorites in a small file. If you launch offline, the saved list is there right away under an offline banner.
- When the connection comes back, the list refreshes on its own, and so does a detail screen you have open.

## Time spent

I went over the suggested 3–4 hours, and that was deliberate. In that time I could have handed you a list and a detail screen in a single target, and it would have told you that I can call an API and draw the result. I wanted to show how I build an app that's expected to grow and to be worked on by more than one person.

That's why a two-screen app has its own feature module with layers the compiler enforces, a design system instead of styling written per screen, strings that are ready for translation, a real database behind the offline mode, and about 650 tests. It's more than this app needs today. It's what I'd want in place before the second feature or the second developer arrives.

I'd put what you see at about 7 hours of work: 1½ of planning (reading the spec and checking the API), 40 minutes each on project setup and the design system, and a fraction above 4 hours on the features and their data layer.

I worked with an AI coding agent (Claude Code) throughout, and I reviewed and committed every unit myself. `CLAUDE.md` and `.claude/` are the rules I held it to.

## How it's built

```
worldExplorer/             the app target: just the entry point and the asset catalog
Modules/AppComposition/    the app's wiring: configuration, registration, root coordinator
Modules/CountriesModule/   the feature, one package target per layer

   CountriesUI ──► CountriesDomain ◄── CountriesData
                        ▲                   ▲
                        └─── CountriesDI ───┘

Packages/                  Cache · Coordinator · Database · DI · Logger · MVVM · Networking · RemoteImage · StyleGuide
```

The feature is one Swift package with a target per layer. UI and Data both depend on Domain and never on each other, and the package manifests enforce that, so a view can't reach the network even by accident.

`Packages/` holds everything that isn't about countries: networking, caching, the database, dependency injection, the MVVM and coordinator contracts, remote images and the design system. Most of it wasn't written specifically for this task. Since there was an option to hand in a project of my own instead of receiving the task, I took the liberty of reusing my own local packages: Cache, Coordinator, DI, Logger, MVVM, Networking and RemoteImage are modules I had already built, and they're a standard practice in my work. Database and StyleGuide are the two I wrote for this app.

On screen it's MVVM with a one-way flow. The view sends events to the view model and draws a state, and that state holds only what's ready to show: strings, flags, design tokens. Navigation belongs to a coordinator, so a screen never creates another screen.

These are the choices I'd most like to explain, with what each one cost.

**Layers as package targets instead of folders.** The compiler keeps the boundaries for me. It's heavy for a single feature, though: four targets, their manifests, and a registration line for every type.

**One use case per action.** Which source to ask, in what order, and what a failure turns into are all decided there, so view models only map data to the screen. The price is that a few use cases are thin pass-throughs.

**`@Injected` properties instead of initializer injection.** There's no wiring code, and a test can replace any dependency by registering it. But a missing registration fails at run time instead of compile time, and you can't see a type's dependencies from its initializer.

**Search filters first, then asks the server.** I didn't like the list disappearing behind a spinner on every keystroke, so the list on hand is filtered at once and the API's answer is added when it arrives. It's still a live API search, since every text is sent. The downside is that once the full list is loaded, the server rarely adds a row the filter didn't already find.

**Three places hold the list.** SwiftData for offline, a memory cache that's valid for 10 minutes so moving between screens doesn't fetch again, and the network. The cost is a rule for which of them is current. It lives in the repository, in one place.

**Offline is learned from a failed request.** A reachability check up front can be wrong in both directions, so the connectivity monitor only drives the banner and the reload when the connection returns.

**Emoji flags in rows, a real image on the detail screen.** About 250 rows cost no image requests and look the same offline. The rows just don't show the real flag artwork.

**Everything on screen comes from the design system and the String Catalog.** Feature code has no colors, fonts, spacing numbers or symbol names of its own, and every string, VoiceOver labels included, is a catalog entry. It's English only for now, but ready for more.

## Tests

There are about 650 Swift Testing tests: some 320 in the feature module (domain, data, view models), 171 in the design system, and the rest in the other packages. The feature's tests never touch the network. View models run the real use cases over stub repositories, and repositories run over a scripted network, an in-memory database and a real cache.

The unit tests live in the packages and run without the app:

```bash
SIM='platform=iOS Simulator,name=iPhone 16'   # any installed iOS 17+ simulator
(cd Modules/CountriesModule && xcodebuild test -scheme CountriesModule-Package -destination "$SIM")
(cd Modules/AppComposition && xcodebuild test -scheme AppComposition -destination "$SIM")
(cd Packages/StyleGuide && xcodebuild test -scheme StyleGuide -destination "$SIM")
```

## What's missing

- Without a key you get demo data, and nothing on screen tells you it's demo data.
- I haven't written UI tests. `worldExplorerUITests` is still Xcode's template, and I checked the views through their previews. I also haven't run an accessibility audit or done a full VoiceOver pass.
- Saved countries never expire. They're kept until a newer fetch replaces them, which is what the task asks for, but the API's terms allow caching for three days and its free plan allows 1,000 requests a month. The app enforces neither.
- The key ends up inside the built app. That's fine for a free key and wouldn't be for a real one.
- The server is searched by common name only.
- You can only mark a favorite from the detail screen. A row shows the mark but has no control.
- If the list can't be written to the database, it isn't saved and nothing says so.
- The loading indicators are the system's, it's portrait only, and the app still has the template's name and icon.
- I didn't run it on iOS 17. The deployment target is 17.0, but I had no 17.x simulator installed.

## What I'd do next

1. UI tests on fixtures for the browsing flow, with an accessibility audit and a run at the largest text size.
2. A notice in demo mode, and expiry of saved data after the three days the API's terms allow.
3. A favorite control on the rows, and flag images in rows with the emoji as the fallback.
4. A proper loading indicator in place of the system's.
5. Analytics and logging that leave the device. Today the logs are debug lines in the console. Every screen event is already logged by its name without its payload, and the logger sends each line to a list of providers, so I'd start with a provider for analytics and one for crash and error reports.
6. Increase Contrast colors, more languages, an iPhone Duo and iPad layout, and the app's name and icon.