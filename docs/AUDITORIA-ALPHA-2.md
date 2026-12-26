# Parecer técnico da Foundation Alpha 2 · FT04

**Recomendação — avançar para a Alpha 3 (FT05 e FT06).** Nenhuma falha reproduzida bloqueia a etapa de infraestrutura seguinte. O parecer cobre a integração de diagnóstico da FT04. Não autoriza lançamento, publicação, ativação dos módulos funcionais nem acesso ao jogo de convidados.

Base local 4f566e4 com os testes e scripts adicionais da cópia de trabalho. SDK 10.0.405, build Release, Windows x64. A auditoria reutilizou registros reais e não enviou novas mensagens.

## Critérios e resultados

| Critério | Evidência | Resultado |
|---|---|---|
| Compilação e dependências | Seis projetos, NuGet com dependências transitivas | 0 erros, 0 avisos, nenhum pacote vulnerável indicado pelas fontes consultadas |
| Configuração e proteção de credenciais | CLI sem credenciais rejeitou start e test e permaneceu parada. Pré-validação real recusou 401 e depois aceitou 200. Revisão dos logs e configuração | Nenhum padrão de token ou webhook real encontrado na varredura de 81 arquivos locais de trabalho e relatórios. A varredura por padrões não abrange histórico Git nem garante ausência de segredos |
| Escopo e autorização | Testes de servidor, canal e host. Resposta efêmera no canal incorreto e reconhecimento no autorizado | Aprovado para os comandos de diagnóstico. Host ativo exigido no SMAPI para iniciar e testar |
| Gateway, webhook e híbrido | build/gateway-session.txt e gateway-hybrid-1506.txt | Entrega, slash e botão. Pausa induzida do Gateway, entrega por webhook e novo registro. Contingência testada de forma controlada |
| Falhas e duplicidade | TransportChecks e HostChecks com simulações | Rejeição de destino divergente, falhas HTTP, 429 e Retry-After, confirmação ausente e timeout sem reenvio pela aplicação. Não houve teste de saturação do Discord |
| Reconexão | FarmTest-bbefaa47, audit.txt | Um start, queda detectada, RESUMED 12 s após o retorno TCP observado, slash, botão e saída normal |
| Retorno ao título | FarmTest-2dd72cac, audit.txt | TITLE seguido de TITLE_STOP, sem nova solicitação de parada para esse retorno |
| Estabilidade | FarmTest-9aee2f05, audit-reviewed.txt | 30 consultas em 1.803 s sem queda observada, slash e botão ao final, saída normal. StabilityWindowPassed=True. StabilityVerified=False porque a sessão terminou diretamente sem registrar a volta ao título |
| Coexistência | FarmTest-6381c96c, audit-reviewed.txt | 123 s no menu com Console Commands 4.5.2 e Generic Mod Config Menu 1.16.0, sem avisos ou erros. Discord desativado. Reanálise após corrigir a interpretação de ~ no caminho do SMAPI |
| Preservação | Quatro bancos temporários abertos somente para leitura | integrity_check ok, zero violações de chaves estrangeiras, 11 migrations por banco. SHA-256 de V001 a V011 conferido contra o inventário do projeto |

As referências FarmTest usam prefixos das pastas locais em build. A janela de estabilidade e a parada no título foram aceitas como evidências separadas para FT04. O resultado estrito da rodada de estabilidade continua pendente. Consultas de estado e TCP não medem a latência de cada interação durante os 30 minutos.

## Reprodução local

Comandos executados a partir da raiz, com código de saída 0. Os testes do SQLite foram executados em docs/database-baseline com o Python local. A descoberta genérica conta 118 execuções por repetir classes importadas. A seleção explícita abaixo passou nos 54 casos distintos.

~~~powershell
dotnet build Emily.sln -c Release -m:1 --no-restore -v:q
dotnet tests/Emily.SmokeTests/bin/Release/net10.0/Emily.SmokeTests.dll
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Testar-Compatibilidade.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Testar-Reconexao.ps1
dotnet list Emily.sln package --vulnerable --include-transitive --no-restore
git diff --check
Push-Location docs/database-baseline
python -B -m unittest -q test_advanced.AdvancedTests test_audit.AuditTests test_migrations.MigrationTests test_schema.SchemaTests
Pop-Location
~~~

Passaram 90 verificações C#, 8 cenários PowerShell de compatibilidade, 17 cenários PowerShell de ciclo e rede e 54 testes históricos SQLite. Total de 169. O resumo FOUNDATION SMOKE PASS não entra na soma. O Git alertou sobre normalização CRLF para LF em TransportChecks.cs.

A compilação comum acrescenta a revisão Git à versão informativa das quatro DLLs próprias. Para reproduzir os artefatos anteriores ao primeiro commit, foi usado um diretório novo em build com o comando abaixo. As 15 DLLs e o manifesto coincidiram por SHA-256 com a Emily instalada, o pacote FT04-check e as quatro sessões conferidas.

~~~powershell
dotnet build src/Emily.Mod/Emily.Mod.csproj -c Release -r win-x64 --self-contained false --no-restore -p:EnableSourceControlManagerQueries=false -p:IncludeSourceRevisionInInformationalVersion=false -p:EnableSourceLink=false -o build/Final-FT04-repro-325d8f0bf5674426b13604da8db82ca5
~~~

## Pendências e limites

- FT05 e FT06 devem preservar os testes de parada durante operação, exclusão de Gateway duplicado e isolamento da thread do jogo. Revisar cancelamento de conexão demorada e diagnóstico de encerramento além dos dois segundos de espera do mod. O log pode informar apenas o tipo genérico da exceção.
- Repetir futuramente a janela com retorno ao título na mesma sessão para completar o critério combinado. Não classificar o teste anterior como integralmente aprovado.
- Ainda faltam validação multiplayer com convidado sem mod e coexistência dentro da fazenda com outros mods e Discord ativo. O mod original não participou do teste. Os 21 módulos, a entrega persistente e a validação de distribuição ficam fora deste parecer.
- Os scripts de teste estão locais e ainda não rastreados pelo Git. Revisar o conjunto antes de qualquer futura publicação autorizada.
