# Auditoria final da Foundation Alpha 4

**FT07 e FT08 encerradas com ressalvas. A base está apta a iniciar a FT09, etapa de testes integrados da RC1.** A aprovação vale para o desenvolvimento local. Distribuição, instalação sobre a versão anterior e os 21 módulos permanecem fora do escopo.

## Verificação reproduzível

Na raiz, com os [pré-requisitos da FT08](FT08.md), execute os comandos abaixo.

~~~powershell
python -B tests/validar_foundation.py
dotnet build Emily.sln -c Release -m:1 --no-restore -v:q
dotnet list Emily.sln package --vulnerable --include-transitive --no-restore
git diff --check
~~~

A rodada local build/FT08-055071af2af8413ab71af59ce7a13116/report.json passou nas nove etapas. Release, Windows x64 e conferência do pacote passaram. As outras seis etapas somaram 485 verificações.

| Suíte | Aprovadas |
|---|---:|
| C# | 253 |
| Ciclo e diagnóstico | 144 |
| Compatibilidade simulada | 8 |
| Reconexão simulada | 17 |
| SQLite histórico | 54 |
| Executor | 9 |

A compilação Release independente terminou com zero avisos e erros. O NuGet não sinalizou vulnerabilidades conhecidas nas dependências diretas ou transitivas dos seis projetos consultados. A verificação de espaços do Git passou nas alterações rastreadas. A base histórica dos testes é local e ignorada pelo Git. Uma instalação limpa ainda requer essa base para reproduzir a suíte.

## Conferência dos ensaios anteriores do SMAPI

Os hashes SHA-256 das 15 DLLs e do manifesto coincidiram com o pacote recompilado e com os relatórios originais nas cinco sessões. A leitura dos cinco bancos temporários confirmou integridade, ausência de violações de chaves estrangeiras e os 11 checksums de V001–V011. Os arquivos SQL também conferiram. Cada banco tinha zero fazendas e jogadores. As gravações são exercitadas em testes sintéticos da [FT07](FT07.md) e da [FT08](FT08.md).

| Sessão em build/FarmTest-* | Resultado observado |
|---|---|
| 0d5c3060 | Menu e diagnósticos |
| 09e9c982 | Fazenda temporária sem Discord e retorno ao título |
| fb101f81 | Emily isolada, Gateway, comando, botão, parada automática e saída normal |
| cb7b7439 | Três mods, retorno confirmado e saída inconclusiva |
| 286b1d31 | Três mods sem Discord, duas consultas na fazenda, uma no menu e saída normal |

Na última sessão, audit-reviewed.txt confirma o descarte e a saída após a revisão do validador para aceitar consultas repetidas. O registro original permanece preservado. A repetição cobre o cenário de saída, sem esclarecer a interrupção anterior. As pastas 2270e4ba e f01c7bc7 só registram preparação e foram excluídas da contagem.

## Pendências para a FT09

1. Repetir com três mods e Gateway ativo no mesmo pacote. Verificar comando, botão, reconexão após queda e encerramento automático no título. Manter o teste no canal autorizado.
2. Testar o anfitrião com convidado sem Emily quando disponível. Manter o caso pendente até haver evidência real.
3. Verificar o cancelamento de conexão demorada, considerando a espera limitada do mod e as [ressalvas da Alpha 3](AUDITORIA-ALPHA-3.md). Revisar também as [ressalvas do transporte](AUDITORIA-ALPHA-2.md).
4. Ensaiar atualização e recuperação em cópia isolada com dados sintéticos. As interrupções de processo da FT07 não cobrem queda de energia ou dano físico. As chaves únicas protegem fazendas e jogadores, sem garantir entrega única no Discord.

Os 16 critérios mapeados na FT08 têm coberturas diferentes. A FT09 deve separar evidências da candidata, simulações e resultados históricos antes de decidir sobre a RC1.
