# Jiaming's SwimLog v1.0.1
Personal, read-only swimming analytics. No backend or account. GitHub Pages hosts code, never your workout files. Apple Health remains the source of truth.

## Local setup
Install Node.js LTS and VS Code. Open this folder in VS Code, then use its terminal:

```sh
npm install
npm run dev
```
Open the URL Vite prints (usually http://localhost:5173). For production run `npm run build` and `npm run preview`.

## Try synthetic data
In Import select `tests/sample.json` or `tests/sample.xml`. Choose November 2026 or All time. Expected: 2 swims, 3 km, 1500 m average distance, 2:40 per 100 m weighted pace, 1h 20m total. Import both; count should remain 2. Clear sample data before importing your own.

## Import real data
On iPhone: Health > profile > Export All Health Data > Save to Files. In SwimLog Import select the ZIP. XML is processed incrementally; only swimming workouts are stored in IndexedDB. Missing distances are excluded from distance averages and pace. Pace uses recorded workout duration (which may include rests), divided by distance. The app merges by exact normalized start/end times, so records with altered timestamps or overlapping duplicate sources may need further reconciliation. Calendar grouping uses the device time zone. Imported deletions in Apple Health are not mirrored: clear and reimport to rebuild. No health-write API is used.

## GitHub Pages
Create a public repository named jiaming-swimlog. Push the project source, including hidden `.github` folder, to its main branch. Never commit your health export or backup. In repo Settings > Pages choose GitHub Actions. The bundled workflow builds and deploys. Open the resulting HTTPS URL on iPhone Safari, then Share > Add to Home Screen. Import directly in the installed web app if using it; Safari storage may be separate. Offline shell is provided by a service worker; verify offline after an initial successful online visit.

## Future Shortcut synchronization (experimental only)
Built-in Shortcuts Find Health Samples is not confirmed to return complete workout sessions. Swimming-distance samples alone are insufficient to reliably count sessions or calculate pace. A HealthKit-enabled exporter that exposes complete swimming workouts may be needed. Check its pricing and privacy permissions before using it. Grant read-only access where possible.

The app accepts normalized JSON through Import. It also supports a launch-time URL fragment `#workouts=` followed by URL-encoded JSON in the same shape as tests/sample.json. Fragment data is not included in HTTP requests, but may remain in Shortcuts history or browser history, so use only synthetic data for handoff tests initially. The app removes the fragment after reading it. A Shortcut can use Open URLs with the assembled address; test whether it opens the correct storage context on your iPhone. No actual exporter or automation is bundled. No automatic sync on app launch yet. Large imports should use files, not URLs.

## Validation status
The core statistics and deduplication are unit checked with synthetic data. The environment cannot access npm, so the full build, XML/ZIP runtime, iPhone storage, service worker and live exporter are not verified. Run the above checks locally before relying on results. Keep backups as needed; clearing local storage does not affect Apple Health.

## Personal app icon
Replace `public/icon.png` (192 × 192) and `public/icon512.png` (512 × 512) with square PNG versions of your swimming photo. The existing icons are placeholders. A public GitHub Pages deployment makes these images publicly accessible. After changing icons, update the service worker cache version and reinstall the home screen shortcut if needed. Back up cached workouts first.
