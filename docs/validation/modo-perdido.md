# Roteiro de teste — Modo Perdido (#45)

> Nada deste roteiro foi executado no aparelho. Marque cada item ao testar,
> com aparelho (ex.: Motorola Edge 60 Fusion) e data. Ver
> `docs/features/modo-perdido.md`.

**Pré-requisitos:**
1. Regras do Firestore deste PR publicadas
   (`firebase deploy --only firestore:rules`).
2. Para a página do QR: API com o campo `lost` publicada no Render e
   `public/index.html` publicado (`firebase deploy --only hosting`).
3. APK de release com os flags de sempre (`USE_API_QR=true`,
   `API_BASE_URL`, `GALERIA_FOTOS`, `CARTAO_EMERGENCIA`).
4. Duas contas de teste (A e B), cada uma com um pet. Dados fictícios;
   telefone de exemplo `(19) 90000-0000`.

## Marcar como perdido

- [ ] Perfil do pet → ⚙ Configurações: a seção **Pet perdido** aparece
      antes de **Memorial**, com "Marcar como perdido".
- [ ] Tocar e **Cancelar**: nada muda (sem selo, sem faixa).
- [ ] Tocar e confirmar: aviso "{nome} está marcado como perdido."; o item
      vira "Marcar como encontrado".
- [ ] Home: o card do pet mostra o selo **Perdido** (ícone e texto); outros
      pets não.
- [ ] Perfil: faixa "{nome} está perdido desde dd/mm/aaaa" com a data de
      hoje, e os botões **Abrir cartaz**, **Ver avistamentos** e **Marcar
      como encontrado**.
- [ ] **Abrir cartaz** abre o editor do cartaz do mesmo pet; **Ver
      avistamentos** abre a aba Localização do mesmo pet. Voltar retorna ao
      perfil.
- [ ] Tocar duas vezes rápido em confirmar: só uma marcação (no console do
      Firebase, `Pets/{id}/eventosSituacao` tem um evento `marcado_perdido`).

## Pet perdido continua completo

- [ ] Vacinas, consultas, histórico, localização, galeria, cartão de
      emergência e QR abrem e salvam normalmente.
- [ ] Editar o perfil (ex.: mudar a cor) e salvar: o selo continua.
- [ ] Fechar e abrir o app: o selo e a faixa continuam.

## Marcar como encontrado

- [ ] Na faixa do perfil, **Marcar como encontrado** → confirmar: aviso
      "{nome} foi marcado como encontrado."; faixa e selo somem.
- [ ] Configurações volta a mostrar "Marcar como perdido".
- [ ] Vacinas, consultas e histórico continuam lá.
- [ ] No console, `eventosSituacao` tem `marcado_perdido` e
      `marcado_encontrado`, nessa ordem.

## Rede

- [ ] Modo avião e marcar como perdido: aparece "Não foi possível salvar
      agora. Nada foi alterado. Verifique a conexão e tente novamente." e o
      pet continua ativo. Anotar quanto tempo levou.
- [ ] Mesmo teste com o pet perdido e "Marcar como encontrado".
- [ ] Dois aparelhos na mesma conta: marcar como perdido no primeiro; no
      segundo, com a tela aberta antes, tentar marcar de novo: nada é
      duplicado.

## Memorial

- [ ] Pet perdido → Configurações → Registrar falecimento: funciona; o pet
      vai para o Memorial, sem selo de perdido.
- [ ] Pet no Memorial: não existe opção de marcar como perdido.
- [ ] Corrigir a marcação de falecimento: o pet volta **ativo** (não
      perdido).

## Página pública do QR

- [ ] Pet perdido com a página publicada: escanear o QR mostra no topo
      "⚠️ Este pet está perdido" e o texto para avisar o tutor.
- [ ] Desativar a publicação e recarregar: página neutra ("cadastrado no
      PetConnect"), sem nada sobre a situação.
- [ ] Publicar de novo, marcar como encontrado e recarregar: o destaque
      some.
- [ ] A página não mostra local, data nem recompensa do cartaz.

## Acesso

- [ ] Conta B não vê o pet perdido da conta A, nem por link direto.
- [ ] Sair e entrar com a conta B: nenhum selo da conta A.

## Acessibilidade e aparência

- [ ] TalkBack no card: anuncia "{nome}, ... Marcado como perdido."
- [ ] TalkBack na faixa: lê o título, o texto e os três botões.
- [ ] Temas Padrão, Claro e Escuro: selo e faixa legíveis.
- [ ] Fonte do sistema no máximo: sem texto cortado no card, na faixa e
      nas Configurações.

## Orientação a passar ao tutor

- Não pague nada antes de ver o pet. Golpes de "devolução" costumam pedir
  pagamento adiantado.
- A recompensa e o local ficam só no cartaz, que você compartilha quando
  quiser; o app não publica nada sozinho.
