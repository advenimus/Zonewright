import { APP_PREFIX, Refusal, WEB_PREFIX, readLink } from "./link.js";

const SVG = "http://www.w3.org/2000/svg";
const PICTURE = { width: 160, height: 100 };
/** A zone smaller than this in the picture has no room for its number. */
const NUMBERED = 12;

const REFUSALS = {
  damaged: ["This link is damaged", "Ask for the link again, and copy all of it."],
  tooLarge: ["This link is too large", "It holds more than a layout link may."],
  tooManyZones: ["This link is too large", "Its layout has more than 100 zones."],
  nameTooLong: ["This link is too large", "A name in it is longer than 200 characters."],
  newerVersion: [
    "This link is from a newer Zonewright",
    "Update Zonewright, then open the link in the app.",
  ],
  notLayoutLink: ["This is not a layout link", "Ask for the link again, and copy all of it."],
};

const element = (id) => document.getElementById(id);
let latest = 0;

function show(title, detail, { layout, fragment } = {}) {
  element("title").textContent = title;
  element("detail").textContent = detail;
  document.title = layout ? `${title} · Zonewright layout` : "Zonewright layout";
  const picture = element("picture");
  picture.toggleAttribute("hidden", !layout);
  if (layout) draw(picture, layout);
  const open = element("open");
  open.hidden = !fragment;
  if (fragment) open.href = APP_PREFIX + fragment;
  else open.removeAttribute("href");
}

function shape(name, attributes, text) {
  const node = document.createElementNS(SVG, name);
  for (const [key, value] of Object.entries(attributes)) node.setAttribute(key, value);
  if (text !== undefined) node.textContent = text;
  return node;
}

function draw(picture, layout) {
  const zones = layout.zones.map((zone, index) => ({
    number: index + 1,
    name: zone.name,
    x: zone.x * PICTURE.width,
    y: zone.y * PICTURE.height,
    width: zone.width * PICTURE.width,
    height: zone.height * PICTURE.height,
  }));
  // Large ones first, so that a small zone on top of a large one stays in sight.
  const stacked = [...zones].sort((a, b) => b.width * b.height - a.width * a.height);
  picture.replaceChildren(...stacked.flatMap(({ number, x, y, width, height }) => {
    const box = shape("rect", { class: "zone", x, y, width, height });
    if (Math.min(width, height) < NUMBERED) return [box];
    const label = shape("text", { class: "number", x: x + width / 2, y: y + height / 2 }, number);
    return [box, label];
  }));
  const named = zones.filter((zone) => zone.name).map((z) => `Zone ${z.number}, ${z.name}`);
  picture.setAttribute(
    "aria-label", [`Picture of the zones of ${layout.name}`, ...named].join(". "));
}

function canUnpack() {
  try {
    new DecompressionStream("deflate-raw");
    return true;
  } catch {
    return false;
  }
}

async function render() {
  const turn = ++latest;
  const fragment = location.hash.slice(1);
  if (!fragment) {
    show("No layout here", "A layout link from Zonewright ends in # and the layout.");
    return;
  }
  if (!canUnpack()) {
    const safe = /^[0-9]+\.[A-Za-z0-9_-]+$/.test(fragment);
    show("Zonewright layout", "This browser cannot draw the layout. The app can.", {
      fragment: safe ? fragment : null,
    });
    return;
  }
  try {
    const layout = await readLink(WEB_PREFIX + fragment);
    if (turn !== latest) return;
    const count = layout.zones.length === 1 ? "1 zone" : `${layout.zones.length} zones`;
    show(layout.name, count, { layout, fragment });
  } catch (error) {
    if (turn !== latest) return;
    if (!(error instanceof Refusal)) {
      show("This link cannot be shown", "Try again in another browser.");
      throw error;
    }
    show(...REFUSALS[error.reason]);
  }
}

window.addEventListener("hashchange", render);
render();
