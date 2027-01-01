#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/build"
java -cp 'jars/*:classes' scala.tools.nsc.Main -usejavacp -Xplugin:jars/spinalhdl-idsl-plugin_2.11-1.7.3.jar -d classes ../Elaborate.scala
if [[ ! -x jre11/bin/java ]]; then
  curl -fLsS -o java11.tar.gz 'https://github.com/adoptium/temurin11-binaries/releases/download/jdk-11.0.33.1%2B1/OpenJDK11U-jre_x64_linux_hotspot_11.0.33.1_1.tar.gz'
  echo 'e32167b352a56497b0ac401409321c00948e0a4131d9d1f92abf0f901e7bf62d  java11.tar.gz' | sha256sum -c -
  mkdir -p jre11
  tar -xzf java11.tar.gz --strip-components=1 -C jre11
fi
# Fix identity-hash traversal order for this pinned generator only.
jre11/bin/java -XX:+UnlockExperimentalVMOptions -XX:hashCode=2 -XX:ActiveProcessorCount=2 -Xmx4g -cp 'jars/*:classes' Elaborate
python3 ../prepare.py
python3 ../program.py
