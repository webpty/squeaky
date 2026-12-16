# Squeaky

An iPhone app for David and his family. It reads an SD card through a USB-C
reader, matches the photos to GPS tracks, writes the location into copies,
adds them to the phone's Photos library and sends them through the server
(bufr.cc), which the NAS fetches from. Shared with family members now and
meant for others later, never sold.

This file holds Squeaky's facts and the exceptions David gave for it. The
shared rules are in `~/.claude/CLAUDE.md`.

## Exceptions David gave

- iPhone only: the Mac app is dropped (0.34.13, 25 November 2026: "let's drop
  the mac app entirely"; the photos reach the computer through Photos or the
  server). Nothing is built for the Mac again unless he asks.
- Not his usual React, HeroUI Pro and Cloudflare stack: SwiftUI, because the
  job needs SD cards and the Photos library.
- Squeaky's job ends with the send and its first check on arrival (5 November
  2026: "we're not building a continued integrity tool"). Decisions about
  photos already sent rest on Squeaky's own record of the send, never on
  what the NAS holds now: the NAS has RAID and a nightly remote Hyper Backup,
  and David sorts, deletes and renames there later.
- Mobile data: no switch of Squeaky's own (0.29.38, "it's clearly a settings
  setting"); told that upload apps usually keep their own Wi-Fi-only switch,
  he still chose the iPhone's.
- The accent is HeroUI's default blue, #0485F7 (`Color.heroBlue` and the
  AccentColor asset, 0.31.2).
- Track pictures and maps are wordless (16 October 2026: he wants maps with
  no text).

## Stack and layout

- SwiftUI, from the Swift package's `SqueakyCore` (the domain, builds for the
  phone and the Mac self-test) and `SqueakyUI` (the model, phone only), and
  `Phone/Squeaky.xcodeproj`, scheme `SqueakyPhone`, whose screens are in
  `Phone/Squeaky`. Deployment target iOS 17.
- Third-party code: Garmin's Connect IQ companion kit only
  (`connectiq-companion-app-sdk-ios`, pinned at 1.8.0).
- The version is `appVersion` in `Sources/SqueakyCore/Version.swift`; commit
  subjects start with it.
- Repo: github.com/webpty/squeaky, private.
- Bundle identifier `geotrac.squeaky`, team KMB36MW5KY. The store name is
  "Squeaky Photos" ("Squeaky" is another developer's); the name under the
  icon stays Squeaky. The icon is David's cat (`Resources/AppIcon.png`).
- Released through TestFlight: `Phone/upload_testflight.sh` archives and
  uploads through Xcode's own sign-in; the build number is a plain count of uploads (`CURRENT_PROJECT_VERSION` in the Xcode project, raised by one per upload; 247 was 1.0.16);
  `ITSAppUsesNonExemptEncryption` is false.
- `Phone/Squeaky/PrivacyInfo.xcprivacy`: settings (CA92.1), file dates
  (3B52.1, C617.1); no tracking, nothing collected. Add a reason whenever new
  code uses another API on Apple's required-reason list.
- Before a store release, not TestFlight: a privacy policy page, the App
  Privacy answers (photos pass through bufr.cc), screenshots and a
  description.

## Tests

- `SelfTest`, a Mac command-line program on `SqueakyCore`: matching,
  bursts, videos, GPX and FIT, the track library, the card memory.
  `swift build -c release --triple arm64-apple-macosx14.0 --product SelfTest`,
  then `SQUEAKY_SCRATCH=<scratch folder> $(swift build -c release --triple
  arm64-apple-macosx14.0 --show-bin-path)/SelfTest`. Tests work in their
  scratch folder only, never go online.
- The writer is checked in the simulator with `--write-test` (debug builds)
  and real camera originals. Other debug flags: `--tab <name>`,
  `--show-card <folder>`, `--track-map --maps <file>`, `--ask-card`,
  `--offset-code`, `--service-format`.

## Rules the app lives by

- Never modify the SD card, except Delete in the photo panel, which asks
  first. Never change a date or a file name on it.
- Nothing hardcoded: addresses and thresholds are settings; keys live in the
  Keychain only (service `squeaky`, readable after first unlock).
- Never guess a position: a photo with no track point within the maximum gap
  (2 minutes to start), or from a camera with no offset, gets none.
- It works the same for everyone, with no code for one person; who someone is
  comes from settings only (27 November 2026). One person per phone
  (`macOwner`), set up by itself from identifierForVendor, with no name.
- CR3, JPG and Canon's videos are copied; HIF photos from the person's own
  card go straight into Photos with their location set there (no copy, not
  sent); DNG raws are left on the card.

## Tracks

- Tracks come from the track service, `~/Sites/tracks` at https://geotrac.cc,
  which alone holds the Strava connection. Settings, GPS tracks service holds
  its address and key ("Use Geotrac's tracks", off by default,
  `useGeotracTracks`: off, only tracks imported on the phone are used and
  shown). An owner key syncs and uploads; a reading key reads.
- `TrackLibrary` keeps every track in `Application Support/Squeaky/Tracks`
  (`index.json`, `points/<id>.json`), files replaced whole. Copies of one track
  are one: starting within 20 s, or sharing 80% of the shorter one's minutes
  (`TrackLibrary.sameTrack`); the watch's own copy stays listed, else the
  longest. geotrac.cc's own list still holds both.
- Names: the service's `place` field; else `TrackPlaces` (start, middle and
  end on OpenStreetMap at zoom 10, kept in `trackplaces.json`).
- Map pictures come from the service's map source (`GET /v1/maps`), CARTO's
  wordless tiles today, with their credit as the list's last row; they move
  to the shared map (MapLibre on OpenFreeMap) at the next map change. A track
  opens `TrackMapPage`, one large picture, no zooming.
- FIT reading is our own (`FITReader`), checked against Garmin's decoder.
- Garmin watch: the Geotrac watch app (tracks project,
  `~/Sites/tracks/Watch/Geotrac`), app id
  `df38ae45-bb86-4899-9ea8-c45147dfc5ee` in `WatchLink.appId`: change both
  together or never. URL scheme `squeaky-ciq`. Parts kept in
  `Application Support/Squeaky/Watch/<id>/`, the track added when whole as
  `watch-<start seconds>`, named "From the fēnix watch".
- Family phones share watch tracks over MultipeerConnectivity (`TrackShare`,
  service `squeaky-trk`), only with the same track service address.
- Where it is heading: a separate Geotrac phone app sharing tracks through a
  shared container; Geotrac with many users sharing tracks. The tracks
  project's work.

## Cameras and the offset code

- `PeopleBook` in `Application Support/Squeaky/people.json`. A camera is known
  by its body serial number (EXIF 0xA431, 1.0.7), else by model as EXIF
  records it; two bodies of one model are two cameras, told apart by the
  serial's last four digits.
- The real moment: the camera's reading (with sub-seconds), less its zone
  (from the photo), less its offset (seconds ahead). `Moments` in
  `Matching.swift`; `TrackTimeline` interpolates between points within the
  gap, altitude too. A photo with a location of its own keeps it.
- The offset is set only by photographing the offset code (Settings,
  Cameras, Show offset code, or "Set" on a camera without one): the true
  time to the hundredth and a QR code (`squeaky-clock:<ms>`), redrawn every
  frame, its clock checked against time.apple.com. "Shutter 1/500 s or
  faster, mechanical shutter." and "Camera facing the screen straight on."
  When a card is read, each camera's first and last five photos are looked
  at (Vision); readings go to `Camera.readings`, drift fitted through them
  (`Drift`). Photos of the code are never listed, copied or sent. What was
  found is kept in `offsetcodes.json`.
- A camera an hour or more off (`clockFixMinutes`) gets corrected dates in
  its copies; the card is never changed.
- Offsets are shared: per person in `cameras.json` at bufr.cc, and across
  everyone on bufr.cc by serial (`v2/shared`, with whose camera it is, from
  `v2/status` `person`; 404 means no list yet). An offset code photographed
  with Amanda's camera on David's phone reaches her phone.
- A week after a camera's last reading, and weekly after, a reminder
  notification (`clock-<camera id>`), only with Notifications on.
- Untried on a real camera: reading the code off a photo of the screen.

## Cards

- Opened once with Open card in the Files list; remembered (`CardWatch`) and
  read by itself when plugged in while Squeaky is in front, checked every 3 s;
  taken out, the Photos page empties (`forgetCard`). Only a folder with a DCIM
  folder is taken as a card, else "This doesn't appear to be a card" with
  "This is a card" (`cardsByChoice`).
- What was read from each photo is kept (`CardReadMemory`,
  `cardread/<card id>.json`); raise `CardReadMemory.reader` (now 2) whenever
  what is read changes, so every card is read afresh once.
- Whose card: "Is this your card?" the first time; someone else's card is
  named after its cameras' owner ("Card belongs to Amanda"); its JPGs and
  MP4/MOV only, saved under "Others" (`PhoneFolders.othersId`), never sent.
- Settings, SD cards: each card's own name and owner, Change and Remove.
  Cards cannot be renamed: the iPhone gives no app a way.

## Saving

- The Photos page shows every photo on the card, one square per frame (the
  JPG of a pair), in a card per day (`PhotoDays`), newest day first; days
  already copied are folded, with a green tick. Nothing starts selected;
  sliding sideways selects a run. Holding a square opens the `Viewer` panel.
- Save selected (orange) and Save all (teal) copy at once; Mark as copied
  records without copying. "Hide already saved" (`hideSaved`, on to start).
  Photos already copied by any device are left out (`alreadyCopied`).
- A copy is made with location and dates written into the room Canon leaves
  (`NativeMetadata.copyPatched`), then checked byte for byte against the card
  (`checkCopy`); a file without that room is refused. Videos the same through
  Canon's CMT4 box; a video without one is saved unchanged.
- Every photo goes into a folder by day and place ("2026.12.03 Ushuaia"),
  else the day alone; bursts into "burst_01" and on inside it (Canon's
  continuous drive modes, each frame within 2 s).
- Place names: OpenStreetMap reverse lookup, zoom 14, the first of town,
  village, city, hamlet, municipality, suburb, county, state_district,
  state, else the country. The first unanswered lookup ends lookups for that
  save.
- JPGs and videos go into the Photos library (`PhoneLibrary`, add-only access,
  asked at the first save since 1.0.10); one already there is not added
  again (`PhoneLibrary.index`). Raws never go into the library. Working
  copies live in `Application Support/Squeaky/Copies` and leave once on the
  server. Photos left in Files before 0.29.15 are moved there at launch and
  added to Photos once access is given.
- Places: "Record this place" keeps the phone's location in `spots.json`;
  "Add location" gives selected photos a place ("Here, now" or one of the
  latest eight). Places on the Locations page also has "Add location to
  photos" for photos already in Photos (`PHAssetChangeRequest.location`).
- "Add locations to photos in Photos" (`LibraryLocations`, full access asked
  from that button) places photos already in Photos by the tracks, from two
  days before the first track on; the list of what will change, and of what
  changed (`libraryAdded`), opens from it.
- A save and its sending ask the phone to keep running
  (`BackgroundWork`, BGContinuedProcessingTask), progress on the Lock Screen.
- `RunLog` keeps `Application Support/Squeaky/background-runs.log` (newest
  3,000 lines): background runs and each photo's timing. Read over the cable
  with `xcrun devicectl device copy from`.

## The server, bufr.cc

- Photos go to bufr.cc (`~/Sites/bufr.cc`) and a container on the NAS fetches
  them home (the home is behind CGNAT). Uploads use bufr.cc's v2 API with the
  day folder and file name only (`PUT v2/photos`, `X-Path`); bufr.cc decides
  where they land on the NAS. Six at a time over a background URLSession
  (`BufferUploads`), each with its fingerprint; a stalled one waits 600 s.
- Sync lists per person at bufr.cc (`v2/lists`): `saved.json` (every photo
  saved by any device) and `cameras.json`, read and written in the
  background, only added to, never replaced; a copy kept on the phone
  (`servercopy-<person id>.json`). Card reading never waits for them.
- Settings, Server: address (https://bufr.cc) and key, "Sync list" with its
  count and last update. No direct access to the NAS.
- Keys for each phone are in `~/Sites/keys`: `bufr-<person>-iphone.key`
  for the server, `tracks-<person>-iphone.key` and `tracks-owner.key` for
  the track service.
- Network state: the red line at the top of every tab (`InternetState`,
  `NetHealth`): "No internet connection", or "The internet connection is
  unstable" after two failures within a minute.

## Screens

- Four tabs, Apple's tab bar: Photos, Locations, Queue, Settings. Locations
  has Tracks and Places (Apple's segmented control) with Geotrac's tracks on,
  Places alone otherwise.
- Queue: the photo going up first with its share, Pause top right, retry
  failed, the estimate box while sending.
- Settings: errors in a red section at the top with a copy icon; Cameras,
  Other cameras, SD cards, GPS tracks service (with an i opening
  `ServiceFormat`, what a track service must answer), Server, Watch,
  Notifications (off by default; the iPhone is asked when it is turned on),
  the iPhone's own Settings for Squeaky, Version.
- Keys are edited in `KeyPanel` (address, key, Apple's Paste button, a bin
  that asks first); a key that works posts a notification when Notifications
  is on.
- Every confirmation, question and message is the centred panel of
  David's other apps (`Panel`, 1.0.13 and 1.0.14): the X at the top left
  (on "Use Geotrac's tracks?" it answers No), the action button red when it
  removes or deletes. Panels and sheets close with
  Apple's X at the top left.
- Buttons are `WideButton` (Apple's `.borderedProminent`, tinted) and
  `HalfButton` pairs; dark mode is grey (`Palette`); the background is the
  newest JPG of the last card, veiled (`Backdrop`).
- Four languages, following the phone: English, Spanish, French, Traditional
  Chinese (`Phone/Squeaky/Words/words-<language>.json`, through
  `Words.t`). Every new text needs all four. The phone's English turns NAS
  into server. In Chinese the app's name under the icon is Squeaky
  (`zh-Hant.lproj/InfoPlist.strings`).
- First launch: "Mobile data" once (`mobileDataReminded`), then "Use
  Geotrac's tracks?" once (`geotracTracksAsked`).

## The family

- Amanda's phone has Squeaky too. Patrick and Gilbert each have a reading
  key on the track service and a key on bufr.cc (homes/patrick,
  homes/gilbert). Untried: a dashcam card, DJI files, Nikon JPGs.
- Set aside for now (David): a time zone setting for cameras that write none.

## Untried on a real device

- A real fēnix 9 FIT file, a real burst, a real Canon video, continued
  processing while locked with the card in.
