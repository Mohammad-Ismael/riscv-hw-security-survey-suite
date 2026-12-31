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
path=rocket-chip/varanus/Komodo.scala
rev=41b367f6b096e98bfcdcaab19b1f4c43b23c29ff
if test -f "../../../repositories/raft/repo/$path"; then
 sed 's/\r$//' "../../../repositories/raft/repo/$path" > source.scala
else
 curl -fsSL "https://raw.githubusercontent.com/Compass-All/Raft/$rev/$path" -o source.scala
fi
test "$(git hash-object source.scala)" = efd41ff2e65509b69aac7698c40e2814d2914b0a
{
echo 'import chisel3._'
cat <<'SCALA'
class ShadowSlice extends Module {
 val io = IO(new Bundle {
   val valid = Input(Bool())
   val seed = Input(Bool())
   val tag = Input(UInt(1.W))
   val fn = Input(UInt(5.W))
   val in1 = Input(UInt(5.W))
   val in2 = Input(UInt(5.W))
   val out = Input(UInt(5.W))
   val state = Output(UInt(32.W))
 })
SCALA
sed -n '47p' source.scala | sed 's/RegInit(Vec(/RegInit(VecInit(/'
echo 'when(io.seed){shadowrf(io.out) := io.tag}.elsewhen(io.valid){'
sed -n '310p' source.scala | sed 's/controlUnit.smallact_alu_req.bits\./io./g'
echo '}; io.state := shadowrf.asUInt }'
echo 'object Emit extends App { chisel3.Driver.execute(Array("--target-dir","."), () => new ShadowSlice) }'
} > src/Dut.scala
bash mill.jar -i dut.runMain Emit
cp ShadowSlice.v dut.v
