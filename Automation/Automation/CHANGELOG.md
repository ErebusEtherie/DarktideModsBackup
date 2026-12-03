# Automation 1.1.0 — revisão para publicação — 20/11/2026

- Mantida a versão 1.1.0; revisão interna `20261120-public-audit-1`.
- Corrigido o rearme de habilidades com várias cargas quando o jogo desconta a carga depois de confirmar a ativação ou a troca para o slot da habilidade.
- Modos de disparo equivalentes consolidados em Automático por arma. Global / desligado explica a herança do padrão global. Migração preserva percentuais, filtros e ciclos salvos.
- Revisadas instruções de movimento, arma à distância, atalho geral, Warp, habilidades e cada etapa dos ciclos nos 12 idiomas. 134 chaves / 1.608 entradas verificadas.
- 158 grupos de testes, 6.000 combinações de estado do acionador e 1.095 cenários de ciclos aprovados. Pacote extraído revalidado antes da entrega.
- Mantida a remoção do antiqueda e da supressão direcional de pulo. Prioridade de comandos manuais, Blitz, Warp e Purgatio verificada.
- Documentação atualizada, licença e créditos preservados. O usuário informou funcionamento da compilação anterior no jogo; a revisão atual tem validação automatizada adicional, sem nova missão executada pelo agente.
- Não houve publicação ou alteração na instalação do jogo nesta etapa.

# Automation 1.1.0 — 20/11/2026

- Nova seção Habilidades de combate com acionamento opcional da habilidade equipada por resistência, vida ou Perigo. Limiares independentes combinados por OU; zero desativa uma condição.
- Identificação por habilidade realmente equipada, disponibilidade e confirmação nativa. Funciona sem consultar o formato dos talentos, sem incorporar o registro ou o motor do AbilityGod.
- Pedidos limitados, confirmação de ação/carga/slot e preservação da reserva em habilidades com múltiplas cargas. Comandos manuais, menus, Blitz e habilidades já ativas têm prioridade. Controle de Warp existente permanece coordenado.
- Retirados LedgeGuard, sondagens de aterrissagem e a opção de proteção de bordas. Retirada também a supressão de pulo ao esquivar; preferências antigas dessas funções não têm efeito.
- Menu e descrições em 12 idiomas, usando os grupos e cores do Automation e widgets nativos do DMF.
- 152 grupos de testes locais aprovados, incluindo os dois caminhos de leitura de entrada e sua delegação aninhada. Comparação de 1.095 cenários de ciclos com a versão 1.0.0, sem regressão na matriz avaliada.
- Pacote preparado nas pastas solicitadas; nenhuma publicação ou substituição da instalação do jogo foi feita. Validação em missão permanece pendente.

# Automation 1.0.0 — edição preparada para publicação — 08/11/2026

- Numeração destinada ao Nexus após os builds privados 2.0.x; mesmas preferências e modo de uso.
- Cache de rotas nativas reduz buscas e alocações repetidas.
- Entrada e motor sincronizados ao passo fixo para evitar atrasos ou travas quando há várias simulações no mesmo quadro de entrada.
- Preparação antecipada restrita aos pesados, dentro do buffer nativo e após o dano. Leves, empurrões, especiais e suas liberações mantidos.
- Uso do término real da varredura da ação atual e continuidade de bloqueio confirmado.
- 139 grupos aprovados; 1.095 cenários pareados sem regressão de tempo na matriz local e provas adicionais a 15/30/60 Hz.
- Auditoria técnica, histórico de origem, créditos, licença, fontes e hashes incluídos. Sem teste em missão, envio ao Nexus ou instalação nesta etapa.

## Histórico de builds privados

# Automation 2.0.2 — 08/11/2026

- Nova caixa Automatizar disparo sucessivo, geral e desligada por padrão, na seção Disparo à distância.
- Segurar primário repete tiros mesmo quando o modo salvo da arma está desligado; soltar encerra novos pedidos. Não regrava configurações por arma.
- Respeitados filtros/condição de mira, carga, segurança do Warp e prioridade do Purgatio; secundário isolado e Blitz preservados.
- Rótulo e descrição nos 12 idiomas. 132 grupos de testes aprovados, incluindo as regressões da 2.0.1.
- Pastas de desenvolvimento/pronta e compactado atualizados. Sem publicação ou instalação no jogo.

# Automation 2.0.1 — 08/11/2026

- Corrigida confirmação perdida do ataque após empurrão quando o parser nativo enfileira o ataque antes da abertura da cadeia.
- Correção equivalente para preparação de pesados; avanço continua dependendo da ação nativa confirmada.
- Repetição, última etapa, continuidade da sequência e execução única cobertas pelo parser nativo do jogo.
- 125 grupos de testes aprovados, com 1.095 cenários de ciclos em 73 modelos e três velocidades, além das regressões anteriores.
- Snapshots do log incluem posição no ciclo e solicitação pendente. Sem novo controle na interface.
- Auditoria de origem renovada, com histórico e créditos preservados. Sem publicação ou instalação no jogo.

# Automation 2.0.0 — 07/11/2026

Sicarius | TioKill — edição privada.

- Substituída a base herdada de ciclos por WeaponContext, SettingsStore, NativeActionGraph e CycleMachine, com arquitetura própria e consulta às transições nativas.
- Preservados menu, preferências e modo de uso; retiradas apenas traduções sem uso.
- Confirmação nativa por nome/tempo da ação, controle por amostra, suporte a variantes condicionais e respeito às janelas de dano e de carga.
- 121 testes locais aprovados, incluindo ciclos nos 73 modelos corpo a corpo e regressões dos 64 de distância e 18 Blitz.
- Auditoria de procedência, relatório de testes e fontes legíveis incluídos. Sem teste em missão nesta entrega.
- Sem publicação, instalação ou alteração de outros mods.

## Histórico anterior (implementação antiga, preservado como histórico)

# Automation 1.3.4 — 01/11/2026

Autoria: Sicarius | TioKill.

- Scrier na fase final é renovado quando a habilidade volta e o Perigo está entre 90% e 100%, com o uso de habilidades autorizado.
- Removido adiamento contínuo que impedia a segunda ativação durante proteção ativa.
- Proteção antiga não confirma nova ativação; confirmação nativa, ciclos de proteção e fallback de expurgo são limitados e auditados.
- Purgatio ativo recebe prioridade de mira/disparo/carga automaticamente no backend, sem novas configurações.
- Preservadas decisões negativas, liberação de carga e segurança do Warp nas duas ordens de hooks.
- Log interno registra renovação e controlador de disparo. Tooltips de Warp atualizados nos 12 idiomas.
- 119 verificações aprovadas. Pasta pronta e compactado atualizados; instalação do jogo preservada, sem teste em missão da 1.3.4.

# Automation 1.3.3 — 01/11/2026

Autoria: Sicarius | TioKill.

- Blitz separado dos ciclos, disparo e condição de mira das armas, corrigindo reinício do canal do Choque.
- Mantidos Warp e auxiliares Psyker no Blitz; proteção real do Scrier permite continuidade com Perigo alto.
- Expurgo mantém prioridade no limiar sem proteção e antes do fim da proteção final do Scrier.
- Movimento automático não cancela Blitz em uso; comandos manuais continuam disponíveis.
- Troca de slot limpa decisões e entradas de arma pendentes, inclusive no mesmo frame.
- Falha reproduzida no backup 1.3.2 e corrigida na 1.3.3 em teste do roteador completo.
- 105 verificações aprovadas, com 18 modelos adicionais de Blitz/granadas auditados.
- Pasta pronta e compactado atualizados; instalação do jogo preservada, sem teste em missão da 1.3.3.

# Automation 1.3.2

Autoria: Sicarius | TioKill.

- Cada nova pressão física do primário é manual e pode disparar sem inimigo na mira.
- Ao segurar, a pressão inicial é manual; repetições seguintes conservam a condição de mira.
- Cliques curtos e repetidos não exigem uma amostra de manutenção nem deixam repetição após soltar.
- Clique durante a carga permite solicitar o lançamento manual, sujeito às regras nativas e à prioridade do Warp.
- Opção renomeada para Condicionar disparo ao segurar, com descrições claras nos 12 idiomas.
- Mantidas as cargas e correções da 1.3.1. 96 verificações aprovadas.
- Pasta pronta e compactado atualizados; instalação do jogo preservada, sem teste em missão da 1.3.2.

# Automation 1.3.1

Autoria: Sicarius | TioKill.

- Primário segurado preserva o ataque primário; secundário físico seleciona sua carga nativa.
- Direito sozinho lança a carga dos quatro cajados na porcentagem configurada, com a condição de mira.
- Canais e recuperações não enfileiram primários extras; preservados os requisitos nativos de cada cajado.
- Inferbroca/Helbore mantém a liberação até confirmação nativa, nas três marcas e em hip/ADS.
- Warp respeita bloqueios deliberados de carga/disparo, mantendo prioridade do expurgo de emergência.
- Percentual individual de carga é preservado quando o modo de disparo é herdado do global.
- Critério da mira preservado, com tratamento de atores inválidos e transições de mundo.
- Tooltips de disparo/carga atualizados nos 12 idiomas. 91 verificações aprovadas.
- Desenvolvimento e pasta pronta/compactado atualizados. Instalação do jogo preservada; sem teste em missão da 1.3.1.

# Automation 1.3.0 — 31/10/2026

Autoria: Sicarius | TioKill.

- Habilidade Psyker pronta aos 99% com fallback ao expurgo configurado quando indisponível; emergência final do Scrier tem prioridade.
- Disparo condicionado exige botão físico segurado e inimigo vivo no raio da mira, com obstáculos e registro nativo de inimigos.
- Execução à distância própria para cargas secundárias, cajados, Helbore e cancelamento nativo de plasma com calor alto.
- Corrida/deslize opcional por distância, compromisso nativo e prioridade de comandos manuais.
- Ataque especial pesado retirado e migrado; capacidades por arma e limite de passos de especial sem progresso.
- Especiais corpo a corpo por segurar preservados; plantar escudo Ogryn depende apenas do comando físico.
- Perfis/atalhos de perfis, ajuda com interrogação e indicador de ciclo removidos, incluindo seus módulos de desenho.
- Menu nativo com idioma no topo, modelos de ciclo, editor recolhido e tooltips traduzidos para os 12 idiomas.
- Recuperação manual de habilidade/troca tem prioridade sobre ataques gerados. Consumíveis não herdam repetição.
- 80 testes aprovados, 64 modelos à distância e 73 corpo a corpo auditados; sem teste de missão/renderização da 1.3.0.
- Log recente identifica erro externo do InventoryInspect, sem alterar esse mod. Instalação do jogo preservada.

# Automation 1.2.1 — 31/10/2026

Autoria: Sicarius | TioKill.

- Corrigido crash font_data do contador: fonte registrada proxima_nova_bold e visibilidade no próprio widget.
- Ajuda usa linha completa, utilidade nativa de texto, medição sem limite de altura e margens consistentes.
- Hooks da ajuda anexados à view requerida do DMF; identificação direta por setting_id, sem depender de metadados extras.
- Fallback de ajuda curto com tooltip; sem parágrafo no rótulo de botão.
- Cabeçalho sem autoria/versão duplicadas; arma equipada selecionada por botão idempotente.
- Scrier: distingue formação dos acúmulos, proteção final e bônus de dano sem imunidade.
- Leitura de duração pelo relógio FixedFrame; cache por frame, leitura das coleções de buffs e limpeza no respawn/estado.
- Expurgo imediato para proteção de 1,5 segundo e duração final desconhecida. Habilidades não adiam expurgo de emergência.
- 71 verificações aprovadas, incluindo reprodução do crash com a função nativa do renderizador e registro de fontes nos 12 idiomas.
- Mantidos os controladores e as integrações anteriores; Choque, Ruptura Cerebral e Chama Anímica somente no backend.
- Automação não reinstalada/reativada no jogo; renderização gráfica completa da 1.2.1 ainda não executada.

# Automation 1.2.0 — 31/10/2026

Autoria: Sicarius | TioKill.

- Corrigido hook inexistente de habilidade: consume_ability_charge substitui use_ability_charge.
- Especial dos escudos Ogryn acompanha somente a tecla física, sem prolongamento pelo ciclo/buffer.
- Idioma automático/manual no topo; 12 idiomas nativos e normalização regional.
- Textos explicativos por seção, edição de etapas recolhida, modelos prontos e três perfis compartilhados por manter/alternar.
- Quarto perfil e variantes anteriores preservados em configurações internas, sem apagar dados antigos.
- Marcador de progresso do ciclo redesenhado, em metal/marfim e sem recursos gráficos adicionais.
- Modo adaptativo de disparo e classificação por tipo nativo; corrigido disparo bloqueando da shotpistol/escudo.
- Disparo condicionado ao raio exato da mira, com opção/atalho, sem movimentar câmera ou procurar alvos.
- Warp: permissões e limiares por habilidade, antecipação de 2–5 segundos para proteção finita do Scrier.
- Choque, Ruptura Cerebral e Chama Anímica continuam no backend. Diagnóstico de propagação somente no arquivo local.
- 63 verificações automatizadas aprovadas, incluindo 64 modelos de armas à distância e dois escudos.
- Renderização nativa e missões da 1.2.0 ainda não executadas; a sessão inspecionada usava 1.1.0.

# Automation 1.1.0 — 31/10/2026

Autoria: Sicarius | TioKill.

- MeSecurumFacio incorporado: recuperação, movimento e bordas no Automation.
- Dispatchers de hooks compostos; um roteador de entradas para os três motores.
- Intenções manuais separadas de comandos gerados pelos ciclos e Psyker.
- Corrida coordenada com recarga, cajados e expurgo; seis modos e aliases consistentes.
- Estamina conectada às funções nativas, limitada ao jogador local, sem hooks por respawn.
- Erros isolados e recuperação com espera progressiva, sem desligamento permanente por falha isolada.
- Log por sessão sobrescrito no início, limitado a 64 eventos; sem IO no caminho de entrada.
- Menu essencial reduzido de 76 para 52 nós; idioma efetivo do jogo em 12 idiomas.
- Correções anteriores de Ogryn e consumíveis preservadas.
- 46 verificações automáticas aprovadas; teste em missão e inspeção visual nativa pendentes.

## 1.0.0

Integração inicial Skitarius e AutismusPerturbatus, correções de ciclos e pacote privado.
