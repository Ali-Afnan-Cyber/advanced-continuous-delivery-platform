// Security overrides (6.1). Raises vulnerable transitive packages to their fixed versions.
// Merges into the upstream pnpm-workspace.yaml. Remove an entry when upstream ships a fixed version.
const fs = require("fs");

const overrides = {
  browserslist: "4.28.7",
  "nanoid@3": "3.3.18",
  "picomatch@2": "2.3.2",
  "picomatch@4": "4.0.4",
  playwright: "1.55.1",
  postcss: "8.5.18",
  "source-map-js": "1.2.2",
};
const exactPins = {
  browserslist: "4.28.7",
  nanoid: "3.3.18",
  picomatch: ["2.3.2", "4.0.4"],
  playwright: "1.55.1",
  postcss: "8.5.18",
  "source-map-js": "1.2.2",
};

const file = "pnpm-workspace.yaml";
let lines = fs.readFileSync(file, "utf8").split("\n");

function insertAfter(header, newLines) {
  const i = lines.findIndex((l) => l.trim() === header);
  if (i === -1) {
    console.error(`"${header}" not found in ${file}`);
    process.exit(1);
  }
  lines.splice(i + 1, 0, ...newLines);
}

insertAfter("overrides:", Object.entries(overrides).map(([k, v]) => `  "${k}": "${v}"`));

// Allow these exact versions through the 24 hour release age check.
const excl = [];
for (const [name, v] of Object.entries(exactPins)) {
  for (const ver of [].concat(v)) excl.push(`  - "${name}@${ver}"`);
}
insertAfter("minimumReleaseAgeExclude:", excl);

fs.writeFileSync(file, lines.join("\n"));
console.log("merged overrides and release age excludes into", file);
