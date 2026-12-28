// Writes the whole Hugeicons collection (the free stroke-rounded set Iconify publishes as
// @iconify-json/hugeicons, MIT), as icones.js.org lists it, without the icons Iconify hides: a
// `Hugeicon` for each icon, and each icon's shapes as path data in a resource the `Hugeicons`
// module reads.
//
// `make icons` runs it; bump the package's version in scripts/package.json to take a
// newer collection.

import { readFile, writeFile } from "node:fs/promises";
import { createRequire } from "node:module";
import path from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const SWIFT_OUTPUT = "Sources/Hugeicons/Hugeicon+Names.swift";
const DATA_OUTPUT = "Sources/Hugeicons/Resources/hugeicons.json";

/** One shape of an icon, drawn on its 24-unit grid. */
export type Shape = {
  d: string;
  /** The stroke's width, 0 for a shape that is only filled. */
  stroke: number;
  fill?: boolean;
  evenOdd?: boolean;
  opacity?: number;
  dash?: number[];
};

type Attributes = Record<string, string>;

const SWIFT_KEYWORDS = new Set([
  "as", "associatedtype", "break", "case", "catch", "class", "continue", "default", "defer", "deinit",
  "do", "else", "enum", "extension", "fallthrough", "false", "fileprivate", "for", "func", "guard",
  "if", "import", "in", "init", "inout", "internal", "is", "let", "nil", "open", "operator",
  "private", "protocol", "public", "repeat", "rethrows", "return", "self", "Self", "static",
  "struct", "subscript", "super", "switch", "throw", "throws", "true", "try", "typealias", "var",
  "where", "while", "Type", "Protocol", "any", "some",
]);

/**
 * The Swift name for an icon's name: `home-01` is `home01`, `1st-bracket` is `_1stBracket`, and
 * numbers that the name keeps apart stay apart, so `sorting-1-9` is `sorting1_9`.
 */
export function caseName(name: string): string {
  const words = name.split("-").filter(Boolean);
  let joined = "";
  for (const [index, word] of words.entries()) {
    if (index === 0) {
      joined = word;
      continue;
    }
    const between = /[0-9]$/.test(joined) && /^[0-9]/.test(word) ? "_" : "";
    joined += between + word[0].toUpperCase() + word.slice(1);
  }
  const identifier = /^[0-9]/.test(joined) ? `_${joined}` : joined;
  return SWIFT_KEYWORDS.has(identifier) ? `\`${identifier}\`` : identifier;
}

const number = (value: number): string => String(Math.round(value * 1000) / 1000);

function attributes(tag: string): Attributes {
  const result: Attributes = {};
  for (const match of tag.matchAll(/([\w-:]+)="([^"]*)"/g)) result[match[1]] = match[2];
  return result;
}

/** A circle's or ellipse's centre moved by an SVG `matrix(…)` or `rotate(…)`. */
function transformPoint(transform: string | undefined, x: number, y: number): [number, number] {
  if (!transform) return [x, y];
  const matrix = transform.match(/matrix\(([^)]*)\)/);
  if (matrix) {
    const [a, b, c, d, e, f] = matrix[1].split(/[\s,]+/).map(Number);
    return [a * x + c * y + e, b * x + d * y + f];
  }
  const rotate = transform.match(/rotate\(([^)]*)\)/);
  if (rotate) {
    const [degrees, cx = 0, cy = 0] = rotate[1].split(/[\s,]+/).map(Number);
    const radians = (degrees * Math.PI) / 180;
    const dx = x - cx;
    const dy = y - cy;
    return [cx + dx * Math.cos(radians) - dy * Math.sin(radians), cy + dx * Math.sin(radians) + dy * Math.cos(radians)];
  }
  throw new Error(`Unsupported transform: ${transform}`);
}

function ellipsePath(cx: number, cy: number, rx: number, ry: number): string {
  return `M${number(cx - rx)} ${number(cy)}a${number(rx)} ${number(ry)} 0 1 0 ${number(2 * rx)} 0a${number(rx)} ${number(ry)} 0 1 0 ${number(-2 * rx)} 0`;
}

function rectPath(x: number, y: number, width: number, height: number, rx: number): string {
  const r = Math.min(rx, width / 2, height / 2);
  if (r === 0) return `M${number(x)} ${number(y)}h${number(width)}v${number(height)}h${number(-width)}Z`;
  return (
    `M${number(x + r)} ${number(y)}h${number(width - 2 * r)}a${number(r)} ${number(r)} 0 0 1 ${number(r)} ${number(r)}` +
    `v${number(height - 2 * r)}a${number(r)} ${number(r)} 0 0 1 ${number(-r)} ${number(r)}` +
    `h${number(-(width - 2 * r))}a${number(r)} ${number(r)} 0 0 1 ${number(-r)} ${number(-r)}` +
    `v${number(-(height - 2 * r))}a${number(r)} ${number(r)} 0 0 1 ${number(r)} ${number(-r)}Z`
  );
}

function pathData(tag: string, own: Attributes): string {
  const value = (key: string) => Number(own[key] ?? 0);
  switch (tag) {
    case "path":
      return own.d;
    case "circle":
    case "ellipse": {
      const [cx, cy] = transformPoint(own.transform, value("cx"), value("cy"));
      const rx = tag === "circle" ? value("r") : value("rx");
      const ry = tag === "circle" ? value("r") : value("ry");
      return ellipsePath(cx, cy, rx, ry);
    }
    case "rect":
      return rectPath(value("x"), value("y"), value("width"), value("height"), Number(own.rx ?? own.ry ?? 0));
    default:
      throw new Error(`Unsupported element: ${tag}`);
  }
}

function shape(tag: string, inherited: Attributes): Shape {
  const d = pathData(tag, inherited);
  const stroked = inherited.stroke !== undefined && inherited.stroke !== "none";
  const filled = inherited.fill !== undefined ? inherited.fill !== "none" : !stroked;
  const result: Shape = { d, stroke: stroked ? Number(inherited["stroke-width"] ?? 1) : 0 };
  if (filled && stroked) result.fill = true;
  if (inherited["fill-rule"] === "evenodd") result.evenOdd = true;
  if (inherited.opacity !== undefined) result.opacity = Number(inherited.opacity);
  if (inherited["stroke-dasharray"] !== undefined) {
    result.dash = inherited["stroke-dasharray"].split(/[\s,]+/).map(Number);
  }
  return result;
}

const INHERITED = new Set(["fill", "stroke", "stroke-width", "fill-rule", "stroke-dasharray", "opacity"]);

/** An icon's SVG body as the shapes that draw it, attributes inherited from enclosing groups. */
export function shapes(body: string): Shape[] {
  const definitions = new Map<string, { tag: string; own: Attributes }>();
  for (const match of body.matchAll(/<defs>(.*?)<\/defs>/g)) {
    for (const element of match[1].matchAll(/<(\w+)([^>]*?)\/?>/g)) {
      const own = attributes(element[2]);
      if (own.id) definitions.set(own.id, { tag: element[1], own });
    }
  }
  const content = body.replace(/<defs>.*?<\/defs>/g, "");
  const result: Shape[] = [];
  const stack: Attributes[] = [{}];
  for (const match of content.matchAll(/<(\/?)(\w+)([^>]*?)(\/?)>/g)) {
    const [, closing, tag, rest, selfClosing] = match;
    if (closing) {
      stack.pop();
      continue;
    }
    const own = attributes(rest);
    const parent = stack[stack.length - 1];
    const inherit = (extra: Attributes): Attributes => {
      const merged: Attributes = {};
      for (const [key, value] of Object.entries(parent)) if (INHERITED.has(key)) merged[key] = value;
      return { ...merged, ...extra };
    };
    if (tag === "g") {
      stack.push(inherit(own));
      continue;
    }
    if (tag === "use") {
      const definition = definitions.get((own.href ?? own["xlink:href"] ?? "").replace(/^#/, ""));
      if (!definition) throw new Error(`Missing definition for <use>: ${rest}`);
      result.push(shape(definition.tag, inherit({ ...definition.own, ...own })));
    } else {
      result.push(shape(tag, inherit(own)));
    }
    if (!selfClosing) stack.push(inherit(own));
  }
  return result;
}

function encode(shape: Shape): unknown[] {
  const extra: Record<string, unknown> = {};
  if (shape.fill) extra.fill = 1;
  if (shape.evenOdd) extra.evenOdd = 1;
  if (shape.opacity !== undefined) extra.opacity = shape.opacity;
  if (shape.dash) extra.dash = shape.dash;
  return Object.keys(extra).length ? [shape.d, shape.stroke, extra] : [shape.d, shape.stroke];
}

/**
 * The icons to keep and their Swift names. A few names differ only by a hyphen before a number
 * (`rows-2`, `rows2`): when both draw the same, the hyphenated one is kept; when they differ, the
 * one without the hyphen is `…Alt`.
 */
export function nameIcons(icons: Record<string, { body: string }>): {
  names: string[];
  identifiers: Map<string, string>;
} {
  const groups = new Map<string, string[]>();
  for (const name of Object.keys(icons).sort()) {
    const identifier = caseName(name);
    groups.set(identifier, [...(groups.get(identifier) ?? []), name]);
  }
  const names: string[] = [];
  const identifiers = new Map<string, string>();
  for (const [identifier, group] of groups) {
    const ranked = [...group].sort((a, b) => b.split("-").length - a.split("-").length || a.localeCompare(b));
    const [first, ...others] = ranked;
    names.push(first);
    identifiers.set(first, identifier);
    for (const other of others) {
      if (icons[other].body === icons[first].body) continue;
      const alternative = `${identifier.replace(/`/g, "")}Alt`;
      if (groups.has(alternative) || identifiers.has(other) || others.length > 1) {
        throw new Error(`No name left for ${other} beside ${first}`);
      }
      names.push(other);
      identifiers.set(other, alternative);
    }
  }
  return { names: names.sort(), identifiers };
}

/**
 * Each icon is a static property that makes it from its name, not a case of an enum: the compiler
 * takes 16 GB and half a minute for an enum of this many names, and next to nothing for these.
 */
export function swiftSource(names: string[], identifiers: Map<string, string>, version: string): string {
  const icons = names.map((name) => `    static var ${identifiers.get(name) ?? caseName(name)}: Self { Self(named: "${name}") }`);
  return [
    `// Generated by scripts/generate-hugeicons.ts from @iconify-json/hugeicons ${version}. Do not edit.`,
    "",
    "/// The icons of the Hugeicons collection, named as <https://icones.js.org/collection/hugeicons>",
    "/// names them, in camel case.",
    "public extension Hugeicon {",
    ...icons,
    "}",
    "",
  ].join("\n");
}

/** The path data as JSON with an icon to a line, by name, so that one is found without reading the rest. */
export function dataSource(names: string[], data: Record<string, unknown[]>): string {
  const lines = names.map((name) => `${JSON.stringify(name)}:${JSON.stringify(data[name])}`);
  return `{\n${lines.join(",\n")}\n}\n`;
}

export async function generate(): Promise<{ count: number }> {
  const require = createRequire(import.meta.url);
  const packagePath = require.resolve("@iconify-json/hugeicons/package.json");
  const { version } = JSON.parse(await readFile(packagePath, "utf8")) as { version: string };
  const collection = JSON.parse(await readFile(path.join(path.dirname(packagePath), "icons.json"), "utf8")) as {
    icons: Record<string, { body: string; hidden?: boolean }>;
    width?: number;
    height?: number;
  };
  if ((collection.width ?? 24) !== 24 || (collection.height ?? 24) !== 24) {
    throw new Error("Hugeicons are expected on a 24×24 grid");
  }
  const shown = Object.fromEntries(Object.entries(collection.icons).filter(([, icon]) => !icon.hidden));
  const { names, identifiers } = nameIcons(shown);
  const data: Record<string, unknown[]> = {};
  for (const name of names) data[name] = shapes(collection.icons[name].body).map(encode);
  await writeFile(path.join(ROOT, DATA_OUTPUT), dataSource(names, data));
  await writeFile(path.join(ROOT, SWIFT_OUTPUT), swiftSource(names, identifiers, version));
  return { count: names.length };
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const { count } = await generate();
  console.log(`Wrote ${count} Hugeicons to ${SWIFT_OUTPUT} and ${DATA_OUTPUT}`);
}
