# Desenvolvimento e próximas entregas

## Compilar e testar

Use Windows x64, Git e o SDK .NET 10. A CLI e os testes executam em .NET 10. As bibliotecas e o mod usam C# 10 e .NET 6 por compatibilidade com o SMAPI. Para compilar a solução completa, instale o jogo e o SMAPI localmente.

```powershell
dotnet run --project tests/Emily.SmokeTests -c Release
dotnet build Emily.sln -c Release -m:1
dotnet run --project src/Emily.Cli -c Release
```

Se o jogo estiver em outro diretório, passe `-p:GamePath="D:\Jogos\Stardew Valley"` ao build. A CLI tem dados próprios. Use `path` para localizar o diretório e `help` para listar os comandos. Feche a CLI antes de testar no jogo.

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
- `Update-Foundation.ps1` é específico para a Alpha 2 já instalada. Ele espera o pacote validado em `build/FT04-check`. Para gerar esse pacote em uma pasta nova, execute `dotnet build src/Emily.Mod/Emily.Mod.csproj -c Release -r win-x64 --self-contained false -o build/FT04-check`. Teste em uma cópia antes da instalação. Nunca inclua bancos, credenciais ou DLLs do jogo.
- `Testar-Gateway.ps1` pede as credenciais em campos ocultos. O parâmetro `-Hybrid` habilita o teste de contingência. Só use com autorização para enviar mensagens reais no destino.

## Fluxo de versões

Mantenha a referência integrada em `main`. Abra uma branch curta por mudança, por exemplo `fix/ft04-reconexao`. No pull request, registre o objetivo, os testes realizados, limitações e como reverter. Atualize [o histórico](../CHANGELOG.md) antes de integrar.

Quando uma versão for aprovada, confira o manifesto e marque o commit correspondente com uma tag de versão. Anexe apenas o pacote compilado e revisado à release autorizada. Mantenha prévias identificadas como pré-lançamentos. Não publique automaticamente.
