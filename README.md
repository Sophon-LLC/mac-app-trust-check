# mac-app-trust-check

> **Part of the Local Trust Suite**: [tools.heycue.io](https://tools.heycue.io/?lang=en) (5 MIT zero-upload local verification tools)

A **zero-dependency, read-only** macOS shell script to inspect an unfamiliar `.app` bundle **before you double-click it**—using only built-in macOS tools (`spctl`, `codesign`, `xattr`, `plutil`). Uploads zero app bytes and makes no direct network calls itself (note that macOS `spctl -a` may contact Apple Gatekeeper services online).

安装非 App Store 来源的 Mac 桌面软件前，用一行纯系统自带命令脚本做 **5 项只读核验**（零第三方依赖、脚本本身不联网、不上传应用文件、不改动目标软件；注：系统自带的 `spctl -a` 可能向 Apple Gatekeeper 在线核验公证/吊销状态）：

1. **Gatekeeper & Apple Notarization (`spctl -a -vv`)** — checks whether macOS accepts the build, whether it is a `Notarized Developer ID`, and which legal entity signed it.
2. **Hardened Runtime & Secure Timestamp (`codesign -dv --verbose=2`)** — verifies `runtime` flag and distinguishes Apple TSA `Timestamp` from local `Signed Time`.
3. **App Sandbox & Key Entitlements (`codesign -d --entitlements :-`)** — checks whether `com.apple.security.app-sandbox` is explicitly `true` (or reports `UNKNOWN` if unreadable) and flags `disable-library-validation`.
4. **Quarantine Origin (`xattr com.apple.quarantine`)** — shows whether the downloaded bundle carries macOS's internet quarantine flag.
5. **Top-Level Info.plist Privacy Keys (`NS*UsageDescription`)** — lists every `NS*UsageDescription` key (Microphone, Camera, Contacts, Photos, Folders, etc.) declared inside `Contents/Info.plist` *before* first launch. *(Note: TCC-only permissions such as Accessibility, Input Monitoring, and Screen Recording have no `Info.plist` key and must be checked in System Settings -> Privacy & Security.)*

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

## Local Trust Suite (5 Zero-Upload MIT Tools)

All five standalone tools run locally with zero cloud uploads (browser tools enforce strict HTTP + meta CSP and work offline in Airplane Mode):

| Tool | What It Checks Locally | Live Demo / Repo |
| :--- | :--- | :--- |
| **PDF 5-Layer Redaction Checker** | Text streams, annotations, metadata, attachments, raw bytes + `%%EOF` revisions & control word | [Live Demo](https://tools.heycue.io/en/pdf/) · [Repo](https://github.com/Sophon-LLC/pdf-redaction-checker) |
| **AI Meeting Notes Guard** | Flags tentative hedges & missing owner/date, auto-demotes to 3 buckets without dropping prose | [Live Demo](https://tools.heycue.io/en/meeting/) · [Repo](https://github.com/Sophon-LLC/meeting-notes-protocol) |
| **Invisible Unicode X-Ray** | Zero-width (`U+200B`), bidi overrides (`U+202E`), Unicode Tags (`U+E0020-E007E`); keeps Emoji ZWJ | [Live Demo](https://tools.heycue.io/en/unicode/) · [Repo](https://github.com/Sophon-LLC/unicode-invisible-scanner) |
| **Mac App Trust Check** | 5 read-only macOS checks (`spctl`, `codesign --entitlements`, App Sandbox, `Info.plist`) | [Repo](https://github.com/Sophon-LLC/mac-app-trust-check) |
| **Two Green Branches -> Broken Main** | Minimal zero-dep Git + Node repro: 2 green PRs, 0 conflicts, runtime `TypeError` on merge | [Repo](https://github.com/Sophon-LLC/two-green-branches-broken-main) |

Unified browser suite: [tools.heycue.io](https://tools.heycue.io/?lang=en)

## Install as an Agent Skill (Claude Code, Codex, Cursor, Antigravity, Windsurf, OpenClaw)

This script is bundled as the MIT `mac-app-trust-check` skill in [`Sophon-LLC/agent-plugins`](https://github.com/Sophon-LLC/agent-plugins) (`v1.14.2`, 16 zero-dependency MIT skills):

```bash
claude plugin marketplace add Sophon-LLC/agent-plugins
claude plugin install sophon-office-security@sophon-agent-plugins
```

See also [Cue Office Agent & Developer Docs](https://cueoffice.ai/docs) ([Skills](https://cueoffice.ai/docs/skills) · [Security Architecture](https://cueoffice.ai/docs/security) · [15-Locale Zero-Upload Tools Hub](https://cueoffice.ai/tools)).

---

Built by **Eli (Sophon LLC)** while shipping macOS/Windows desktop tools ([heycue.io](https://heycue.io/) / [cueoffice.ai](https://cueoffice.ai/)).
