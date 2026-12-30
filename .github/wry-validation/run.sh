#!/usr/bin/env bash
set -euo pipefail
adb shell getprop ro.build.version.release
adb shell getprop ro.product.cpu.abi
base=/data/local/tmp/wry-baseline
fixed=/data/local/tmp/wry-fixed
adb push "$RUNNER_TEMP/wry-baseline" "$base"
adb push "$RUNNER_TEMP/wry-fixed" "$fixed"
adb shell chmod 755 "$base" "$fixed"
run_baseline() {
  local name="$1" expected="$2" rc=0
  timeout 45s adb shell "$base --exact $name --nocapture" 2>&1 | tee "$RUNNER_TEMP/baseline-${name##*::}.log" || rc=$?
  test "$rc" -ne 0 && test "$rc" -ne 124
  grep -F "$expected" "$RUNNER_TEMP/baseline-${name##*::}.log"
  grep -F '1 failed' "$RUNNER_TEMP/baseline-${name##*::}.log"
}
run_fixed() {
  local name="$1"
  timeout 45s adb shell "$fixed --exact $name --nocapture" 2>&1 | tee "$RUNNER_TEMP/fixed-${name##*::}.log"
  grep -F '1 passed; 0 failed' "$RUNNER_TEMP/fixed-${name##*::}.log"
}
run_baseline android::main_pipe::tests::main_pipe_send_does_not_wait_for_its_reader 'a send blocked while no reader was running'
run_baseline android::tests::destroy_webview_does_not_wait_for_active_ipc_handler 'destruction waited for the IPC handler'
run_fixed android::main_pipe::tests::main_pipe_send_does_not_wait_for_its_reader
run_fixed android::tests::destroy_webview_does_not_wait_for_active_ipc_handler
adb shell rm "$base" "$fixed"
