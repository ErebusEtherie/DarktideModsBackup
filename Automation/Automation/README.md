# Automation 1.1.0

**Sicarius | TioKill** — pacote preparado para publicação. Este trabalho não realizou envio ao Nexus nem instalação no jogo.

1.1.0 acrescenta respostas automáticas de habilidade e remove a proteção de bordas, preservando ciclos e preferências anteriores. O nome do mod continua Automation; não é necessário refazer os ciclos salvos.

## Instalação

Requer Darktide Mod Loader e Darktide Mod Framework. Com o jogo fechado, substitua `mods/Automation` pela pasta Automation deste arquivo e mantenha uma única entrada `Automation` no `mod_load_order.txt`, depois do framework. Não use simultaneamente com Skitarius. Desative controladores separados com funções sobrepostas, como AutismusPerturbatus, MeSecurumFacio e AbilityGod quando aplicável. Purgatio Accurata permanece opcional e separado.

## Como usar

Escolha a arma no menu antes de editar. Selecione um modelo de ciclo ou configure até 12 etapas e o ponto de repetição. Segure o ataque primário para executar o ciclo. Sem um ciclo próprio, a arma usa o ciclo global. Soltar, trocar de arma ou usar comandos manuais devolve o controle conforme o estado nativo do jogo.

Em Disparo à distância, configure carga e filtros por arma. O modo Automático por arma concentra os antigos modos habilitados equivalentes; Global / desligado herda o global na arma ou desliga o modo na entrada global. As preferências anteriores são migradas sem apagar dados. A caixa **Automatizar disparo sucessivo** é um atalho geral, desligado por padrão, que repete o primário ao segurar mesmo com o modo salvo desligado. Desligar a caixa restaura os modos já salvos; não os apaga. Com a condição de inimigo ativada, os disparos ao segurar dependem da mira. Cliques novos continuam manuais. O botão secundário dos cajados conserva sua função e o percentual de carga aplicável.

O controle de Warp usa os limiares configurados e o uso opcional de habilidades. Movimento inclui os modos de corrida, ciclo corrida/deslize, esquiva e assistência de estamina. A assistência de estamina é opcional e reduz os custos locais de corrida/empurrão em 70%; regras e autoridade do jogo continuam podendo limitar efeitos. Facas e granadas conservam seus controles configuráveis. Não há perfis nem indicador adicional de ciclo na tela.

Idioma automático e seleção manual nos 12 idiomas da interface do jogo. Todas as opções visíveis, exemplos e limites estão em **GUIDE.md**.


## Habilidades de combate

Abra **Habilidades de combate** e ligue **Acionar habilidade automaticamente**. A função vem desligada. Configure resistência baixa (padrão 20%), vida baixa (35%) e Perigo elevado (0%, somente Psyker). Zero ignora aquele critério; qualquer critério habilitado pode solicitar a habilidade equipada. Vida/resistência em 100% solicita uso com a barra cheia sempre que a política de recarga permitir. Para imitar “resistência ou vida”, use os dois primeiros e deixe Perigo em zero.

A habilidade usa sua direção e mira atuais; habilidades de posicionamento continuam sujeitas às regras nativas do local. Pedidos manuais, Blitz, estados incapacitados, menus e habilidades em andamento são preservados. Com múltiplas cargas, uma condição continuamente satisfeita não esvazia a reserva: um novo episódio do limiar ou uma carga recuperada permite novo uso. O controle de Warp já existente tem prioridade quando ele está solicitando uma habilidade.

Desative outro acionador automático equivalente ao usar esta opção, para evitar políticas concorrentes. Não é necessário instalar AbilityGod. O Automation não altera arquivos ou configurações desse mod.

Pulos, tentativas de transpor grades e esquivas não passam mais por uma proteção de bordas do Automation. Preferências antigas de antiqueda são ignoradas. Os limites normais de movimento e colisão do jogo continuam existindo.

## Eficiência e auditoria

A revisão elimina buscas repetidas de caminhos e sincroniza a entrada com o passo fixo da simulação. Pesados podem usar a fila nativa quando seguro; leves, empurrões e especiais conservam suas sequências de liberação. O motor não reduz os tempos de carga, dano ou recuperação impostos pela arma, nem altera velocidade/dano para acelerar ciclos.

**TESTING.md**, **TEST_RESULTS.json** e **PERFORMANCE_AUDIT.json** documentam os testes e a comparação com a versão 1.0.0. O usuário relatou funcionamento no jogo da compilação 1.1.0 anterior à auditoria. Os refinamentos desta revisão passaram pelos testes locais; não foi executada uma nova missão pelo agente nem medido ganho de FPS. Condições de talentos, bênçãos, rede e mods podem exigir validação adicional no jogo.

**SOURCE_PROVENANCE.md**, **SOURCE_AUDIT.json** e **CREDITS.md** identificam o histórico, componentes e limites da análise de origem. Código legível em scripts/. LICENSE contém a GPL-3.0 mantida no projeto. Auditoria técnica não certifica titularidade jurídica exclusiva, autorização externa ou aceitação futura pelo Nexus.
