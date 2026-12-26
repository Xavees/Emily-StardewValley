# Guia da Emily para anfitriões e convidados

> A configuração abaixo serve ao anfitrião que já possui o pacote compilado. Consulte a [validação da Foundation](FT09.md) e o [roteiro dos recursos planejados](ROADMAP.md). O teste com convidado sem a Emily continua pendente.

## Antes da primeira partida

1. O anfitrião instala o [SMAPI](https://smapi.io/) e abre o jogo uma vez para conferir a instalação.
2. Com o jogo fechado, extraia o pacote compilado da Emily na pasta `Mods`. A pasta do mod deve conter `manifest.json` e `Emily.Mod.dll` lado a lado. O código-fonte do GitHub é destinado ao desenvolvimento.
3. Escolha um canal de texto para a fazenda. Use um canal de testes na primeira configuração. Restrinja a leitura às pessoas que podem ver os avisos.
4. Configure o modo de comunicação e abra o jogo pelo SMAPI. Não é necessário hospedar um servidor externo nem instalar o SDK .NET para usar o pacote compilado.

## Escolha o modo de comunicação

| Modo | Credenciais no computador do anfitrião | Uso |
| --- | --- | --- |
| `disabled` | Nenhuma | Mantém a integração desligada. É o padrão inicial. |
| `gateway` | Token do bot | Comandos, botões e mensagens do bot. |
| `webhook` | URL do webhook | Avisos no canal da integração, sem receber comandos. |
| `hybrid` | Token e URL do webhook | Prioriza o bot. Se o Gateway estiver indisponível antes do envio, usa o webhook. |

Uma mensagem cujo recebimento ficou incerto não é repetida automaticamente por outro transporte. Se toda a conexão com a internet cair, o webhook também fica indisponível.

### Configurar o Discord

- **Bot** — use uma aplicação no [Discord Developer Portal](https://discord.com/developers/applications). Instale-a no servidor com os escopos `bot` e `applications.commands`. Conceda **Ver canal** e **Enviar mensagens** no canal escolhido. Os participantes precisam poder usar comandos de aplicativo. Evite conceder Administrador.
- **Webhook** — em *Editar canal → Integrações → Webhooks*, crie ou selecione um webhook desse canal. No modo híbrido, confira se ele aponta para o mesmo servidor e canal do bot.
- **Identificadores** — ative o modo desenvolvedor do Discord e copie os IDs do servidor e do canal. Guarde-os como texto, sem arredondar nem converter para números.

## Configuração local da Foundation

Na primeira execução, a Emily cria `Mods/EmilyFoundation/foundation-data/config.json`. Feche o jogo antes de editar. Este exemplo usa IDs fictícios.

```json
{
  "version": 1,
  "communicationMode": "gateway",
  "locale": "pt-BR",
  "panelRefreshSeconds": 60,
  "discordGuildId": "123456789012345678",
  "discordChannelId": "234567890123456789"
}
```

O token e a URL do webhook ficam nas variáveis de ambiente `EMILY_DISCORD_TOKEN` e `EMILY_DISCORD_WEBHOOK` do processo que inicia o jogo. Use somente as necessárias. Não cole segredos no JSON, no console do SMAPI, em capturas de tela ou em issues. Inicie apenas uma sessão por token.

## Conferir a conexão na Foundation

No console do SMAPI, execute `emily_status`, `emily_config` e `emily_discord status`. No menu inicial, o transporte fica parado. Com uma fazenda ativa e como anfitrião, use `emily_discord start`. Confira o estado antes de enviar.

O comando `emily_discord test` envia uma mensagem real. No Gateway, use `/emily-test` no canal autorizado e clique em **Testar**. Digite `emily_discord stop` para encerrar. Para consultar as falhas locais na Alpha 4, execute `emily_diagnostics`. O resultado `failures=0` indica ausência de falhas registradas pelo diagnóstico. Para confirmar a conexão, confira também a resposta do comando e do botão.

| Sintoma | O que verificar |
| --- | --- |
| O bot responde ao comando, mas a mensagem pública falha com 403 | Confira a permissão efetiva **Enviar mensagens** para o bot naquele canal. |
| Canal não autorizado | Compare os IDs configurados com o servidor e o canal em que o comando foi usado. |
| O aplicativo não responde | Confira se o jogo ou a CLI ainda está rodando e se o Gateway está conectado. |
| O webhook falhou sem confirmação | Confira o canal antes de repetir o teste para evitar duplicação. |

## Encerrar a sessão

Ao voltar ao título, espere o registro de transporte parado e a mensagem `Farm session closed` antes de fechar o jogo. Fechar pelo Alt+F4 pode acionar o descarte diretamente. Essa diferença importa ao conferir os registros de uma reconexão.

## Atualizações

Com o jogo e a CLI fechados, faça backup da pasta completa da Emily fora de `Mods`. Preserve `foundation-data`, que contém a configuração e o banco local. Verifique o histórico da versão antes de trocar os arquivos. Não misture a pasta da Emily com a instalação antiga do StardewDiscordNotifier.
