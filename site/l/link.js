// Reads a layout link the way the app does (LayoutLink and LayoutFile). Both are tested against one
// set of links, so change them together. Everything in a link is untrusted.

export const WEB_PREFIX = "https://advenimus.github.io/Zonewright/l/#";
export const APP_PREFIX = "zonewright://layout#";

const MAXIMUM_LINK_BYTES = 8 * 1024;
const MAXIMUM_FILE_BYTES = 2 * 1024 * 1024;
const MAXIMUM_LAYOUTS = 100;
const MAXIMUM_ZONES = 100;
const MAXIMUM_NAME_LENGTH = 200;
const FORMAT = "zonewright-layouts";
const VERSION = 1;
const TOLERANCE = 1e-9;
const HIDDEN = /[\p{Cc}\p{Zl}\p{Zp}\p{Bidi_Control}]/gu;

export class Refusal extends Error {
  constructor(reason) {
    super(reason);
    this.reason = reason;
  }
}

function refuseUnless(condition, reason = "damaged") {
  if (!condition) throw new Refusal(reason);
}

/** The layout in a web link or an app link. Throws a Refusal that says why there is none. */
export async function readLink(text) {
  const link = text.trim();
  const prefix = [WEB_PREFIX, APP_PREFIX].find((start) => link.startsWith(start));
  refuseUnless(prefix, "notLayoutLink");
  refuseUnless(new TextEncoder().encode(link).length <= MAXIMUM_LINK_BYTES, "tooLarge");
  const file = await unpack(packedFile(link.slice(prefix.length)));
  return onlyLayout(parse(file));
}

/** The part after the #, which is the link's version, a dot and the packed layout file. */
function packedFile(fragment) {
  const dot = fragment.indexOf(".");
  refuseUnless(dot >= 0);
  const version = fragment.slice(0, dot);
  if (version !== String(VERSION)) {
    throw new Refusal(/^[1-9][0-9]*$/.test(version) ? "newerVersion" : "damaged");
  }
  const data = fragment.slice(dot + 1);
  refuseUnless(/^[A-Za-z0-9_-]+$/.test(data) && data.length % 4 !== 1);
  const binary = atob(data.replaceAll("-", "+").replaceAll("_", "/"));
  return Uint8Array.from(binary, (character) => character.charCodeAt(0));
}

/** Stops once over the limit, as a short link can be made to unpack without end. */
async function unpack(packed) {
  const stream = new Blob([packed]).stream().pipeThrough(new DecompressionStream("deflate-raw"));
  const reader = stream.getReader();
  const chunks = [];
  let length = 0;
  for (;;) {
    let step;
    try {
      step = await reader.read();
    } catch {
      throw new Refusal("damaged");
    }
    if (step.done) break;
    length += step.value.length;
    if (length > MAXIMUM_FILE_BYTES) {
      await reader.cancel();
      throw new Refusal("tooLarge");
    }
    chunks.push(step.value);
  }
  return new Blob(chunks).arrayBuffer();
}

function parse(bytes) {
  try {
    return JSON.parse(new TextDecoder("utf-8", { fatal: true }).decode(bytes));
  } catch {
    throw new Refusal("damaged");
  }
}

const isObject = (value) => typeof value === "object" && value !== null && !Array.isArray(value);
// Half of a two part character is no text, and the app does not read it.
const isText = (value) => typeof value === "string" && value.isWellFormed();
const asName = (text) => text.replace(HIDDEN, "").replace(/^\p{Zs}+|\p{Zs}+$/gu, "");

function onlyLayout(file) {
  refuseUnless(isObject(file) && file.format === FORMAT && Number.isInteger(file.version));
  refuseUnless(file.version <= VERSION, "newerVersion");
  refuseUnless(file.version === VERSION);
  const layouts = file.layouts;
  refuseUnless(Array.isArray(layouts) && layouts.every(isLayout));
  refuseUnless(layouts.length > 0 && layouts.length <= MAXIMUM_LAYOUTS);
  refuseUnless(layouts.every((layout) => layout.zones.length <= MAXIMUM_ZONES), "tooManyZones");
  const names = layouts.flatMap((layout) => [layout.name, ...layout.zones.map((z) => z.name ?? "")]);
  refuseUnless(names.every((name) => [...name].length <= MAXIMUM_NAME_LENGTH), "nameTooLong");
  const read = layouts.map(cleaned);
  refuseUnless(read.length === 1);
  return read[0];
}

function isLayout(layout) {
  return isObject(layout) && isText(layout.name) && Array.isArray(layout.zones)
    && layout.zones.every(isZone);
}

function isZone(zone) {
  return isObject(zone) && (zone.name === undefined || zone.name === null || isText(zone.name))
    && [zone.x, zone.y, zone.width, zone.height].every(Number.isFinite);
}

function cleaned(layout) {
  const name = asName(layout.name);
  refuseUnless(name);
  const zones = layout.zones.map((zone) => {
    const [x, width] = span(zone.x, zone.width);
    const [y, height] = span(zone.y, zone.height);
    return { name: asName(zone.name ?? "") || null, x, y, width, height };
  });
  return { name, zones };
}

/** A start and a length along one side of a display, both as fractions of it. */
function span(start, length) {
  refuseUnless(start >= -TOLERANCE && start + length <= 1 + TOLERANCE);
  const from = start < TOLERANCE ? 0 : start;
  const size = Math.min(length, 1 - from);
  refuseUnless(size >= TOLERANCE);
  return [from, size];
}
