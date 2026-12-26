# Auditoria final da Foundation Alpha 3

**Parecer favorável ao início local da FT07 da Alpha 4, com ressalvas.** A [FT05](FT05.md) e a [FT06](FT06.md) oferecem base para desenvolver e testar repositórios e transações em bancos isolados. O parecer não autoriza instalação, publicação ou ativação dos 21 módulos. A instalação normal continua na Alpha 2.

Base local 4f566e4 com alterações de trabalho e arquivos ainda fora do Git. SDK 10.0.405, Windows x64. O parecer usa novas execuções automatizadas e relatórios locais de sessões já encerradas. Não houve nova sessão de jogo nem envio ao Discord durante a auditoria.

## Resultado reproduzido

| Verificação | Resultado |
|---|---|
| Solução Release e pacote win-x64 | 0 erros e 0 avisos em ambos |
| NuGet | Nenhum pacote vulnerável indicado pela fonte nuget.org nos seis projetos, incluindo transitivos, na consulta realizada |
| Smoke C# | 171 verificações e FOUNDATION SMOKE PASS |
| PowerShell | 85 de ciclo e diagnóstico, 8 de compatibilidade, 17 de reconexão |
| SQLite histórico | 54 casos distintos, sem duplicar classes importadas |
| Total automatizado | 335 verificações aprovadas |
| Integridade | Os 12 bancos temporários das sessões abaixo passaram em integrity_check e foreign_key_check em leitura exclusiva dos arquivos fechados, sem WAL pendente. Cada banco apresentou 54 tabelas, 104 índices, 18 triggers e 11 registros de migration |
| Preservação | SHA-256 de V001–V011 conferido em database/migrations, no pacote novo, nas 12 cópias de teste e nos respectivos históricos do banco contra database/checksums.sha256. As 15 DLLs e o manifesto instalados da Emily coincidem com FT04-check |
| Privacidade | Nenhum padrão de token ou webhook longo do Discord encontrado nos 58 arquivos selecionados de código, configuração e documentação e 55 relatórios de eventos e auditoria. A busca não cobre todos os formatos, arquivos ignorados ou histórico Git |

## Evidência real e limites

Identificadores abreviados das pastas FarmTest em build. Foram consultados audit.txt, events.txt e as revisões disponíveis. O último log do SMAPI foi revalidado diretamente.

- **FT05** — c1a4600c e 2df3e854 confirmam um ciclo e duas fazendas consecutivas. fdec3417 exigiu revisão por dois pares de comando e botão. c5849ff6 confirma parada automática. 49403b72 reuniu 30 amostras em 1.804 segundos, comando, botão e parada no título. e34fffe2 registrou saída direta. e1819b4b e b8ec308b cobrem três mods com Discord desligado e ligado, respectivamente.
- **Multiplayer inconclusivo** — bf65f1b2 registrou DB EXIT. Falta um convidado sem Emily. Não contar como aprovação.
- **FT06** — 58b072d6 confirmou o diagnóstico inicial. 16702e27 permanece REVIEW_REQUIRED automaticamente pelo comando digitado sem o s final. A revisão manual confirmou a única falha esperada e o mesmo resumo no descarte. b53e4ac5 confirmou DB QUERY OK QUERY OK EXIT com zero falhas nas duas respostas, sem avisos. O processo novo usava outra pasta válida.
- **Correspondência de binários** — As 15 DLLs e o manifesto do pacote Final-FT06-2cf6118b87314ec2ba962a2fb83a14a7 coincidem por SHA-256 com FT06-check e as três sessões da FT06. As nove sessões da FT05 diferem nas DLLs Emily.Mod, Emily.Application e Emily.Infrastructure. Os testes reais de fazenda, Discord e compatibilidade são evidência histórica da FT05. Repetir o fluxo integrado no candidato à distribuição antes de instalá-lo ou distribuí-lo.

## Revisão técnica e pendências

A composição por construtor separa os dados da CLI e do mod. O ModEntry consulta o contexto do jogo na thread do SMAPI e encaminha eventos pela fila. FarmLifecycle serializa as transições, invalida a sessão na saída e realiza limpeza em ordem inversa. O Gateway exige solicitação explícita. Os testes cobrem comandos tardios, conexão pendente, falhas de parada e descarte e o bloqueio de um segundo Gateway. A simulação de conexão lenta não comprova cancelamento imediato no DSharpPlus 4.5.3. O limite de dois segundos restringe a espera do mod. A limpeza pode permanecer pendente ao encerrar o processo.

O bootstrap SQLite usa WAL, synchronous FULL, chaves estrangeiras, espera de cinco segundos, transação de escrita antecipada e verificação do histórico. A criação de conexão é privada ao bootstrap. Para a FT07, assegurar as configurações por conexão e testar commit, rollback, concorrência e isolamento entre fazendas em bases temporárias. Validar parâmetros SQL e a mesma transação entre repositórios participantes. Preservar V001–V011. Nenhuma mudança de esquema é necessária para iniciar. O bootstrap atual exige exatamente 11 arquivos, ponto a revisar caso uma nova migration seja aprovada.

O estado local inclui código e testes ainda não rastreados. O commit isolado não reproduz esta auditoria. Revisar o conjunto antes de futura publicação autorizada. Não houve mudança de regra de negócio.

## Reprodução

Na raiz, com dependências já restauradas para a solução e uma pasta nova de saída para o pacote.

~~~powershell
dotnet build Emily.sln -c Release -m:1 --no-restore -v:q
dotnet build src/Emily.Mod/Emily.Mod.csproj -c Release -r win-x64 --self-contained false -o "build/Final-FT06-$([guid]::NewGuid().ToString('N'))" -v:q
dotnet list Emily.sln package --vulnerable --include-transitive --no-restore
dotnet run --project tests/Emily.SmokeTests -c Release --no-build
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Testar-Ciclo.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Testar-Compatibilidade.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Testar-Reconexao.ps1
git diff --check
~~~

Em docs/database-baseline, com o interpretador Python local disponível.

~~~powershell
python -B -m unittest -q test_advanced.AdvancedTests test_audit.AuditTests test_migrations.MigrationTests test_schema.SchemaTests
~~~
