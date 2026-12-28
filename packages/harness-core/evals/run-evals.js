const fs = require("fs");
const path = require("path");

const matrixPath = path.join(__dirname, "matrix.json");
const matrix = JSON.parse(fs.readFileSync(matrixPath, "utf8"));
const agents = new Set(["claude", "opencode", "copilot", "ollama"]);
const devices = new Set(["desktop", "laptop"]);
const routes = new Set(["local", "remote_gpu", "gpu"]);

let failures = [];
const combinations = new Set();
for (const [index, row] of matrix.entries()) {
  if (!agents.has(row.agent)) failures.push(`${index}: unknown agent ${row.agent}`);
  if (!devices.has(row.device)) failures.push(`${index}: unknown device ${row.device}`);
  if (!routes.has(row.route)) failures.push(`${index}: unknown route ${row.route}`);
  if (row.expected !== "execute") failures.push(`${index}: unexpected expected value`);
  const combination = `${row.agent}/${row.device}/${row.route}`;
  if (combinations.has(combination)) failures.push(`${index}: duplicate combination ${combination}`);
  combinations.add(combination);
}

const registryPath = path.resolve(__dirname, "../../../harness/config/mcp-registry.json");
JSON.parse(fs.readFileSync(registryPath, "utf8"));

if (failures.length) {
  console.error(failures.join("\n"));
  process.exit(1);
}

console.log(`Harness eval matrix valid: ${matrix.length} combinations.`);
