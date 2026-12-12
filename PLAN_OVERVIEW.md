# PLAN.md: Travel & Summit Tracker (working title)

Product and build spec, dated 2026-11-29. Platforms: iOS and Android.

## 0. How to use this file

- This is the source of truth for breaking the project into tasks.
- Labels: **[DECIDED]** was chosen by the owner. **[PROPOSED]** is a recommended default that the owner has not confirmed. **[OPEN]** needs an owner decision. **[VERIFY]** is an outside fact or assumption to check before relying on it.
- Unlabelled requirements are part of the current plan and carry the same weight as [PROPOSED].
- Keep requirement IDs in tasks, commits and tests.
- Do not silently decide an [OPEN] item. Ask the owner, or keep the design easy to change.
- Build in the milestone order in section 12. Each milestone must pass its exit checks.
- Ask the owner before creating accounts, accepting terms, spending money or publishing anything.

## 1. Product

An app where travellers and hikers colour in a world map, log mountains, attach photos, show trip routes and compare with friends. One app, free to download, with a Premium in-app subscription.

Main selling points: city view (local-area map), summits with photos, and route replay.

### Decisions

- [DECIDED] Audience: travellers and hikers.
- [DECIDED] Country logging is free. City logging is Premium.
- [DECIDED] Premium unlocks a city view where countries are split into local areas.
- [DECIDED] All mountain logging is free, including the highest peaks.
- [DECIDED] Photos and profiles are seen by profile viewers only. No public discovery feed.
- [DECIDED] iOS and Android.

The app needs its own name, icon and visual design. Do not copy the Been app or any other competitor. [OPEN] App name.

## 2. Plans and entitlements

All limits are [PROPOSED] unless section 1 says otherwise. Keep them in server-side configuration.

| Feature | Free | Premium |
| --- | --- | --- |
| Country statuses | Unlimited | Unlimited |
| City view and city logging | Preview of one sample country | All supported countries, unlimited |
| Mountain logging and ranking | All | All |
| Summit challenges | Country high points and local lists | All lists and progress maps |
| Photos | 100 total, 5 per place | 3,000 total, 50 per place |
| Friends, comparison, shared photos | Yes | Yes, plus city comparison |
| Manual country routes | 3 saved trips | Unlimited |
| Manual city routes | No | Yes |
| Timeline import | Country suggestions, 1 country-level trip | City stops, detailed paths, unlimited trips |
| 3D terrain and route replay | 1 sample demo | Yes, with video export |
| Stats and share cards | Basic | Detailed, extra themes, year in review |
| Data export, account deletion | Yes | Yes |
| Ads | None at launch | None |

- ENT-01: Enforce entitlements and limits on the server, not only in the app.
- ENT-02: Support purchase, restore, renewal, cancellation and expiry on both stores.
- ENT-03: When Premium ends, delete nothing. Saved cities, areas, trips and photos stay viewable and exportable. Premium or over-limit additions are blocked.
- ENT-04: Show the paywall only when a user tries a Premium action. Include a preview, price, terms, restore and a clear close button.
- ENT-05: Sell only features that already work.
- 3D mountain views: a basic rotating model is free (M2, see §4 M2 spec). Premium extras are decided in M4.
- [PROPOSED] Prices: RM 9.90 monthly, RM 59.90 yearly with a 7-day trial. Set regional prices elsewhere. Do not hard-code prices in the app.
- [OPEN] Lifetime purchase.
- [OPEN] Whether the 1 free Timeline trip counts toward the 3 free saved trips.
- [OPEN] What a free user sees when viewing a Premium friend's city view.
- [OPEN] Whether Premium challenge progress and city comparison stay visible after expiry.

## 3. Countries and city view

- GEO-01: The user taps or searches a country and sets one status: Been, Lived or Wishlist. They can change or clear it.
- GEO-02: Each status has a distinct colour. Unmarked places are neutral. Do not rely on colour alone.
- GEO-03: Optional details: year, number of visits, notes.
- GEO-04: Stats: countries, continents, percentage of the world, shareable map image. Lived counts as visited. Wishlist does not.
- GEO-05: Default total is 193 UN members plus 2 observer states, with a switch to include territories.
- GEO-06: First-run quick pick lets a user fill in their map quickly.
- CITY-01: Premium has a Country / City view switch.
- CITY-02: City view splits each supported country into local areas (districts or municipalities). Each area takes Been, Lived or Wishlist and changes colour.
- CITY-03: Searching a city selects its area and drops a pin. Cities use the same three statuses.
- CITY-04: Show progress per country, such as areas visited out of the total.
- CITY-05: Marking an area or city Been or Lived offers to mark the country. Never change it without confirmation.
- CITY-06: Load area shapes per country, only when needed.
- CITY-07: A large city may cover several areas, and one area may hold several towns. Support manual overrides for important cities.
- CITY-08: Use stable area IDs and version the boundary data, so a data update does not lose user records.
- [PROPOSED] City and area statuses are stored separately. Marking a city offers to mark its area.
- [PROPOSED] Clearing a country keeps its city and area records, after a warning.
- [OPEN] Behaviour when one city covers several areas.

## 4. Mountains

- MTN-01: Searchable list and map, ranked by height, with filters for country, continent, range and height.
- MTN-02: Mark Climbed or Wishlist. A climb has date, route, notes, partners and photos. Allow repeat climbs.
- MTN-03: Show world rank and country rank. World rank means rank within the app's checked list unless that list is complete for that height range. Say so in the app.
- MTN-04: Challenges: country high points, Seven Summits, the fourteen 8,000 m peaks, and local lists such as Malaysia's highest.
- MTN-05: Launch with a checked list of a few thousand notable peaks. Users can request missing peaks and report errors.
- MTN-06: Climbs are labelled self-reported. A GPS-verified badge comes later and must not penalise older climbs.
- MTN-07: A mountain can belong to more than one country. Store heights in metres and record the data source.
- [OPEN] Rule for a separate summit, such as a minimum prominence, with listed exceptions for popular peaks.
- [OPEN] Rank rule for equal heights.
- [OPEN] Which challenge lists are free beyond country high points and local lists.

### M2 spec (settled 2026-12-05, wayfinder/mountains/MAP.md)
- [DECIDED] Data: Wikidata (CC0) only, no OSM. Prominence >= 600 m, plus all country high points (main land), challenge peaks, Malaysian peaks >= 1000 m (hand-checked). Bundled versioned asset, id `peak:<QID>`, never removed. Hand fixes file.
- [DECIDED] Ranks: shared rank on whole metres; tie order prominence, then name; scopes World (default) / Continent / Country; text "#N of M peaks in Jathra", never "world rank"; precomputed per data version.
- [DECIDED] Climbs: summit only; year required, month and day optional; free-text route, partners, notes (2000); Self-reported chip; repeat climbs; first climb clears Wishlist; offer to mark the country Been. Stored on the phone, synced like country marks; in export and deletion. Climb photos share the per-place limit per peak.
- [DECIDED] Challenges in M2 (all free): Country high points, Seven Summits (8 peaks, either version), 14 eight-thousanders, Malaysia's 10 highest. Count, ring, ticked list.
- [DECIDED] Navigation: Mountains pill tab (Peaks | Challenges), then a peak pin layer on the map with a top-left filter dropdown (All, Climbed, Not climbed, Wishlist, None), also on the share card.
- [DECIDED] Mountain page: layout in wayfinder/mountains/proto/page/. Reports: signed-in only, server table, 10 per day.
- [DECIDED] 3D hero: pre-baked Copernicus GLO-30 mesh + Sentinel-2 texture, drag to rotate. Basic model free forever. Test on Kinabalu and Everest first; the owner keeps or drops it before all peaks.

## 5. Photos

- PHO-01: Attach photos to a country, area, city, climb or trip. A mountain page shows the photos from its climbs. A place page shows a gallery with captions, dates and a cover photo.
- PHO-02: Visibility is Private (default), Friends or Public.
- PHO-03: Friends means accepted friends who can view the profile. Public means anyone who can view the profile.
- PHO-04: Strip location and other hidden metadata from uploaded copies. Compress and create thumbnails.
- PHO-05: Enforce visibility on the server, including direct file links.
- PHO-06: Enforce limits from section 2.

## 6. Friends, profiles and comparison

- SOC-01: Add friends by username, QR code or invite link. Both sides must accept.
- SOC-02: Profile visibility is friends only (default) or anyone with the profile link. There is no public search feed of photos or trips.
- SOC-03: Users can also hide their maps and summit lists.
- SOC-04: Comparison shows shared countries, places only one person has, summit count, highest summit and shared wishlist, with You / Them / Both map modes.
- SOC-05: Viewers see only content allowed by both profile visibility and item visibility.
- SOC-06: Friends-only leaderboards.
- SOC-07: Remove, block and report. A block cuts off all access in both directions, including by profile link.
- [PROPOSED] Profile-link viewers must be signed in.
- [PROPOSED] Wishlist ideas can be shared with friends.

### M3 spec (settled 2026-12-12)

- Order: friends + block/report + comparison first; photo sharing, QR, leaderboard after.
- Add by exact username or QR. No invite link (needs a web domain). Both sides accept.
- Profile visibility: friends only. No "anyone with the link" in M3 (replaces SOC-02 option).
- Photo visibility: Private (default) or Friends. No Public.
- A friend sees: country statuses, summits, wishlist, shared photos. Never notes, years, visit counts, climb partners or routes. Owner can hide map, hide summits (wishlist follows summits).
- Comparison map: You / Them / Both, flat map only.
- Friend features need sign-in, a username and network. No friend data in the local DB. Guests see a sign-in prompt.
- Minimum age 13, check box before first use.
- Moderation: developer removes content and suspends users with a script on their PC. No admin app.
- Filter: server-side blocked-word list for usernames and captions. No image scanning.
- Contact: a new support email, shown in app and legal docs.
- Requests: in-app badge, no push.
- UI: new "Friends" tab in the bottom pill, current glass style.

## 7. Trips and routes

- TRIP-01: Manual country route: ordered countries joined by arcs.
- TRIP-02: Manual city route: ordered city stops, dates and transport type (flight, car, train, boat, walk).
- TRIP-03: Every route shows on a flat map.
- TRIP-04: Premium adds 3D terrain, animated replay and video export.
- TRIP-05: Early versions draw arcs or imported GPS points. They do not guess which road was taken.
- TRIP-06: Trips are Private by default. Hide home areas and exact times on shared trips. Never show live location.
- [OPEN] Whether trips use the same three visibility levels as photos.

### Google Timeline import

[VERIFY] No way was found for another app to fetch Timeline automatically. Users export a JSON file from their phone. Export steps and JSON layouts can differ between iPhone, Android and older exports.

- TL-01: Show separate export instructions for iPhone and Android.
- TL-02: Accept the file through the file picker and the share or "open with" menu.
- TL-03: Use a separate parser per format. Show a clear error for unsupported files.
- TL-04: Parse on the phone. Upload only the trips the user saves.
- TL-05: Let the user choose a date range, review and delete stops, and hide sensitive places.
- TL-06: Ask before marking any country, area or city. A flight stopover must not count automatically.
- TL-07: Delete the app's temporary copy of the raw file after import.
- TL-08: Large files must not freeze or crash the app.
- TL-09: Never put location history in logs, analytics or crash reports.
- Test with real exports given with permission. Do not commit personal location files to the repository. Use made-up fixtures.

## 8. Screens

Tabs: Map, Mountains, Trips, Friends, Profile.

| Screen | Contents |
| --- | --- |
| Onboarding | Home country, quick pick, sign in to sync |
| Map | World map or globe, Country / City view switch, filters, search, stats |
| Place page | Status, visit details, notes, cities, gallery |
| Mountains | Ranked list, map, filters, challenges, mountain page |
| Trips | Saved routes, manual trip builder, Timeline import, replay |
| Friends | Requests, profiles, comparison, leaderboard |
| Profile | Stats, share cards, privacy, subscription, export, delete account |

[OPEN] Whether people can use the app as a guest before signing in.

### Visual design (glass redesign, settled 2026-12-03)
Full record: `wayfinder/glass-redesign/MAP.md`; tokens and components: `wayfinder/glass-redesign/SPEC.md`.
- Dark only. Near-black background, dark liquid glass (own fragment shader: edge refraction, subtle colour fringe, rim, dark tint; frosted fallback). No light theme.
- Font Outfit (OFL) 200-500. Large thin numerals with a dimmed tail. Phosphor Light icons (bundled TTF).
- Navigation: a floating glass pill at the bottom (Map, Stats, Settings) with a jiggly sliding highlight. Map controls: round glass buttons on the right (search, map choice, locate, zoom).
- Three map looks, chosen with a map button and remembered: simple flat (MapLibre), globe (Mapbox), green (MapLibre, NASA Blue Marble + baked hillshade, "Moss", bundled z0-6).
- Status fills: Been solid blue tint; Lived green tint + hatch; Wishlist orange tint + dots; patterns shrink when zooming out and become a solid tint at low zoom.
- Concentric corner radii. Staggered glass box entry. Cancel first in dialogs.
- Later: trip position marker (M5) with a dashed ring; dashed disputed borders (POST_MVP).

## 9. Technology

All stack choices are [PROPOSED].

| Part | Choice |
| --- | --- |
| App | Flutter, one codebase |
| Maps and 3D | Mapbox Maps SDK |
| Backend | Supabase: Postgres, sign-in, file storage |
| Sign-in | Apple, Google, email |
| Subscriptions | Store in-app purchases through RevenueCat |
| Offline | Local database with sync |
| Monitoring | Crash reports and basic analytics, with no location history |
| iOS cloud builds | Codemagic |

- NFR-01: Logging works offline and syncs later, without duplicates or silent data loss.
- NFR-02: Database row-level and storage access rules protect user data. Test them with owner, friend, link viewer, stranger, blocked and signed-out users.
- NFR-03: Never commit secrets. Keep privileged keys off the app.
- NFR-04: English first. Keep text ready for Bahasa Melayu.
- NFR-05: Map status must be readable by colour-blind users.
- NFR-06: Keep map and backend usage within budget. Compress images and cache sensibly.
- [VERIFY] Current SDK support, including globe, terrain, replay and video export, before locking the stack. Prototype these first.
- [VERIFY] Whether each phone's photo picker keeps location data, before building photo-based visit suggestions.

## 10. Data

### Sources

| Data | Source | Check |
| --- | --- | --- |
| Country borders | Natural Earth | [VERIFY] licence and disputed borders |
| City view areas | geoBoundaries ADM2 | [VERIFY] CC BY 4.0 credit, each country's licence notes, coverage, area sizes, gaps, age |
| Cities | GeoNames | [VERIFY] CC BY credit |
| Mountains | OpenStreetMap, GeoNames, checked against Wikidata | [VERIFY] licences, OpenStreetMap share-alike duties, data errors |

- Do not use GADM without permission for commercial use.
- Test Malaysia and nearby countries first.
- Define a fallback for countries with no usable local areas. [OPEN]
- Keep import scripts repeatable and record source, version and licence.
- Show required credits in the app.

### Main records

| Record | Key fields |
| --- | --- |
| User profile | ID, username, home country, profile visibility, map and summit visibility |
| Country, AdminArea, City | Stable ID, names, parent country, geometry or coordinates, source, version |
| PlaceStatus | User, place type, place ID, one status, visit details; unique per user and place |
| Mountain | Names, height, prominence, coordinates, countries, range, source |
| MountainWishlist | User, mountain |
| Climb | User, mountain, date, route, notes, partners, verification |
| Challenge | Name, free or Premium, mountain list |
| Trip, TripStop | Owner, title, ordered stops, path, dates, transport, visibility |
| Photo | Owner, linked item, caption, date, visibility, moderation state, storage keys |
| Friendship, Block, Report | Users, state, reason, timestamps |
| Entitlement | User, plan, expiry, source |

## 11. Privacy, safety and release rules

- SAFE-01: Everything with photos or location starts private.
- SAFE-02: User content needs filtering, reporting, blocking, published contact details, and a moderator tool to remove content and suspend users. These must work before any sharing goes live.
- SAFE-03: Users can start account deletion inside the app. Delete their data, including photos and trips, subject to legal retention duties. Tell them that deletion does not by itself cancel a store subscription.
- SAFE-04: Users can export their data for free.
- SAFE-05: Publish a privacy policy and terms. Set a minimum age. [OPEN] the age.
- [VERIFY] Current Apple and Google policies, including sign-in, subscription, user content, location and photo permission rules.
- [VERIFY] Malaysia's PDPA and laws in other launch markets, with qualified advice.
- [VERIFY] New personal Google Play accounts were found to need 12 testers opted in for 14 straight days before applying for public release.

## 12. Milestones

Time estimates assume one developer at 15–20 hours a week with AI coding help. They are rough.

| Milestone | Scope | Estimate | Exit checks |
| --- | --- | --- | --- |
| M0 Prototype | Designs, map colouring, area shapes, 3D route, real Timeline files | 2–3 weeks | Both platforms import and show a trip; Malaysia areas display and colour correctly |
| M1 Core | Accounts, GEO, private photos, offline sync, export, deletion | 6–8 weeks | Testers log countries without help or data loss; export and deletion work |
| M2 Mountains | MTN-01 to MTN-05, MTN-07, self-reported label, first challenges | 4–5 weeks | Local peaks are checked; ranks and climbs are correct |
| M3 Friends | SOC, photo sharing, SAFE-02 | 4–6 weeks | Access tests pass for every viewer type; report and block work |
| M4 Premium launch | CITY, ENT, manual routes, city comparison, store testing | 6–9 weeks | Purchase, restore and expiry work on both stores; unsupported areas are clear to users |
| M5 Timeline and 3D | TL, TRIP-04 | 6–8 weeks | Large files import reliably; replay and video export work |

- Total: about 28–39 weeks. First public release after M4: about 22–31 weeks.
- A closed beta can start after M1.
- Privacy, access rules and tests are built into each milestone, not added at the end.
- Do not advertise M5 features in the paywall until they ship.
- M5 start, first step: decision spike D-xxx "MapLibre-only globe + 3D (terrain, buildings) with free OpenFreeMap tiles instead of Mapbox". Check: MapLibre Native Android globe and terrain support in our Flutter plugin, free DEM source, OSM/OpenFreeMap attribution and ODbL, tile service limits. If yes, drop Mapbox (D17/D18 MAU cap) and rebuild the globe and 3D route on MapLibre.
- M0 area testing may add work to the estimates. The 3D and Timeline prototype in M0 is not the finished feature.

### Later, not in M0–M5

GPS climb verification, in-app GPS trip recording, photo-based visit suggestions, 3D mountain views, continent and summit badges, offline maps, home screen widgets, printable posters, and the Bahasa Melayu translation.

Year in review is listed as Premium in section 2. [OPEN] Which milestone delivers it; keep it out of the paywall until then. The same applies to any other listed Premium extra that has not shipped.

## 13. Budget constraints

- The owner wants a lean budget: about RM 1,190 in required first-year services, excluding Claude Code, test phones, design, legal work, marketing and tax.
- This assumes free service plans while building and about 6 months of a paid backend. [VERIFY] all current prices.
- Prefer free tiers during development. Flag any new paid service before adding it.

## 14. What the planning agent should produce

1. A list of conflicts, gaps and [OPEN] questions, marking which ones block M0 or M1.
2. An architecture outline and database schema, including access rules.
3. Epics and small tasks per milestone, each with requirement IDs, dependencies and testable acceptance criteria.
4. A test plan covering access control, offline sync, subscriptions, deletion, boundary data updates and Timeline parsers.
5. A detailed M0 backlog first, with later milestones at a higher level.

Plan first. Wait for the owner's approval before writing app code.
