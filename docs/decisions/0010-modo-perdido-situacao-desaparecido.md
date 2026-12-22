# ADR 0010 — Modo Perdido como situação DESAPARECIDO do pet

- **Status:** proposta (PR `feat/modo-perdido-pet-45`, aguardando aceite)
- **Data:** 2026-12-16
- **Issue:** #45
- **Relacionadas:** ADR 0002 (Memorial), ADR 0007 (cartaz), ADR 0008 (página
  pública com consentimento)

## Contexto

O tutor precisa marcar um pet como perdido e depois como encontrado. Hoje
o pet tem um campo `situacao` com `ATIVO` ou `FALECIDO` (ADR 0002), com
transição em transação e evento de auditoria em `eventosSituacao`. O
cartaz (ADR 0007) e os avistamentos do QR já existem, mas não sabem se o
pet está perdido. A página pública do QR lê o pet no Firestore pela API e
só mostra o que o tutor autorizou (ADR 0008).

As decisões D1 a D4 foram aprovadas pelo dono do projeto em 2026-12-16.

## Decisão

1. **D1 — Um só campo de situação.** `situacao` ganha o valor
   `DESAPARECIDO`. "Encontrado" não é uma situação: é o motivo do evento
   (`marcado_encontrado`) que leva o pet de volta a `ATIVO`.
2. **Transições permitidas** (as outras falham sem gravar nada):

   | De | Para | Ação no app | Motivo do evento |
   |---|---|---|---|
   | ATIVO | DESAPARECIDO | Marcar como perdido | `marcado_perdido` |
   | DESAPARECIDO | ATIVO | Marcar como encontrado | `marcado_encontrado` |
   | ATIVO | FALECIDO | Registrar falecimento | `registro_falecimento` |
   | DESAPARECIDO | FALECIDO | Registrar falecimento (D2) | `registro_falecimento` |
   | FALECIDO | ATIVO | Corrigir marcação | `correcao_marcacao` |

   Pedir a situação em que o pet já está não muda nada nem cria evento
   (toque duplo ou dois aparelhos).
3. **D2 — Perdido pode virar falecido.** O histórico (perdido → falecido)
   fica nos eventos. Corrigir a marcação de falecimento volta para ATIVO,
   não para DESAPARECIDO.
4. **D3 — Regras do Firestore.** Só os três valores; pet novo nasce
   `ATIVO`; `FALECIDO → DESAPARECIDO` é negado mesmo com evento. Pet
   perdido continua com todos os recursos clínicos.
5. **D4 — Página pública.** A API manda `lost: true` só quando a página do
   pet está publicada com consentimento e o pet está `DESAPARECIDO`; a
   página mostra um destaque "Este pet está perdido". Sem consentimento, a
   resposta continua neutra, sem a situação. Mudança em PR separado no
   repositório da API.
6. **Dados do desaparecimento** (local, data, recompensa) continuam só no
   rascunho do cartaz no aparelho. O pet guarda apenas desde quando está
   perdido (`situacaoAtualizadaEm`, que já existia).
7. **Modo API (`USE_API_PETS`).** Como o Memorial, o Modo Perdido fica
   desligado nesse modo (`suportaMemorial == false`).

## Alternativas descartadas

- **Campo booleano `perdido` separado da situação:** permitiria um pet
  "perdido e falecido" e exigiria regras e auditoria próprias para um
  segundo campo.
- **Situação `ENCONTRADO`:** um estado sem efeito no app, que precisaria de
  mais uma transição para voltar a ativo.
- **Coleção pública de pets perdidos / mapa:** dado pessoal (local e
  horário) exposto sem consentimento específico; fora do escopo da #45.
- **Usar `status: LOST` da API:** os pets do app estão no Firestore; seria
  um segundo lugar com a mesma informação.

## Consequências

- **Deploy:** as regras (`firestore.rules`) precisam ir ao ar antes de o
  app novo ser distribuído: as regras antigas aceitam `DESAPARECIDO`, mas
  também aceitam valores quaisquer. O destaque na página depende do deploy
  da API e do Hosting (`public/index.html`).
- **App antigo:** lê `DESAPARECIDO` como valor desconhecido, ou seja, como
  ativo. O pet continua usável; só não aparece o selo. Se alguém registrar
  o falecimento de um pet perdido por um app antigo, o evento sai com
  `situacaoAnterior: ATIVO`, a regra dos eventos nega e a transação falha
  inteira: aparece o erro e nada é gravado.
- **Cartaz e avistamentos** ficam a um toque a partir do perfil do pet
  perdido; nada é publicado sem ação do tutor.
- **Evolução:** campos do desaparecimento na nuvem ou no QR exigem
  consentimento por campo (como na ADR 0008) e nova ADR.
