# Iran Bus Tycoon — Prototype 0.1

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
Map geometry and city coordinates are illustrative placeholders. This is not a finished map or Android release.


## Map data attribution

Province boundaries derived from `Iran-geojson-map-boundaries` by ssepehrnoush, sourced from OpenStreetMap contributors via Mapzen. Boundary data is licensed under ODbL 1.0. Attribution: © OpenStreetMap contributors — https://www.openstreetmap.org/copyright. See the upstream dataset license for obligations.


## Gameplay prototype 0.3
- Build station slots in East Azerbaijan by tapping an unbuilt city marker.
- Connect two built stations by dragging between them; the road cost is charged only on release.
- Once a road exists, purchase a bus from the on-screen bus button.
- The prototype bus runs back and forth along the first built road and adds prototype ticket income at each endpoint.
- Bus purchase cost: 2,500; prototype fare income: 180 per endpoint arrival.

These are temporary balancing values. Bus assignment to selectable routes, schedules, passenger demand, and a full fleet management screen are not implemented yet.


## Android test build

GitHub Actions builds a debug Android APK for ARM64 on pushes to `main`. Download the `IranBusTycoon-Android-APK` artifact from the latest successful Android APK workflow run.
