# Winter Truck Simulator

A mobile 3D winter truck-driving prototype built with **Godot 4.4.1**.

## Current prototype

- Procedural snowy road and a large conifer forest.
- Three simple depot areas and two small settlements.
- Basic truck-and-trailer placeholder model.
- Touch controls for steering, throttle and braking.
- Basic fuel counter, delivery trigger and reward money.
- Android APK export through GitHub Actions.

## Build an Android APK

1. Open the **Actions** tab in this repository.
2. Select **Build Godot Android APK**.
3. Press **Run workflow**.
4. When the workflow completes, open the run and download the `WinterTruckSimulator-Android-APK` artifact.

The workflow uses Godot's headless editor/export templates and the Android SDK on a GitHub-hosted runner. No Unity account or local PC is required for the cloud build. The first run may take several minutes while tools are downloaded.

## Important status

This is an early greybox prototype, not a finished simulator. The truck, houses and forest are currently generated from simple 3D primitives. It does not yet contain a licensed KamAZ model, detailed cabin, high-quality environment textures, trailer selection, full economy, refuelling stations, day/night cycle or a finished large open-world map. Those are planned development tasks.

The project uses Godot's MIT-licensed engine. Third-party assets, if added later, must have suitable licences.
