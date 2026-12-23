"use strict";

const { spawn } = require("child_process");

function createProc(file, args, opt) {
  const options = opt || {};
  const child = spawn(file, Array.isArray(args) ? args : [], {
    cwd: options.cwd,
    env: options.env || process.env,
    stdio: ["pipe", "pipe", "pipe"],
  });
  const dataListeners = [];
  const exitListeners = [];
  const emitData = (buf) => {
    const text = buf.toString();
    for (const listener of dataListeners) listener(text);
  };
  if (child.stdout) child.stdout.on("data", emitData);
  if (child.stderr) child.stderr.on("data", emitData);
  child.on("exit", (code, signal) => {
    const event = { exitCode: code == null ? 0 : code, signal: signal || undefined };
    for (const listener of exitListeners) listener(event);
  });
  child.on("error", (err) => {
    emitData(String(err));
    const event = { exitCode: 1 };
    for (const listener of exitListeners) listener(event);
  });
  return {
    pid: child.pid || 0,
    onData(listener) {
      dataListeners.push(listener);
      return {
        dispose() {
          const index = dataListeners.indexOf(listener);
          if (index >= 0) dataListeners.splice(index, 1);
        },
      };
    },
    onExit(listener) {
      exitListeners.push(listener);
      return {
        dispose() {
          const index = exitListeners.indexOf(listener);
          if (index >= 0) exitListeners.splice(index, 1);
        },
      };
    },
    write(data) {
      if (child.stdin) child.stdin.write(data);
    },
    resize() {},
    kill(signal) {
      child.kill(signal);
    },
  };
}

exports.spawn = createProc;
exports.fork = createProc;
exports.createTerminal = createProc;
exports.open = function open() {
  throw new Error("openpty is unavailable on HarmonyOS");
};
exports.native = null;
