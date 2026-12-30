"""Gera scripts/wunny_dupedata.lua: quanto cada bicho, pedra ou planta larga de cada item.
A tabela vem do gerador do Hury Mods (tools/gerar_obter.py, que lê os arquivos do jogo):
    python tools/gen_dupe_data.py <pasta do lupa> S:/tmp/Ajudante-de-Bau/scripts/ajudantebau/obtainauto.lua
"""
import os, sys
sys.path.insert(0, sys.argv[1])
from lupa.lua51 import LuaRuntime
data = LuaRuntime(encoding="latin-1").execute(open(sys.argv[2], encoding="latin-1").read())
out = ["-- GERADO por tools/gen_dupe_data.py. Não editar à mão: exceções ficam em scripts/wunny_dupe.lua.",
       "-- fonte -> item -> quantos larga em média", "return {"]
for source, items in sorted(data.CHANCE.items()):
    row = []
    for item, c in sorted(items.items()):
        n = c[2] + c[1] if c[1] < 1 else max(c[2], 1)
        row.append("%s = %g" % (item, round(n, 4)))
    out.append("\t%s = { %s }," % (source, ", ".join(row)))
out.append("}")
path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "scripts", "wunny_dupedata.lua")
open(path, "w", encoding="utf8", newline="\n").write("\n".join(out) + "\n")
