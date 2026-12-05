# Zumo mobile app

Flutter visitor app for Dehiwala Zoo.

## Run

1. Start the backend (`backend/`) so it serves `http://localhost:8080/api/map/locations`.
2. From this folder:

```
flutter pub get
flutter run
```

The app calls `http://10.0.2.2:8080` by default, which is your computer as seen
from the Android emulator. On a real phone or another setup, pass the address:

```
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8080
```

## Map screen

- OpenStreetMap tiles centred on the zoo, with a pin per location from the API
- Tap a pin for its details; filter chips show one type at a time
- Plain `http` is allowed in debug builds only; use `https` for release

## Test

```
flutter analyze
flutter test
```
