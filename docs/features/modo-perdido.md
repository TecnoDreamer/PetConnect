# Modo Perdido do pet (RF61–RF66)

> Issue #45. Branch `feat/modo-perdido-pet-45`. Decisão:
> `docs/decisions/0010-modo-perdido-situacao-desaparecido.md` (D1–D4,
> aprovadas em 2026-12-16). Roteiro de aparelho:
> `docs/validation/modo-perdido.md`.

O tutor marca um pet como **perdido**. O app passa a mostrar isso no card
da Home e no perfil, com atalhos para o cartaz e os avistamentos do QR. Se
a página pública do QR estiver publicada, ela mostra o destaque "Este pet
está perdido". Quando o pet aparece, o tutor marca como **encontrado** e
tudo volta ao normal. Nada é apagado, nada vai para redes sociais.

## Estado

| Parte | Situação |
|---|---|
| App (domínio, telas, testes) | Neste PR |
| Regras do Firestore | Neste PR. **Deploy pelo proprietário** depois do merge (`firebase deploy --only firestore:rules`) |
| Página pública (`public/index.html`) | Neste PR. **Deploy pelo proprietário** (`firebase deploy --only hosting`) |
| API (campo `lost` na resposta pública) | PR separado no repositório da API. **Deploy pelo proprietário** no Render |
| Teste no aparelho | **Não feito.** Roteiro em `docs/validation/modo-perdido.md` |

## Fonte de dados

| Modo | Modo Perdido |
|---|---|
| Padrão (Firestore, `FirebasePetRepository`) | ✅ |
| `USE_API_PETS=true` (`ApiPetRepository`) | ⛔ Desligado, como o Memorial (`suportaMemorial == false`): a opção não aparece |

## Modelo

Sem campo novo. O pet usa o que o Memorial já criou (ADR 0002):

| Campo em `Pets/{petId}` | Valor no Modo Perdido |
|---|---|
| `situacao` | `"DESAPARECIDO"` (ausente continua = `ATIVO`) |
| `situacaoAtualizadaEm` | horário do servidor da marcação; o app mostra "perdido desde dd/mm/aaaa" |

Cada marcação cria um evento em `Pets/{petId}/eventosSituacao`, com
`motivo` `marcado_perdido` ou `marcado_encontrado`. Local, data e
recompensa do desaparecimento ficam **só no rascunho do cartaz**, no
aparelho (ADR 0007).

## Estados e transições

```mermaid
stateDiagram-v2
    [*] --> ATIVO: cadastro
    ATIVO --> DESAPARECIDO: Marcar como perdido
    DESAPARECIDO --> ATIVO: Marcar como encontrado
    ATIVO --> FALECIDO: Registrar falecimento
    DESAPARECIDO --> FALECIDO: Registrar falecimento
    FALECIDO --> ATIVO: Corrigir marcação
    note right of FALECIDO: FALECIDO → DESAPARECIDO é negado\nno app e nas regras
```

Pedir a situação atual (toque duplo, dois aparelhos) não grava nada.
Uma transição que não existe lança `TransicaoDeSituacaoInvalidaException`
dentro da transação, sem gravar.

```mermaid
sequenceDiagram
    actor Tutor
    participant UI as Configurações / Perfil
    participant Repo as FirebasePetRepository
    participant FS as Firestore
    Tutor->>UI: Marcar como perdido → Confirmar
    UI->>Repo: alterarSituacao(petId, marcarPerdido, atorId)
    Repo->>FS: runTransaction: get(Pets/petId)
    alt já DESAPARECIDO
        Repo-->>UI: nada a fazer
    else FALECIDO
        Repo-->>UI: TransicaoDeSituacaoInvalidaException
        UI-->>Tutor: "A situação mudou em outro aparelho. Nada foi alterado."
    else ATIVO
        Repo->>FS: update(situacao, situacaoAtualizadaEm) + set(eventosSituacao)
        UI-->>Tutor: "Nina está marcado como perdido."
    end
    Note over UI,FS: Sem rede a transação falha: aviso de erro, nada muda.
```

## Fluxos e telas

| Fluxo | Caminho |
|---|---|
| Marcar | Perfil do pet → ⚙ Configurações → seção **Pet perdido** → "Marcar como perdido" → confirmação |
| Ver | Home: selo **Perdido** no card. Perfil: faixa "Nina está perdido desde dd/mm/aaaa", com **Abrir cartaz**, **Ver avistamentos** e **Marcar como encontrado** |
| Encerrar | Faixa do perfil ou Configurações → "Marcar como encontrado" → confirmação |
| Página do QR | Só com a página publicada (ADR 0008): destaque "Este pet está perdido" no topo. Sem publicação, a página continua neutra |

- A confirmação explica o que acontece: a página do QR mostra o aviso só
  com os dados já autorizados, nada vai para redes sociais, nada é apagado.
- O pet perdido continua com vacinas, consultas, histórico, localização,
  galeria, cartão de emergência, QR e cartaz. Também pode ter o
  falecimento registrado (D2).
- Selo e faixa têm ícone e texto (não só cor) e rótulo para leitor de tela
  ("Marcado como perdido.").

## Proteções

- **Rotas:** `PetSituacaoGuard` com `exige: ativo` aceita pet vivo (ativo
  ou perdido); o Memorial continua só para falecido.
- **Regras** (`firestore.rules`): só `ATIVO`, `DESAPARECIDO` e `FALECIDO`;
  pet novo nasce `ATIVO`; `FALECIDO → DESAPARECIDO` negado; o evento exige
  a situação anterior real (regra existente). Testes em
  `tool/firestore-rules/regras.test.js` ("Modo Perdido").
- **Página pública:** a API manda `lost` só com consentimento; a página
  confere `pet.lost === true` depois do retorno neutro.
- **Privacidade:** nenhum dado novo do tutor ou do pet sai do aparelho.

## Histórias e critérios (Given/When/Then)

1. **Marcar como perdido.** Dado um pet ativo meu, quando eu toco em
   "Marcar como perdido" e confirmo, então o pet fica perdido, a Home
   mostra o selo e o perfil mostra a faixa com a data.
2. **Cancelar.** Dado o diálogo de confirmação, quando eu cancelo, então
   nada muda e nenhum evento é criado.
3. **Sem rede.** Dado que estou sem conexão, quando confirmo, então vejo
   "Não foi possível salvar agora. Nada foi alterado." e o pet continua
   como estava.
4. **Encontrado.** Dado um pet perdido, quando marco como encontrado,
   então ele volta a ativo, a faixa e o selo somem e o histórico guarda as
   duas marcações.
5. **Memorial.** Dado um pet falecido, então não existe a opção de marcar
   como perdido, e as regras negam a gravação direta.
6. **Página pública.** Dado um pet perdido com a página publicada, quando
   alguém lê o QR, então vê "Este pet está perdido"; sem publicação, não
   vê nada sobre a situação.
7. **Outro tutor.** Dado um pet de outra conta, então não consigo ler nem
   marcar, nem por link direto.

## Rastreabilidade

| Requisito | Código | Testes |
|---|---|---|
| RF61 marcar | `alteracao_situacao.dart`, `modo_perdido.dart`, `pet_settings_screen.dart` | `modo_perdido_repository_test.dart`, `modo_perdido_telas_test.dart` (Configurações), CT48 |
| RF62 ver | `pet_card.dart`, `pet_detail_screen.dart` (`FaixaModoPerdido`, `SeloPerdido`) | `modo_perdido_telas_test.dart` (Perfil, Home), CT49 |
| RF63 encontrado | `AlteracaoDeSituacao.marcarEncontrado` | `modo_perdido_repository_test.dart`, `modo_perdido_telas_test.dart`, CT50 |
| RF64 transições | `AlteracaoDeSituacao.precisaAlterar`, `firestore.rules` | `modo_perdido_repository_test.dart` (transições), `regras.test.js` (Modo Perdido), CT51 |
| RF65 página pública | `public/index.html`, API (`lost`) | `pagina_publica_qr_test.dart` (Modo Perdido), testes da API, CT52 |
| RF66 recursos do pet perdido | `pet_situacao_guard.dart` | `modo_perdido_telas_test.dart` (rotas), `regras.test.js`, CT53 |

## Fora de escopo

Mapa ou lista pública de pets perdidos, alertas para outros usuários,
publicação em redes sociais, notificação de "encontrado" para quem relatou,
campos do desaparecimento na nuvem.
