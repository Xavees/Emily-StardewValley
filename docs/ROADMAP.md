# Roteiro da Emily 2.0

A Foundation fornece a infraestrutura comum aos 21 módulos. A [FT09](FT09.md) validou o transporte do Discord e o carregamento pelo SMAPI com ressalvas. A [FT10](FT10.md) consolidou a documentação local. A [FT11](FT11.md) validou localmente a automação de compilação e testes.

**Como ler o roteiro** — P0 é o primeiro grupo a implementar. Os grupos seguintes estão em ordem de prioridade. Os recursos descritos são o escopo planejado. O histórico de entregas fica no [changelog](../CHANGELOG.md).

## P0 · Conexão e acesso

| Módulo | O que o grupo poderá fazer |
| --- | --- |
| M01 · Gateway | Usar bot, webhook ou modo híbrido. Retomar a conexão e manter em fila persistente os envios elegíveis. |
| M02 · Comandos | Selecionar uma fazenda autorizada, navegar por respostas paginadas e identificar dados desatualizados. |
| M03 · Permissões | Controlar operações por fazenda em quatro níveis, preservando a privacidade individual até para administradores. |
| M04 · Vinculação | Associar uma conta Discord à identidade persistente do jogador, revisar pendências e desfazer o vínculo. |

## P1 · Consultas e avisos

| Módulo | O que o grupo poderá fazer |
| --- | --- |
| M05 · Wiki | Pesquisar em português e inglês, consultar a fonte e ocultar spoilers. |
| M06 · Preferências | Ajustar avisos por categoria e fazenda ou silenciá-los temporariamente. |
| M07 · Lembretes | Programar lembretes pessoais ou coletivos, recorrências e avisos antecipados. |
| M08 · Painel | Acompanhar um painel por fazenda, atualizado por evento, por intervalo ou a pedido. |

## P2 · Histórico e economia

| Módulo | O que o grupo poderá fazer |
| --- | --- |
| M09 · Sessões | Conferir entradas, saídas, reconexões e duração de cada participação. |
| M10 · Resumos | Comparar períodos reais ou do jogo, com indicação de lacunas nas observações. |
| M11 · Rankings | Comparar habilidades e tempo conectado com regras de empate e indicadores verificáveis. |
| M12 · Acontecimentos | Acompanhar marcos e metas em uma linha do tempo sem repetir anúncios antigos. |
| M17 · Economia | Consultar carteiras e metas. Uma mudança no saldo indica variação de caixa e, isoladamente, não mede lucro. |

## P3 · Planejamento em grupo

| Módulo | O que o grupo poderá fazer |
| --- | --- |
| M13 · Calculadora | Estimar custos e colheitas considerando qualidade, fertilizantes e processamento. |
| M14 · Tarefas | Dividir responsabilidades, acompanhar prazos e consultar o histórico de conclusão. |
| M15 · Planejamento | Planejar áreas e plantios e confirmar a criação de tarefas, sem reservar itens no jogo. |
| M16 · Votações | Votar entre duas e dez opções, alterar o voto e configurar anonimato e prazo. |

## P4 · Consultas individuais e armazenamento

| Módulo | O que o grupo poderá fazer |
| --- | --- |
| M18 · Inventários | Consultar itens, qualidade e espaço livre quando os dados estiverem disponíveis e autorizados. |
| M19 · Estatísticas individuais | Consultar indicadores por período observado, sem atribuir ações por suposição. |
| M20 · Baús | Localizar itens em armazenamentos acessíveis, evitando contar duas vezes o mesmo inventário. |
| M21 · Localização | Compartilhar a região atual no jogo, com opção de desativar e sem histórico permanente. |

O teste real com convidado sem Emily continua pendente. Nenhum comando do Discord deve executar ações arbitrárias no jogo.
