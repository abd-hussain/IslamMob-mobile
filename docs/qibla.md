# Qibla

**The qibla has to be built from nothing.** There is no compass, no map and no calculation: the screen is a title bar on an empty page, the old code is commented out and no compass package is installed. Its shortcut on Home stays off.

The planned Qibla steps use the ten rules below. They are copied word for word from the QA's qibla check of 29 December 2026 (`try1-qa.md`), so the line numbers in them are from that day.

## What the new design and build must solve
1. **True north, not magnetic.** Android compasses normally give magnetic north, so the app must add the local correction. On iPhone, use true heading, which needs location. From memory, the difference is about 5° in Amman and over 10° in New York.
2. **Bad compass.** When accuracy is low or invalid, show the warning and how to calibrate. Show no "facing the qibla" message and no vibration.
3. **Phone position.** Ask the person to hold it flat, away from metal and magnets.
4. **No compass sensor.** At launch, show the degrees from north with an explanation, never a frozen arrow or endless spinner. The map is planned only **after Ramadan**.
5. **Location.** Give separate messages for refused, refused forever, location off and approximate only. Never use a default city: the old map silently used Tunis (`qiblah_maps.dart:38`).
6. **Near Makkah.** Your rules on hiding the arrow and message need a precise position and a defined boundary.
7. **Travel without internet.** Use the phone's coordinates even when the address lookup fails (`location_manager_base.dart:73`).
8. **Map, later.** Load it only when opened, show an offline message, and keep its key out of the public code.
9. **Look.** Whole degrees, both languages, dark mode, large text. The dial must not be mirrored in Arabic.
10. **Tests.** The four places above, the magnetic correction, and the jump from 359° to 0°.

## For the builder (not part of the QA's rules)
- "The four places above" in rule 10, in degrees from true north: New York 58.48, Amman about 160.8, Riyadh about 243.8, Jeddah about 96.1. The QA checked them by hand; they were not run.
- Rule 5: `LocationManagerBase.locationAccess()` tells refused, refused for good and location off apart, and never asks or opens Settings. Open Settings only from a button, with `openSettingsForLocation()`. "Approximate only" has no check yet.
