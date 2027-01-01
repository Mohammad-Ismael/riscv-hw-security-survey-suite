#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
p=$(realpath ../../repositories/cheri-crypt/repo/proteus)
test "$(cd "$p" && git rev-parse HEAD)" = b8beb12bfcac0d1da16df26b84e8e6e7cacbab73
mkdir -p build
cd build
mkdir -p classes jars
url=https://repo.maven.apache.org/maven2
curl -fsSLo ivy.jar "$url/org/apache/ivy/ivy/2.5.3/ivy-2.5.3.jar"
echo '<ivysettings><settings defaultResolver="central"/><resolvers><ibiblio name="central" m2compatible="true" root="https://repo.maven.apache.org/maven2/"/></resolvers></ivysettings>' > settings.xml
cat > ivy.xml <<'XML'
<ivy-module version="2.0"><info organisation="local" module="proteus"/><dependencies>
<dependency org="org.scala-lang" name="scala-compiler" rev="2.11.12" conf="default->default"/>
<dependency org="com.github.spinalhdl" name="spinalhdl-core_2.11" rev="1.7.3" conf="default->default"/>
<dependency org="com.github.spinalhdl" name="spinalhdl-lib_2.11" rev="1.7.3" conf="default->default"/>
<dependency org="com.github.spinalhdl" name="spinalhdl-idsl-plugin_2.11" rev="1.7.3" conf="default->default"/>
</dependencies></ivy-module>
XML
java -jar ivy.jar -settings settings.xml -ivy ivy.xml -cache "$PWD/cache" -retrieve "jars/[artifact]-[revision].[ext]"
find "$p/src/main/scala" -name '*.scala' -print0 | LC_ALL=C sort -z | xargs -0 java -Xmx4g -Xss4m -cp 'jars/*' scala.tools.nsc.Main -usejavacp -Xplugin:jars/spinalhdl-idsl-plugin_2.11-1.7.3.jar -d classes
bash ../elaborate.sh
