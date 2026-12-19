# DataWhy

Native macOS explainer for Apple Storage’s **System Data** bucket (Swift + SwiftUI). App Sandbox stays off so it can measure known folders in your home directory.

Apple’s Storage window names Applications, Documents, Photos, and so on, then dumps the rest into System Data. Apple also says you cannot manage that category from Storage. DataWhy **names the usual leftovers**, shows a size, and says whether clearing that folder is safe, risky, or off limits.

It is not [Mole](https://github.com/tw93/Mole). Mole is a cleanup CLI. DataWhy explains first. The listed folders are common examples. They will not add up to Apple’s System Data number.

<img src="docs/images/window.png" width="520" alt="DataWhy window listing known System Data leftovers with risk labels and an explain pane">

- **Safe, with an explicit Delete button:** user caches, logs, Xcode DerivedData, simulator caches, npm cache
- **Caution, reveal only:** local iPhone/iPad backups (use Finder → Manage Backups), Xcode Archives
- **Caution, Xcode Device Support:** can be cleared after you confirm; they come back when you plug the device in
- **Keep:** virtual memory, Photos, Mail, Application Support, Command Line Tools
- **Time Machine local snapshots:** explained only. Open Time Machine settings. DataWhy does not delete snapshots.

Protected paths are refused even if a future row is wired wrong.

## Build

Command Line Tools are enough:

```bash
./build.sh
open build/DataWhy.app
```

The script writes `build/DataWhy.app` and ad-hoc signs it with bundle id `com.datawhy.app`. It does not install anywhere else.

If Gatekeeper blocks the app (it is ad-hoc signed, not notarized):

```bash
xattr -cr build/DataWhy.app
open build/DataWhy.app
```

## Run

1. Open `build/DataWhy.app`.
2. Pick a row. Read why it is there.
3. **Clear with confirm** only appears on folders DataWhy is willing to empty. The dialog’s **Delete** button is the only way those files go.
4. **Show in Finder** / **Open Mail** / **Open Photos** / **Open Time Machine** never delete.

Quit apps before clearing their caches.

## Tests

```bash
swiftc -parse-as-library -swift-version 5 \
  Sources/Catalog.swift Tests/CatalogTests.swift \
  -o /tmp/datawhy-catalog-tests
/tmp/datawhy-catalog-tests
```

## See also

- [FitSend](https://github.com/Nicklarious/fitsend) — shrink or zip a file so it fits the attach cap
- [FrameLock](https://github.com/Nicklarious/framelock) — whole-Mac frame rate limiter
- [PulseClick](https://github.com/Nicklarious/pulseclick) — auto clicker
- [PulseReplay](https://github.com/Nicklarious/pulsereplay) — record and play back keys and mouse
- [Cookie Save](https://github.com/Nicklarious/cookie-save)
- [Locked Drive Format](https://github.com/Nicklarious/locked-drive-format)

## License

MIT. Copyright (c) 2026 Nicklarious. See [LICENSE](LICENSE).
