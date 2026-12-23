#define _GNU_SOURCE

#include "AbilityKit/native_child_process.h"

#include <cerrno>
#include <csignal>
#include <cstdio>
#include <cstdlib>
#include <fcntl.h>
#include <hilog/log.h>
#include <pthread.h>
#include <string>
#include <ucontext.h>
#include <unistd.h>
#include <vector>

#undef LOG_DOMAIN
#undef LOG_TAG
#define LOG_DOMAIN 0x0000
#define LOG_TAG "HCodeNode"

namespace {

std::string jsonString(const std::string& json, const char* key) {
  const std::string needle = std::string("\"") + key + "\":\"";
  const auto start = json.find(needle);
  if (start == std::string::npos) {
    return "";
  }
  std::string out;
  for (size_t i = start + needle.size(); i < json.size(); i++) {
    const char ch = json[i];
    if (ch == '\\' && i + 1 < json.size()) {
      out.push_back(json[i + 1]);
      i++;
      continue;
    }
    if (ch == '"') {
      break;
    }
    out.push_back(ch);
  }
  return out;
}

int jsonInt(const std::string& json, const char* key, int fallback) {
  const std::string needle = std::string("\"") + key + "\":";
  const auto start = json.find(needle);
  if (start == std::string::npos) {
    return fallback;
  }
  return std::atoi(json.c_str() + start + needle.size());
}

void redirectLogs(const std::string& path) {
  if (path.empty()) {
    return;
  }
  const int fd = open(path.c_str(), O_CREAT | O_WRONLY | O_TRUNC, 0644);
  if (fd < 0) {
    return;
  }
  dup2(fd, STDOUT_FILENO);
  dup2(fd, STDERR_FILENO);
  close(fd);
}

// HarmonyOS seccomp traps io_uring_setup. libuv treats only -1 as failure.
volatile int lastBlockedSyscall = 0;

void onBlockedSyscall(int, siginfo_t* info, void* context) {
  if (info != nullptr) {
    lastBlockedSyscall = info->si_syscall;
  }
  auto* uc = static_cast<ucontext_t*>(context);
  uc->uc_mcontext.regs[0] = static_cast<unsigned long>(-1);
  errno = ENOSYS;
}

void installHarmonySyscallShim() {
  struct sigaction action {};
  action.sa_sigaction = onBlockedSyscall;
  sigemptyset(&action.sa_mask);
  action.sa_flags = SA_SIGINFO | SA_NODEFER;
  sigaction(SIGSYS, &action, nullptr);
  setenv("UV_USE_IO_URING", "0", 1);
}

void* keepHarmonySyscallShim(void*) {
  int reported = 0;
  for (;;) {
    installHarmonySyscallShim();
    const int blocked = lastBlockedSyscall;
    if (blocked != 0 && blocked != reported) {
      reported = blocked;
      OH_LOG_INFO(LOG_APP, "blocked syscall %{public}d", blocked);
    }
    usleep(50000);
  }
  return nullptr;
}

void startHarmonySyscallShim() {
  installHarmonySyscallShim();
  pthread_t thread;
  pthread_create(&thread, nullptr, keepHarmonySyscallShim, nullptr);
  pthread_detach(thread);
}

std::string existingPayload(std::string payload) {
  if (access((payload + "/boot.mjs").c_str(), R_OK) == 0) {
    return payload;
  }
  const std::string doubled = "/resfile/resfile/";
  const auto pos = payload.find(doubled);
  if (pos == std::string::npos) {
    return payload;
  }
  payload.replace(pos, doubled.size(), "/resfile/");
  return payload;
}

}  // namespace

namespace node {
int Start(int argc, char* argv[]);
}

extern "C" __attribute__((visibility("default"))) void Main(NativeChildProcess_Args args) {
  const std::string json = args.entryParams == nullptr ? "" : args.entryParams;
  const std::string home = jsonString(json, "home");
  const std::string tmp = jsonString(json, "tmp");
  const std::string payload = existingPayload(jsonString(json, "payload"));
  const std::string assets = payload + "/assets";
  const std::string log = jsonString(json, "log");
  const std::string password = jsonString(json, "password");
  const int port = jsonInt(json, "port", 4096);

  OH_LOG_INFO(LOG_APP, "starting node payload=%{public}s port=%{public}d", payload.c_str(), port);
  redirectLogs(log);
  setvbuf(stdout, nullptr, _IONBF, 0);
  setvbuf(stderr, nullptr, _IONBF, 0);
  startHarmonySyscallShim();

  if (access((payload + "/boot.mjs").c_str(), R_OK) != 0) {
    OH_LOG_ERROR(LOG_APP, "boot.mjs missing at %{public}s", payload.c_str());
  }

  if (!home.empty()) {
    setenv("HOME", home.c_str(), 1);
    setenv("XDG_CONFIG_HOME", home.c_str(), 1);
    setenv("XDG_DATA_HOME", home.c_str(), 1);
    setenv("XDG_CACHE_HOME", home.c_str(), 1);
    setenv("XDG_STATE_HOME", home.c_str(), 1);
    chdir(home.c_str());
  }
  if (!tmp.empty()) {
    setenv("TMPDIR", tmp.c_str(), 1);
    setenv("TMP", tmp.c_str(), 1);
    setenv("TEMP", tmp.c_str(), 1);
  }
  if (!assets.empty()) {
    setenv("OPENCODE_NODE_ASSETS_DIR", assets.c_str(), 1);
  }
  setenv("OPENCODE_DISABLE_AUTOUPDATE", "1", 1);
  setenv("OPENCODE_CLIENT", "harmonyos", 1);
  if (!password.empty()) {
    setenv("OPENCODE_PASSWORD", password.c_str(), 1);
  }

  const std::string boot = payload + "/boot.mjs";
  const std::string portText = std::to_string(port);
  std::vector<std::string> values = {
    "node",
    "--jitless",
    "--experimental-ffi",
    "--use-system-ca",
    "--disable-warning=ExperimentalWarning",
    boot,
    "serve",
    "--hostname",
    "127.0.0.1",
    "--port",
    portText,
  };

  std::vector<char*> argv;
  argv.reserve(values.size());
  for (auto& value : values) {
    argv.push_back(value.data());
  }

  const int code = node::Start(static_cast<int>(argv.size()), argv.data());
  OH_LOG_ERROR(LOG_APP, "node exited with %{public}d", code);
}
