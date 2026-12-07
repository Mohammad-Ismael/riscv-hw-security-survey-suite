#!/usr/bin/env python3
"""Prepare Yosys-elaborated Cheshire Verilog for clean Synopsys DC linking.

1. Normalizes tied-off SerialLink clocks (`posedge/negedge 1'h0/1` -> `clk_i`).
2. Replaces Yosys `\\$bwmux` black-box cells with synthesizable `cheshire_bwmux`.
3. Uniquifies each `tc_sram_bb #(...)` instance into an exact-port-width
   black-box stub matching Yosys's post-`opt_clean` connected signal widths
   so Synopsys DC `link` completes with zero `LINK-3` / `LINK-5` / `LINK-25`.
"""
import re
import sys

CLK_RE = re.compile(r"(posedge|negedge) 1'h[01]")
DECL_RE = re.compile(
    r"^\s*(?:wire|reg|input|output|inout)\s*(?:\[\s*(\d+)\s*:\s*(\d+)\s*\]\s*)?(\\[^\s;]+|[A-Za-z_][A-Za-z0-9_$]*)\s*;",
    re.MULTILINE,
)
SRAM_INST_RE = re.compile(
    r"tc_sram_bb\s*#\s*\(\s*"
    r"\.AddrWidth\(32'd(\d+)\),\s*"
    r"\.BeWidth\(32'd(\d+)\),\s*"
    r"\.ByteWidth\(32'd(\d+)\),\s*"
    r"\.DataWidth\(32'd(\d+)\),\s*"
    r"\.NumPorts\(32'd(\d+)\),\s*"
    r"\.NumWords\(32'd(\d+)\)\s*"
    r"\)\s*([^\s(]+)\s*\((.*?)\)\s*;",
    re.DOTALL,
)
PORT_CONN_RE = re.compile(r"\.([A-Za-z0-9_]+)\s*\((.*?)\)\s*(?:,|$)", re.DOTALL)

BWMUX_DEF = """module cheshire_bwmux #(
  parameter WIDTH = 1
) (
  input  [WIDTH-1:0] A,
  input  [WIDTH-1:0] B,
  input  [WIDTH-1:0] S,
  output [WIDTH-1:0] Y
);
  assign Y = (A & ~S) | (B & S);
endmodule

"""


def split_top_level(expr: str) -> list[str]:
    parts, depth, cur = [], 0, []
    for ch in expr:
        if ch in "({[":
            depth += 1
        elif ch in ")}]":
            depth -= 1
        if ch == "," and depth == 0:
            parts.append("".join(cur).strip())
            cur = []
        else:
            cur.append(ch)
    if cur:
        parts.append("".join(cur).strip())
    return parts


def expr_width(expr: str, widths: dict[str, int]) -> int:
    s = expr.strip()
    if s.startswith("{") and s.endswith("}"):
        inner = s[1:-1].strip()
        rep_m = re.match(r"^(\d+)\s*\{(.*)\}$", inner, re.DOTALL)
        if rep_m:
            return int(rep_m.group(1)) * expr_width(rep_m.group(2), widths)
        return sum(expr_width(p, widths) for p in split_top_level(inner))
    lit_m = re.match(r"^(\d+)'[bhdBoH][0-9a-fA-FxXzZ_]+$", s)
    if lit_m:
        return int(lit_m.group(1))
    slice_m = re.search(r"\[\s*(\d+)\s*:\s*(\d+)\s*\]\s*$", s)
    if slice_m:
        return abs(int(slice_m.group(1)) - int(slice_m.group(2))) + 1
    bit_m = re.search(r"\[\s*\d+\s*\]\s*$", s)
    if bit_m:
        return 1
    ident = s.strip()
    return widths.get(ident, 1)


def main() -> None:
    if len(sys.argv) != 3:
        sys.exit(f"Usage: {sys.argv[0]} <input.v> <output.v>")
    src_path, dst_path = sys.argv[1], sys.argv[2]
    with open(src_path, "r", encoding="utf-8") as fh:
        text = fh.read()

    text = CLK_RE.sub(r"\1 clk_i", text)
    text = text.replace(r"\$bwmux", "cheshire_bwmux")

    widths: dict[str, int] = {}
    for m in DECL_RE.finditer(text):
        hi, lo, name = m.groups()
        widths[name.strip()] = (abs(int(hi) - int(lo)) + 1) if hi is not None else 1

    stubs: dict[tuple, str] = {}
    stub_names: dict[tuple, str] = {}
    n_sram = 0

    def _repl(match: re.Match) -> str:
        nonlocal n_sram
        n_sram += 1
        aw, bew, bw, dw, np, nw, inst_name, conns_raw = match.groups()
        conns = {}
        for pm in PORT_CONN_RE.finditer(conns_raw):
            pname, pexpr = pm.group(1), pm.group(2).strip()
            conns[pname] = pexpr

        w_req = expr_width(conns.get("req_i", "1'b0"), widths)
        w_we = expr_width(conns.get("we_i", "1'b0"), widths)
        w_addr = expr_width(conns.get("addr_i", "1'b0"), widths)
        w_wdata = expr_width(conns.get("wdata_i", "1'b0"), widths)
        w_be = expr_width(conns.get("be_i", "1'b0"), widths)
        w_rdata = expr_width(conns.get("rdata_o", "1'b0"), widths)

        sig = (int(nw), int(dw), w_req, w_we, w_addr, w_wdata, w_be, w_rdata)
        if sig not in stubs:
            mod_name = f"tc_sram_bb_w{nw}_d{dw}_a{w_addr}_b{w_be}_r{w_rdata}"
            stub_names[sig] = mod_name
            stubs[sig] = (
                f"module {mod_name} (\n"
                f"  input  clk_i,\n"
                f"  input  rst_ni,\n"
                f"  input  [{max(w_req-1,0)}:0] req_i,\n"
                f"  input  [{max(w_we-1,0)}:0] we_i,\n"
                f"  input  [{max(w_addr-1,0)}:0] addr_i,\n"
                f"  input  [{max(w_wdata-1,0)}:0] wdata_i,\n"
                f"  input  [{max(w_be-1,0)}:0] be_i,\n"
                f"  output [{max(w_rdata-1,0)}:0] rdata_o\n"
                f");\n"
                f"endmodule\n\n"
            )
        return f"{stub_names[sig]} {inst_name} ({conns_raw});"

    text = SRAM_INST_RE.sub(_repl, text)
    header = BWMUX_DEF + "".join(stubs.values())
    with open(dst_path, "w", encoding="utf-8") as fh:
        fh.write(header)
        fh.write(text)

    print(f"Prepared {dst_path}: {n_sram} SRAM instances across {len(stubs)} unique exact-width stubs")


if __name__ == "__main__":
    main()
