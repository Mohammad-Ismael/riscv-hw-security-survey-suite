#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build/src
cd build
export JAVA_HOME=$(realpath "${JDK17:-../../dasics/build/jdk}")
export PATH="$JAVA_HOME/bin:$PATH"
export COURSIER_REPOSITORIES=https://repo.maven.apache.org/maven2
export JAVA_TOOL_OPTIONS="-Xmx3g -XX:ActiveProcessorCount=2"
test -s mill.jar || curl -fsSLo mill.jar https://repo.maven.apache.org/maven2/com/lihaoyi/mill-dist/0.11.7/mill-dist-0.11.7.jar
cat > build.sc <<'EOF'
import mill._, scalalib._
object dut extends ScalaModule {
 override def scalacOptions = Seq("-Xsource:2.11")
 def scalaVersion = "2.12.17"
 def ivyDeps = Agg(ivy"edu.berkeley.cs::chisel3:3.4.4")
 override def sources = T.sources(millSourcePath / os.up / "src")
}
EOF
path=rocket-chip/src/main/scala/tile/LazyRoCC.scala
rev=e09324d074b288428a4d150b937f7d0b73d7d08e
if test -f "../../../repositories/rvdfi/repo/$path"; then
 sed 's/\r$//' "../../../repositories/rvdfi/repo/$path" > source.scala
else
 curl -fsSL "https://raw.githubusercontent.com/flwave/RVDFI/$rev/$path" -o source.scala
fi
echo "f72c82f9cd238571a69f3a5d895d1f83abaaa17525d7f4b302e59e245a6cdc09  source.scala" | sha256sum -c -
{
echo 'import Chisel._'
sed -n '211,254p' source.scala | sed 's/(implicit p: Parameters)//'
echo 'object Emit extends App { chisel3.Driver.execute(Array("--target-dir","."), () => new DFILdOptBuf(64,64)) }'
} > src/Dut.scala
bash mill.jar -i dut.runMain Emit
cp DFILdOptBuf.v dut.v
