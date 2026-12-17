# Versões da Emily

## Em preparação

- Confirmar a reconexão automática do Gateway após uma interrupção real de rede.
- Validar a sessão Discord no SMAPI com o anfitrião dentro da fazenda, incluindo retorno ao título, coexistência com outros mods e encerramento.
- Verificar estabilidade prolongada e multiplayer antes de concluir a Alpha 2.

## 2.0.0-alpha.2 · Foundation

Base de desenvolvimento privada. Sem lançamento estável.

| Área | Evidência disponível |
| --- | --- |
| SQLite | 54 tabelas, 11 migrations, verificação de integridade, chaves estrangeiras e checksums. |
| CLI e Discord | Envio pelo bot, comando, botão, bloqueio de canal incorreto, entrega por webhook durante pausa controlada e reinício do Gateway. |
| SMAPI 4.5.2 | Inicialização e reinício isolados, comandos de diagnóstico, bloqueio sem anfitrião ativo e banco preservado. |
| Atualização | Backup fora de Mods, comparação SHA-256 e restauração ensaiada com falha simulada. |
| Recursos da fazenda | Painel, lembretes, economia, tarefas, votações e demais módulos de jogo estão no planejamento. |

Os testes simulados de limite de requisições e entrega incerta não equivalem a uma interrupção real de rede.

## Próximas versões

As etapas abaixo seguem a ordem do projeto e não representam versões lançadas.

| Etapa | Foco |
| --- | --- |
| Foundation Alpha 3 | Ciclo de vida dos módulos, logs, exceções e composição de serviços. |
| Foundation Alpha 4 | Repositórios, transações e testes de integração. |
| Foundation RC1 | Auditoria e regressão integrada. |
| Foundation 1.0 | Consolidação da base, documentação técnica, UML e automação. |
| Módulos da Emily 2.0 | Comandos, vínculo e permissões primeiro. Depois vêm painel, histórico, planejamento e consultas. |

A numeração da Foundation acompanha a infraestrutura da Emily. A conclusão dessa base não significa a entrega de todos os módulos do bot.
