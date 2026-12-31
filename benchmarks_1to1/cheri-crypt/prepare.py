"""Keep simulation initializers. Lower constant ROMs for Design Compiler."""
from pathlib import Path
import re
for variant in ['base','protected']:
    root=Path(variant)
    rtl=(root/'Core.v').read_text()
    if variant == 'protected':
        rtl+='\n'+Path('../../../repositories/cheri-crypt/repo/proteus/sim/gfm128_16.v').read_text()
    (root/'full.v').write_text(rtl)
    def lower(m):
        filename, name=m.groups()
        if name not in ('sBoxMem','rconMem'):
            assert name in ('regs','entries','TaggerFsm_tags','MemoryTagger_tags')
            return '// Writable array. ASIC power-up state is unspecified.'
        words=(root/filename).read_text().split()
        assert len(words)==(256 if name=='sBoxMem' else 10)
        n=(len(words)-1).bit_length()
        body=[f'function [7:0] lookup_{name}; input [{n-1}:0] addr; begin case(addr)']
        for i,w in enumerate(words):
            assert re.fullmatch('[01]{8}',w)
            body.append(f"{n}'d{i}: lookup_{name}=8'b{w};")
        return '\n'.join(body+[f"default: lookup_{name}=8'bx; endcase end endfunction"])
    dc=re.sub(r'initial begin\s+\$readmemb\("([^"]+)",(\w+)\);\s+end',lower,rtl)
    dc=re.sub(r' = (sBoxMem|rconMem)\[(\w+)\];',r' = lookup_\1(\2);',dc)
    assert '$readmem' not in dc and ' = sBoxMem[' not in dc
    # DC requires a single clocked process for each writable array.
    for name,count in [('TaggerFsm_tags' if variant=='protected' else 'MemoryTagger_tags',2),('entries',5 if variant=='protected' else 0)]:
        pat=r'  always @\(posedge clk\) begin\n(    if\(\w+\) begin\n      '+name+r'\[.*?;[\n]    end\n)  end'
        blocks=re.findall(pat,dc)
        assert len(blocks)==count,(name,len(blocks))
        if blocks:
            dc=re.sub(pat,'',dc)
            first=dc.index('endmodule',dc.index(' '+name+' ['))
            dc=dc[:first]+'  always @(posedge clk) begin\n'+''.join(blocks)+'  end\n'+dc[first:]
    (root/'dc.v').write_text(dc)
