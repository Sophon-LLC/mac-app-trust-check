# mac-app-trust-check

A ~75-line, **zero-dependency, read-only** macOS shell script to inspect an unfamiliar `.app` bundle **before you double-click it**—using only built-in macOS tools (`spctl`, `codesign`, `xattr`, `plutil`) and zero network calls.

安装非 App Store 来源的 Mac 桌面软件前，用一行纯系统自带命令脚本做 **4 项只读核验**（零第三方依赖、零联网、不改动目标软件）：

1. **Gatekeeper & Apple Notarization (`spctl -a -vv`)** — checks whether macOS accepts the build, whether it is a `Notarized Developer ID`, and which legal entity signed it.
2. **Hardened Runtime & Secure Timestamp (`codesign -dv`)** — verifies `flags=0x10000(runtime)` and Apple's signing timestamp.
3. **Quarantine Origin (`xattr com.apple.quarantine`)** — shows whether the downloaded bundle carries macOS's internet quarantine flag.
4. **Declared Privacy Permissions (`Info.plist`)** — lists every `NS*UsageDescription` key (Microphone, Camera, AppleEvents, Folders, etc.) declared inside `Contents/Info.plist` *before* first launch.

## Quick Start

```bash
bash check-mac-app.sh /Applications/Cue.app
```

Or run the self-test against a built-in macOS bundle:

```bash
node --test verify.test.mjs
```

## Honest Boundary

Passing Gatekeeper and Notarization confirms cryptographic signing provenance and Apple's automated notarization check—it is **not** a complete security audit or malware guarantee. Always verify the publisher, download source, and runtime permissions you actually grant.

---

Built by **Eli (Sophon LLC)** while shipping macOS/Windows desktop tools ([heycue.io](https://heycue.io/) / [cueoffice.ai](https://cueoffice.ai/)).
