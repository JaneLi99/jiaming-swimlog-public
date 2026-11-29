# Jiaming’s SwimLog

A personal iOS app for viewing swimming workouts from Apple Health. SwimLog uses HealthKit for read-only access and offers illustrated themes, swimming statistics, trends, and a virtual swim journey.

## Features

- **Overview:** Review month, year, or all-time totals, including distance, swims, pace, time, and active calories. Browse workouts on the calendar and see swimming days in the activity grid.
- **Swim journey:** Compare your lifetime distance with illustrated Toronto–Beijing, Toronto–Ottawa, and Toronto–Muncie routes. Tap the map to zoom and pan. Each completed crossing starts a return leg; the marker is an approximate illustration, not a real swimming route.
- **History:** Expand a month to view individual workouts, including recorded distance, duration, pace, calories, and strokes when available.
- **Progress:** View lifetime records and monthly charts for distance, average pace, and swim count. Charts show six months by default and can expand to twelve.
- **Settings:** Choose between the Lulu & Lumei and Jiaming’s Style themes, connect or refresh Apple Health, or explore using sample data.

## Requirements

- A Mac with Xcode and an iOS 18.2 or later SDK.
- An iPhone running iOS 18.2 or later for Apple Health data. A simulator can be used to explore the app with sample data.
- An Apple developer account and a signing team configured in Xcode for running on your own device. HealthKit access also requires the appropriate entitlement and provisioning setup.

## Artwork

Image files in the asset catalog are kept locally and excluded from Git. The asset catalog metadata refers to these files, so a fresh checkout needs compatible images placed at the paths named in each `Contents.json` before building. Keep a separate private backup of your artwork.

## Run the app

1. Open `Jiaming-SwimLog.xcodeproj` in Xcode.
2. Select the **Jiaming-SwimLog** scheme and an iPhone or simulator.
3. For a physical device, select your team under **Signing & Capabilities** and adjust the bundle identifier if needed. Make sure the HealthKit capability is enabled for your signing configuration.
4. Build and run. In **Settings**, tap **Use sample data** to explore, or **Connect / refresh Apple Health** to request access to swimming workouts.

HealthKit may not be available on every device. If no workouts appear, check that swimming workouts have synced to Apple Health and review the app’s Health permissions. Pull down on Overview or History, or use the refresh button in Settings, to reload workouts.

## Data and calculations

SwimLog requests read access to workouts, swimming distance, active energy, and stroke counts. It does not request permission to write health data. Workouts are queried from Apple Health when connected and refreshed; the app has no account or backend. Sample data is separate from Apple Health.

Session pace is workout duration divided by distance, expressed per 100 meters, and can include rest time recorded in the workout. Aggregate pace uses total valid duration divided by total valid distance. Workouts without a valid distance are excluded from pace calculations.

The journey uses fixed comparison distances and hand-drawn maps; it does not calculate real routes or track your location. The current-year activity grid shows the past 12 months, while choosing an earlier year shows that calendar year.

## Project layout

- `Jiaming-SwimLog/Views/Tabs/` — Overview, History, Progress, and Settings screens.
- `Jiaming-SwimLog/Views/Components/` — calendar, journey, activity grid, and charts.
- `Jiaming-SwimLog/Models/` and `Services/` — workout calculations and HealthKit access.
- `Jiaming-SwimLog/Assets.xcassets/` — themes, stickers, and illustrated maps.
- `Jiaming-SwimLogTests/` and `Jiaming-SwimLogUITests/` — Xcode test targets.

Run the test targets in Xcode with **Product → Test**. HealthKit access and the appearance of the UI should also be checked on a physical device.
