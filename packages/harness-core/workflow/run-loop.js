const fs = require("fs");
const path = require("path");
const { execFileSync } = require("child_process");

const root = path.resolve(__dirname, "../../..");
const outDir = path.join(root, "harness", "results", "workflow");
fs.mkdirSync(outDir, { recursive: true });

function git(args) {
  return execFileSync("git", ["-C", root, ...args], { encoding: "utf8" }).trim();
}

function writeJson(name, value) {
  fs.writeFileSync(path.join(outDir, name), `${JSON.stringify(value, null, 2)}\n`);
}

const status = git(["status", "--porcelain"]);
const branch = git(["branch", "--show-current"]);
const tracked = git(["ls-files"]);

const evidence = {
  phase: "1_context_ingestion",
  timestampUtc: new Date().toISOString(),
  sources: [
    {
      type: "repository",
      tool: "git",
      scope: root,
      branch,
      status: status || "<clean>",
      trackedFileCount: tracked ? tracked.split(/\r?\n/).length : 0
    }
  ],
  microTask: null,
  acceptanceCriteria: []
};
writeJson("evidence-manifest.json", evidence);

const buildout = {
  phase: "2_code_buildout",
  timestampUtc: new Date().toISOString(),
  command: "node packages/harness-core/evals/run-evals.js",
  status: "not_run",
  output: ""
};
try {
  buildout.output = execFileSync(process.execPath, ["packages/harness-core/evals/run-evals.js"], {
    cwd: root,
    encoding: "utf8",
    stdio: ["ignore", "pipe", "pipe"]
  });
  buildout.status = "pass";
} catch (error) {
  buildout.status = "fail";
  buildout.output = `${error.stdout || ""}${error.stderr || ""}`;
  buildout.error = error.status;
}
writeJson("buildout-report.json", buildout);

const profileDir = path.join(outDir, "node-profile");
fs.mkdirSync(profileDir, { recursive: true });
const profile = {
  phase: "3_flame_profile",
  timestampUtc: new Date().toISOString(),
  workload: "node packages/harness-core/evals/run-evals.js",
  status: "not_run",
  artifacts: [],
  note: "Node CPU profile is a call-profile fallback; convert to a flame graph with an approved local tool.",
  findings: []
};
try {
  const logPath = path.join(profileDir, "cpu-v8.log");
  execFileSync("node", ["--prof", `--logfile=${logPath}`, "packages/harness-core/evals/run-evals.js"], {
    cwd: root,
    encoding: "utf8",
    stdio: "ignore"
  });
  for (const name of fs.readdirSync(root).filter((name) => /^isolate-.*-v8\.log$/.test(name))) {
    fs.renameSync(path.join(root, name), path.join(profileDir, name));
  }
  const logs = fs.readdirSync(profileDir).filter((name) => /(?:cpu-v8|isolate-.*-v8)\.log$/.test(name));
  for (const log of logs) {
    if (log === "cpu-v8.log" && fs.existsSync(logPath)) {
      continue;
    }
  }
  const preferredLog = logs.find((name) => name === "cpu-v8.log") || logs[0];
  if (preferredLog) {
    const summaryPath = path.join(profileDir, "cpu-profile.txt");
    const summary = execFileSync("node", ["--prof-process", path.join(profileDir, preferredLog)], {
      cwd: root,
      encoding: "utf8"
    });
    fs.writeFileSync(summaryPath, summary);
    const javascriptStart = summary.indexOf("[JavaScript]:");
    const cppStart = summary.indexOf("[C++]:", javascriptStart);
    const javascriptBlock = javascriptStart >= 0 && cppStart >= 0
      ? summary.slice(javascriptStart + "[JavaScript]:".length, cppStart)
      : "";
    if (javascriptBlock && !/(LazyCompile|Function|Script|Builtin)/i.test(javascriptBlock)) {
      profile.findings.push("No JavaScript call samples were reported; the workload is too short or the sample count is insufficient for optimization.");
    }
  }
  profile.artifacts = fs.readdirSync(profileDir);
  profile.status = profile.artifacts.length ? "captured" : "no_log";
} catch (error) {
  profile.status = "fail";
  profile.error = error.status;
  profile.message = String(error.message);
}
writeJson("profile-report.json", profile);

if (buildout.status !== "pass") process.exitCode = 1;
