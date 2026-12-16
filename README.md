# Winter Truck Simulator

Android 3D truck-driving game set in a large winter region.

## Project direction
- Unity 6 + Universal Render Pipeline (URP)
- Android as the primary target
- Winter forests and taiga as the main environment
- One large city with the main base, plus two smaller cities with secondary bases
- KamAZ-style truck, multiple trailers, delivery points, fuel and economy
- Day/night cycle and winter weather

## Current prototype scope
This repository starts the Unity project foundation. The first playable milestone should contain:
1. A small winter test area with a road and forest edge
2. A controllable placeholder truck
3. A main base and one delivery point
4. Basic fuel consumption and delivery reward logic

High-detail vehicle models, finished environments, sounds and visual effects are content work that still needs to be added in the Unity Editor. This repository does not yet contain a finished game or an installable APK.

## Open in Unity
1. Install Unity Hub and a Unity 6 editor with Android Build Support.
2. Clone this repository.
3. In Unity Hub, choose **Add > Add project from disk** and select the repository folder.
4. Let Unity resolve packages.
5. In the Unity menu, choose **Winter Truck > Create Winter Prototype Scene**. This generates a basic test scene with a snowy road, placeholder forest, truck, base and delivery zone.

## Android build
In Unity, install Android Build Support (SDK, NDK and OpenJDK), set Android as the active build platform, configure the application identifier and build the project. An APK cannot be produced from source files alone without the Unity Editor and the remaining scene/assets setup.
