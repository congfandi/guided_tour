# guided_tutor example

Run it:

```sh
cd example
flutter run -d chrome   # or any device/simulator
```

Scroll down, flip the "Show optional card" switch off, then tap the
floating action button to start the tour and see:

- a target-less welcome/closing step (the whole screen dims, no spotlight),
- a step whose target is off-screen at first, scrolled into view before it's
  measured,
- a step whose target only sometimes exists — skipped automatically when the
  switch is off, with the counter still reporting an honest total,
- a circular spotlight on the FAB instead of a rectangle with lit-up empty
  corners.
