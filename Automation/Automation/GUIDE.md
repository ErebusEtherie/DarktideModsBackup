# Automation 1.1.0 — User guide / Guia de uso

**Sicarius | TioKill** · GPL-3.0-only · 12 interface languages

## English

### Install and update

Requires Darktide Mod Loader and Darktide Mod Framework. Close the game and replace the old Automation folder with the new one. The result must be `mods/Automation/Automation.mod`, not a second nested Automation folder. Keep one `Automation` entry after the framework in `mod_load_order.txt`. Personal preferences are stored separately by DMF; this archive does not contain the author's game settings.

Do not run Automation simultaneously with Skitarius. Disable overlapping standalone AutismusPerturbatus and MeSecurumFacio controllers. If automatic combat abilities are enabled here, disable AbilityGod or other automatic ability controllers. Purgatio Accurata is optional: it retains priority over ranged aim/fire, with Warp safety coordinated by Automation. It does not require another mod's code to be included in this package.

### Interface and general controls

Automatic language follows the game. Manual choices: English, Brazilian Portuguese, French, German, Spanish, Italian, Polish, Russian, Japanese, Korean, simplified Chinese and traditional Chinese. Regional codes map to those language families; separate dialect translations are not promised. Close and reopen mod options after changing language. Weapon names follow the game language.

Enable Automation is on by default. The unassigned toggle shortcut changes runtime operation while that main switch is on; it is ignored in menus and does not rewrite weapon settings. Hover controls and section headings for instructions. There are no profile slots, profile shortcuts or extra cycle HUD indicators. Change configurations through the menu.

### Melee cycles

Select the weapon before editing, using the list or Select equipped melee weapon. The global melee entry is the fallback for weapons without their own nonempty sequence. Changes save automatically.

Cycle templates: light; heavy; light/heavy; push/heavy; push-follow-up/heavy; or custom. A template replaces the selected weapon's 12 steps immediately. Editing a step switches to custom. Available actions: off/none, light, heavy, push, push follow-up, block, weapon special, deactivate special, swap and return. Empty or unsupported actions are skipped. Weapon resources and native action transitions still apply.

Hold primary attack to run the cycle. The repeat point chooses where it restarts after the final action. An empty repeat point uses the next valid step, otherwise the first. Run once stops until attack is released and pressed again. A single heavy step repeats heavies; push/heavy adds a plain push, while push-follow-up/heavy includes its follow-up strike. Ogryn shield planting remains manual: hold the weapon-special button and release it to stop planting.

### Ranged fire

Select the ranged weapon or its global entry. **Automatic by weapon** repeats held primary fire and releases eligible secondary charges at the selected percentage. **Global / off** uses the configured global mode for a weapon; in the global entry it disables that mode. Legacy enabled modes are migrated to Automatic by weapon while preserving charge and aiming settings.

Release charge: 1–100%, default 100%. A saved weapon-specific charge override survives inheritance of the global fire mode. Hold secondary to use a staff's secondary; primary remains primary. The game's minimum charge, channel, animation and recovery windows still apply. Ordinary gun aiming is not converted into a staff charge. Specials remain manual.

The aim filter permits automatic fire while aiming, hip firing or both. The global Automate successive fire checkbox is off by default; enabling it repeats held primary even when no automatic mode is selected. Turning it off restores saved modes without deleting them. It does not independently start secondary, special or Blitz attacks.

Condition fire while holding requires an enemy in the sight ray for automatic repeats and eligible automatic casts. Each new physical click remains manual, including the initial shot when starting to hold. Release stops requesting repeats. Allies and walls can block the condition. The unassigned condition hotkey only works while its checkbox is enabled and never starts firing by itself. Flames, areas and slow projectiles can be less suitable for an exact sight ray. Committed attacks may finish after the enemy leaves the ray. The condition takes priority over the repetition aim filter; Purgatio retains its ranged ownership when active.

### Warp

Automatic quelling is on by default: start 95%, stop 60%. The effective stop remains below the start. Recovery can interrupt attacks to request quelling; native ability protection is respected. Turning Warp recovery off also disables its specific Peril-ability requests. General combat-response settings remain independent.

Use abilities to control Peril is off by default and requires Warp recovery. A ready Scrier or Venting Shriek is requested at 99%; otherwise the configured quelling threshold applies. During Scrier's ending protection at 90–100% Peril, a ready ability can be requested again. Unconfirmed/unavailable renewal falls back to requesting quelling when the game allows it. The controller distinguishes actual overload protection from the damage-bonus icon. It does not grant immunity, extend duration or change cooldowns.

### Combat response

Automatic combat ability is off by default and uses the currently equipped ability. Thresholds: low toughness 20%, low health 35%, high Peril 0%. All accept 0–100. Zero ignores that condition; any enabled condition can trigger. Toughness/health compare at or below the value; Psyker Peril compares at or above it. For toughness OR health, enable those two and leave Peril at zero. A 100% health/toughness value permits use at full bars when available.

Current aim/direction governs placement. Cooldowns, active stances/channels, manual commands, menus, incapacitation and Blitz are respected. Multi-charge abilities preserve their reserve while the same threshold episode continues: a new episode or a restored charge allows another use. This also works when the charge is deducted after the native activation begins. Warp requests already in progress take priority. Do not treat the general Peril threshold as overload protection; keep Warp recovery for automatic quelling.

### Movement and consumables

Sprint modes: game default; resume after interruptions (default); sprint when moving forward; toggle; hold to sprint; hold to walk. Sprint-slide loop is off by default. Start sprinting manually while moving forward; after about two metres it requests slide and sprint near the slide's end. Release forward to stop. It takes priority over sprint-on-forward. Attacks, charges, quelling, swaps and manual movement can pause it; native terrain/speed conditions still apply.

Dodge/slide assistance is on by default: a second dodge within about 0.42 seconds requests a slide. Repeat dodge while held is off by default; it uses legal native opportunities and does not reset dodge effectiveness. Stamina assistance is on by default and reduces local sprint/push costs by 70%; disable for native costs. It does not change teammates' stamina.

Fall prevention is removed. Automation does not reject jumps, vault attempts, dodges or dashes because of an unsupported landing. Old anti-fall preferences are ignored. Normal game collision and movement limits remain.

Zealot knives and other grenades have separate settings: one use per physical press (default), game default, or repeat while held. Consumable Blitz is not retried by the equipment queue. Regular grenades still use native aiming/throwing controls.

## Português (Brasil)

### Instalação e compatibilidade

Instale Darktide Mod Loader e Darktide Mod Framework. Com o jogo fechado, substitua a pasta antiga. Confira `mods/Automation/Automation.mod`, sem outra pasta Automation dentro dela. Mantenha uma entrada `Automation` após o framework em `mod_load_order.txt`. As preferências ficam separadas no DMF; o pacote não inclui configurações pessoais do autor.

Não use simultaneamente com Skitarius. Desative os controladores separados AutismusPerturbatus e MeSecurumFacio que sobreponham funções integradas. Ao usar o acionador de habilidades do Automation, desative AbilityGod ou equivalentes. Purgatio Accurata é opcional e conserva prioridade sobre mira/disparos; a segurança de Warp continua coordenada. Essas dependências não acompanham o pacote.

### Geral e idioma

O idioma fica no topo: automático segue o jogo; há seleção manual nos 12 idiomas listados acima. Códigos regionais são associados a essas famílias, sem prometer tradução separada de cada dialeto. Feche e reabra o menu após mudar. Nomes de armas seguem o idioma do jogo.

Ativar Automation vem ligado. O atalho opcional alterna a execução durante o jogo enquanto a chave geral estiver ligada; é ignorado nos menus e não regrava as armas. Não há perfis, atalhos de perfis ou indicador extra do ciclo no HUD. Para alternar configurações, abra o menu. Passe o mouse em cada controle ou título para ver as instruções.

### Ciclos corpo a corpo

Escolha a arma na lista ou em Selecionar arma equipada antes de editar. O padrão global atende armas sem sequência própria preenchida. Tudo é salvo automaticamente. Os modelos são: leves, pesados, leve/pesado, empurrão/pesado, empurrão com ataque sucessivo/pesado e personalizado. Um modelo substitui imediatamente as 12 etapas daquela arma; editar uma etapa seleciona Personalizado.

As ações disponíveis são desligado/nenhum, leve, pesado, empurrão simples, empurrão com ataque sucessivo, bloquear, especial, desativar especial e trocar de arma/voltar. Vazias ou incompatíveis são puladas. Segure o primário para executar. Repetir a partir de escolhe o retorno após a última ação; uma posição vazia usa a próxima válida ou a primeira. Executar uma vez para até soltar e apertar novamente. O especial de plantar o escudo Ogryn exige segurar o botão físico e termina ao soltá-lo.

### Disparo à distância

Escolha a arma ou o padrão global. **Automático por arma** repete o primário segurado e libera cargas secundárias compatíveis no percentual escolhido. **Global / desligado**, nos ajustes de uma arma, herda o modo global; nos ajustes globais, desliga aquele modo. Os antigos modos habilitados passam a Automático por arma sem apagar carga ou filtro de mira.

Liberar carga aceita 1–100%, padrão 100%. A porcentagem específica salva continua valendo quando o modo é herdado. Segure o secundário do cajado para carregar e lançar o secundário; segurar o primário continua usando o primário. Janelas mínimas de carga, canalização, animação, recuperação e cadência pertencem ao jogo. Especiais permanecem manuais.

Condição de mira limita a repetição a mirar, não mirar ou ambos. Automatizar disparo sucessivo é uma caixa global, desligada por padrão: repete o primário segurado mesmo sem modo automático selecionado. Desligá-la preserva os modos salvos. Ela não inicia secundários, especiais ou Blitz por conta própria.

Condicionar disparo ao segurar exige inimigo no raio da mira para repetições e lançamentos automáticos compatíveis. Cada novo clique físico é manual e livre, inclusive o primeiro tiro ao começar a segurar. Soltar para novos pedidos. Paredes e aliados podem bloquear a condição. O atalho só alterna a exigência enquanto a caixa estiver ligada; nunca inicia tiros sozinho. Chamas, áreas e projéteis lentos podem ser pouco adequados ao raio exato. Um ataque já aceito pode terminar depois que a mira sair do alvo. Essa condição prevalece sobre o filtro de mira da repetição; Purgatio ativo mantém a prioridade sobre disparos.

### Controle do Warp

Expurgo automático vem ligado: início 95%, parada 60%, sempre com parada efetiva abaixo do início. Pode interromper ataques para pedir expurgo. A proteção real contra sobrecarga é respeitada. Desligar a recuperação também desliga seus pedidos específicos de habilidade por Perigo; o acionador geral de Habilidades de combate é independente.

Usar habilidades para controlar Perigo vem desligado e exige recuperação do Warp. Se Scrier ou Grito estiver pronto e utilizável, solicita em 99%. Sem habilidade utilizável, vale o limiar de expurgo. Durante a proteção final do Scrier entre 90–100%, pode solicitar renovação quando a habilidade voltar. Sem confirmação ou disponibilidade, solicita expurgo quando permitido. O ícone de dano restante não é tratado como prova de imunidade. Recarga, duração e proteção não são aumentadas.

### Habilidades de combate

Acionar habilidade automaticamente vem desligado e usa a habilidade equipada. Resistência baixa: 20%; vida baixa: 35%; Perigo elevado: 0%. Cada um aceita 0–100. Zero ignora a condição; basta uma habilitada ser atendida. Vida/resistência usam igual ou abaixo; Perigo do Psyker usa igual ou acima. Para resistência OU vida, ajuste os dois primeiros e mantenha Perigo em zero. Vida ou resistência em 100% permite uso com a barra cheia, conforme disponibilidade.

O posicionamento segue sua direção e mira atuais. Respeita recarga, postura/canal ativo, comandos manuais, menus, incapacitação e Blitz. Habilidades com várias cargas preservam a reserva durante a mesma condição contínua; um novo episódio do limiar ou recuperação de carga permite novo uso, mesmo se o desconto acontecer depois do início da ativação. Pedidos de Warp já em andamento têm prioridade. O limiar geral de Perigo não substitui proteção contra explosão nem expurgo automático.

### Movimento e consumíveis

Modos de corrida: padrão do jogo; retomar após interrupções (padrão); correr ao avançar; alternar; segurar para correr; segurar para andar. Corrida/deslize vem desligado: inicie corrida manual ao avançar; após cerca de dois metros, solicita deslize e volta à corrida perto do fim. Soltar avançar termina. Prevalece sobre Correr ao avançar. Ataques, cargas, expurgo, trocas e comandos manuais podem pausar o fluxo; terreno e velocidade ainda limitam a execução.

Assistência de esquiva/deslize vem ligada: segundo toque de esquiva em cerca de 0,42 s pede deslize. Repetir esquiva ao segurar vem desligado e não zera a perda de eficiência das esquivas. Assistência de estamina vem ligada e reduz custos locais de corrida/empurrão em 70%; desligue para os custos normais. Não altera estamina dos companheiros.

A proteção de bordas foi removida. O Automation não veta pulos, tentativas de transpor grades, esquivas ou investidas por falta de apoio. Preferências antigas de antiqueda são ignoradas. Colisões e restrições normais do jogo continuam valendo.

Facas do Zelote e outras granadas têm controles separados: um uso por pressão (padrão), padrão do jogo ou repetir ao segurar. Blitz consumível não entra na fila de repetição da recuperação. Granadas comuns mantêm os comandos nativos de mirar/arremessar.

## Support / Suporte

Report game patch, Automation version/build revision, weapon and mark, ability, sequence, relevant settings and reproduction steps. Local bounded diagnostics reset each game session. The user reported the preceding 1.1.0 build working in game; this audit's refinements were verified through the tests documented in TESTING.md, not an exhaustive mission/network test.

Informe patch, versão/revisão, arma e marca, habilidade, sequência, ajustes e passos de reprodução. O diagnóstico local é limitado e reiniciado a cada sessão. Origem, histórico e licença estão em CREDITS.md, SOURCE_PROVENANCE.md e LICENSE. Development, translations and tests used substantial AI assistance; technical checks do not certify exclusive legal ownership or platform approval.
