#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
classes="$(mktemp -d)"
trap 'rm -rf "$classes"' EXIT
java -m jdk.compiler/com.sun.tools.javac.Main -d "$classes" \
  src/main/java/com/bk/ew300dac/{Protocol,Presets,ProfileStore}.java \
  tests/{ProtocolTest,PresetTest,ProfileStoreTest,BoundaryAudit,RangeTest}.java
for test in ProtocolTest PresetTest ProfileStoreTest BoundaryAudit RangeTest; do
  java -cp "$classes" "com.bk.ew300dac.$test"
done
