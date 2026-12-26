# Desenvolvimento e próximas entregas

Consulte os [diagramas da FT10](FT10.md) e o [parecer da RC1](FT09.md).

## Compilar e testar

Para conferir uma alteração sem o jogo ou pacotes históricos, use `python -B tests/validar_foundation.py --ci`. Consulte os [perfis da FT11](FT11.md) antes de interpretar o relatório.

A [FT08](FT08.md) reúne a compilação, a auditoria do pacote e os testes isolados. Na raiz, execute `python -B tests/validar_foundation.py` com Python 3.10 ou superior e a base histórica local disponível.

Use Windows x64, Git e o SDK .NET 10. A CLI e os testes executam em .NET 10. As bibliotecas e o mod usam C# 10 e .NET 6 por compatibilidade com o SMAPI. Para compilar a solução completa, instale o jogo e o SMAPI localmente.

```powershell
dotnet run --project tests/Emily.SmokeTests -c Release
dotnet build Emily.sln -c Release -m:1
dotnet run --project src/Emily.Cli -c Release
```

Se o jogo estiver em outro diretório, passe `-p:GamePath="D:\Jogos\Stardew Valley"` ao build. A CLI tem dados próprios. Use `path` para localizar o diretório e `help` para listar os comandos. Feche a CLI antes de testar no jogo.

## Reproduzir a validação integrada

Na raiz, use Windows PowerShell 5.1, Python 3.10 ou superior e o ambiente de compilação descrito acima. A suíte de compatibilidade pressupõe o projeto sob o perfil do Windows. Para a FT09, também são necessários os testes históricos em `docs/database-baseline` e o pacote limpo da Alpha 2 em `build/FT04-check`. Ambos ficam fora do Git.

```powershell
python -B tests/validar_foundation.py --ft09
```

A execução cria `build/FT09-<id>/report.json` e um pacote isolado. Confira o estado geral e as dez etapas. A FT09 encerrou com 527 verificações. Na FT11, o mesmo perfil passou em 531 após a inclusão de quatro testes do executor. A contagem indica o volume de verificações, sem medir cobertura de linhas. Os ensaios reais do Discord e do SMAPI são separados.

| Ambiente | Dados | Como identificar |
| --- | --- | --- |
| CLI | `%LOCALAPPDATA%/Emily-StardewValley/cli-data` | Comando `path` |
| SMAPI | `Mods/EmilyFoundation/foundation-data` sob a pasta de mods selecionada | Linha `Mods go here` no log |
| Ensaio de atualização | `build/FT09-<id>/game` | Arquivos sintéticos e cópia anterior fora de Mods |

## Organização do código

| Pasta | Responsabilidade |
| --- | --- |
| `src/Emily.Domain` | Identidade e regras de domínio. |
| `src/Emily.Application` | Contratos, configuração e coordenação do transporte. |
| `src/Emily.Infrastructure` | Adaptadores SQLite e DSharpPlus. |
| `src/Emily.Mod` | Eventos e comandos do SMAPI. |
| `src/Emily.Cli` | Diagnóstico sem iniciar o jogo. |
| `tests/Emily.SmokeTests` | Testes executáveis com banco temporário e respostas simuladas. |
| `database` | Snapshot, migrations e checksums aprovados. |

Leia as [decisões de arquitetura](ARQUITETURA.md). Preserve os bytes das migrations V001–V011. A evolução do banco exige uma migration nova e testes de upgrade, integridade e restauração.

## Ferramentas de manutenção

- `Build.ps1` gera o pacote em `build/EmilyFoundation`. Inspecione o destino antes de recompilar.
- `Install.ps1` é o instalador inicial e pode mover uma YuzuruFoundation antiga para backup. Não o use para atualizar uma Emily instalada.
- `Update-Foundation.ps1` aceita o caminho explícito do jogo no modo legado, restrito à Alpha 2. O parâmetro exclusivo `-RehearsalId` limita o ensaio da FT09 à pasta da rodada. Preserve o pacote histórico em `build/FT04-check`. A Alpha 3 preserva build/FT05-check e usa build/FT06-check para o [teste de diagnóstico](FT06.md). Não use esse atualizador para instalar a Alpha 3 ou a Alpha 4 no jogo.
- A [FT07 da Alpha 4](FT07.md) usa bancos temporários na suíte C#. Gere o pacote em pasta nova. Os scripts da FT05 e da FT06 exigem os pacotes históricos da Alpha 3.
- [Teste isolado da FT05](FT05.md) descreve a compilação da Alpha 3 e a validação sem token.
- `Testar-Gateway.ps1` pede as credenciais em campos ocultos. O parâmetro `-Hybrid` habilita o teste de contingência. Só use com autorização para enviar mensagens reais no destino.

## Fluxo de versões

Mantenha a referência integrada em `main`. Abra uma branch curta por mudança, por exemplo `fix/ft04-reconexao`. No pull request, registre o objetivo, os testes realizados, limitações e como reverter. Atualize [o histórico](../CHANGELOG.md) antes de integrar.

Quando uma versão for aprovada, confira o manifesto e marque o commit correspondente com uma tag de versão. Anexe apenas o pacote compilado e revisado à release autorizada. Mantenha prévias identificadas como pré-lançamentos. Não publique automaticamente.
