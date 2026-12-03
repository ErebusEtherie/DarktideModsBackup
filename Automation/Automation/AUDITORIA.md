# Auditoria de publicação — Automation 1.1.0

Revisão `20261120-public-audit-1`, 20/11/2026. Somente preparação local; nenhuma publicação ou instalação no jogo.

## Correções e conexões

O acionador agora acompanha o menor número de cargas observado depois da confirmação. Isso cobre consumo tardio de habilidades com várias cargas e permite reconhecer a carga reposta sem gastar automaticamente a reserva. Continuam preservados limite de tentativa, prontidão nativa, confirmação por ação/slot/carga, canais, Blitz, estados incapacitados e comandos manuais.

O menu foi reduzido a dois modos efetivos de disparo: Global / desligado e Automático por arma. Valores antigos equivalentes são migrados, preservando carga, filtro, ciclos e registros. A nomenclatura deixa explícita a herança global do modo desligado em uma arma.

A chamada geral de habilidade permanece após o controle de Warp e a recuperação de entrada. Foram testados os dois caminhos nativos de leitura, sua delegação aninhada, a prioridade do Purgatio e a recuperação após uma falha injetada. Antiqueda e veto direcional de salto permanecem ausentes do runtime e do menu.

## Idiomas e documentação

LOCALIZATION_AUDIT.json registra 134 chaves e 1.608 entradas em 12 idiomas. Revisão semântica das descrições alteradas, cobertura integral, formatação e cores válidas, sem fallback inglês inesperado. Descrições de seção, atalho, seleção de arma, repetição e cada etapa passaram a explicar a função correspondente. Traduções assistidas por IA não representam certificação de revisores nativos independentes.

GUIDE.md foi refeito em inglês e português com os controles atuais. README, créditos, notas, changelog e relatórios mantêm a versão 1.1.0 e distinguem o relato do usuário dos testes desta revisão.

## Evidência

158 grupos automatizados aprovados, 6.000 combinações de estado e 1.095 cenários de ciclos. SOURCE_AUDIT.json registra comparação normalizada das referências disponíveis; o maior bloco do novo acionador coincidente com AbilityGod tem 3 linhas de sintaxe comum. Não há arquivos desse mod no pacote. Histórico, créditos e GPL-3.0 permanecem preservados; isso não é certificação jurídica de todo o histórico ou garantia de aprovação do Nexus.

O pacote final será extraído, testado e comparado por hashes antes de atualizar Automation(pronto). PUBLICATION_AUDIT.json registra o escopo e os limites. Não se afirma teste de todo o executável nem ausência de conflitos em toda combinação possível de mods e rede.
