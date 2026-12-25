import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import { readLink } from "../l/link.js";

// The app's tests read the same file, so that both agree on every link.
const fixture = new URL(
  "../../ZonewrightKit/Tests/ZoneModelTests/Fixtures/links.json", import.meta.url);
const cases = JSON.parse(readFileSync(fixture, "utf8"));

for (const item of cases) {
  test(item.case, async () => {
    const link = item.link.padEnd(item.padTo ?? 0, "A");
    if (item.refused) {
      await assert.rejects(readLink(link), { reason: item.refused });
    } else {
      assert.deepEqual(await readLink(link), item.layout);
    }
  });
}

test("the page runs only its own files and lets nothing else be loaded", () => {
  const page = readFileSync(new URL("../l/index.html", import.meta.url), "utf8");
  const policy = page.match(/http-equiv="Content-Security-Policy"\s+content="([^"]*)"/)[1];
  const loaded = [...page.matchAll(/<(?:script|link|img|iframe)\b[^>]*?\b(?:src|href)="([^"]*)"/g)];

  assert.match(policy, /^default-src 'none';/);
  assert.doesNotMatch(policy, /unsafe|https?:|data:|\*/);
  assert.ok(loaded.length > 0);
  for (const [, address] of loaded) assert.match(address, /^[a-z]+\.(?:js|css|svg)$/);
  assert.doesNotMatch(page, /\sstyle=|<style|\son[a-z]+=/);
});
