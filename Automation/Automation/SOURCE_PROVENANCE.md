# Origem do Automation 1.0.0

Histórico iniciado em 07/11/2026. Edição 1.0.0 preparada para publicação em 08/11/2026; sem instalação automática no jogo.

## O que foi substituído

A versão anterior continha código derivado do Skitarius. Isso é verificável no histórico local de construção; a afirmação anterior de que toda a versão 1.3.4 era independente não seria correta.

Foram retirados integralmente do código ativo e da distribuição: AutomationArmoury.lua, AutomationBindManager.lua, AutomationEngram.lua, AutomationOmnissiah.lua e AutomationWeaponManager.lua. Também foi substituída a construção da lista de armas no menu.

Não houve apenas troca de nomes. O novo motor possui quatro componentes:

- WeaponContext: consulta inventário, arma, ação atual, mira e estado do especial.
- SettingsStore: mantém o formato salvo e as opções existentes, separando persistência da execução.
- NativeActionGraph: procura transições curtas nos metadados nativos, sem tabelas copiadas de ciclos por arma.
- CycleMachine: emite entradas e só reconhece uma etapa após confirmação da ação nativa; respeita janelas de dano, carga e cadeia.

O ponto de entrada foi adaptado a esses componentes. A localização foi reduzida às 127 entradas utilizadas pelo menu e notificações, em 12 idiomas. Não são distribuídos modelos gráficos, fontes, ícones ou arquivos de armas de outros mods.

## O que foi mantido

Permaneceram os componentes desenvolvidos anteriormente para este projeto e para os projetos locais apresentados pelo usuário como seus, incluindo controles, movimento, Warp, detecção, recuperação, cajados e compatibilidade com Purgatio. Reutilização entre esses projetos do próprio usuário não foi rotulada como uma reescrita de todo o produto. A identificação de autoria desses projetos depende da procedência declarada e dos arquivos locais; não é uma perícia jurídica de todo seu histórico.

A API do DMF, nomes de ações, identificadores de armas e campos nativos são interfaces necessárias de interoperabilidade. O jogo, Loader, Framework e Purgatio não estão incorporados ao pacote.

## Referências e auditoria

- Contrato nativo: snapshot do jogo e46b8926cfa3fa35503e4b80b15aab7a804314e4, consultado localmente. Não é incluído código do jogo na distribuição.
- Comparação de origem: Skitarius b500a0f091bee9536d6390b1c0a666e1b8166a1d, além do pacote original fornecido, quando disponível.
- SOURCE_AUDIT.json registra hashes e blocos consecutivos após remover comentários, espaços e a diferença do nome dos mods. Coincidências curtas de sintaxe/API foram examinadas; não se encontrou bloco extenso de implementação restante do sequenciador antigo.
- Não foram encontradas descrições de localização longas idênticas às da referência.
- O histórico anterior, com seus créditos e licença, permanece no backup externo `work/before-independent-2.0.0-20261107` do workspace.

Houve contato prévio com o código antigo; portanto esta entrega não afirma seguir um processo formal de clean room com equipes isoladas. O resultado é uma implementação nova do sequenciador e uma auditoria técnica limitada às referências disponíveis. Não é uma certificação de propriedade intelectual, permissão de republicação ou promessa de aceitação pelo Nexus.

## Auditoria complementar — 08/11/2026

A correção 2.0.1 foi escrita no CycleMachine do projeto, sem copiar o motor do Skitarius ou de outro mod. O parser e o formatador do jogo foram executados diretamente a partir do snapshot de referência somente no ambiente de testes. Seus arquivos não estão no pacote jogável. Os componentes anteriores do próprio usuário continuam identificados como reutilização interna; não se declara uma reescrita de todos eles nem titularidade exclusiva de suas dependências.

A comparação de origem foi repetida após a correção. Crédito histórico e LICENSE foram preservados. As coincidências máximas de seis linhas normalizadas são fechamentos de blocos e retornos booleanos, não um bloco substantivo de implementação.


2.0.2: o atalho de disparo foi implementado diretamente no RangedRuntime do próprio projeto e usa o menu padrão do DMF. Não houve incorporação de código ou assets de outros mods nesta alteração. Hashes e limites da comparação continuam registrados em SOURCE_AUDIT.json.


## Preparação da edição 1.0.0 — 08/11/2026

A numeração destinada ao Nexus substitui os builds privados 2.0.x sem migrar ou apagar preferências. O motor próprio foi otimizado com cache e sincronização fixa; não foram incorporados arquivos de outros mods. Os testes leem fontes nativos de referência, externamente, sem incluí-los na distribuição. A nova versão e a comparação técnica não representam permissão de publicação de terceiros nem garantia de aceitação pelo Nexus. A origem e os limites do histórico descritos acima continuam válidos.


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
