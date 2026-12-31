import spinal.core._
import riscv.soc.RamType
object Elaborate extends App {
  val ram = RamType.ExternalAxi4(128 KiB)
  SpinalConfig(targetDirectory="protected").generateVerilog(riscv.plugins.cheriEncrypt.SoC.static(ram))
  SpinalConfig(targetDirectory="base").generateVerilog(riscv.plugins.cheri.SoC.static(ram))
}
