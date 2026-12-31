#!/usr/bin/env node
// Reproducible headless GDScript diagnostics; no Godot executable required.
import fs from "node:fs";
import path from "node:path";
import { createRequire } from "node:module";

const require = createRequire(import.meta.url);
const analyzerPath = process.env.GDSCRIPT_ANALYZER_PATH || "@gdscript-analyzer/core";
const { AnalysisHandle } = require(analyzerPath);
const root = process.cwd();
const files = [];
function walk(directory) {
  for (const entry of fs.readdirSync(directory, { withFileTypes: true })) {
    if (entry.name === ".git" || entry.name === ".claude" || entry.name === "node_modules" || entry.name === "build") continue;
    const full = path.join(directory, entry.name);
    if (entry.isDirectory()) walk(full);
    else if (entry.name.endsWith(".gd")) files.push(full);
  }
}
walk(root);
files.sort();
const analyzer = new AnalysisHandle();
const projectFile = path.join(root, "project.godot");
if (fs.existsSync(projectFile)) analyzer.setProjectConfig(fs.readFileSync(projectFile, "utf8"));
const documents = [];
for (const file of files) {
  const relative = path.relative(root, file).split(path.sep).join("/");
  const uri = `inmemory://${relative}`;
  analyzer.openDocument(uri, fs.readFileSync(file, "utf8"), `res://${relative}`);
  documents.push({ file, relative, uri });
}
let errors = 0;
let warnings = 0;
let other = 0;
for (const document of documents) {
  for (const diagnostic of analyzer.diagnostics(document.uri)) {
    const severity = String(diagnostic.severity || "other");
    if (severity === "error") errors += 1;
    else if (severity === "warning") warnings += 1;
    else other += 1;
    const location = diagnostic.range?.start ?? "?";
    console.error(`${document.relative}:${location} [${severity}] ${diagnostic.message}`);
  }
}
console.log(`Analyzed ${files.length} GDScript files; errors=${errors}, warnings=${warnings}, other=${other}`);
if (errors > 0) process.exitCode = 1;
