// Modo Perdido (issue #45) — telas, Home e rotas (docs/features/modo-perdido.md).
// Usa as rotas reais de pet (buildPetRoutes), com os guards de situação.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pet_connect/core/theme/app_theme.dart';
import 'package:pet_connect/core/theme/app_theme_mode.dart';
import 'package:pet_connect/features/pet/domain/alteracao_situacao.dart';
import 'package:pet_connect/features/pet/domain/consulta.dart';
import 'package:pet_connect/features/pet/domain/historico_medico.dart';
import 'package:pet_connect/features/pet/domain/localizacao.dart';
import 'package:pet_connect/features/pet/domain/pet.dart';
import 'package:pet_connect/features/pet/domain/vacina.dart';
import 'package:pet_connect/features/pet/presentation/providers/consulta_providers.dart';
import 'package:pet_connect/features/pet/presentation/providers/historico_medico_providers.dart';
import 'package:pet_connect/features/pet/presentation/providers/localizacao_providers.dart';
import 'package:pet_connect/features/pet/presentation/providers/pet_providers.dart';
import 'package:pet_connect/features/pet/presentation/providers/vacina_providers.dart';
import 'package:pet_connect/features/pet/presentation/screens/localizacao_list_screen.dart';
import 'package:pet_connect/features/pet/presentation/screens/pet_settings_screen.dart';
import 'package:pet_connect/features/pet/presentation/widgets/modo_perdido.dart';
import 'package:pet_connect/features/pet/presentation/widgets/pet_situacao_guard.dart';
import 'package:pet_connect/features/usuario/domain/usuario.dart';
import 'package:pet_connect/features/usuario/presentation/providers/auth_providers.dart';
import 'package:pet_connect/features/usuario/presentation/screens/home_screen.dart';
import 'package:pet_connect/routing/pet_routes.dart';

import 'fake_pet_repository.dart';

const _tutor = Usuario(
  id: 'uid-1',
  usuarioID: 'uid-1',
  nome: 'Ana Souza',
  email: 'ana@teste.com',
  telefone: '',
  dataNascimento: '',
  genero: '',
);

Pet _pet(String nome) => Pet(
      id: '',
      userId: 'uid-1',
      nome: nome,
      especie: 'Cachorro',
      raca: 'SRD',
      cor: '',
      genero: 'Fêmea',
      porte: '',
      peso: '',
      dataNascimento: '01/03/2020',
      vacinado: true,
    );

Future<GoRouter> _abrir(
  WidgetTester tester,
  FakePetRepository repo, {
  String rotaInicial = '/home',
  AppThemeMode tema = AppThemeMode.padrao,
  Size tamanho = const Size(412, 915),
  double escala = 1.0,
}) async {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1.0;
  tester.platformDispatcher.textScaleFactorTestValue = escala;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  final router = GoRouter(
    initialLocation: rotaInicial,
    routes: [
      GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
      ...buildPetRoutes(),
    ],
  );

  await tester.pumpWidget(ProviderScope(
    overrides: [
      currentUsuarioProvider.overrideWith((ref) => Stream.value(_tutor)),
      petRepositoryProvider.overrideWithValue(repo),
      vacinasProvider
          .overrideWith((ref, petId) => Stream.value(const <Vacina>[])),
      consultasProvider
          .overrideWith((ref, petId) => Stream.value(const <Consulta>[])),
      historicoMedicoProvider.overrideWith(
          (ref, petId) => Stream.value(const <HistoricoMedico>[])),
      localizacoesProvider
          .overrideWith((ref, petId) => Stream.value(const <Localizacao>[])),
    ],
    child:
        MaterialApp.router(theme: AppTheme.build(tema), routerConfig: router),
  ));
  await tester.pumpAndSettle();
  return router;
}

Future<String> _criarPerdido(FakePetRepository repo, String nome) async {
  final id = await repo.createPet(_pet(nome));
  await repo.alterarSituacao(id, AlteracaoDeSituacao.marcarPerdido(),
      atorId: 'uid-1');
  return id;
}

Future<void> _tocarNoItemDoMenu(WidgetTester tester, String texto) async {
  await tester.scrollUntilVisible(find.text(texto), 200);
  await tester.tap(find.text(texto));
  await tester.pumpAndSettle();
}

void main() {
  group('Configurações do pet', () {
    testWidgets('marcar como perdido pede confirmação e grava', (tester) async {
      final repo = FakePetRepository();
      final id = await repo.createPet(_pet('Nina'));
      await _abrir(tester, repo, rotaInicial: '/pet/$id/configuracoes');

      await _tocarNoItemDoMenu(tester, 'Marcar como perdido');
      expect(find.textContaining('Nada é publicado em redes sociais'),
          findsOneWidget);
      expect(find.textContaining('só com os dados que você já autorizou'),
          findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Marcar como perdido'));
      await tester.pumpAndSettle();

      expect((await repo.watchPet(id).first)!.desaparecido, isTrue);
      expect(repo.eventosSituacao.single.nova, SituacaoPet.desaparecido);
      expect(find.text('Nina está marcado como perdido.'), findsOneWidget);
      expect(find.text('Marcar como encontrado'), findsOneWidget);
      expect(find.byType(PetSettingsScreen), findsOneWidget);
    });

    testWidgets('cancelar não grava nada', (tester) async {
      final repo = FakePetRepository();
      final id = await repo.createPet(_pet('Nina'));
      await _abrir(tester, repo, rotaInicial: '/pet/$id/configuracoes');

      await _tocarNoItemDoMenu(tester, 'Marcar como perdido');
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect((await repo.watchPet(id).first)!.desaparecido, isFalse);
      expect(repo.eventosSituacao, isEmpty);
    });

    testWidgets('falha ao gravar: aviso de erro e nada muda', (tester) async {
      final repo = FakePetRepository()
        ..erroAoAlterarSituacao = Exception('sem rede');
      final id = await repo.createPet(_pet('Nina'));
      await _abrir(tester, repo, rotaInicial: '/pet/$id/configuracoes');

      await _tocarNoItemDoMenu(tester, 'Marcar como perdido');
      await tester.tap(find.widgetWithText(TextButton, 'Marcar como perdido'));
      await tester.pumpAndSettle();

      expect(
          find.textContaining('Não foi possível salvar agora'), findsOneWidget);
      expect(find.text('Nina está marcado como perdido.'), findsNothing);
      expect((await repo.watchPet(id).first)!.desaparecido, isFalse);
      expect(find.text('Marcar como perdido'), findsOneWidget);
    });

    testWidgets('pet perdido: o item vira "Marcar como encontrado"',
        (tester) async {
      final repo = FakePetRepository();
      final id = await _criarPerdido(repo, 'Nina');
      await _abrir(tester, repo, rotaInicial: '/pet/$id/configuracoes');

      await _tocarNoItemDoMenu(tester, 'Marcar como encontrado');
      await tester
          .tap(find.widgetWithText(TextButton, 'Marcar como encontrado'));
      await tester.pumpAndSettle();

      expect((await repo.watchPet(id).first)!.situacao, SituacaoPet.ativo);
      expect(find.text('Nina foi marcado como encontrado.'), findsOneWidget);
    });

    testWidgets('fonte sem suporte à situação (API): a opção não aparece',
        (tester) async {
      final repo = FakePetRepository()..suportaMemorialFake = false;
      final id = await repo.createPet(_pet('Nina'));
      await _abrir(tester, repo, rotaInicial: '/pet/$id/configuracoes');

      expect(find.text('Pet perdido'), findsNothing);
      expect(find.text('Marcar como perdido'), findsNothing);
    });
  });

  group('Perfil do pet', () {
    testWidgets('pet perdido mostra desde quando e os atalhos', (tester) async {
      final repo = FakePetRepository()..agora = DateTime(2026, 12, 10, 9);
      final id = await _criarPerdido(repo, 'Nina');
      await _abrir(tester, repo, rotaInicial: '/pet/$id');

      expect(find.byType(FaixaModoPerdido), findsOneWidget);
      expect(find.text('Nina está perdido desde 10/12/2026'), findsOneWidget);
      expect(find.text('Abrir cartaz'), findsOneWidget);
      expect(find.text('Ver avistamentos'), findsOneWidget);
      expect(find.text('Marcar como encontrado'), findsOneWidget);
    });

    testWidgets('pet ativo não mostra a faixa', (tester) async {
      final repo = FakePetRepository();
      final id = await repo.createPet(_pet('Nina'));
      await _abrir(tester, repo, rotaInicial: '/pet/$id');

      expect(find.byType(FaixaModoPerdido), findsNothing);
    });

    testWidgets('"Ver avistamentos" abre a localização do mesmo pet',
        (tester) async {
      final repo = FakePetRepository();
      final id = await _criarPerdido(repo, 'Nina');
      await _abrir(tester, repo, rotaInicial: '/pet/$id');

      await tester.tap(find.text('Ver avistamentos'));
      await tester.pumpAndSettle();

      final tela = tester
          .widget<LocalizacaoListScreen>(find.byType(LocalizacaoListScreen));
      expect(tela.petId, id);
    });

    testWidgets('"Marcar como encontrado" na faixa encerra o Modo Perdido',
        (tester) async {
      final repo = FakePetRepository();
      final id = await _criarPerdido(repo, 'Nina');
      await _abrir(tester, repo, rotaInicial: '/pet/$id');

      await tester.tap(find.byKey(const ValueKey('marcar-encontrado')));
      await tester.pumpAndSettle();
      expect(find.textContaining('O histórico fica guardado'), findsOneWidget);
      await tester
          .tap(find.widgetWithText(TextButton, 'Marcar como encontrado'));
      await tester.pumpAndSettle();

      expect((await repo.watchPet(id).first)!.situacao, SituacaoPet.ativo);
      expect(find.byType(FaixaModoPerdido), findsNothing);
      expect(repo.eventosSituacao.map((e) => e.nova),
          [SituacaoPet.desaparecido, SituacaoPet.ativo]);
    });
  });

  group('Home e rotas', () {
    testWidgets('selo "Perdido" só no pet perdido, com texto para leitor',
        (tester) async {
      final repo = FakePetRepository();
      await _criarPerdido(repo, 'Nina');
      await repo.createPet(_pet('Rex'));
      final semantica = tester.ensureSemantics();
      await _abrir(tester, repo);

      expect(find.byType(SeloPerdido), findsOneWidget);
      expect(find.text('Perdido'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^Nina,.*Marcado como perdido\.')),
          findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^Rex,.*Marcado como perdido')),
          findsNothing);
      semantica.dispose();
    });

    for (final rota in const [
      '',
      '/editar',
      '/configuracoes',
      '/vacinas',
      '/consultas',
      '/historico',
      '/localizacao',
      '/falecimento',
    ]) {
      testWidgets('pet perdido: /pet/:id$rota continua aberta', (tester) async {
        final repo = FakePetRepository();
        final id = await _criarPerdido(repo, 'Nina');
        await _abrir(tester, repo, rotaInicial: '/pet/$id$rota');

        expect(find.textContaining('está no Memorial'), findsNothing);
        expect(find.textContaining('não está no Memorial'), findsNothing);
        expect(find.text('Pet não encontrado.'), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }

    // Cartaz, QR, galeria e cartão de emergência usam o mesmo guard
    // (`_soPetAtivo` ou `exige: null` em pet_routes.dart); as telas deles
    // dependem de serviços que este teste não simula.
    for (final exige in const [SituacaoPet.ativo, null]) {
      testWidgets('guard (exige: ${exige?.name}) deixa passar pet perdido',
          (tester) async {
        final repo = FakePetRepository();
        final id = await _criarPerdido(repo, 'Nina');
        await tester.pumpWidget(ProviderScope(
          overrides: [
            currentUsuarioProvider.overrideWith((ref) => Stream.value(_tutor)),
            petRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(
            theme: AppTheme.build(AppThemeMode.padrao),
            home: PetSituacaoGuard(
                petId: id, exige: exige, child: const Text('tela do pet')),
          ),
        ));
        await tester.pumpAndSettle();

        expect(find.text('tela do pet'), findsOneWidget);
      });
    }

    testWidgets('pet perdido não abre o Memorial', (tester) async {
      final repo = FakePetRepository();
      final id = await _criarPerdido(repo, 'Nina');
      await _abrir(tester, repo, rotaInicial: '/memorial/$id');

      expect(find.text('Nina não está no Memorial.'), findsOneWidget);
    });
  });

  group('Responsividade', () {
    for (final tema in AppThemeMode.values) {
      testWidgets('tema ${tema.name}: 320dp e fonte 1.3 sem estouro',
          (tester) async {
        final repo = FakePetRepository()..agora = DateTime(2026, 12, 10);
        final id = await _criarPerdido(repo, 'Bartolomeu Pimentel');
        for (final rota in ['/home', '/pet/$id', '/pet/$id/configuracoes']) {
          await _abrir(tester, repo,
              rotaInicial: rota,
              tema: tema,
              tamanho: const Size(320, 568),
              escala: 1.3);
          expect(tester.takeException(), isNull, reason: rota);
        }
      });
    }
  });
}
