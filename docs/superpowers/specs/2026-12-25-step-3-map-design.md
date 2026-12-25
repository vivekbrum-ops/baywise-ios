# Step 3: map with real car parks

**Why:** open the app and see where you can park near you.

**Approaches:** map view: (A) `MKMapView` wrapped, clusters thousands of pins; (B) SwiftUI `Map`, simpler but
no clustering. **Picked: A.** Base map: Apple (picked), OpenStreetMap raster tiles, or MapLibre.

**Behaviour:** saved car parks show first, then the download replaces them. Without permission: UK map and a
card linking to Settings. Moving the map loads nothing ("Search this area" is step 4). Tapping a pin shows fee,
name and whether it may not be public. Credits behind an info button.

**Later:** search (4), cost, details and directions (5), street lines (6).
