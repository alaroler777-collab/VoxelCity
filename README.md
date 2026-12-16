# Voxel City

Android voxel demolition prototype inspired by sandbox destruction games.\n\nBuild status is checked automatically on each update to the main branch.

## Current prototype
- Landscape Android game screen.
- Isometric voxel city made from destructible blocks.
- Tap a building to remove its top block.
- Drag horizontally to shift the view.
- Reset button and destroyed-block counter.

## Build
The GitHub Actions workflow builds a debug APK on every push to `main`.

Open **Actions → Android APK → latest successful run → Artifacts** and download `VoxelCity-debug-apk`.

Package: `com.voxelcity.game`
Minimum Android: 6.0 (API 23)
