/**
 * Pin the web remote to the current Ledger tokens.
 *
 * Seams: static/styles.css custom properties, Stop/Pause/Start control rules,
 * and the Stop click path in static/app.js. Expected colors come from
 * docs/design/tokens.json. Protocol bytes are covered by protocol.test.js.
 */

import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { describe, test } from "node:test";
import { fileURLToPath } from "node:url";

const ROOT = join(dirname(fileURLToPath(import.meta.url)), "..");
const TOKENS = JSON.parse(readFileSync(join(ROOT, "docs/design/tokens.json"), "utf8"));
const CSS = readFileSync(join(ROOT, "static/styles.css"), "utf8");
const HTML = readFileSync(join(ROOT, "static/index.html"), "utf8");
const APP = readFileSync(join(ROOT, "static/app.js"), "utf8");

const COLOR_VARS = [
  "bg",
  "surface",
  "raised",
  "ink",
  "muted",
  "line",
  "control-border",
  "running",
  "running-soft",
  "paused",
  "paused-soft",
  "stopped",
  "stopped-soft",
  "disconnected",
  "disconnected-soft",
  "danger",
  "danger-soft",
  "primary",
  "on-primary",
  "focus",
  "stop-fill",
  "stop-fill-hover",
  "stop-fill-pressed",
  "stop-fill-disabled",
  "stop-border",
  "stop-border-pressed",
  "stop-highlight",
  "stop-label",
  "stop-disabled-label",
  "stop-solid-fallback",
  "control-glass-fill",
  "control-glass-hover",
  "control-glass-pressed",
  "control-glass-border",
];

function tokenValue(scheme, name) {
  return TOKENS.color[scheme][name].$value.toLowerCase();
}

function extractBlock(css, startPattern) {
  const start = css.search(startPattern);
  assert.notEqual(start, -1, `missing block ${startPattern}`);
  const open = css.indexOf("{", start);
  let depth = 0;
  for (let i = open; i < css.length; i += 1) {
    if (css[i] === "{") depth += 1;
    if (css[i] === "}") {
      depth -= 1;
      if (depth === 0) return css.slice(open + 1, i);
    }
  }
  throw new Error(`unclosed block ${startPattern}`);
}

function customProps(block) {
  const props = {};
  for (const match of block.matchAll(/--([a-z0-9-]+)\s*:\s*([^;]+);/gi)) {
    props[match[1]] = match[2].trim().toLowerCase();
  }
  return props;
}

function ruleBody(css, selector) {
  const escaped = selector.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
  const match = css.match(new RegExp(`${escaped}\\s*\\{([^}]+)\\}`));
  assert.ok(match, `missing rule ${selector}`);
  return match[1];
}

describe("Ledger web tokens", () => {
  test("light appearance uses the current Ledger colors", () => {
    const light = customProps(extractBlock(CSS, /:root\s*\{/));
    for (const name of COLOR_VARS) {
      assert.equal(light[name], tokenValue("light", name), `--${name} light`);
    }
  });

  test("dark appearance uses the current Ledger colors", () => {
    assert.match(CSS, /prefers-color-scheme:\s*dark/);
    const dark = customProps(
      extractBlock(CSS, /@media\s*\(\s*prefers-color-scheme:\s*dark\s*\)/),
    );
    for (const name of COLOR_VARS) {
      assert.equal(dark[name], tokenValue("dark", name), `--${name} dark`);
    }
  });
});

describe("Ledger web controls", () => {
  test("Stop is translucent tinted glass with a red label", () => {
    const stop = ruleBody(CSS, ".btn-stop");
    assert.match(stop, /background:\s*var\(--stop-fill\)/);
    assert.match(stop, /border:[^;]*var\(--stop-border\)/);
    assert.match(stop, /color:\s*var\(--stop-label\)/);
    assert.match(stop, /inset[^;]*var\(--stop-highlight\)/);
    assert.doesNotMatch(stop, /background:\s*var\(--(?:red|danger)\)/);
    assert.doesNotMatch(stop, /background:\s*#(?:ef4444|c22e1c)\b/i);
  });

  test("Pause uses matching neutral glass", () => {
    const pause = ruleBody(CSS, ".btn-pause");
    assert.match(pause, /background:\s*var\(--control-glass-fill\)/);
    assert.match(pause, /border:[^;]*var\(--control-glass-border\)/);
    assert.match(pause, /color:\s*var\(--ink\)/);
  });

  test("Start and Resume stay solid primary buttons", () => {
    const start = ruleBody(CSS, ".btn-start");
    assert.match(start, /background:\s*var\(--primary\)/);
    assert.match(start, /color:\s*var\(--on-primary\)/);
  });

  test("Stop stays one action with no confirmation", () => {
    assert.match(HTML, /id="stopBtn"/);
    assert.match(APP, /el\('stopBtn'\)\.addEventListener\('click',\s*\(\)\s*=>\s*cmdStop\(\)\)/);
    assert.doesNotMatch(APP, /confirm\s*\(/);
    assert.match(APP, /stopBtn'\)\.textContent = 'Stop'/);
  });
});
