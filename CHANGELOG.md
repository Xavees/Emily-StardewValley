# Versões da Emily

## Foundation · FT11 validada localmente

- [Automação de builds e testes](docs/FT11.md) com 465 verificações na cópia limpa e 531 no perfil completo. Execução hospedada pendente.

## Foundation · FT10 · Documentação local consolidada

- [Diagramas](docs/FT10.md) de dependências, inicialização, persistência e encerramento. Guia atualizado e [roteiro dos 21 módulos](docs/ROADMAP.md).

## Foundation RC1 · FT09 encerrada com ressalvas

- 527 verificações aprovadas. Retomada do Gateway após queda real e saída por Alt+F4. O retorno ao título foi confirmado em outra sessão.

- [Ensaio isolado](docs/FT09.md) de atualização da Alpha 2 para a base Alpha 4, com recuperação após falha e 497 verificações aprovadas.

## 2.0.0-alpha.4 · Encerrada com ressalvas

- A [auditoria final](docs/AUDITORIA-ALPHA-4.md) confirmou 485 verificações e a correspondência do pacote com cinco sessões do SMAPI. Próxima etapa prevista para a RC1 é a FT09.

- [FT08](docs/FT08.md) reúne as suítes locais em uma execução e gera um relatório JSON por rodada. Os novos cenários integram ciclo de vida, tratamento de falhas, persistência e isolamento entre ambientes.

- A segunda entrega mapeia os 16 critérios de aceitação e vincula o teste de menu da Alpha 4 ao pacote verificado. A suíte local passou em 434 verificações.

- A Alpha 4 passou no menu do SMAPI. A suíte com 445 verificações distingue o teste de menu do ciclo em fazenda temporária.

- O ciclo em fazenda temporária passou com o Discord desativado. A suíte com 457 verificações inclui a validação simulada do Gateway na Alpha 4.

- A Alpha 4 respondeu ao comando e ao botão no Discord e encerrou o Gateway ao voltar ao título. O validador agora também cobre o ciclo com três mods sem Discord, com 467 verificações no total.

- A sessão com três mods teve dois diagnósticos sem falhas e ficou sem confirmação de saída. O validador distingue o retorno ao título da saída normal. Passaram 475 verificações locais.

- A repetição com três mods confirmou a saída normal. A auditoria da FT08 passou a aceitar consultas repetidas completas em cada fase do teste de fazenda. Passaram 485 verificações.

### FT07 · Encerrada com ressalvas

- As garantias de unicidade verificadas cobrem fazendas e jogadores. Interrupções controladas não simulam falha física do disco nem perda de energia.

- [FT07](docs/FT07.md) adiciona consulta e inserção de fazendas e jogadores por save em uma transação compartilhada. As gravações ficam restritas aos ensaios isolados nesta entrega.
- Primeira entrega com 27 verificações de persistência. Nenhuma alteração nas migrations V001–V011.
- A segunda entrega acrescenta 24 verificações de bloqueio, recuperação entre processos e reversão. Corrigida a confirmação parcial após erro de leitura em uma transação.
- Revisão final favorável à FT08. A suíte cobre recusa explícita, interrupção durante o commit e repetição de inserções. Passaram 404 verificações automatizadas.

## 2.0.0-alpha.3 · Encerrada com ressalvas

- [Parecer final](docs/AUDITORIA-ALPHA-3.md) favorável ao início local da FT07.

- Validação da [FT06](docs/FT06.md) no SMAPI com falha controlada, reinício e duas consultas sem erros. A auditoria registra 335 verificações automatizadas aprovadas.
- Diagnósticos em memória por processo, acessíveis por `diagnostics` na CLI e `emily_diagnostics` no SMAPI.
- Composição comum dos serviços de configuração, SQLite e Discord, com diretórios separados por ambiente.
- [FT05 encerrada com ressalvas](docs/FT05.md). Multiplayer real adiado e conexão demorada com cancelamento limitado pelo SDK.

### FT05 · Ciclo de vida

- O anfitrião abre uma sessão de módulos após carregar a fazenda e inicializar o banco. A conexão Discord continua manual.
- O retorno ao título bloqueia novos comandos, sinaliza cancelamento e encerra os módulos em ordem inversa. A próxima sessão aguarda essa limpeza.
- Foram adicionados testes de troca rápida, falhas parciais e encerramento, além de um roteiro isolado para o SMAPI. O primeiro ciclo real passou no SMAPI. A troca entre duas fazendas passou na mesma execução com Discord desativado. A janela de 30 minutos e a parada automática no título passaram na mesma sessão. A convivência na fazenda com Console Commands e Generic Mod Config Menu passou com o Discord desativado e ativo. O teste multiplayer real aguarda um convidado sem a Emily. A versão com cancelamento cooperativo passou no retorno ao título com Gateway ativo. A saída direta com Gateway conectado passou no SMAPI. A auditoria distingue início cancelado de encerramento de sessão ativa.

## 2.0.0-alpha.2 · Foundation encerrada

Etapa interna encerrada com [ressalvas da auditoria](docs/AUDITORIA-ALPHA-2.md). A reconexão automática e a janela de 30 minutos foram verificadas. A parada no título foi observada em outra sessão. O teste com outros mods ocorreu no menu, sem conexão com o Discord.
| Área | Evidência disponível |
| --- | --- |
| SQLite | 54 tabelas, 11 migrations, verificação de integridade, chaves estrangeiras e checksums. |
| CLI e Discord | Envio pelo bot, comando, botão, bloqueio de canal incorreto, entrega por webhook durante pausa controlada e reinício do Gateway. |
| SMAPI 4.5.2 | Inicialização e reinício isolados, comandos de diagnóstico, bloqueio sem anfitrião ativo e banco preservado. |
| Atualização | Backup fora de Mods, comparação SHA-256 e restauração ensaiada com falha simulada. |
| Recursos da fazenda | Painel, lembretes, economia, tarefas, votações e demais módulos de jogo estão no planejamento. |

Os testes simulados de limite de requisições e entrega incerta não equivalem a uma interrupção real de rede.

## Próximas etapas

Após a validação local da FT11, começam os módulos P0 de Gateway, comandos, permissões e vinculação. A [ordem de implementação](docs/ROADMAP.md) distingue a infraestrutura validada dos recursos planejados.
