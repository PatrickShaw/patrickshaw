# macOS window capture

## Capture a macOS window without focusing it

The built-in `/usr/sbin/screencapture` accepts a Window Server ID. It doesn't need an interactive picker, application activation or a full desktop capture:

```sh
: "${WINDOW_ID:?Resolve the intended window first}"
: "${OUTPUT_PNG:?Choose a new tmp_rovo_ PNG path inside the workspace}"
/usr/sbin/screencapture -x -o -l "$WINDOW_ID" "$OUTPUT_PNG"
```

`-x` suppresses the capture sound; `-o` omits the window shadow. Don't add `-i`, activate the app, or raise the window just to capture it. Check the exit status and inspect the resulting image; file creation alone doesn't prove the correct content was captured.

### Resolve the window and check permission

1. Check existing Screen Recording access without requesting it. A Python standard-library preflight, tested on macOS, is:

   ```python
   import ctypes

   core_graphics = ctypes.CDLL(
       "/System/Library/Frameworks/CoreGraphics.framework/CoreGraphics"
   )
   preflight = core_graphics.CGPreflightScreenCaptureAccess
   preflight.argtypes = []
   preflight.restype = ctypes.c_bool
   print(preflight())
   ```

   This checks the calling process's access, not a blanket permission for every tool. If access is missing, ask the user to enable the responsible terminal/host app in System Settings → Privacy & Security → Screen & System Audio Recording, then restart it if requested. Recheck after restart. Don't call the request-access API, reset TCC or change security settings automatically.
2. `screencapture` doesn't list windows. Use Core Graphics `CGWindowListCopyWindowInfo` through an available native bridge or a small task-local Cocoa helper. Read `kCGWindowNumber` for the capture ID; match `kCGWindowOwnerPID`, `kCGWindowOwnerName`, `kCGWindowName` and bounds to the intended app/window. Filter to the requested app as early as possible and don't dump unrelated window titles into the conversation. The successful test used Window Server IDs from this API, not accessibility element IDs.
3. Resolve a unique window immediately before capture. IDs are transient; don't save one as permanent configuration, guess it, or choose arbitrarily between multiple matching windows. Recheck ownership if the window may have closed or been recreated. Missing titles or ambiguous results need investigation, not a full-screen fallback.
4. Capture only that ID to a fresh task-local file, open it, then crop/OCR as needed. Clean up when done. No extra desktop-automation package or persistent helper is required for this workflow.

Don't assume Python has PyObjC (`AppKit`/`Quartz`) installed just because it has `ctypes`. The permission preflight above needs no extra Python package; window enumeration is a separate step.

### What we actually tested

On 2026-11-13, on macOS 15.8, two temporary native Cocoa windows contained different synthetic text. Window-ID capture succeeded when the target was:

- open but not the key window;
- completely covered by an opaque second window, with macOS reporting the target as occluded;
- in an inactive app during the covered capture.

The captured target contained its own text, not the cover's. Visual inspection and Tesseract agreed. The content region was pixel-identical between uncovered and covered captures; the whole-window comparison had minor edge/title-bar differences. Foreground PID, key-window state and the test windows' stacking order were unchanged across each capture.

The test fixture briefly activated its own windows to establish the test state. That was setup, not a requirement of `screencapture`. A system notification interrupted the separate foreground-app restoration check; the inactive-app result above comes from the state recorded during the successful covered capture, not a completed additional test case.

These are observed results for ordinary native windows, not a guarantee for every app. Minimised windows, hidden apps, other Spaces, protected content and ongoing repainting while occluded remain untested. A static capture doesn't prove a background app keeps rendering fresh content. Don't restore, unhide or move windows to work around a failed capture without the user's agreement.

## References

- `/usr/sbin/screencapture -h` for the flags supported by the installed macOS version
- [Core Graphics window enumeration](https://developer.apple.com/documentation/coregraphics/cgwindowlistcopywindowinfo(_:_:))
- [Screen capture permission preflight](https://developer.apple.com/documentation/coregraphics/cgpreflightscreencaptureaccess())
- [Apple screenshot controls](https://support.apple.com/en-au/102646)
