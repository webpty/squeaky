# Squeaky

An iPhone app for David and his family (David's and Amanda's phones). It reads
an SD card through a USB-C reader, matches the photos to David's watch tracks,
writes the location into copies, adds them to the phone's Photos library and
sends them through the server (bufr.cc), which the NAS fetches from. Shared
with family members now and meant to be shared with others later, never sold:
it works the same for everyone, with no code for one person (David, 27
November 2026); who someone is comes from settings only.

- Follow David's instructions and record them here (16 October 2026).
- The Mac app is dropped (0.34.13, David, 25 November 2026: "let's drop the
  mac app entirely"; the photos reach the computer through Photos or the
  server). Squeaky is the iPhone app alone: every feature is the phone's, and
  nothing is to be built for the Mac again unless he asks.

## Stack

- SwiftUI for iPhone, built with Xcode (`Phone/Squeaky.xcodeproj`, scheme
  `SqueakyPhone`) from the Swift package's `SqueakyCore` and `SqueakyUI`.
  Not his usual React, HeroUI Pro and Cloudflare stack: the job needs SD
  cards and the Photos library.
- Signed with David's free Apple ID, installed over the cable with
  `Phone/install_phone.sh`.
- Third-party code: Garmin's Connect IQ companion kit only.
- Repo: github.com/webpty/squeaky, private. Commits as webpty with the GitHub
  no-reply address.

## Tracks come from the track service, never from Strava directly

- There is exactly one Strava connection, and it belongs to a separate track
  service on Cloudflare (its own repo, `~/Sites/tracks`, at https://geotrac.cc,
  decided 16 October 2026). This app and antarctique.xyz both read tracks from it.
- Settings holds the service's address and key. Strava is connected on the
  track service itself, never from the app.
- Never change antarctique.xyz from this project. At most write a report for
  its own session. Changeover order: antarctique.xyz stops its own Strava sync
  before the service connects.

## Rules the app lives by

- Never modify the SD card. Never change a date or a file name.
- Nothing is hardcoded: credentials, addresses and thresholds are settings.
  Credentials live in the Keychain only.
- A photo with no track point within the maximum gap, or from a camera with no
  offset set, goes to the review list. Never guess a position.
- No emoji anywhere in the interface.

## Tracks (stage 3, 16 October 2026)

- The track service is `~/Sites/tracks` (its own CLAUDE.md). Settings holds its
  address (UserDefaults) and key (keychain, account `track-service-key`,
  service `squeaky` since 0.34.22).
- The key's role decides: an owner key syncs and uploads; a reading key
  reads, and its imports stay on that phone.
- `TrackLibrary` keeps every track and its points in
  `Application Support/Squeaky/Tracks` (`index.json`,
  `points/<id>.json`). Files are replaced whole, never removed. An uploaded
  import stays in the index as `uploaded` and is hidden; the service's copy
  is the one shown.
- A file starting within 60 s of a track already here is the same track.
- Map pictures are OpenStreetMap tiles with no words from CARTO, whose
  addresses, credit and key come from the service (`GET /v1/maps`).
  Offline or without a key, the row shows the bare line. The credit line
  under the list is required.
- Never Apple Maps or MapKit: David ruled them out on 16 October 2026 (their
  words cannot be removed). He wants maps with no text.
- FIT reading is our own (`FITReader`), checked against Garmin's own
  decoder on its sample files. A real fenix 9 file has not been tried yet.

## People and cameras (stage 4, 16 October 2026)

- `PeopleBook` in `Application Support/Squeaky/people.json`. The family's
  cameras: David's R5 Mark II and R7, Amanda's R5 Mark II (zone from the
  photo), Gilbert's COOLPIX P950 and Patrick's EOS REBEL T3i (the T3i's
  model is a guess until one of his photos is read).
- A photo finds its camera by owner and model, the model as EXIF records it
  ("Canon EOS R5m2", not "R5 Mark II").
- A camera is ready for matching only with its zone (from the photo, or a
  fixed zone for cameras that write none) and its clock offset set.
  Offset is seconds the clock is ahead; negative is behind.

## Matching and alignment (stage 6, 16 October 2026)

- The real moment: the camera clock's reading (with sub-seconds), less its
  zone (from the photo, or the camera's fixed zone at that date), less the
  camera's offset (seconds ahead). `Moments` in `Matching.swift`.
- `TrackTimeline` holds every track's points; a moment between two points
  both within the maximum gap is shared out in proportion to the time,
  altitude too; otherwise the nearest point within the gap; otherwise
  review. The gap is a setting, 2 minutes to start.
- A photo with a location of its own keeps it ("Own location"); the watch is
  for photos without one (David's decision in the stage 6 plan).
- Review reasons: no track within the gap, offset not set, zone not set, no
  zone in the photo, no time, camera not on the list.
- A camera's offset comes from the offset code (David, 6 November 2026:
  "only the QR offsets it now").

## Folders by day and place (18 October 2026)

- Every photo goes into a folder named by its day and the place it was
  taken: "2026.12.03 Ushuaia", "2026.12.03 Puerto Williams" (David: "place
  the day, then location, each a folder"). A photo with no location, or whose
  place cannot be named, goes into the day's own folder, "2026.12.03". The
  NAS gets the same folders. A photo placed later stays where it was saved;
  folders made before 0.13.4 keep their names.
- The place is OpenStreetMap's reverse lookup (`PlaceNames`, zoom 14), the
  first of town, village, city, hamlet, municipality, suburb, county,
  state_district, state, else the country. Checked on the trip's places on
  18 October 2026: Buenos Aires, Ushuaia, Puerto Williams, El Calafate, El
  Chalten, Puerto Natales, Torres del Paine, Stanley, Grytviken; the open sea
  and the Antarctic landings have no answer, so their folders are the day
  alone. Zoom 12 named South Georgia after Argentina's province; the city
  before the town named Puerto Williams "Cape Horn"; the hamlet before the
  city named Puerto Natales "Huertos Endesa".
- No internet: the first unanswered lookup ends the lookups for that save
  (`PlaceLookup.unreachable`), and the rest go by their day alone instead of
  each waiting ten seconds. Tests never go online.

## Wrong camera clocks (0.14.0, 18 October 2026)

- A camera whose offset is an hour or more (`clockFixMinutes`) gets
  corrected dates in its copies: the dates move by the offset, and the day
  folder follows. The time zone fields stay as the camera wrote them. A copy
  placed later is moved by what was not moved yet (`UnplacedEntry.shifted`).
  Canon's CTMD TimeStamp cannot be written and stays. The card is never
  changed.

## Buttons that can't be used are dimmed (0.26.0, David, 6 November 2026)

- "Disable any button that cannot be used. they should be dimmed." This
  replaces the 1 November rule that such a button says why when clicked.

## Offset code and clock drift (0.17.0, 1 November 2026)

- The offset code shows the true time to the hundredth, UTC, and a QR code
  holding it in milliseconds (`OffsetCode.payload`, "squeaky-clock:<ms>"),
  redrawn every frame. Under the time: "Shutter 1/500 s or faster,
  mechanical shutter." (David asked for it to be said): the code changes 60
  times a second, and a slower or fully electronic shutter catches two codes
  at once. 1/320 s was still too slow on his camera (1 November 2026). Then
  "Camera facing the screen straight on.": at 1/500 s with the screen
  tilted, the reading was still ambiguous.
- When a card is read, the first and last five photos of each camera are
  looked at for a code (Vision). A code sets the camera's offset to the
  hundredth: `ClockReading` added to `Camera.readings`, `offsetSeconds` the
  rounded value.
- Drift (`Drift`): fitted through all readings. A photo between two readings
  gets the offset in proportion; after the last, the last plus the drift
  since. Only while `followsReadings` (the offset is the last reading's).
- A week after a camera's last reading, and each week after, one
  notification ("Time to photograph the offset code with Amanda's Canon EOS
  R5m2."), kind `clock-<camera id>`, checked at launch and every ten minutes.
- Untried on a real camera: reading the code off a photo of the screen, raw
  files included.

## Tests

- `SelfTest` (a Mac command-line program, `SqueakyCore` only) checks the
  core: matching, bursts, videos, GPX and FIT, the track library, the card
  memory. Run `SQUEAKY_SCRATCH=<scratch folder> $(swift build -c release
  --triple arm64-apple-macosx14.0 --show-bin-path)/SelfTest` after
  `swift build -c release --triple arm64-apple-macosx14.0 --product SelfTest`
  (a plain `swift build` also tries `SqueakyUI`, which is phone-only).
- The phone's writer is checked in the simulator: `--write-test` (debug
  builds only), with real camera originals.
- Tests work in their scratch folder only, never in David's records.

## The iPhone (0.28.0, David, 14 November 2026)

- Same approach as Countries: built on this Mac with Xcode, signed with
  David's free Apple ID, installed over the cable with
  `Phone/install_phone.sh`; it runs for 7 days, then is installed again.
  Always on both phones, David's and Amanda's (David, 24 November
  2026). No iCloud entitlement.
  With ProtonVPN connected on the Mac, a phone on the cable cannot be reached
  ("The tunnel connection failed", 26 November 2026): David disconnects it
  for the install. One Release build (`generic/platform=iOS`) goes on both
  phones; the install only copies it (`devicectl device install app`).
- CR3 and JPG only, never HEIC (David: "the app never handles heic"). CR3
  first. A .HIF on a card is left there.
- `NativeMetadata` reads and writes CR3 and JPG itself. Canon leaves fixed
  room for the location (a JPG's GPS block is followed by zeros up to the
  thumbnail; a CR3's CMT4 box is padded), so the location is written into
  that room and nothing else moves: the copy has the card's size, and the
  check proves every other byte is the card's. A file without that room (one
  another program already rewrote) is refused. The dates, when corrected,
  are rewritten in place too (EXIF and the CR3's container dates).
- `SqueakyCore` builds for the phone and for the Mac self-test; `SqueakyUI`
  for the phone only (0.34.13). The phone's
  screens are its own (`Phone/Squeaky`), four tabs: Photos, Tracks, Queue,
  Settings.
- The card: opened once in the Files list (a USB-C card reader), with
  Open card; the phone allows no app into a card before that. Each card
  opened is remembered (`CardWatch`, David, 16 November 2026): plugged in
  while Squeaky is open, or when it opens, it is read by itself, looked for
  every 3 s while Squeaky is in front. No eject: the card is let go of once
  every photo on it is saved (0.32.1, David: copying some photos must leave
  the card open to choose more), or with Done with this card, and not read
  again until it has been taken out. "Copy done. Remove the card." only when
  every photo on it is saved.
- Save all (0.32.1) selects every photo on the card and saves; photos copied
  before are left out unless the "Include previously saved" switch is on
  (`includeSaved`, off again as each save starts). With it on, a copy still
  in its folder counts as saved and goes on the queue again if missing. Copies go in Squeaky's folder on the phone
  (On My iPhone, Squeaky, one folder per person). Paths kept in the queue and
  records, and the Photos list's copies (0.29.14), are moved to the new
  install's folder after each reinstall; matched on
  "/Containers/Data/Application/<id>", the phone's and the simulator's alike.
  A saved photo whose copy has left the phone (a raw on the server) shows no
  square once the card is out.
- Sending runs only while Squeaky is open; the screen stays on while saving
  or sending.
- Each person manages their own photos (David, 15 November 2026), in the
  Photos library since 0.29.15; Squeaky's own working copies leave the phone
  once on the server.
- One person per phone (David, 15 November 2026), kept as `macOwner`.
  Choose card is dimmed until the person is saved.
- Not every card is the phone's person's (David, 15 November 2026: his
  partner copies his photos from his card). The first time a card is
  chosen, Squeaky asks "Whose card is this?", Mine or Someone else's,
  remembered per card; the Card row on the Photos tab changes it. Someone
  else's photos are tagged as usual and saved under the person "Others"
  (`PhoneFolders.othersId`, folder Others), never put on the queue, never
  sent. Their cameras are kept apart, under Other cameras in Settings.
- Settings on the phone has one checkmark at the top right that saves
  everything typed (name, track service, camera offsets) and closes the
  keyboard; no Save buttons in the sections (David, 16 November 2026).
  Dragging the page also closes the keyboard.
- Tracks on the phone show a map (0.29.4): CARTO's wordless
  tiles through the service's map source, the route on top in blue (David:
  nothing in Squeaky is orange; blue on the phone), kept in Squeaky/Maps as
  `<id>-phone-<light|dark>.png`; the bare line until a map can be made. Map
  on the left, words on the right; the map credit under the list.
- The Photos tab's squares are exact, one size, edge to edge (0.29.4).
- Five languages on the phone (David, 15 November 2026), as Countries:
  English, Spanish, French, Simplified and Traditional Chinese, following
  the phone's language. Every text goes through `Words.t("template {0}",
  ...)`; the phone loads `Phone/Squeaky/Words/words-<language>.json` at
  launch. The phone's English list turns NAS into server and this Mac into
  this iPhone. Every new text needs all five lists.
- Each phone is on its own (David, 15 November 2026): no iCloud, nothing
  shared with other phones except the track service. Settings
  holds its one person (anyone else on the phone is removed), the cameras, added by themselves from the first card (zone from
  the photo; offset from the offset code or typed in seconds), the track
  service (address filled with https://geotrac.cc, key typed) and the server.
  Until a camera has an offset its photos are not saved by themselves.

## The list of photos saved, on the server (0.29.0, David, 16 November 2026)

- Each person has a list on the server of the photos saved from cards:
  name, size, time taken (`ServerList`). A card being read is checked
  against it, once per card, so a card one phone handled reads as saved
  before on every other.
- Written as Squeaky opens, whenever the server answers and it was not
  written since it opened, and after each batch sent (0.29.2).
- A server known not to answer is not waited for; then only the device's
  own list counts. Someone else's card on a phone is never checked.
- This is Squeaky's own record on the server, read only to know what was
  saved; it never decides anything about the photos there.

## Offsets shared, the offset code and squares on the phone (0.29.1, David, 16 November 2026)

- Camera offsets are shared the same way: for each model the offset set most
  recently on any device wins (`Camera.offsetSet`; before 0.29.1, the last
  offset code reading's date). Read as Squeaky opens and before a card is
  read; written whenever an offset changes. Others' cameras on a phone are
  never shared.
- The phone shows the offset code full screen (Settings, Cameras, Show
  offset code), at full brightness, its clock checked against
  time.apple.com by one NTP question.
- The Photos tab on the phone shows the photos still to be saved as square
  pictures, three to a row; already saved ones are left out. Why photos
  wait is one line per reason, with how many.
- Version numbers: small changes raise the last digit (David, 16 November
  2026).

## Raws, the panel before saving, track names, the background (0.29.5, David, 16 November 2026)

- Raws on the server, not on the phone: CR3 copies from the person's own
  card are removed from the phone as soon as they are on the server and
  checked; JPGs stay. A raw saved without a location cannot be placed later
  once it has left.
- Someone else's card on a phone: JPGs only; its raws are left on the card.
- The phone shows a panel before every save (`TrackCheck.ready`): tracks
  checked first, then "Latest track: <name>, starts <date>", "Not all
  photos have a track" when it applies, and Save photos, Check tracks
  again, Don't save.
- Since 0.29.20 the track service names its tracks (tracks 0.4.1, field
  `place`), so every site shows the same; Squeaky shows that name and names
  only tracks the service does not hold itself.
- Tracks are named by where they are (`TrackPlaces`): start,
  middle and end looked up on OpenStreetMap in English at zoom 10; one town
  for all three gives "Ronda, Andalusia", else the region it starts in. Kept
  in trackplaces.json beside people.json; never looked up in the self-test.
  The map data has regions, not landscapes ("Aragon", not "Pyrénées").
- The phone's background is the newest JPG of the last card
  (`SidebarPhoto.choose`: the newest upright JPEG, the camera's turn
  counted, else the newest JPEG; a small copy, `Sidebar.jpg` beside
  people.json, keeps it through restarts), filling the screen behind every
  tab, under a dark layer in dark mode and a light one in light mode.
- The Photos tab's squares show only while the card is in.
- Saving on the phone reads the card once (0.29.9): the copy is made with
  the location and dates written on the way and fingerprinted
  (`NativeMetadata.copyPatched`), then the copy alone is read and checked
  against that fingerprint (`checkCopy`).
- Squares (0.29.9): one per frame (the JPG of a RAW+JPG pair), 3-point
  gaps, 4-point corners, filled to their edges. Made from the JPG itself:
  the preview inside a JPG is 160x120 with black bands. A raw's own preview
  has none. Made one after another in the photos' order.

## Bursts (0.29.6, David, 16 November 2026)

- Each burst goes into its own folder inside its day folder: "burst_01",
  "burst_02", numbered on from the burst folders already in that day folder
  on the device, so the NAS gets the same folders.
- A burst is two or more frames shot in one of Canon's continuous drive
  modes (ContinuousDrive 1, 3, 4, 5, 8, 10: Continuous, Speed Priority,
  Low, High, High+, Silent), each within 2 s of the last. Single shots never
  are, however quick: David's photos up to 16 November 2026 are all
  "Single", some under a second apart. A camera with no drive mode: three
  or more frames each under a second apart. RAW and JPG of a frame together.
- The drive mode is read natively on the phone (maker notes, CameraSettings
  value 6).
- No real burst has been tried yet: the stand-in was a copy with its drive
  mode and times changed.

## Saying what it is doing (0.29.10, David, 16 November 2026: "i like transparency")

- After the card is read, each step has its line: "Checking the server for
  camera offsets", "Checking the server for photos already saved", "Looking
  for offset codes: 3 of 10 photos", "Loading tracks", "Matching photos to
  tracks". Any new slow step gets its own line.
- Offset codes are looked for in one file per frame, the JPG of a RAW+JPG
  pair; a raw alone in its own large preview, not decoded.
- The sync line's last save is remembered between launches and noted
  whenever Squeaky reads the server's list, not only when it writes.

## No silent failures (0.29.11, David, 16 November 2026: "dont fail silently")

- Every way of not reaching the server says why, and so do the step lines
  while a card is read ("...: <why> Going on with this phone's own list.").
- Finding no sync file at all is said ("No sync files found on the
  server."), never shown as "not saved yet" (0.29.23).

## The sync files kept here; saved photos keep their square (0.29.12, David, 16 November 2026)

- Each device keeps what the sync files held when last read
  (`servercopy-<person id>.json` beside people.json): every device's photos
  saved and each camera's newest offset. Reading a card uses that copy and
  never waits on the server (David: one card and one reader, moved between
  devices; "whats the point of having it locally if it's going to check the
  server everytime"). The copy is refreshed, both files in one visit, with
  each sharing: as Squeaky opens, when the server answers again after being
  away, after each save and each batch sent.
- On the phone, photos saved from the card keep their square with a green
  check in the bottom right corner, from the copy on the phone once the card
  is out.

## A card gone mid-save; reasons on the phone (0.29.13, David, 16 November 2026)

- A card that goes during a save (David pulled the reader to install by
  cable: 68 saved, then 427 marked "not saved: see the Status column") stops
  the save at the first photo it can't give: "The card stopped answering
  after N photos: <why>. N saved; the rest are still to save..." The rest
  are not marked failed; the phone lets go of the card, so it is read again
  and carries on when back. Noted when Squeaky was in the background
  meanwhile.
- The phone has no Status column: its line gives each reason with how many.
  A failed square has a red mark; the count of saved photos updates after
  each photo.

## The Photos library and the background (0.29.15, David, 16 November 2026)

- Photos saved on the phone go into its Photos library, not Files (David:
  "they should show in the library"): every JPG saved from a card is added
  with its location and date (`PhoneLibrary`, add-only permission). Raws
  never go into the library. Squeaky's working copies live hidden in
  Application Support/Squeaky/Copies, out of the phone's backup, and each
  leaves once it is on the server. Someone else's JPGs go into the library
  and their copy is removed at once. Squeaky no longer shows in Files.
- On the first launch of 0.29.15, what was in Files (Documents) is moved to
  the hidden copies with every path kept, and every JPG added to Photos;
  done again each launch until all are in; nothing deleted on the way.
- A save, and the sending after it, ask the phone to keep running in the
  background (`BackgroundWork`, BGContinuedProcessingTask, iOS 26 and
  later): progress on the Lock Screen; cancelling there is Stop. The screen
  stays on only when the phone will not take it on. Not yet seen on a real
  phone, nor whether the card stays readable meanwhile.

## Every step on screen (0.29.16, David, 16 November 2026: "it's really exhausting to have to ask for basic things like this")

- Anything that takes more than a moment says what it is doing, with a
  count, and every failure says why. Check each new step against this
  before calling a build done. Lines so far: moving out of Files ("Waiting
  for permission to add to Photos", "Adding photos from Files to Photos: 9
  of 40"), "<saving line>, adding to Photos", "Naming tracks by place: 3 of
  40" (and "Tracks not named by place: OpenStreetMap isn't answering"),
  "Making maps: 3 of 40" (phone), "Reading the sync files" and "Saving the
  sync file" in place of the sync line, and the card-reading steps.

## The list of saved photos read before a card (0.29.17, David, 16 November 2026)

- 0.29.12 made card reading use the device's copy of the sync files only,
  and nothing filled that copy after the update: the phone found it empty
  and saved photos saved long ago elsewhere again. Now a missing or empty
  copy is read from the server first ("Reading the list of photos already
  saved, from the server"); if that fails, the panel before saving says why
  and that photos saved elsewhere may be saved again, and its button reads
  Save anyway.

## Who an SD card belongs to (0.29.19, David, 16 November 2026)

- The old Card row switched a card's owner on a tap and read it again;
  David tapped it to read the card again and his card became someone
  else's (JPGs only, never checked against his list). Now the Photos tab
  only says "SD card belongs to: David" (or "Someone else"); reading again
  is the round icon at the top right ("Check photos again"); the owner is
  changed only in Settings, SD cards, with Change and the question "Does
  this SD card belong to David?" (Yes, No), the same question asked the
  first time a card is read. 0.29.19 set cards marked someone else's back
  to the phone's person once.

## Sync files written safely (0.29.21, David, 17 November 2026)

- Sync files are written only when something is new since the device's last
  write (a fingerprint of its list and offsets); in the background, never
  holding up a card; tried again each minute while it fails. The line then
  says "Not synced with the server yet: <why> Trying again each minute; your
  photos are not affected, you can carry on."
- The one-off reset of SD cards marked someone else's runs as Squeaky starts,
  before any card is read.

## No name on the phone (0.29.25, David, 17 November 2026)

- The phone's person is set up by itself, tied to the ID the phone gives
  Squeaky (identifierForVendor; apps cannot read the IMEI), with no name: a
  name typed and never saved left the phone with no person, and the sync
  files were skipped without a word. The SD card question reads "Is this
  your card?"; the Photos tab says the card belongs to "you" or "someone
  else". The Name field is gone from Settings.
- Settings' checkmark turns blue when something typed is not saved yet;
  a tap outside the keyboard closes it.

## The wheel (0.29.26, David, 17 November 2026)

- Any wait longer than half a second shows the spinning wheel beside its
  line, in Squeaky (his rule for this project only): moving photos out of
  Files, naming tracks by place, and every step that already had one.

## One synced list per person (0.29.27, David, 17 November 2026: "i want a synced list. everyone their own is not a sync")

- Each person has one `saved.json` (every photo saved by any device for
  that person) and one `cameras.json` (each camera's newest offset) on the
  server, each with when and by which kind of device it was last updated.
  A device reads them, adds what it saved, and writes them back only when
  something is new, once a card's save is done or a batch is sent, never
  per photo; entries are never removed, and anything lost to two writes at
  once is added again at the next.

## HIF photos, reasons, mobile data (0.29.28, David, 17 November 2026)

- HIF photos from the person's own card (his cameras save .HIF with HDR
  PQ on) go straight into the phone's Photos library with their location
  and date set in Photos, not written into the file: no copy, not sent to
  the server, not on the sync list; he will decide on that later. Noted on
  the phone only (`heifAdded`) so they show as saved. This replaces the
  phone's earlier "never HEIC" rule for his own HIF photos.
- "Show what wasn't saved" on the Photos tab, when anything failed, lists
  each file with its reason.
- The saving line is two fixed lines, "Saving X of Y" and "Z left" (a
  blank second line until known), the wheel beside the first; "adding to
  Photos" is no longer said.

## Sending while locked, line breaks, titles (0.29.29, David, 17 November 2026)

- The phone stopped sending once locked (9 of 231 sent, none failed).
  The background work's progress now moves with each part of a photo, not
  once per photo; sending that starts without a save asks for background
  time too (while Squeaky is in front); when the phone ends it anyway, or the
  server stops answering for a minute, the Photos and Queue tabs say
  "Sending stopped while the phone was locked, after 9 of 231. Carrying on
  now." when Squeaky is back, until nothing is waiting. The cause is not
  proven; this is the best reading.
- Phone messages that do not fit on one line start each sentence on a new
  line (`Sentences`, `LineBreaks`); a soft break (`LineBreaks.soft`) is ", "
  on one line and a new line otherwise. A time never splits.
- The phone's Queue line: "DAVL4150.CR3 to Squeaky, ≈ 9 h 15 min left
  (speed: average)", no full stops, broken at the comma when long.
- Page titles sit in the top row on the left, smaller, level with the round
  button (`PageTitle`). Clear photos is red. The line under a row with the
  wheel starts at the wheel. Queue: "Not sent" is "Failed".

## Settings and Tracks reworked (0.29.30, David, 17 November 2026)

- Cameras: one line each, the name and "Offset" with a small green check
  once set ("Not set" otherwise). No figure and no typing: the offset code
  is the only way to set it on the phone (David: the figure tells nothing,
  and it drifts).
- SD cards: Rename (a name kept by Squeaky, `cardNicknames`; the card's own
  name stays in `cardNames`; the card is never changed) and Change.
- "GPS tracks service" (the phone's English messages say so too), with an
  i in its heading opening `ServiceFormat`: what a service must answer, for
  anyone running their own. Once a key is saved: the address, a green check
  for the key, Change and Remove (red) side by side; Change opens the
  fields, saved with the top checkmark.
- Tracks: the status line has no box; an Import button at the top right
  takes GPX or FIT files from the Files list.

## Unsaved photos tried again (0.29.31, David, 17 November 2026)

- "Show unsaved photos" (it was "Show what wasn't saved") opens "Unsaved
  photos": each file and its reason, and "Try again", which reads the card
  again (so a photo this version can now handle is read afresh) and saves
  as Save photos would. With the card out, the button's place reads
  "Insert the card to try again"; never a dimmed button there.

## One notification, paused not failed (0.29.32, David, 17 November 2026)

- He saw "Sending 3 of 205" and "Task failed" side by side. Squeaky now
  hands the phone one background request at a time (`asked`), and ends
  its work as finished with its last words: "Sending paused: 3 of 205
  sent. It carries on when Squeaky is open." or "Saving stopped: 40 of 300
  saved.", never as failed. An install that closes Squeaky mid-send still
  leaves the phone's own "failed" notice: say so before each install.

## Tracks, Queue and Settings tidied (0.29.33, David, 17 November 2026)

- Tracks: a one-sentence line has no full stop on the phone ("No new
  tracks"); the line sits close under the title; "Recheck photos"; the map
  credit is the last row of the list, not laid over it.
- Queue: "≈ 9 h 15 min left" in the top row, right of the title, while
  photos go up; a "Sending" section with each photo's name and the wheel at
  the right edge (the speed is no longer shown); the queue line shows only
  when nothing is going up.
- Every pair of buttons side by side is two `HalfButton`s, each half the
  width less the gap; a lone one keeps half (`HalfSpace`); Remove is red.
- SD cards: name and owner on one line; Rename only while that card is in.
- Settings' tap-to-close-the-keyboard is active only while a field is being
  typed in: always on, it swallowed taps on plain buttons (Show offset code
  did nothing).

## A track's large map (0.29.35, David, 17 November 2026)

- Tapping a track on the phone opens `TrackMapPage`: the same wordless map
  as the small pictures, drawn at the page's size (`MapThumbnails.large`,
  kept as `<id>-phone-large-<w>x<h>-<light|dark>.png`), the route framed to
  fit, no moving or zooming (David: "just a big image like the others is
  enough"); "Making the map" with the wheel until it is ready; the credit
  under it. Simulator: `--track-map --maps <file of GET /v1/maps>`.
- The panel before saving: "Latest track: Ronda, Andalusia" and "Starts 17
  Nov 2026, 15:57" on separate lines when they do not fit on one; a line
  begun at a soft break starts with a capital.

## Paste in every field (0.29.36, David, 17 November 2026)

- A tap outside a text field closes the keyboard through `KeyboardCloser`, a
  window-wide tap watcher that ignores touches inside a `UITextField` or
  `UITextView` and never cancels touches. The Settings tap gesture of 0.29.25
  and 0.29.33 is removed: it closed the keyboard on a tap inside the field
  itself, so Paste never appeared ("i can't paste it").

## Card out, and the language choice (0.29.37, David, 17 November 2026)

- The phone says nothing when a card is pulled out, so `CardWatch` checks the
  card in use every 3 s while nothing reads or saves it; gone, it calls
  `AppModel.cardTakenOut()`: the card let go of, the list and whose it is
  kept, "{0} was taken out." on the Photos page. Rename greys out and the
  unsaved photos say "Insert the card to try again" (David: "the sd card
  menu is still active while there is no card connected").
- `CFBundleLocalizations` in `Phone/Info.plist` lists en, es, fr, zh-Hant.
  The iPhone offers a Language row under Settings, Apps, Squeaky, only when
  the phone itself has more than one language in General, Language & Region.
  `Locale.preferredLanguages` then starts with the language chosen there.
- Simplified Chinese is removed (David: "only need traditional chinese. not
  simplified"): no `words-zh-Hans.json`, no `zh-Hans.lproj`; a phone in any
  Chinese gets Traditional.

## The iPhone's own settings, linked (0.29.38, David, 17 November 2026)

- Settings the iPhone keeps for Squeaky stay there (Apple's convention): the
  Settings page's last row before the version opens them
  (`UIApplication.openSettingsURLString`), "Language, access to Photos,
  notifications and mobile data" under it.
- "Allow backup over mobile data" is removed (David: "it's clearly a settings
  setting"); told that upload apps usually keep their own Wi-Fi-only switch,
  he still chose the iPhone's. `NetworkWatch` now only notices the iPhone
  keeping Squeaky off mobile data with no Wi-Fi (`unsatisfiedReason ==
  .cellularDenied`): sending waits and says "Waiting for Wi-Fi to back up to
  the server" instead of failing.
- Once on each phone (`mobileDataReminded`), an alert at launch: "Mobile
  data", how to stop sending over it, "Open iPhone Settings" and "Close".

## "Is this your card?" from its button (0.29.39, David, 17 November 2026)

- The question is attached to each SD card's Change button, so the iPhone
  opens it from that button; attached to the page, it opened near the top
  ("appears too high, not tied with the actual location of the launching
  button"). Simulator: `--tab settings --ask-card` asks about the first card.

## Copy done, remove the card (0.29.40, David, 17 November 2026)

- After saving, with every photo saved and the card still plugged in
  (`AppModel.cardStillIn`, set by `letGo` and kept by `CardWatch` while a
  let-go card is still there), the Photos page shows "Copy done. Remove the
  card." where "Open card" was (David: "makes no sense. we've just
  finished"). Once the card is out, "Open card" is back. Photos not saved:
  unchanged.

## The Queue page reworked, and a record of background runs (0.29.41, David, 17 November 2026)

- The photo going up is first on the page, its name on a blue bar that fills
  with `SendStep`'s share (`ProgressFill`); no wheel. Pause is a round button
  top right (play while paused). "Retry failed uploads" is a round refresh
  button beside the Failed count, from one failed up. The server row is
  removed ("we've only enabled one in this setup").
- A box at the bottom while sending: "Estimated time" (`Remaining.approx`,
  no ≈ any more), "Average time per photo" (that time over the photos left,
  `Remaining.each`), "Speed": `SendSpeeds.Rating`, now with Very slow for
  the slowest tenth of every photo timed.
- `RunLog` writes `Library/Application Support/Squeaky/background-runs.log`
  (newest 3000 lines): Squeaky opening, background, lock and unlock, closing;
  each background request, start, a line every 30 s with counts and how the
  phone stands, and how it ended (by the iPhone, or closed by Squeaky). Read
  it over the cable with `xcrun devicectl device copy from ... --source
  "Library/Application Support/Squeaky/background-runs.log"` to find the
  cause of "Task failed".

## Each photo's share on the right (0.29.42, David, 17 November 2026)

- The Sending rows show `Going.percent` ("42%") on the right, over the blue bar.
- Greyed out when they cannot be used (David: "all buttons should be greyed
  out if they are in a situation where they cannot be used"): Pause with
  nothing waiting or going; the Settings tick with nothing to save; Import
  with no service or a reading key; Refresh with no service; Rename's Save
  with an empty name.

## The wheel back in front of the name (0.29.43, David, 17 November 2026)

- Each Sending row: the wheel, the name, the percentage on the right, over
  the blue bar ("the blue progress is too slow to feel it's doing something").

## Card names: removed (0.29.44, David, 17 November 2026)

- "Rename" for SD cards is removed, with its window and the names kept in
  Squeaky (`cardNicknames`, cleared at launch): the iPhone gives no app a way
  to rename a card, so a name only Squeaky showed was a pretend rename ("the
  name was not applied to the card ... remove all that mambo jumbo"). Each
  card shows its own name, as in Files.

## Each photo timed in the record (0.29.45, David, 17 November 2026)

- `AppModel.onPhotoTimed` hands each photo sent to the phone, which adds a
  line to `background-runs.log`: name, size, total, and the time spent on
  each step, with the sending speed. Nothing on screen ("no need to report
  on the app. at least not yet").

## The server, bufr.cc (0.30.0, David, 17 November 2026)

- Photos go to bufr.cc (its own project, ~/Sites/bufr.cc), and a container
  on the NAS fetches them home. Why: the home is behind CGNAT, so the NAS was
  reached from away at about 0.5 MB/s; Cloudflare took 2 MB/s.
- `sendThroughBuffer` hands photos to `BufferUploads`: a background
  URLSession (`.buffer` identifier), which carries on while Squeaky is closed
  or the phone locked, with no notification. Each upload carries its
  fingerprint, which R2 checks: no reading back. When all are done the phone
  wakes Squeaky (`PhoneAppDelegate`, `PhoneModel.shared`) to hand over the
  next ones. BackgroundWork asks for no continued-processing task for them.
- The keychain item on the iPhone is readable after first unlock, so a
  relaunch with the phone locked still has the key.
- Each upload is timed from its first bytes going up, not from being
  handed over: 30 were handed over and two went at a time, so the time spent
  waiting its turn made 40 s read as 2 min 18 s (0.30.2).
- Over HTTP/2 every handed-over upload goes at once on one connection, so a
  photo's own time is its share of the line: "8 min per photo", "36 h
  left". `BufferUploads.pace()` counts the bytes of all of them over three
  minutes; `sendingSeconds` and the speeds recorded use it (0.30.3).
- A photo counts as sent once at bufr.cc. "Waiting on the server" (Queue)
  is what the NAS has not fetched yet.
- Settings: a "Server" section (called "Buffer server" until 1.0.6), address
  and key, default address https://bufr.cc.

## Photos by day, chosen by hand (0.31.0, David, 18 November 2026)

- While the card is in, the Photos page shows every photo on it (one square
  per frame, the JPG of a pair), in a section per day: newest day first,
  earliest photo first within it (`PhotoDays`). The title is the phone's
  own full date form ("Monday 20 June 2026"; David first asked for "20th",
  then dropped it), on its own line so it is never cut; the count and
  "Select all"/"Deselect all" under it.
- A blue tick top left on each square is `ImportRow.ticked`, for every file
  of the frame (`AppModel.setTicked`). "Save selected photos" saves the
  ticked ones, photos copied before included (copied again). New photos
  start ticked, ones copied before not.
- A slide that starts sideways on a square selects (or deselects, when it
  starts on a selected one) everything from where it began to the square
  under the finger, in the page's order; moving back restores the rest.
  Scrolling is off during it; in the top or bottom tenth the page moves
  three squares at a time. Up or down at the start scrolls, as in Photos.
- Days fold on a tap of the title, remembered in `photoDaysOpen`; days
  whose photos were all copied before start folded, and their pictures are
  made only when opened. Simulator: `--tab photos --show-card <folder>`.

## Queue rows that stay put (0.31.1, David, 18 November 2026)

- The Sending rows animate on `meter.order`: one done fades and the rest
  slide up; their separator starts at the row's left edge. Uploads picked
  up again after a reopen are listed in the queue's order, not a set's.

## HeroUI's blue (0.31.2, David, 18 November 2026)

- The phone app's accent is HeroUI's default blue, #0485F7
  (`Color.heroBlue`, and the AccentColor asset for what the system draws).
  The Sending bars are that blue, solid, with the words white where the bar
  lies under them (`SendingRow`).

## Day cards, nothing selected to start (0.31.3, David, 18 November 2026)

- On the phone every photo starts deselected; "Select all photos" above
  "Save selected photos" selects the card's every photo.
- Each day is a card: its title row ("17 Nov 2026", the template "dMMMy" in
  the phone's order, since the medium style can be all numbers) with one
  button, "Select 67" or "Deselect 67", then its photos.
- The slide works in screen coordinates for both the finger and the
  squares: a named coordinate space put it a row off.

## Photos held when the camera has no offset: replaced (0.31.8)

- 0.31.4's hold is removed (David, 18 November 2026: "i always want the
  choice"; his card on Amanda's phone could never be saved). See below.

## Six at a time to the buffer (0.31.5, David, 18 November 2026)

- `sendThroughBuffer` hands over 6 photos at a time, not 30: over one HTTP/2
  connection all handed-over uploads go at once, and starved ones timed out
  and started again ("57% then back to 11%"). A stalled upload now waits
  600 s before the phone starts it again. Watch the record for slower
  sending while locked: each batch of 6 needs the phone to wake Squeaky.

## The buffer bar reaches 100% (0.31.7, David, 18 November 2026)

- A photo going to the server fills its bar on `StepWeights.buffer`
  (sending is all of it), so it reaches 100% ("62% is the maximum value I
  see before the image disappears").

## The choice, no duplicates, lists at bufr.cc, the red line, locations in Photos (0.31.8, David, 18 November 2026)

- Save selected photos is on whenever photos are selected, whatever their
  camera's offset. The panel before saving says "12 photos have no camera
  time offset. They will be saved without a location."; the Photos page's
  reason line adds "Show the offset code in Settings and photograph it with
  that camera." while such photos are selected. Never hold a photo back
  from saving without giving the choice (David: "i always want the choice").
- No duplicates: just before copying, each selected photo is checked
  against this device's record, the sync lists kept here and the HIF list
  (`alreadyCopied`); those are left out and unticked: "8 photos already
  copied, not copied again." Photos copied before without a location
  included: Locations in Photos (below) is the way to place them.
- Sync lists at bufr.cc: `syncThroughBuffer` reads both, adds them to the
  copy kept here (`keepServerCopy`: never replaced, only added to), and
  writes back when something is new. Run first in `shareWithServer` (as
  Squeaky opens, after each save and batch) and before each card is read,
  at most 10 s ("Reading the sync list from the buffer server"). Reached, it
  clears the sync line's problem. Card reading itself stays local.
- The red line (`InternetState`, `InternetLine`): fixed at the very top,
  over every tab on the phone (`safeAreaInset` on the TabView). "No internet
  connection" from the device's network state; "The internet connection is
  unstable" from `NetHealth`: the track service, the server (status, lists,
  uploads) and map tiles report each request; two network failures within
  a minute, until two requests in a row get through (David: "the app should
  tell us when the internet is unstable/not connected", "in red", "stays
  visible when scrolling").
- Locations in Photos (phone, `LibraryLocations`, David: "much cleaner"):
  photos in the Photos app with no location, taken from two days before the
  first track on, whose original is a JPG from a camera Squeaky knows with
  its offset set (the phone's person's, else Others'), get the location
  their time falls on, set on the photo already there
  (`PHAssetChangeRequest.location`, 100 a batch; the iPhone asks to allow
  each). Photos keeps it in its own record; the file inside is not
  rewritten. Each photo's clock reading is read once and kept in
  `libraryread.json` (originals in iCloud only are not fetched). Full
  access to Photos is asked only from the button "Add locations to photos
  in Photos"; once given it looks by itself whenever the tracks change,
  with the card out. Copies already on the server keep no location.

## Ticks, the panel's map, offset code photos, days in two (0.31.9, David, 18 November 2026)

- Every photo already copied, by any device known, shows the green tick as
  soon as the card is read (`isSaved`), not only those copied since: "there
  was nothing showing".
- The panel before saving shows the latest track's map (`TrackLargeMap`,
  shared with the large map page, made at its size) with the map credit.
- Photos of the offset code are left out of the list (`offsetCodeFrames`, by
  frame): never shown, copied or sent. A reading
  that changed the record adds "Offset updated for <model>" to
  `offsetNotices`, shown under the red line inside Squeaky (`NoticeLines`),
  never a system notification, until closed.
- A day with photos copied and not is two cards: "<day>" with every photo
  not copied yet, then "<day>-copied" with a green tick in its title, folded
  to start; every fully copied day has the tick; all copied, one card again
  (it keeps the copied card's fold state).
- `Phone/install_phone.sh` takes `PHONE=<id>` for the phone on the cable
  when another one is about over Wi-Fi.

## Squeaky in Chinese (0.31.10, David, 18 November 2026)

- On an iPhone set to Chinese the app is named Squeaky ("photos along the
  way", David's pick of three), under its icon, in Settings and in the
  Photos permission texts (`zh-Hant.lproj/InfoPlist.strings`). Everywhere
  else, and in the words inside the app, it stays Squeaky.

## Which photos got a location (0.31.11, David, 18 November 2026: "i've no idea which ones they were")

- "Add locations to N photos" opens `LibraryPhotosPage`: each photo with
  its date and time and the place it will get (OpenStreetMap, else the
  coordinates), and "Add locations" at the bottom. "Locations added to N
  photos in Photos" opens the same page for the photos the last batch
  changed, kept in defaults (`libraryAdded`) until the next batch.

## Architecture

- `SqueakyCore` is the domain and knows nothing about the interface.
- `SqueakyUI` holds the model, phone-only since 0.34.13. The phone's screens
  are in `Phone/Squeaky`.

## Working on it

- Each stage: describe its design, wait for his approval, then build it.
- Never open the app, or anything else, on his screen without asking first.
- Never delete anything on his computer, not even copies or scratch files
  made here (his rule, 16 October 2026). Ask in the chat first. The one
  exception he gave: each new build replaces the previous one in `build/`.
- Raise `appVersion` in `Sources/SqueakyCore/Version.swift` with every change
  that is committed or installed, the phone's included, and start the
  commit subject with that number (David, 16 November 2026: six phone
  changes went out as 0.28.0 and he could not tell he had the latest).
- Commit locally as often as it is worth, and push to GitHub without asking
  (David, 6 November 2026: a push here only saves versions; nothing goes
  live from it). Installing a new build on the phones still needs his yes.
- British spelling. No em dashes.

## Notes

### Squeaky scope: send and check once

Squeaky's job ends with the send and its first check on arrival. David, 5 Nov 2026: "we're not building a continued integrity tool". No later look at the NAS to decide anything.

**Why:** the NAS has RAID plus a nightly remote Hyper Backup, and David plans to sort the photos later, deleting or renaming files and folders, so later checks would misfire.

**How to apply:** decisions about photos already sent rest on Squeaky's own record of the send, never on what the NAS holds now. Related: [[squeaky-state]].

### Squeaky: push without asking

On Squeaky, push without asking (David, 6 Nov 2026: "since push does nothing
more than save versions on this project, dont ask me for push on this
project only").

**Why:** GitHub holds Squeaky's versions and nothing goes live from a push,
unlike his Cloudflare sites where a push to main is a release.

**How to apply:** after a Squeaky commit is built and tested, push it
without a question. Still ask before installing a new build on the phones
or uploading to Apple. Every other project keeps the push
question. Claude Code's own safety check treats a push as a release, so
`.claude/settings.json` here allows `git push` (12 November 2026, his
yes). The project lives in ~/Apps/squeaky since 24 November 2026. Exception to [[david-plan-then-ask-to-push]] and
[[keep-wine-no-push-without-word]].

### Notes only in cross-project changes

Said 26 Oct 2026: in changes made across all projects, only Squeaky's notes are aligned, nothing else, unless David names it.

## Receiving tracks from the Geotrac watch app (Watch 0.2.0, Squeaky 0.32.0, David, 19 November 2026)

- The watch app is Geotrac, in the tracks project (`~/Sites/tracks/Watch/Geotrac`, moved 21 November 2026); its rules are in that project's brief. Its app id `df38ae45-bb86-4899-9ea8-c45147dfc5ee` (the public store listing, 0.34.10; the beta and sideloaded one was `14bdff03-...`) is `WatchLink.appId` here: change both together or never.
- Phone: Garmin's kit, Swift package `connectiq-companion-app-sdk-ios` pinned at 1.8.0, `-ObjC` linker flag, URL scheme `squeaky-ciq`, `gcm-ciq` in queried schemes, Bluetooth background mode. It works with the free signing (no entitlement needed). Settings, Watch, Choose watch opens Garmin Connect once; the picked watch is kept in UserDefaults `watchDevices`.
- Parts are kept in `Application Support/Squeaky/Watch/<id>/<n>.bin` (`WatchInbox`) and acknowledged one by one; the track is added when whole, as `watch-<start seconds>`, named "From David's fēnix watch" (the phone's person and the watch model's first word). It is used for matching at once. On the owner's phone it waits to upload and goes up with the next refresh, tried every five minutes while any wait.
- Family phones: `TrackShare`, MultipeerConnectivity service `squeaky-trk`, only between phones whose track service address is the same (a hash of it in the discovery info and the invitation). Each sends the watch tracks the other lacks; the receiving phone shows "Track received from David: date, length" with OK.
- Duplicates: `sameStartSeconds` is 20 (was 60). Of listed tracks starting within 20 s, the longest stays listed, the others are set aside (`Track.setAside`). geotrac.cc still uses 60 s and keeps the first: changing it belongs to the tracks project.

## Videos (0.33.0, David, 20 November 2026)

- MP4, MOV and CRM (Canon RAW video) are listed, selected, matched and saved
  like photos (`PhotoKinds.videos`).
- Videos are read and written by `NativeMetadata`: Canon keeps the CR3's
  CMT1 to CMT4 boxes in its videos, so the location goes into the padded
  CMT4 and every other byte stays the card's (`Layout.movie`, kept apart
  from `cr3`). A video with no such room is saved unchanged without a
  location, and the save line says how many. Without Canon's boxes the start
  time is the container's, in UTC.
- Untested on a real Canon video at 0.33.0: the self-test builds one
  (`SelfTest.videos`) with Canon's boxes appended. Check on the first real
  card.
- Squares show a frame (`MovieFrames.picture`), a play
  mark and the length bottom left ("10:07"). A CRM is purple with a broken
  video icon (0.33.1, David), never a picture. On the phone, videos go into
  Photos with the location given to Photos (it does not read CMT4); CRM never
  does.
- Holding a square on the phone opens a half-height panel (`Viewer`, 0.33.1,
  David): photos and videos larger, swiped sideways through every day in
  order, closed by swiping down. A video has a round black (90%) button with a
  white play icon in the middle and plays in the panel; a CRM shows purple.
  No context menu on the squares: in a List the menu lifted the whole day.
- A CRM and an MP4 of the same name and moment are one square, the MP4's.
- Someone else's card on the phone: its MP4 and MOV too, not its CRM.

## Geotag became Squeaky (0.34.0, David, 20 November 2026)

- Every name is Squeaky: the app, bundle ids (`com.webpty.squeaky`), modules
  (`SqueakyCore`, `SqueakyUI`), the phone project and scheme
  (`Phone/Squeaky.xcodeproj`, `SqueakyPhone`), and
  the folders, the keychain service, the phones' link service
  (`squeaky-trk`) and Garmin Connect scheme (`squeaky-ciq`), the test settings
  (`SQUEAKY_*`), and the location note ("GPS coordinates added by
  Squeaky.app"). Only the commit history says Geotag. The repo is
  github.com/webpty/squeaky. The watch app id is unchanged (it carries no name).
- The icon is David's cat (`Resources/AppIcon.png`, 1024, no transparency); the
  watch app is Geotrac now, in the tracks project. Chinese uses "Squeaky" too.
- The phones started empty: a new app; Geotag is deleted by hand once its
  queue is empty.
- The server photo folders (homes/david/Geotag, homes/amanda/Geotag) are
  David's to rename on the NAS.

## Phone panel, delete and selecting (0.34.2, David, 20 November 2026)

- The panel is tall enough for a portrait photo across its width, with a round
  red bin button below while the card is in. "Are you sure?" with Cancel and
  Delete in the middle of the screen; Delete removes every file of the square
  from the card (`AppModel.deleteFromCard`), the only thing Squeaky writes to a
  card. Copies already saved stay. The panel moves on to the next square.
- A video starts behind its picture and shows once its first frame is there.
- Each square watches its own picture (`PictureBox`) and square positions sit
  in `SpotBox`: neither redraws the page, which shook while a card loaded.
- Select is blue, Deselect purple (each day and Select all photos); a folded
  day's button is greyed out, and folding never changes what is selected.
- The panel (0.34.3, David): the shown square, then the next and previous,
  made ready large (`LargePictures`, the last nine kept); until then the grid's
  picture, enlarged, never black. A 40-point strip above the photo keeps it
  clear of the corners (the iPhone's own rounding, 0.34.7: never change a default) and holds "Photo deleted" / "Video deleted"
  for two seconds. Delete sits in 64 points below. The height follows what is
  shown: a portrait photo (2:3) or a portrait video (9:16) across the width.

## Buttons, grey, hiding what is saved, Photos checked (0.34.4, David, 20 November 2026)

- Every action on the phone is a real button (`WideButton`: full width, 46
  high, radius 12): Select all blue / Deselect all purple; Save selected blue
  and Save all teal side by side (`ViewThatFits`: stacked where the words are
  too long, French and Spanish); Clear red; others grey. Each group its own
  card, no titles. "photos" is gone from the button words.
- No "Done with this card" on the phone: no eject there; the card is let go
  of once every photo is saved, or when taken out.
- Dark mode is dark grey, not black (`Palette`: page 0.12, cards 0.20, panel
  0.25); every list row takes `Palette.card` (`cardRows`). Light is unchanged.
- "Hide already saved" (`hideSaved`, on to start, kept) replaces "Include
  previously saved": on, saved photos are hidden and cannot be
  selected or saved (`choosable`); off, they show, and saving them copies
  them again.
- The phone looks in the Photos library before adding a photo or video
  (`PhoneLibrary.index`: assets taken within two days of the card's span, by
  original file name, jpeg as jpg, and moment within 2 s, or 14 h without a
  zone); one already there is not added again, AirDrops included, and the line
  says "3 already in Photos, not added again." It still goes to the server.
  Needs full access to Photos, asked once.
- 0.34.5 (David): buttons are Apple's own (`WideButton` is a
  PrimitiveButtonStyle around `.borderedProminent`, large, tinted; grey is
  `Palette.greyButton`), never an invented shape; the panel's delete is
  Apple's round button. Button rows have 16 points on every side. Switches are
  green (`SwitchToggleStyle(tint: .green)` at the root). Select all sits in the
  saving card. The panel before saving says "None of the photos have a
  track..." or "12 of 40 photos have no track...", and offers "Save only
  those with a track" (`saveOnlyTracked`: the rest stay selected).
- 0.34.6 (David): the panel before saving says "Cancel" in red, not "Don't save"; its text is body, as the Photos page; "Save selected" is dimmed with everything selected.

## Where this is heading (David, 21 November 2026)

- The goal is apps installed properly through Apple's store (TestFlight or a
  private listing, not public) once David has a paid developer account; until
  then, the free account and cable installs.
- With that account: a separate Geotrac phone app (receiving watch tracks,
  sharing them between phones, uploading to geotrac.cc), sharing tracks with
  Squeaky through a shared container, so offline matching keeps working.
  Until then Squeaky stays the phone side of geotrac.
- The watch app is a geotrac thing: to be named Geotrac, its code moved to
  the tracks project (in that project's own session).
- 0.34.9 (David, 21 November 2026): the card out (taken out, ejected, or let go of and then taken out), the Photos page empties (`forgetCard`): photos, counts, owner, days; all read again when it is back. No Clear button. The sync line moved from Photos to Settings.

## Cards read once, Save selected orange (0.34.12, David, 25 November 2026)

- What was read from each photo on a card is kept (`CardReadMemory`,
  `cardread/<card id>.json` beside people.json), by its place on the card,
  size and modification date. The next time the card is read only photos not
  seen before, or changed since, are opened ("since you know this card had
  1900 photos last time, only 20 are new"); the rest come from the memory, so
  "Reading 0 of 20" counts only those. "Try again" on
  unsaved photos reads every photo afresh (`read(fresh: true)`). Raise
  `CardReadMemory.reader` whenever what is read from a photo changes, so
  every card is read afresh once. The first read of each card after 0.34.12
  still opens every photo. Untried on a real card.
- "Save selected" is orange (`WideButton(.orange)`), apart from Select all's
  blue and Save all's teal.

## Offset codes looked for once, the server list behind the photos (0.34.13, David, 25 November 2026)

- What looking for an offset code found in each photo is kept
  (`OffsetCodeMemory`, `offsetcodes.json` beside people.json, by the photo's
  key): only photos not looked at before are looked at, so a card with no new
  photos skips the step. A code found before was added to its camera then;
  its photo is only left out of the list again.
- Reading a card never waits for the list of saved photos ("don't block the
  flow by reading it"). The list is the backup of what was saved: read and
  written in the background as Squeaky opens, after each save and each
  minute while it failed; the ticks follow when it brings anything new
  (`applySavedList`). Only a phone with no copy of it (a new install) reads it
  as a card is read, behind the photos (`restoreSavedList`).

## Only SD cards are opened (0.34.14, David, 26 November 2026)

- A folder chosen with Open card must be an SD card: one holding a DCIM
  folder, its DCIM folder, or a folder inside DCIM (`SDCard.looksLikeCard`).
  Any other folder is refused with "This doesn't appear to be a card"
  (David's words). Before, Amanda's phone opened a folder on the NAS as a
  card, read 509 of her photos, added a camera for each model in them, and,
  the folder never being "taken out", never let go of it for the real card.
- Clean-up of that bug, silent (David: "this was a bug, no need to
  specify"): a remembered folder that is not an SD card is forgotten as
  Squeaky opens or while it is open (`CardWatch.dropNotACard`,
  `forgetNotACard`), its photos off the page and its name off the SD cards
  list; once, every camera with no time offset is removed
  (`removeCamerasWithoutOffset`, defaults `offsetlessCamerasRemoved`); a real
  one comes back with the next card that has its photos.
- 0.34.15: 0.34.14 took a card being taken out for a folder that is not a
  card (an unreadable folder has no DCIM folder either) and forgot it and
  whose it was, on both phones. Only a folder that can be read and holds no
  DCIM folder is dropped now (`SDCard.surelyNotACard`); a card taken out is
  let go of as before.

## Mark as copied (0.34.16, David, 26 November 2026)

- "Mark as copied" (grey, under the save buttons) records the selected
  photos as copied on the phone (`markCopied`): nothing is copied or added to
  Photos, the green tick appears, "Hide already saved" hides them. For photos
  copied before Squeaky's record: Amanda's phone held only 77 of David's card
  (all from 25 November, 15:40), and saving the rest again would bring back
  photos she had deleted in Photos ("as soon as the photos are copied she
  manages them and deletes all the ones she doesn't like").
- It never writes over a record it cannot read; it says so instead. Saving
  still does: `save` starts from `(try? history.load(...)) ?? []`, so a record
  that fails to read once is replaced by that save's photos alone. Not proven
  to be how Amanda's record lost its older entries; worth fixing.

## Saving straight away; one track for overlapping copies (0.34.17, David, 26 November 2026)

- The panel before saving is removed ("since we can now add the gps
  coordinates post import"): Save selected and Save all copy at once
  (`saveSelected`). Photos without a track go without a location and are
  placed later with Add locations. Gone with it: the latest track's map, the
  counts without a track or a camera offset, "Save only those with a track",
  and the panel that came up by itself after a card was read. Nothing is
  saved until chosen by hand.
- Copies of the same track are one: starting within 20 s, or sharing at least
  80% of the shorter one's minutes (`TrackLibrary.sameTrack`), whatever their
  starts. Garmin and Strava trim and smooth the track Geotrac saved, so their
  copy starts elsewhere and its line differs slightly. The watch's own track
  stays listed (its points as recorded), else the longest; the rest are set
  aside, worked out afresh each time, and photos are matched against the
  listed one only. geotrac.cc's own list still holds both: the tracks
  project's to change.

## "This is a card", and removing a card (0.34.18, David, 27 November 2026)

- A folder with no DCIM folder, chosen with Open card, brings the alert
  "This doesn't appear to be a card" with Cancel and "This is a card"
  (Patrick's dashcam card may have none). "This is a card" opens it and keeps
  its id in `cardsByChoice` (`CardWatch.markAsCard`), so the clean-up of
  0.34.14 never drops it.
- Settings, SD cards: Remove (red) beside Change, for a folder taken as a
  card by mistake (`CardWatch.remove`, `AppModel.removeCard`): the folder is
  forgotten with its owner, name and card memory, and its photos leave the
  page. The record of copies is untouched, so photos copied stay copied.
  Dimmed while that card is being saved.

## Patrick and Gilbert (27 November 2026)

- Each has a reading key on the track service and a sender key on bufr.cc
  (homes/patrick, homes/gilbert), live and checked; the key files are in each
  project's `.keys/`. Patrick tries Squeaky for a week with his dashcam and
  his DJI Mini 4 Pro, away from David.
- A new phone joins the free signing only when it is on the cable while the
  phone build is made: his phone needs that build, which then serves the
  other two as well.
- Set aside for now (David): a time zone setting for cameras that write none
  (the T3i).
- Untried: a dashcam card, DJI files (DNG raws are left on the card; the
  drone's own GPS in its videos is not read), Nikon JPGs (the P950).

## Use Geotrac's tracks (0.34.19, David, 27 November 2026)

- Settings, GPS tracks service: "Use Geotrac's tracks", off by default
  (`useGeotracTracks`). Off, the phone asks the service for no tracks, takes
  none from the family's phones (`TrackShare`), and shows and matches only
  tracks imported on it (`source == .file`). The same on every phone, the
  owner key's included (0.34.20).
- Asked once, "Use Geotrac's tracks?" with No and Yes, as soon as Squeaky
  opens after the install, after the mobile data message
  (`geotracTracksAsked`). Until 0.34.20 both waited for a notification
  question Squeaky never asks at launch: two minutes on a new phone.
- Untried on a phone at 0.34.19.
- Where it is heading (David): Geotrac with many users, each with their own
  tracks, able to share them with others. That is the tracks project's work;
  this switch then becomes a choice of whose tracks.

## Tracks page and Import only where they apply (0.34.21, David, 27 November 2026)

- The Tracks page is hidden while "Use Geotrac's tracks" is off; turning it
  off while on that page moves to Photos.
- Import is shown only with a key that may add tracks (the service's owner
  role); with a read-only key or none it is removed, not greyed out.
- Settings, Watch still shows while the switch is off.

## TestFlight, and the identifier "squeaky" (0.34.22, David, 27 November 2026)

- David has a paid developer account: the team KMB36MW5KY, the same id as the
  free one, now an Individual team. Cable builds now last a year, not 7 days.
- The bundle identifier is `geotrac.squeaky` (David: nothing on the Apple
  account is to mention webpty, and "do you need so many dots?"; `squeaky`
  alone was taken by another developer). He registered it by hand: Xcode signs
  with the team's wildcard profile and never registers it. The keychain service
  is `squeaky`. iOS takes it for a new app: the old com.webpty.squeaky is
  deleted by hand on each phone once its queue is empty; the keys are typed
  again, the copied list and offsets come back from the server, each card is
  read in full once. The App ID "XC com webpty squeaky" can then be removed
  from the account.
- The first TestFlight upload is 1.0.0 (David); small changes then raise the
  last digit as before. The store name is "Squeaky Photos" ("Squeaky" is
  another developer's); the name under the icon stays Squeaky.
- Every upload to App Store Connect needs David's yes first ("Upload 1.0.5 to Apple?"), each time (28 November 2026). Pushes to GitHub still need none.
- TestFlight replaces cable installs: `Phone/upload_testflight.sh` archives
  and uploads through Xcode's own sign-in (no key); the build number is the
  commit count; `ITSAppUsesNonExemptEncryption` is false. Each build works 90
  days. Unlisted App Store distribution was weighed and left for when Squeaky
  changes less often (every update reviewed).

## App Review check (1.0.1, David, 27 November 2026)

- `Phone/Squeaky/PrivacyInfo.xcprivacy`: settings (CA92.1), file dates of
  the chosen card and Squeaky's own files (3B52.1, C617.1); no tracking,
  nothing collected declared. Add a
  reason whenever new code uses another API on Apple's required-reason list.
- The Photos full-access text names both uses (locations, and never adding a
  photo twice); Bluetooth names the Geotrac watch app.
- Map lookups at OpenStreetMap say "Squeaky/<version> (https://geotrac.cc)".
- Before a store release, not TestFlight: a privacy policy page, the App
  Privacy answers (photos pass through bufr.cc, David's server), screenshots
  and a description.

## Keys in panels, confirmations, no direct server access (1.0.2, David, 28 November 2026)

- Removing anything asks first, from its button, Cancel and Remove in red
  ("confirm everywhere"): an SD card, either key. Deleting from the card
  already asked.
- GPS tracks service and Buffer server: the address and key rows, an edit
  icon at the end of the key's row opening `KeyPanel` (address, key, Apple's
  own Paste button while the clipboard holds text, a bin top right that asks
  before removing the key, Cancel and Save). No Change or Remove buttons, and
  no tick at the top of Settings any more.
- No direct access to the server: every photo goes through bufr.cc and the
  NAS fetches it; the sync list and offsets go through bufr.cc only. A
  folder chosen before is let go of at launch. With no server key, sending
  waits and says so.
- Untried on a phone at 1.0.2.

## Sync lists at bufr.cc, and errors in red (1.0.3, David, 28 November 2026)

- Until 1.0.6 bufr.cc kept sync lists only under a "~Geotag" folder, so
  Squeaky filed them there; once per person it takes in the lists kept under
  home/Geotag before the rename.
- Errors show in a red section at the top of Settings, one line each (GPS
  tracks service, buffer server, sync list, watch), with a copy icon in its
  corner that copies them all (David). The status lines no longer carry them.

## Key accepted as a notification (1.0.4, David, 28 November 2026)

- No status line under the keys when they work ("Saved. Key accepted." and
  the service's key kind and track count are gone): saving a key that works
  posts a notification, "Buffer server key accepted" or "GPS tracks service
  key accepted". Failures go to the red section; the wheel line shows while
  checking.
- The Key row (1.0.5, David): "Key saved", the green tick and "Edit"; with no
  key, "Key" and "Add". Either opens the panel.
- The sync list in the Buffer server section (1.0.5, David): "Sync list" with
  "1,234 items" (photos and videos alike, so items), and "Last update" with
  the day ("28 Nov 2026", the phone's own order); which device wrote it is no
  longer said, the Mac being gone. "Not synced yet" before the first.

## 1.0.6: cleanup, the server, Locations (David, 1 December 2026)

- About 2,300 lines of unused code removed: the Mac-era features and direct
  NAS sending. The phone removes its old NAS address, user name and password
  on first launch.
- The app no longer names any NAS folder. Uploads go to bufr.cc's v2 API
  with only the day folder and file name (`PUT v2/photos`, `X-Path` like
  `2026.11.17 Ronda/IMG_0001.JPG`); the sync lists go by name only
  (`v2/lists`, `saved.json`, `cameras.json`). bufr.cc decides where things
  land: `homes/<NAS user>/Squeaky/...`, the NAS user being set per person on
  bufr.cc's Settings page. The old Geotag-era lists are still taken in once
  through v1.
- In the app, "Buffer server" is called "Server" everywhere.
- The Tracks page became Locations, same icon, shown to everyone. With
  Geotrac's tracks on it has two parts at the top, Tracks and Places
  (Apple's segmented control since 1.0.9); with them off, Places alone.
- Places: "Record this place" saves the phone's location as a dot with its
  time, named by OpenStreetMap, kept on the phone only (`spots.json` beside
  the people list), removed with a confirmation. Location access is asked
  the first time it is needed, while the app is open; refused, an alert
  links to the phone's Settings.
- Add location on the Photos page, for the selected photos: a centred alert
  offers "Here, now" (which also records the place) or one of the latest
  eight places. Those photos are saved there, ahead of the tracks; a photo
  whose camera wrote its own location keeps it. Places are never given to
  photos by time.
- Still to decide with David: adding a location to photos already saved.

## 1.0.7: cameras shared by serial number (David, 2 December 2026)

- Each camera without an offset shows "Set" in Settings, which opens the
  offset code; Other cameras had no way to it.
- Watch tracks are no longer named "From 's fēnix watch" (the phone's person
  has no name): "From the fēnix watch", old ones renamed at launch.
- The camera body's serial number (EXIF BodySerialNumber, 0xA431) is read
  from every photo (`ScannedPhoto.serial`, `CardReadMemory.reader` 2, so every
  card is read in full once). A camera is known by it: two bodies of one
  model are two cameras, told apart in Settings by the serial's last four
  digits. A camera known by model alone takes on its number.
- bufr.cc keeps one camera list for every key on it (`v2/shared`,
  `cameras.json`, bufr.cc 0.5.0): each camera by serial, its newest offset,
  and whose it is (the person's NAS user name, from `v2/status` `person`).
  `syncSharedCameras` reads it as Squeaky opens, after each save and offset
  change, and after a card is read (in the background); newer offsets are
  taken for any camera here with that serial, Other cameras included. An offset
  code photographed with Amanda's camera on David's phone reaches her phone.
- A card that is someone else's is named after its cameras' owner, the name
  capitalised: "Belongs to Amanda" (Settings), "Card belongs to Amanda"
  (Photos). Owners are claimed only by the owner's own phones.
- A server without `v2/shared` answers 404: taken as no list yet.

## 1.0.8: a place for photos already in Photos (David, 10 December 2026)

- Places has "Add location to photos": Apple's photo picker on the Photos
  library (full access asked first), then the centred "Add location" choice
  ("Here, now" or one of the latest eight places). The place is set on the
  photos in Photos (`PHAssetChangeRequest.location`), each at its own
  creation time; a photo with a location already keeps it, and the line says
  how many. Copies already on the server are not changed.
- The panel of photos about to get a location from the tracks is held by
  `LibraryLocations.showing` and shown by the Photos page: held by the
  button's section, it closed when the section was redrawn after a save.

## 1.0.9: Apple's glass back (David, 15 December 2026)

- Apple's own Liquid Glass stays wherever Apple puts it. The Tracks and
  Places switch on Locations is Apple's segmented control again (it was a
  flat capsule under the old no-glass rule). Nothing else in Squeaky was a
  flat copy: its buttons were always Apple's own.

## 1.0.10: Photos access only when first needed (David, 15 December 2026)

- Squeaky no longer asks for access to Photos as it opens. The move of
  photos left in Files from before 0.29.15 still runs at launch, but the
  adding to Photos waits until the person has answered the Photos question
  (`PhoneLibrary.addDecided`); it runs again after each save.

## 1.0.11: notifications off by default (David, 15 December 2026)

- Settings has a Notifications switch, off by default
  (`notificationsOn`). Squeaky asks the iPhone only when it is turned on;
  refused, the switch goes back off and an alert links to the iPhone's
  Settings. Nothing is posted while it is off, and posting never asks.
