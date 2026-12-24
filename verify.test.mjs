import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { execFileSync } from "node:child_process";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const SCRIPT = path.join(__dirname, "check-mac-app.sh");

test("check-mac-app.sh prints all 4 read-only inspection sections and honest boundary on a real macOS app", () => {
  const target = fs.existsSync("/Applications/Cue.app")
    ? "/Applications/Cue.app"
    : "/System/Applications/TextEdit.app";
  assert.ok(fs.existsSync(target), `Missing macOS test bundle: ${target}`);
  const out = execFileSync("bash", [SCRIPT, target], { encoding: "utf8" });
  assert.match(out, /\[1\/4\] Gatekeeper & Notarization/);
  assert.match(out, /\[2\/4\] Hardened Runtime & Secure Timestamp/);
  assert.match(out, /\[3\/4\] Quarantine Attribute/);
  assert.match(out, /\[4\/4\] Privacy Permissions Declared in Info\.plist/);
  assert.match(out, /Boundary: Read-only provenance & plist audit/);
  assert.match(out, /NOT a malware scan/i);
  if (target === "/Applications/Cue.app") {
    assert.match(out, /accepted/);
    assert.match(out, /Notarized Developer ID/);
    assert.match(out, /Sophon LLC/);
    assert.match(out, /Hardened Runtime : ENABLED/);
  }
});

test("check-mac-app.sh exits non-zero on invalid bundle path and 0 on --help", () => {
  const helpOut = execFileSync("bash", [SCRIPT, "--help"], { encoding: "utf8" });
  assert.match(helpOut, /Usage: bash check-mac-app\.sh/);
  assert.throws(() => execFileSync("bash", [SCRIPT, "/nonexistent/Fake.app"], { stdio: "pipe" }));
});
