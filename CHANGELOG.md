# Changelog

Mudanças relevantes do app PetConnect. Nenhuma versão foi publicada nas
lojas ainda; as entradas abaixo estão agrupadas por entrega.

## [Não publicado]

### Segurança

- Exclusão de pet e de conta apaga também o que a API guarda do QR (LGPD).
  Com os pets no Firestore e `USE_API_QR=true`, excluir o pet chama antes
  `DELETE /api/v1/legacy-pets/{id}/qr-data`, que apaga a página pública, os
  acessos, os relatos com localização e contato de quem achou, as
  preferências e o histórico de avisos do pet. Antes, só a página era
  desligada e o resto ficava na API. Excluir a conta faz o mesmo para cada
  pet e depois chama `DELETE /api/v1/me`.
  - Melhor esforço: a exclusão nunca espera mais de 8 s pela API. Com a
    API fora, o pedido do pet fica guardado no aparelho e é repetido na
    próxima abertura com sessão; na exclusão de conta não há nova
    tentativa. O que fica nesses casos está em
    `docs/privacy/data-flow-and-lgpd-readiness.md`.
  - Depende da API com a rota nova (PR da API). Contra a API anterior, o app
    só desliga a página pública, como antes.
- Regras do Firestore para a galeria de fotos (`Pets/{petId}/fotos`): só o
  dono lê, publica e exclui; criação validada campo a campo; sem edição.
  Testes no emulador, no CI. Deployadas com as de isolamento em 2026-10-27.
- Regras do Firestore com isolamento por dono (deployadas em 2026-10-27): cada
  tutor só lê e escreve o próprio perfil, os próprios pets e os registros
  deles; pet falecido não aceita novos registros clínicos; eventos do
  Memorial ficam imutáveis. Corrige a regra genérica que deixava qualquer
  usuário logado alterar dados de outros. Testes no Firestore Emulator, no
  CI. Ver `docs/security/firestore-isolamento-por-dono.md`.

### Alterado

- Cartaz de pet desaparecido sem a linha "Nome:": o nome já aparece na
  faixa do cabeçalho, abaixo de "PROCURA-SE". As linhas começam em
  Características.
- A sessão fica guardada no aparelho: fechar e reabrir o app volta direto
  para a Home, sem pedir login. Voltar a partir da Home fecha o app sem
  perguntar se quer sair da conta. A sessão só termina em Configurações >
  "Sair da conta", com confirmação. Substitui o login obrigatório a cada
  abertura. O primeiro acesso depois de instalar ou atualizar o app pede
  login uma vez.
- Campos de texto com a aparência dos da tela Entrar, nos três temas:
  borda fina com raio 16 e borda mais forte com foco. Antes, as telas
  internas tinham campos sem borda. "Esqueceu sua senha?" ganhou a borda e
  a altura do login. Ver `docs/features/padronizacao-campos.md`.
- APK para testadores `0.1.1` (versionCode `2`), com login com Google,
  cartaz de pet desaparecido e app em português; instala por cima da
  `0.1.0`. Ver `docs/release/apk-testes-externos.md`.
- App em português do Brasil também nos textos do Flutter: "Cancelar" e
  "Voltar" em vez de "Cancel" e "Back", menu "Copiar/Colar" e calendários e
  relógios no modelo brasileiro (meses em português, semana a partir do
  domingo, data `dd/mm/aaaa`, hora em 24 h), qualquer que seja o idioma do
  celular. Ver `docs/features/idioma-portugues.md`.
- Build Android: o release passa a ser assinado com a chave de upload do
  proprietário (`android/key.properties`, fora do Git); sem ela, o build de
  release falha em vez de usar a chave de debug. Versão `0.1.0+1`. Ver
  `docs/release/apk-testes-externos.md`.
- Vacinas, consultas, histórico e localização seguem o tema escolhido
  (Padrão, Claro ou Escuro), como o resto do app; no Escuro deixam de
  aparecer com fundo branco e texto marrom. Ver
  `docs/features/theme-and-settings-menu.md`.
- O tema **Claro** passa a ser o tema principal: quem não escolheu um tema
  abre o app nele, com fundo sempre branco (campos e cartões em cinza bem
  claro para continuarem visíveis). As telas de vacinas, consultas,
  histórico e localização, que tinham fundo bege fixo, também ficam com
  fundo branco. Ver `docs/features/theme-and-settings-menu.md`.

### Adicionado

- Modo Perdido do pet (issue #45, ADR 0010): nas Configurações do pet, o
  tutor marca o pet como perdido, com confirmação. A Home mostra o selo
  "Perdido" e o perfil, a faixa "perdido desde" com atalhos para o cartaz,
  os avistamentos do QR e "Marcar como encontrado". Cada marcação fica no
  histórico de situação (`marcado_perdido`, `marcado_encontrado`); nada é
  apagado e o pet perdido mantém todos os recursos. Pet perdido pode ter o
  falecimento registrado; pet no Memorial não vira perdido. Sem rede, nada
  muda e o app avisa. Desligado no modo `USE_API_PETS`.
  - Página do QR: com a página publicada, destaque "Este pet está perdido"
    (depende do campo `lost` da API, em PR separado, e do deploy do Hosting).
  - Regras do Firestore: `situacao` só `ATIVO`, `DESAPARECIDO` ou
    `FALECIDO`; pet novo nasce `ATIVO`; `FALECIDO → DESAPARECIDO` negado.
    Testes no emulador. **Deploy pendente**, pelo proprietário.
- Cartão de Emergência do pet (issue #41): alergias, medicamentos em uso,
  condições, tipo sanguíneo confirmado, observações e contatos do veterinário
  e do tutor, num cartão privado por pet, com "Não informado" separado de
  "Nenhuma conhecida". Só leitura no Memorial. Nada vai para a página do QR.
  Grava em `Pets/{petId}/emergencia/cartao` com revisão contra sobrescrita
  entre aparelhos; sai junto com o pet e com a conta. Atrás do flag
  `CARTAO_EMERGENCIA`, que depende do deploy das regras novas do Firestore.
  Ver `docs/features/cartao-emergencia.md` e ADR 0009.
- Avisos do QR por push: o tutor recebe uma notificação a cada vez que a
  página do QR do pet é aberta (dizendo que isso não confirma que o pet foi
  visto; antes, no máximo uma a cada 15 minutos) e quando alguém envia um
  relato. Tocar abre
  a aba Localização do pet. Cada aviso pode ser desligado em Compartilhamento
  via QR Code > Avisos no celular. O app pede a permissão de notificação
  depois do login e para de receber avisos ao sair da conta.
  - Depende da API com a PR da fase 4. Ver `docs/features/qr-notificacoes.md`.
- Relatos e acessos do QR na aba Localização do pet: o tutor passa a ver os
  relatos enviados pela página pública, que antes ficavam só no servidor,
  com data e hora, precisão, origem e "Abrir no mapa". Os acessos à página
  aparecem à parte, com o aviso de que abrir a página não confirma que
  alguém viu o pet.
  - Na página, a localização é pedida assim que o pet aparece e, se quem
    escaneou permitir no navegador, vai sozinha ao tutor, uma única vez e
    com a precisão (pedido do proprietário de 2026-11-04; antes dependia do
    botão "Compartilhar local onde vi o pet"). No app, esse envio aparece
    como "Local onde o QR Code foi escaneado". Negar a permissão não impede
    o relato em texto.
  - Depende da API com a PR da fase 3 e da página publicada no Hosting. Ver
    `docs/features/qr-avistamentos.md`.
- Página pública do QR com consentimento: em Configurações do pet >
  Compartilhamento via QR Code, o tutor escolhe um a um os dados que quem
  escanear vai ver (nome, espécie, raça, cor, foto, nome do tutor,
  telefone) e publica com um consentimento explícito. Pode alterar ou
  desativar quando quiser.
  - Sem consentimento, a página mostra só que o pet está cadastrado e o
    formulário para avisar o tutor; antes, mostrava nome, espécie, situação
    e foto de qualquer pet.
  - A caixa de localização da página deixa de vir marcada, e a página não
    promete mais que "o tutor foi avisado".
  - Depende da API com a PR da fase 1 e da página publicada no Hosting. Ver
    `docs/features/qr-compartilhamento-publico.md`.
  - Fase 2 (issue #103):
    - **Fotos da galeria:** o tutor pode mostrar mais duas fotos da galeria
      depois da de perfil. Elas aparecem em carrossel na página, trocando a
      cada 4 s, com botões de voltar, avançar e pausar.
    - **Quando o carrossel para:** sem animação com "Remover animações", com
      a aba oculta ou depois de o visitante usar os botões.
    - **Foto apagada da galeria:** a página volta a mostrar só a de perfil, e
      o app pede outra.
    - **WhatsApp:** com o telefone autorizado, o botão "Avisar pelo WhatsApp"
      abre a conversa com "Olá, encontrei seu pet". Quem confere e envia é o
      visitante.
    - **Dependências:** a API com a PR da fase 2, a página publicada no
      Hosting e a galeria ligada (`GALERIA_FOTOS`).
- QR code do pet para imprimir: "Baixar QR Code" (PNG de alta resolução
  na galeria), "Compartilhar" (PNG) e "PDF para imprimir" (A4, com o QR
  vetorial em 8, 4, 3 e 2 cm). O arquivo tem o mesmo QR da tela, e nada vai
  a servidor. Ver `docs/features/qr-exportacao.md`.
- "Pet desaparecido" no perfil do pet: o tutor monta um cartaz "Procura-se"
  no modelo minimalista, com o nome, a espécie, a raça e a cor do cadastro,
  três fotos (da galeria do pet, a do perfil ou do celular) com
  enquadramento, campos opcionais e o telefone, que só aparece depois de
  autorizado. Confere a prévia e compartilha em PNG ou PDF A4, ou salva na
  galeria. O cartaz é gerado no celular: nada é publicado, o pet não muda e
  não há permissões novas. Ver `docs/features/cartaz-pet-desaparecido.md`.
  - Depois do primeiro teste no aparelho: cada foto ganhou ponto de foco ou
    "Foto inteira"; o cartaz perdeu as linhas Espécie/Raça, Cor e
    Desapareceu em; as observações ficaram em destaque; a recompensa ganhou
    máscara de reais; "Visto por último" virou um campo só, com calendário
    em português; e o tutor escolhe a cor do cartaz (preto, vermelho ou
    azul).
- "Entrar com Google" na tela de Login. Na primeira vez a conta é criada
  com o nome e o e-mail do Google; depois, entra na mesma conta. Se o
  e-mail já tem conta por senha e o Firebase pedir confirmação, o app pede
  a senha dessa conta e então liga o Google, sem juntar contas sozinho. O
  botão do Facebook saiu da tela (fora do escopo), e com ele as permissões
  de ID de publicidade que o SDK da Meta trazia. Ver
  `docs/features/login-social.md`.
- Galeria de fotos por pet: em "Fotos", no perfil do pet, o tutor vê as
  fotos em grade de 3 colunas (mais recentes primeiro, em páginas), abre
  em tela cheia com zoom, publica até 10 por vez com legenda e progresso,
  e exclui com confirmação. Pet no Memorial continua recebendo fotos, sem
  reativar recursos clínicos. Privada (só o dono, pelas regras do
  Firestore). Desligada por padrão (`GALERIA_FOTOS`) até a liberação; regras
  deployadas em 2026-10-27 e 1ª rodada no aparelho feita. Ver
  `docs/features/galeria-fotos-pet.md`.
- QR code regenerável: em "QR Code do Pet", o tutor pode gerar um novo QR
  (com confirmação); o anterior para de funcionar na hora. A API com os
  endpoints novos foi publicada em 2026-10-27; no app segue desligado
  (`USE_API_QR`) até o teste no aparelho. Ver
  `docs/features/qr-regeneravel.md`.
- Memorial do Pet: o tutor pode registrar o falecimento de um pet (com
  confirmação), que vira um memorial privado com fotos, informações
  básicas e homenagem; recursos clínicos ficam ocultos e bloqueados, sem
  apagar nenhum dado, e a marcação pode ser corrigida. Disponível no modo
  Firestore. Ver `docs/features/memorial-pet.md`.

### Corrigido

- Depois de excluir um pet, o app volta para "Meus Pets". Antes, o tutor
  podia ficar parado em "Pet não encontrado.": o Firestore avisa que o pet
  sumiu assim que a exclusão é gravada no aparelho, o guard da rota tirava a
  tela de configurações do ar e a navegação para a Home não acontecia. Pelo
  mesmo motivo, o rascunho do cartaz do pet excluído podia ficar no
  aparelho; agora sai junto. Também vale para pet excluído em outro aparelho
  com o perfil aberto e para link antigo de um pet que não existe mais. Pet
  de outro tutor continua com "Pet não encontrado.". Se o servidor recusar a
  exclusão, o pet volta para a lista e o aviso de erro aparece.
- "Sem conexão com o servidor" ao voltar para o app: no Android, a rede do
  app é cortada em segundo plano e a primeira chamada à API depois da volta
  podia falhar com a internet boa. Agora uma falha de rede em consultas e
  atualizações (GET, PUT e DELETE) ganha mais uma tentativa, numa conexão
  nova, e o app descarta as conexões antigas quando volta ao primeiro plano.
  Envios que criam algo (POST, PATCH) nunca repetem. Cada falha de rede deixa
  no log o tipo do erro e a rota sem identificadores. A causa exata da falha
  vista no motorola ainda não foi confirmada; a correção segue a hipótese de
  conexão morta reaproveitada. Ver `docs/features/rede-em-segundo-plano.md`.
- Troca de conta: sair e entrar em outra conta não deixa mais a Home em
  "Não foi possível carregar seus dados". O perfil passa a acompanhar a
  sessão; antes ficava preso ao perfil da conta anterior, que o Firestore
  deixa de liberar ao sair.
- Fotos de perfil (tutor e pet) e capa do pet: a foto escolhida aparece na
  hora no formulário, sai do celular com no máximo 1600 px de lado (envio
  mais rápido) e, depois do envio, já fica no cache de imagens. Assim a
  Home e o perfil do pet mostram a foto nova sem baixá-la de novo.
- Avisos do QR: o registro do celular para receber push tenta de novo
  quando a API demora a responder (a API no Render dorme sem uso e pode
  levar perto de um minuto para acordar). Antes havia uma tentativa só, e o
  celular podia ficar sem avisos até o próximo login.
- Orientação: o app fica só em retrato, na própria janela. Antes, ele
  girava com a rotação automática ligada, e com ela desligada o Android
  oferecia o botão de girar. O app nunca alterou a rotação automática do
  celular, o que foi conferido no código e no aparelho. Ver
  `docs/features/orientacao-retrato.md`.
- Login: os campos de e-mail e de senha têm o mesmo tamanho. O botão de
  mostrar/ocultar senha deixava a senha 6 px mais alta. Ver
  `docs/features/login-layout-distribuido.md`.
- Memorial: depois de registrar o falecimento, Voltar leva à lista do
  Memorial e depois à Home, em vez de fechar o app. Vale para o botão e o
  gesto do Android e para a seta da tela; o mesmo vale ao restaurar um
  perfil e ao abrir o Memorial direto. Ver
  `docs/features/memorial-retorno-navegacao.md`.
- Login: Google, Facebook e "Cadastre-se" ficam logo abaixo do card, em vez
  de isolados na base da tela. Ver
  `docs/features/login-espacamento-acoes-sociais.md`.
- Consultas: os botões "Marcar realizada" e "Cancelar" não estouram mais
  a largura em telas estreitas com fonte ampliada.
- Home: a linha "Meus Pets" com o botão "Adicionar pet" não estoura mais
  em telas estreitas com fonte ampliada; o rótulo do botão quebra dentro
  da pílula.
- Android: o app aparece como **PetConnect** (não `pet_connect`) e usa o
  logo oficial (marcador com cachorro e gato) no launcher, com adaptive
  icon e ícone temático, em vez do ícone padrão do Flutter. A abertura
  mostra só a splash da marca (nativa + continuação idêntica no Flutter),
  sem a espera fixa de 2,5s. Ver `docs/branding/icone-e-splash-android.md`.
- Tela de Login: a altura da tela é distribuída entre o cabeçalho e o
  espaço entre o card e os botões de login social, que ficam ancorados
  embaixo, sem a faixa vazia que sobrava; o slogan deixa de ficar atrás
  do card. Ver `docs/features/login-layout-distribuido.md`.
- Tela Criar conta: o painel de cadastro fica na frente do cabeçalho
  marrom e a tela não rola nem se mexe no estado normal. Ver
  `docs/features/cadastro-layout-estatico.md`.
- Telas de autenticação (Login, Cadastro, Esqueci senha) mantêm a
  identidade visual original em qualquer tema escolhido pelo tutor,
  inclusive logo após sair da conta com o tema Escuro. A preferência de
  tema continua valendo na área logada. Ver `docs/features/auth-theme.md`.
