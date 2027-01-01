#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
root=$PWD
repo=$(realpath ../../repositories/dasics/repo)
mkdir -p build
cd build
if [[ ! -x jdk/bin/java ]]; then
  curl -fLsS -o java.tar.gz 'https://github.com/adoptium/temurin17-binaries/releases/download/jdk-17.0.21.1%2B2/OpenJDK17U-jdk_x64_linux_hotspot_17.0.21.1_2.tar.gz'
  echo '0b0ac5eab6db6abaec68c9913bcddb31321e5da411c45073d520d9c125e6f7b4  java.tar.gz' | sha256sum -c -
  mkdir -p jdk
  tar xzf java.tar.gz -C jdk --strip-components=1
fi
export JAVA_HOME=$PWD/jdk PATH=$PWD/jdk/bin:$PATH
export COURSIER_REPOSITORIES=https://repo.maven.apache.org/maven2
export JAVA_TOOL_OPTIONS="-Duser.home=$HOME -Xmx4g -XX:ActiveProcessorCount=3"
test -s mill.jar || curl -fsSLo mill.jar https://repo.maven.apache.org/maven2/com/lihaoyi/mill-dist/0.11.7/mill-dist-0.11.7.jar
if [[ ! -f runtime/lib/x86_64-linux-gnu/libc.so.6 ]]; then
  curl -fsSLo libc.deb https://deb.debian.org/debian/pool/main/g/glibc/libc6_2.36-9+deb12u14_amd64.deb
  echo "ba4f88f73dbc3ae9055f3c20f4523bfdbaf1ad13ff95e258924f77d20b4fbedf  libc.deb" | sha256sum -c -
  mkdir -p runtime
  ar p libc.deb data.tar.xz | tar -xJ -C runtime ./lib/x86_64-linux-gnu
fi
cat > firtool <<'SH'
#!/usr/bin/env bash
set -eu
lib=$(dirname "$0")/runtime/lib/x86_64-linux-gnu
exec "$lib/ld-linux-x86-64.so.2" --library-path "$lib" "$HOME/.cache/llvm-firtool/1.62.0/bin/firtool" "$@"
SH
chmod +x firtool
cd "$repo"
test "$(git rev-parse HEAD)" = edea2d355a299afc0c99fbbf86b2ad9ea72a0fec
test "$(cd difftest && git rev-parse HEAD)" = b00463331366d4f13e21daebbeded44b192706e5
if [[ ! -x "$HOME/.cache/llvm-firtool/1.62.0/bin/firtool" ]]; then
  bash "$root/build/mill.jar" -i generator.test.runMain top.TopMain --target-dir "$root/build" BOARD=pynq CORE=inorder || test -x "$HOME/.cache/llvm-firtool/1.62.0/bin/firtool"
fi
bash "$root/build/mill.jar" -i generator.test.runMain top.TopMain --target-dir "$root/build" BOARD=pynq CORE=inorder --firtool-binary-path "$root/build/firtool"
sed -n '/^module DasicsChecker(/,/^endmodule/p' "$root/build/Top.v" > "$root/build/dut.v"
grep -q '^endmodule' "$root/build/dut.v"
