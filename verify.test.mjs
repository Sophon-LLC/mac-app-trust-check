import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { execFileSync, spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const SCRIPT = path.join(__dirname, "check-mac-app.sh");

test("check-mac-app.sh prints all 5 read-only inspection sections and honest boundary on a real macOS app", () => {
  const target = fs.existsSync("/Applications/Cue.app")
    ? "/Applications/Cue.app"
    : "/System/Applications/TextEdit.app";
  assert.ok(fs.existsSync(target), `Missing macOS test bundle: ${target}`);
  const out = execFileSync("bash", [SCRIPT, target], { encoding: "utf8" });
  assert.match(out, /\[1\/5\] Gatekeeper & Notarization/);
  assert.match(out, /\[2\/5\] Hardened Runtime & Secure Timestamp/);
  assert.match(out, /\[3\/5\] App Sandbox & Key Entitlements/);
  assert.match(out, /\[4\/5\] Quarantine Attribute/);
  assert.match(out, /\[5\/5\] Top-Level Info\.plist Privacy Keys/);
  assert.match(out, /Boundary: Read-only top-level bundle audit/);
  assert.match(out, /NOT a malware scan/i);
  if (target === "/Applications/Cue.app") {
    assert.match(out, /accepted/);
    assert.match(out, /Notarized Developer ID/);
    assert.match(out, /Sophon LLC/);
    assert.match(out, /Hardened Runtime : ENABLED/);
  }
});

test("check-mac-app.sh exits 0 on --help and exits 2 on invalid bundle, missing args, extra args, or unknown flags", () => {
  const helpOut = execFileSync("bash", [SCRIPT, "--help"], { encoding: "utf8" });
  assert.match(helpOut, /Usage: bash check-mac-app\.sh/);
  assert.equal(spawnSync("bash", [SCRIPT, "/nonexistent/Fake.app"], { encoding: "utf8" }).status, 2);
  assert.equal(spawnSync("bash", [SCRIPT], { encoding: "utf8" }).status, 2);
  assert.equal(spawnSync("bash", [SCRIPT, "--bogus"], { encoding: "utf8" }).status, 2);
  assert.equal(spawnSync("bash", [SCRIPT, "/Applications/Cue.app", "extra"], { encoding: "utf8" }).status, 2);
});
