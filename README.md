# Dozy: a watch pet that grows while you sleep

![Dozy at every age, asleep, drowsy and happy](pet-preview.png)

Your Apple Watch already records your sleep. Dozy reads it and turns each night into growth.

- **Growth:** up to 100 points a night. Reaching your sleep goal gives most of it; deep and REM sleep give the rest.
- **Stages:** Baby, Kid, Teen, Grown-up. At about 85 points a night your baby is grown up around night 30. In between, it grows a little every night.
- **Kind by design:** a bad night means less growth. The pet never shrinks, gets sick or dies.
- **Private:** sleep is read on the watch and copied only to your own iPhone. Dozy has no server. If you join Friends, Game Center gets your weekly points only.

Tap your pet for a cuddle. Tuck it in under a blanket until 6 a.m. or wake it early. Both actions are just for fun and never affect sleep records.

## The iPhone app

Dozy on the iPhone shows your pet, your last 7 or 30 nights and your average sleep. The watch is in charge: open Dozy there in the morning and the iPhone updates by itself. To install it, choose the **Dozy** scheme and your iPhone in Xcode, then press Run.

### Friends

Friends compare weekly growth points through Game Center. It's off until you tap Join, and only your Game Center name and points are shared. Points stop at the sleep goal, so oversleeping doesn't help.

It needs the paid Apple Developer Program and a one-time setup in App Store Connect: create the app with the bundle ID `com.dozysleeppet.k7q2x`, then add a **recurring** Game Center leaderboard with ID `weekly_growth`, integer scores, high to low, best score, lasting and restarting every 7 days.

## Run it on your watch

You need a Mac with Xcode (one that supports your watchOS version), your iPhone, its cable, and your watch (watchOS 10 or later).

1. Unzip the folder on the Mac and open `SleepPet.xcodeproj`.
2. In Xcode's settings, open the accounts section and sign in with your Apple ID.
3. Click the blue SleepPet icon, then **Signing & Capabilities**. Choose your team for **both** targets, "Dozy Watch App" and "Dozy".
4. Connect the iPhone by cable, unlock both devices and tap Trust. Turn on **Settings > Privacy & Security > Developer Mode** on the iPhone and the watch. Each one restarts.
5. At the top of the window choose the **Dozy Watch App** scheme and your watch, then press Run. The first install can take several minutes.
6. On the watch, allow Dozy to read Sleep.

With a free Apple ID the app stops opening after 7 days until you run it from Xcode again. It is also unconfirmed whether free accounts may use Health data on the watch. If step 3 shows a red error mentioning HealthKit, you need the paid Apple Developer Program for real sleep data; the simulator still works.

To try it without your watch, pick any Apple Watch simulator instead. No Apple ID is needed.

**See it grow right away:** scroll to the last page and tap **Try a night**. This uses a pretend pet and leaves yours alone. It only appears in builds run from Xcode.

## Install it without a Mac (TestFlight)

GitHub's Mac can sign Dozy and send it to TestFlight. This needs the paid Apple Developer Program, an app record in App Store Connect, and three repository secrets under **Settings > Secrets and variables > Actions**:

- `ASC_KEY_ID`: the ID of an App Store Connect API key with the Admin role
- `ASC_ISSUER_ID`: the issuer ID shown above the list of keys
- `ASC_KEY_P8`: the full text of the key's `.p8` file

Run **Actions > Apple setup** to register the app IDs. Create the app in App Store Connect, then run it again to add the friends leaderboard. After that, run **Actions > TestFlight** for each new version. Never put the key in the code or a chat.

## See it without a Mac

Every code push builds Dozy on GitHub's Mac and photographs it in the watch simulator. Open the **Actions** tab, choose the latest run and download **screenshots** at the bottom.

## If the pet isn't growing

- Wear the watch to bed with sleep tracking turned on in the watch's Sleep settings.
- On the iPhone, open Health, tap your profile picture, then Apps, then Dozy, and check that Sleep is on. Apple doesn't tell apps when this is off.
- Open Dozy at least once a week. The watch only keeps recent sleep data.
- Deleting the app deletes the pet. There is no backup yet.

## Code

- `SleepPet/Core`: growth rules and the pet's drawing, with no Apple-only code
- `SleepPet/SleepReader.swift`: reads sleep from Apple Health
- `SleepPet/PetStore.swift`: saves the pet and triggers the morning growth
- `SleepPet/PetSync.swift`: copies the pet from the watch to the iPhone
- `SleepPet/Views`: the three watch screens
- `Phone`: the iPhone app
- `Tools/checks`: tests for the growth rules and history, run with `swiftc SleepPet/Core/*.swift Tools/checks/main.swift -o /tmp/checks && /tmp/checks`
