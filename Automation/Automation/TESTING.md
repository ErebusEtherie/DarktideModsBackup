# Validação — Automation 1.1.0

Revisão `20261120-public-audit-1` — 20/11/2026. **158 grupos aprovados**, LuaJIT 2.1 / Lua 5.1. TEST_RESULTS.json contém os resultados.

- Ciclos, disparo, cajados, Helbore, Blitz, Warp/Scrier, movimento, recuperação, menu e prioridade dos hooks reais do Purgatio nas duas ordens.
- Rearme de habilidades com consumo tardio da carga, após confirmação de ação ou slot; preservação de reserva e resposta à recuperação posterior.
- Migração dos antigos modos habilitados sem perder carga, mira ou sequência.
- 134 chaves em 12 idiomas: 1.608 entradas com cobertura exata, formatação válida, estilos equilibrados e etapas com instruções próprias. Apenas mod_description é intencionalmente vazio. Texto igual ao inglês revisado: nome do produto e a palavra espanhola General.
- Os 12 menus foram construídos pelo código nativo do DMF com o mesmo conjunto de controles. Isso não é uma renderização de todas as resoluções/fontes no jogo.
- 6.000 combinações determinísticas de prontidão, atividade, vida, resistência, Perigo, slots e intenção manual. Falha interna injetada confirma preservação do comando nativo e recuperação do módulo.
- 100.000 consultas do acionador sem coleta de lixo: 14,844 KiB no harness. Não é uso de memória total do jogo.
- Matriz de 1.095 cenários de ciclos em 73 armas: 1095 iguais, 0 mais rápidos, 0 mais lentos que a referência 1.0.0; ordem e confirmações preservadas.

Os scripts de teste ficam em tests/ no desenvolvimento. Dependem de Python, Lupa/LuaJIT, snapshot externo do jogo, DMF e fonte local do Purgatio. Referência dos contratos da nova função: 1.13.0 / 419fe18d414a618ce0474bd015bab470afb446d6; matriz nativa anterior: e46b8926cfa3fa35503e4b80b15aab7a804314e4. Dependências e código do jogo não são incorporados ao pacote jogável.

O usuário informou que a compilação 1.1.0 anterior a esta auditoria estava funcionando no jogo. Esse relato foi registrado como validação do usuário, não como teste de missão desta revisão pelo agente. Permanecem fora do escopo validação exaustiva de rede, todos os mods, talentos/bênçãos e renderização em toda resolução. Não se promete ausência absoluta de bugs ou ganho de FPS.
