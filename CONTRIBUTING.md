# Contributing

1. Create a branch for your change.
2. Keep to the layers in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md). Rules go in `domain`, storage in `data`, widgets in `presentation`.
3. Add a test for each new rule and each fixed bug.
4. Run these before you open a pull request:

```powershell
dart format lib test
```

```powershell
flutter analyze
```

```powershell
flutter test
```

Describe what a shopper will notice, and add screenshots in light and dark mode for visual changes.
