# Emily · Stardew Valley

**Sua fazenda no Discord, mesmo quando o grupo está em lugares diferentes do mapa.**

Emily é uma assistente para quem joga Stardew Valley sozinho ou em grupo. Ela roda no computador do anfitrião e conecta a fazenda a um canal escolhido no Discord. Só o anfitrião instala o mod. Os convidados participam pelo Discord, sem instalar a Emily.

[Como usar](docs/GUIA.md) · [Versões e compatibilidade](CHANGELOG.md) · [Desenvolvimento](docs/DESENVOLVIMENTO.md)

## Estado do projeto

A [Foundation RC1](docs/FT09.md) encerrou a auditoria com ressalvas. O pacote avaliado mantém o manifesto experimental `2.0.0-alpha.4`. A [documentação técnica e os diagramas](docs/FT10.md) estão consolidados localmente. A [automação da FT11](docs/FT11.md) passou nos dois perfis locais. A execução no GitHub permanece pendente.

**Disponível na base de desenvolvimento** — Inicialização do SQLite, configuração, diagnóstico, ciclo de vida da fazenda e integração de teste com o Discord. O Gateway retomou a sessão após uma queda real e voltou a responder ao comando e ao botão.

**Experiência planejada** — O exemplo abaixo ilustra a Emily completa. Consulte o [roteiro dos 21 módulos](docs/ROADMAP.md) para acompanhar a ordem de implementação.

## Um dia com a Emily

**De manhã**, o grupo confere no painel a data, os compromissos e as tarefas da fazenda. Quem vai para a mina pode combinar com quem fica responsável pelos animais.

**Durante o dia**, os jogadores consultam informações de cultivos, organizam lembretes e votam no próximo investimento. O que cada pessoa vê depende das permissões e das preferências de privacidade.

**No fim do dia**, o resumo ajuda a acompanhar o saldo, os marcos e as metas do grupo. A Emily distingue a variação do dinheiro em caixa do lucro e identifica informações indisponíveis.

A Emily mantém o histórico em um banco local separado dos saves. Os comandos do Discord não executam ações no jogo. Quando o anfitrião fecha o jogo, o bot integrado fica offline.

## O que você precisa

| Quem usa | Requisitos |
| --- | --- |
| Anfitrião | PC Windows x64, Stardew Valley, SMAPI e o pacote da Emily. A combinação testada é Stardew Valley 1.6.15 com SMAPI 4.5.2. |
| Servidor | Canal de texto autorizado e internet. Para comandos e botões, adicione o bot com acesso ao canal e permissão para enviar mensagens. |
| Convidados | Acesso ao Discord e ao canal autorizado. Para entrar na fazenda, valem os requisitos normais do multiplayer. |

Escolha **Gateway** para interações, **webhook** para avisos simples ou **híbrido** para usar ambos. O [guia de configuração](docs/GUIA.md) explica as credenciais de cada modo.

## Sobre o projeto

Desenvolvido por **Xavees**. A primeira geração, Yuzuru Yamai, tem origem no *Stardew Discord Notifier* de **TamKungZ_**. Stardew Valley é de ConcernedApe. Este é um projeto independente.

Repositório de desenvolvimento da Foundation. A distribuição de código e arte de terceiros depende de revisão das permissões aplicáveis.
