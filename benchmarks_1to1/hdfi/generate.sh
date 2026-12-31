#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
chip=$(realpath ../../repositories/hdfi/repo/chip)
test "$(cd "$chip" && git rev-parse HEAD)" = b917c9e245ad1121549b300d9cb548d926a9cdeb
mkdir -p build
cd build
mkdir -p jars classes
for x in compiler library reflect; do
  f=scala-$x-2.11.6.jar
  curl -fsSLo jars/$f https://repo.maven.apache.org/maven2/org/scala-lang/scala-$x/2.11.6/$f
done
for mods in chisel "hardfloat junctions uncore rocket zscale ."; do
  src=()
  for m in $mods; do
    while IFS= read -r -d '' file; do src+=("$file"); done < <(find "$chip/$m/src/main/scala" -name '*.scala' -print0)
  done
  java -Xmx4G -Xss8M -cp 'jars/*:classes' scala.tools.nsc.Main -usejavacp -d classes "${src[@]}"
done
java -Xmx5G -Xss8M -cp 'jars/*:classes' rocketchip.TestGenerator Top --W0W --minimumCompatibility 3.0.0 --backend v --configInstance rocketchip.DefaultTaggerCPPConfig --compileInitializationUnoptimized --targetDir . --configDump
sed -E 's/\<union\>/union_hdfi/g;s/\<interconnect\>/interconnect_hdfi/g' Top.DefaultTaggerCPPConfig.v > dut.v
python3 ../ports.py
