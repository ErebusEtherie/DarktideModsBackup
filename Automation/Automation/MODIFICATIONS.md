# Alterações da edição privada 2.0.2

- Remoção dos cinco módulos herdados do sequenciador antigo.
- Novo planejamento por grafo de ações nativas e execução por confirmação de transições.
- Nova consulta do contexto da arma e nova persistência compatível com o formato salvo.
- Nova montagem do catálogo de armas; mantidos identificadores, opções, padrões e organização do menu.
- Removidas 25 entradas de tradução sem uso, conservados os 12 idiomas.
- Preservados controles próprios existentes, disparo/carga, Warp, movimento, recuperação e prioridade automática do Purgatio.
- Testes de transição substituem verificações internas dos componentes retirados. Limites em TESTING.md.

Não altera Purgatio, instalação do jogo, ordem de carregamento ou preferências instaladas. Não publica. A procedência histórica da versão anterior não é apagada; ver SOURCE_PROVENANCE.md.


2.0.2: checkbox global de repetição ao segurar o primário, sem modificar os registros de armas, mantendo modos anteriores e os limites de mira/carga/segurança. Sete provas novas e 12 traduções adicionadas. Correção 2.0.1 de empurrão/ataque sucessivo preservada.


Edição 1.0.0 para publicação: cache de topologia, sincronização por passo fixo, preparação restrita de pesados na fila nativa, reconhecimento da varredura atual e continuidade de bloqueio. Preferências mantidas. 139 grupos de testes, matriz pareada de 1.095 cenários e auditoria de origem renovada. Nenhuma publicação foi realizada nesta etapa.


## 1.1.0 — resposta de habilidade — 20/11/2026

AbilityGod foi inspecionado no diagnóstico anterior. A implementação desta versão foi escrita para o Automation e não é o patch da função profile_has nem uma incorporação dos arquivos do AbilityGod. Ela consulta a habilidade realmente equipada, métodos nativos de disponibilidade, cargas, ação e mudança de slot; usa estado por contexto, confirmação e janelas de tentativa. Não consulta profile.talents, não mantém catálogo de talentos por classe e não usa um sinal global consumido na primeira leitura. O conceito de usar habilidades por limites de vida/resistência/Perigo é reconhecido como funcionalidade semelhante, sem atribuir exclusividade à ideia.

O detector LedgeGuard foi removido. Créditos históricos e GPL-3.0 existentes foram preservados. SOURCE_AUDIT.json registra comparação normalizada com as referências disponíveis e o AbilityGod fornecido. Coincidências curtas de sintaxe/API não constituem uma certificação jurídica; houve contato prévio com referências, portanto não se declara um processo formal de clean room.


# Automation 1.1.0 — revisão para publicação — 20/11/2026

- Mantida a versão 1.1.0; revisão interna `20261120-public-audit-1`.
- Corrigido o rearme de habilidades com várias cargas quando o jogo desconta a carga depois de confirmar a ativação ou a troca para o slot da habilidade.
- Modos de disparo equivalentes consolidados em Automático por arma. Global / desligado explica a herança do padrão global. Migração preserva percentuais, filtros e ciclos salvos.
- Revisadas instruções de movimento, arma à distância, atalho geral, Warp, habilidades e cada etapa dos ciclos nos 12 idiomas. 134 chaves / 1.608 entradas verificadas.
- 158 grupos de testes, 6.000 combinações de estado do acionador e 1.095 cenários de ciclos aprovados. Pacote extraído revalidado antes da entrega.
- Mantida a remoção do antiqueda e da supressão direcional de pulo. Prioridade de comandos manuais, Blitz, Warp e Purgatio verificada.
- Documentação atualizada, licença e créditos preservados. O usuário informou funcionamento da compilação anterior no jogo; a revisão atual tem validação automatizada adicional, sem nova missão executada pelo agente.
- Não houve publicação ou alteração na instalação do jogo nesta etapa.
