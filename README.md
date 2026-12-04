# Iran Bus Tycoon — Prototype 0.3

Godot 4 starter prototype.

## Run
1. Open Godot 4.3 or newer.
2. Open this folder by selecting project.godot.
3. Run the project.

## Included
- Portrait layout.
- East Azerbaijan as first playable province (stylized placeholder).
- City/station points with different slot counts.
- Tap an unbuilt point to construct a station.
- Drag between built stations to preview and construct a road.
- Road costs are calculated by distance and charged only on release.
- Invalid releases and returning to origin cancel.
- Prototype starter funds.

## Limitation
Map geometry and city coordinates are illustrative placeholders. This is not a finished game.


## Map data attribution

Province boundaries derived from `Iran-geojson-map-boundaries` by ssepehrnoush, sourced from OpenStreetMap contributors via Mapzen. Boundary data is licensed under ODbL 1.0. Attribution: © OpenStreetMap contributors — https://www.openstreetmap.org/copyright. See the upstream dataset license for obligations.


## Gameplay prototype 0.3
- Build station slots in East Azerbaijan by tapping an unbuilt city marker.
- Connect two built stations by dragging between them; the road cost is charged only on release.
- Once a road exists, purchase a bus from the on-screen bus button.
- The prototype bus runs back and forth along the first built road and adds prototype ticket income at each endpoint.
- Bus purchase cost: 2,500; prototype fare income: 180 per endpoint arrival.

These are temporary balancing values. Bus assignment to selectable routes, schedules, passenger demand, and a full fleet management screen are not implemented yet.


## Android build status

Android export is configured for ARM64 (`com.zekamedia.iranbustycoon`, version `0.1.0`, version code 1). On 3 December 2026, the latest branch commit passed the Android CI release job: Godot import, save/load test, signed APK export, APK signature verification, package/version checks, and APK validation. The pull-request CI also passed the startup smoke test and Android permission audit; the audit report listed only the package identifier and no requested Android permissions.

This verifies the automated build checks only. The signed APK has **not** yet been installed and runtime-tested on physical Android devices, and Myket has not reviewed or approved it. Do not describe this prototype as Myket-ready or as a finished game.

## Privacy

The current prototype is designed to work offline. Its current save data is stored locally in the app's private storage; the Android export preset disables the Internet permission. See the [Persian privacy policy](docs/privacy-policy-fa.md) and [Myket release checklist](docs/MYKET_RELEASE_CHECKLIST_FA.md). These documents describe the inspected prototype and must be updated if data collection, networking, ads, analytics, or purchases are added.
