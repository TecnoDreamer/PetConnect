# Requisitos Funcionais — PetConnect

Convenção: `RFxx` — identificador único, usado também para rastrear casos de teste (`docs/casos-de-teste.md`) e referenciar em Pull Requests.

## Autenticação e conta

| ID | Requisito |
|----|-----------|
| RF01 | O sistema deve permitir que um visitante crie uma conta de tutor com nome, e-mail e senha. |
| RF02 | O sistema deve validar formato de e-mail e força mínima de senha no cadastro. |
| RF03 | O sistema deve impedir cadastro com e-mail já existente, informando erro claro. |
| RF04 | O sistema deve permitir login com e-mail e senha. |
| RF04-A | O sistema deve permitir login/cadastro via Google (Firebase Auth + Google Sign-In). Conta com o mesmo e-mail por senha só é vinculada depois de o tutor entrar nela (ADR 0006). Firebase configurado em 2026-10-27; validação no aparelho em `docs/validation/login-social.md`. Testes: `login_social_repository_test.dart`, `provedores_sociais_test.dart`, `login_social_screen_test.dart`, CT04-A, CT04-C. |
| RF04-B | ~~Login/cadastro via Facebook.~~ **Fora do escopo** por decisão do proprietário (2026-10-27). Ver `docs/features/login-social.md`. |
| RF05 | O sistema deve permitir recuperação de senha via e-mail ("Esqueci minha senha"). |
| RF06 | O sistema deve manter a sessão do tutor autenticado entre aberturas do app. |
| RF07 | O sistema deve permitir logout. |
| RF08 | O sistema deve permitir que o tutor edite os dados da própria conta (nome, foto, telefone). |
| RF09 | O sistema deve permitir que o tutor exclua a própria conta, com confirmação explícita. |

## Gestão de pets

| ID | Requisito |
|----|-----------|
| RF10 | O sistema deve permitir que um tutor cadastre um ou mais pets (nome, espécie, raça, data de nascimento, foto). |
| RF11 | O sistema deve listar, na tela inicial do tutor, todos os pets vinculados à sua conta. |
| RF12 | O sistema deve exibir apenas os pets pertencentes ao tutor autenticado — nenhum outro tutor pode ver ou editar esses pets. |
| RF13 | O sistema deve permitir editar os dados de um pet já cadastrado. |
| RF14 | O sistema deve permitir excluir um pet, com confirmação explícita. |
| RF15 | Ao abrir o perfil de um pet, o sistema deve mostrar apenas as informações daquele pet específico. |

## QR Code

| ID | Requisito |
|----|-----------|
| RF16 | O sistema deve gerar um QR code único para cada pet cadastrado, exibido no perfil do pet. |
| RF17 | Ao ser escaneado por qualquer pessoa, o QR code deve abrir uma página web pública com informações do pet destinadas à sua identificação e devolução, **só as que o tutor autorizou** (RF51). Sem autorização, a página mostra apenas que o pet está cadastrado e o formulário para avisar o tutor. |
| RF18 | A página pública do QR code não deve exibir histórico médico, e-mail, endereço, ids internos nem a situação do pet (exceto "perdido", só com a página publicada: RF65); o contato do tutor só aparece se ele marcou (RF51). |
| RF19 | O sistema deve permitir ao tutor regenerar o QR code de um pet (ex: em caso de suspeita de uso indevido do código anterior). |
| RF51 | O tutor escolhe, um a um, os dados que a página pública mostra (nome do pet, espécie, raça, cor, foto de perfil, nome do tutor, telefone ou WhatsApp) e publica com um consentimento explícito, registrado com data, versão do texto e escopo. Nenhuma caixa vem marcada; o telefone vale só para a página; desativar revoga na hora e apaga o telefone e o nome salvos para a página. Ver `docs/features/qr-compartilhamento-publico.md`. |
| RF50 | O tutor baixa o QR code do pet para imprimir: PNG de alta resolução (salvo na galeria ou compartilhado) e PDF A4 com o QR vetorial em vários tamanhos. O arquivo tem o mesmo conteúdo do QR exibido e só o nome do pet como dado adicional. Ver `docs/features/qr-exportacao.md`. |

## Carteira de vacina

| ID | Requisito |
|----|-----------|
| RF20 | O sistema deve permitir registrar vacinas aplicadas a um pet (nome da vacina, data de aplicação, data da próxima dose, veterinário/clínica). |
| RF20-A | O perfil do pet deve indicar de forma simples e direta se ele está vacinado ou não (campo `vacinado`, booleano). |
| RF21 | O sistema deve listar as vacinas de um pet em ordem cronológica. |
| RF22 | O sistema deve permitir editar e excluir um registro de vacina. |
| RF23 | O sistema deve alertar o tutor quando a próxima dose de uma vacina estiver próxima ou vencida. |

## Histórico médico

| ID | Requisito |
|----|-----------|
| RF24 | O sistema deve permitir registrar entradas de histórico médico (data, descrição, veterinário, anexos como exames). |
| RF25 | O sistema deve listar o histórico médico de um pet em ordem cronológica. |
| RF26 | O sistema deve permitir editar e excluir uma entrada do histórico médico. |

## Agendamento de consultas

| ID | Requisito |
|----|-----------|
| RF27 | O sistema deve permitir agendar uma consulta veterinária para um pet (data/hora, veterinário/clínica, motivo). |
| RF28 | O sistema deve listar consultas agendadas, distinguindo futuras, concluídas e canceladas. |
| RF29 | O sistema deve permitir editar, cancelar e marcar uma consulta como realizada. |
| RF30 | O sistema deve notificar o tutor sobre consultas agendadas próximas. |

## Localização

> **Atualizado**: implementado de ponta a ponta na API (`location`
> module, FASE 9 da migração) — deixa de ser proposta. Detalhe completo
> e evidência de teste em `docs/validation/rf01-rf32-parity.md`. A
> experiência de ponta a ponta (achador escaneando um QR e vendo/reportando
> pela página pública) ainda depende da FASE 9 web (hospedagem pendente) —
> o endpoint em si já existe e está testado.

| ID | Requisito |
|----|-----------|
| RF31 | Quando alguém encontra um pet e acessa a página pública do QR code, o sistema permite registrar onde o pet foi visto — `POST /api/v1/public/pets/{publicId}/sightings`, anônimo, com rate limiting. A localização do navegador é pedida assim que a página mostra o pet e, com a permissão do visitante, vai sozinha uma única vez, com a precisão (desde 2026-11-04; antes dependia do botão "Compartilhar local onde vi o pet"); sem ela, o relato em texto continua possível. Ver `docs/features/qr-avistamentos.md`. |
| RF32 | O tutor consegue visualizar os registros de localização reportados para seu pet — `GET /api/v1/pets/{id}/locations` ou, no app em modo Firestore, `GET /api/v1/legacy-pets/{id}/qr-activity`, autenticado. A aba Localização mostra data e hora, precisão, origem (localização enviada ou relato em texto, não verificado) e "Abrir no mapa". |
| RF52 | A abertura da página pública do QR é registrada como acesso (`qr_page_opened`), separado de avistamento: sem coordenada nem dado de quem abriu. O tutor vê quantos acessos houve nos últimos 30 dias e o último, com o aviso de que abrir a página não confirma que alguém viu o pet. Ver `docs/features/qr-avistamentos.md`. |
| RF53 | O tutor recebe push quando a página do QR do pet é aberta (a cada abertura, dizendo que isso não confirma que o pet foi visto) e quando chega um relato. Tocar abre a aba Localização do pet; com o app aberto, aparece uma faixa com "Ver". Em Compartilhamento via QR Code > Avisos no celular, liga e desliga cada aviso. Sem garantia de entrega nem de tempo. Ver `docs/features/qr-notificacoes.md`. |

## Memorial do Pet

Detalhes em `docs/features/memorial-pet.md`.

| ID | Requisito | Testes |
|----|-----------|--------|
| RF33 | O tutor dono pode registrar o falecimento de um pet ativo, a partir das Configurações do Pet, com explicação e confirmação explícita; data do falecimento e homenagem são opcionais. Ao concluir, o app abre o memorial; Voltar leva à lista do Memorial e, dela, à Home, sem fechar o app. | `memorial_flow_test.dart` (Registrar falecimento), `memorial_navegacao_test.dart`, `memorial_repository_test.dart`, CT24 |
| RF34 | Pets falecidos saem da lista principal e aparecem na seção Memorial, privada, sem duplicação. | `memorial_flow_test.dart` (Home), CT25 |
| RF35 | O memorial mostra nome, foto, capa, dados básicos existentes, homenagem e as fotos do próprio pet, e não exibe nem carrega recursos clínicos ou operacionais, inclusive por link direto. | `memorial_flow_test.dart` (Tela do memorial, Proteção de rotas), CT26 |
| RF36 | O tutor pode corrigir um falecimento registrado por engano; o pet volta a ficar ativo com todos os dados preservados. Toda transição é auditada e nenhuma exclui dados. | `memorial_repository_test.dart`, `memorial_flow_test.dart` (Corrigir marcação), `memorial_navegacao_test.dart`, CT27 |

## Galeria de fotos do pet

Detalhes em `docs/features/galeria-fotos-pet.md`. Desligada por padrão
(`GALERIA_FOTOS`). As regras foram deployadas em 2026-10-27; ligar para os
usuários é a decisão D4 do ADR 0005.

| ID | Requisito | Testes |
|----|-----------|--------|
| RF37 | O tutor vê as fotos de cada pet seu numa grade de 3 colunas, mais recentes primeiro, carregada em páginas. | `galeria_telas_test.dart` (Grade), `galeria_repository_test.dart` (listar), CT29 |
| RF38 | O tutor publica até 10 fotos por vez, com prévia e legenda opcional de até 300 caracteres; só JPEG, PNG, WebP e HEIC de até 10 MB. | `galeria_telas_test.dart` (Publicar), `galeria_dominio_test.dart`, CT30 |
| RF39 | O tutor abre uma foto em tela cheia, com zoom e navegação entre as fotos, legenda e data. | `galeria_telas_test.dart` (Visualizador), CT31 |
| RF40 | O tutor exclui uma foto, com confirmação; se a exclusão falhar, a foto continua. | `galeria_telas_test.dart` (Visualizador), `galeria_repository_test.dart` (excluir), CT32 |
| RF41 | Pet no Memorial continua recebendo e mostrando fotos, sem reativar recursos clínicos. | `galeria_telas_test.dart` (Memorial e perfil), `regras.test.js`, CT33 |
| RF42 | Só o tutor dono lista, lê, publica e exclui as fotos de um pet; outra conta e quem não está logado não. | `regras.test.js` (fotos), `galeria_telas_test.dart` (outro tutor), CT34 |

## Cartaz de pet desaparecido

Detalhes em `docs/features/cartaz-pet-desaparecido.md` e ADR 0007. O cartaz é
gerado no aparelho: sem mudança de banco, regras ou backend.

| ID | Requisito | Testes |
|----|-----------|--------|
| RF43 | No perfil de um pet ativo, o tutor abre "Pet desaparecido" e monta um cartaz "Procura-se" com nome, espécie/raça e cor do cadastro. Pet no Memorial ou de outra conta não abre o cartaz, nem por link direto. | `cartaz_telas_test.dart` (Entrada e acesso), CT35 |
| RF44 | O título acompanha a espécie: "GATO DESAPARECIDO", "CACHORRO DESAPARECIDO" ou, para as outras espécies, "PET DESAPARECIDO". | `cartaz_dominio_test.dart` (título), `cartaz_layout_test.dart`, CT35 |
| RF45 | O cartaz usa exatamente 3 fotos (galeria do pet, foto do perfil ou celular), sem repetir, com troca e mudança de posição. Cada foto preenche o espaço com o ponto de foco escolhido pelo tutor (e zoom) ou aparece inteira, sem cortes; a foto de perfil não muda. | `cartaz_telas_test.dart` (Fotos), `cartaz_layout_test.dart` (enquadramento), CT36 |
| RF46 | O cartaz mostra o nome do pet só na faixa do cabeçalho e, nas linhas de dados, Características, Visto por último (data no calendário, período ou horário e local, num campo só) e Recompensa (em reais, com máscara, ou em texto), mais as Observações em destaque. Todos são revisáveis e, fora as características sugeridas, opcionais; campos vazios não aparecem. Nome, espécie/raça e cor não têm linha própria. O tutor escolhe a cor do cartaz: preto, vermelho ou azul. | `cartaz_dominio_test.dart` (conteúdo), `cartaz_layout_test.dart`, CT37 |
| RF47 | O telefone vem do cadastro (do tutor ou o contato do QR do pet), precisa ser um número brasileiro válido e só aparece no cartaz depois de o tutor autorizar aquele número. E-mail e endereço nunca aparecem. | `cartaz_dominio_test.dart` (telefone, exportação), `cartaz_telas_test.dart` (Contato e consentimento), CT38 |
| RF48 | A prévia mostra o cartaz exatamente como será exportado; o tutor compartilha um PNG (2110 × 2982) ou um PDF A4 pela folha do sistema, ou salva o PNG na galeria, só por ação explícita. | `cartaz_layout_test.dart` (PNG), `cartaz_telas_test.dart` (Exportação), CT39 |
| RF49 | O rascunho (textos, fotos já no Cloudinary e enquadramento) fica só no aparelho, sem telefone, consentimento nem fotos do celular; gerar ou exportar não muda nada no pet. | `cartaz_dominio_test.dart` (rascunho), `cartaz_telas_test.dart` (Rascunho, Exportação), CT40 |

## Cartão de Emergência do pet

Detalhes em `docs/features/cartao-emergencia.md` e ADR 0009 (issue #41).
Privado na versão 1: nada vai para a página do QR nem para a API.

| ID | Requisito | Testes |
|----|-----------|--------|
| RF54 | No perfil do pet ativo, o card "Cartão de Emergência" (abaixo dos quatro cards) abre o cartão daquele pet; no Memorial, o cartão abre só para leitura pelas configurações. Outra conta não abre, nem por link direto. (RF-41-01, RF-41-06) | `cartao_emergencia_telas_test.dart` (perfil, Memorial, cada pet vê só o próprio), `regras.test.js` (emergencia), CT41 |
| RF55 | O cartão mostra alergias, medicamentos em uso, condições clínicas, tipo sanguíneo confirmado, observações, veterinário de confiança e, se o tutor quiser, o telefone do perfil dele, com "Atualizado em" e o aviso para confirmar com o veterinário. (RF-41-02, RF-41-05) | `cartao_emergencia_telas_test.dart` (cartão completo, contato oculto), CT42 |
| RF56 | O tutor edita o cartão; salvar e reabrir preserva o conteúdo. Nenhum campo médico é obrigatório. (RF-41-03) | `cartao_emergencia_repository_test.dart`, `cartao_emergencia_telas_test.dart` (edição), CT43 |
| RF57 | Alergias, medicamentos e condições distinguem "Não informado" de "Nenhuma conhecida (declarado pelo tutor)"; nada é deduzido de dado ausente ou malformado; tipo sanguíneo só com a confirmação de origem. (RF-41-04) | `cartao_emergencia_dominio_test.dart`, CT44 |
| RF58 | Os dados do cartão nunca aparecem na página pública do QR, na API ou em links. (RF-41-07) | ADR 0009 (documento fora do pet), CT45 |
| RF59 | Estados vazio, sem conexão (com e sem cache), sem permissão e erro são compreensíveis; uma gravação sem rede não perde o formulário; uma edição feita em outro lugar não é sobrescrita. (RF-41-08) | `cartao_emergencia_telas_test.dart` (offline, conflito, toque duplo), `cartao_emergencia_repository_test.dart` (revisão), CT46 |
| RF60 | Excluir o pet ou a conta apaga o cartão. | `firebase_pet_repository_exclusao_test.dart`, `firebase_usuario_repository_test.dart`, `regras.test.js` (cascata), CT47 |

## Modo Perdido do pet

Detalhes em `docs/features/modo-perdido.md` e ADR 0010 (issue #45).

| ID | Requisito | Testes |
|----|-----------|--------|
| RF61 | Nas Configurações de um pet ativo, o tutor marca o pet como perdido, com confirmação que explica o que acontece; cancelar não grava nada; sem rede, avisa e nada muda. | `modo_perdido_telas_test.dart` (Configurações), `modo_perdido_repository_test.dart`, CT48 |
| RF62 | Pet perdido mostra o selo "Perdido" no card da Home e, no perfil, a faixa "perdido desde" com Abrir cartaz, Ver avistamentos e Marcar como encontrado, com texto para leitor de tela. | `modo_perdido_telas_test.dart` (Perfil, Home), CT49 |
| RF63 | O tutor marca o pet como encontrado (na faixa ou nas Configurações); o pet volta a ativo e o histórico guarda as duas marcações. | `modo_perdido_repository_test.dart`, `modo_perdido_telas_test.dart`, CT50 |
| RF64 | Só existem as transições da ADR 0010; repetir a marcação não grava nada; pet no Memorial não vira perdido; pet perdido pode ter o falecimento registrado; outra conta não marca. | `modo_perdido_repository_test.dart` (transições), `regras.test.js` (Modo Perdido), CT51 |
| RF65 | Com a página do QR publicada, um pet perdido aparece com o destaque "Este pet está perdido"; sem publicação, nada sobre a situação aparece. | `pagina_publica_qr_test.dart` (Modo Perdido), testes da API, CT52 |
| RF66 | O pet perdido mantém todos os recursos (vacinas, consultas, histórico, localização, galeria, cartão, QR e cartaz) e a edição do perfil não muda a situação. | `modo_perdido_telas_test.dart` (rotas, guard), `modo_perdido_repository_test.dart`, `regras.test.js`, CT53 |

## Fora de escopo nesta fase

- Chat entre tutor e quem encontrou o pet.
- Geolocalização em tempo real do pet.
- Múltiplos tutores compartilhando o mesmo pet (ex: casais, famílias).
- Curtidas, comentários, feed e perfis públicos na galeria de fotos.
- Aviso "ENCONTRADO" no cartaz, publicação do cartaz no app (ADR 0007) e mapa ou lista pública de pets perdidos.

Esses itens podem voltar como requisitos futuros, mas não fazem parte da primeira versão.
