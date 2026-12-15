// Depois de excluir um pet, o tutor volta para "Meus Pets" (Home), nunca
// fica parado em "Pet não encontrado.". Usa as rotas reais de pet
// (buildPetRoutes), com os guards, e um repositório que se comporta como o
// Firestore: avisa que o pet sumiu assim que a exclusão é gravada no
// aparelho, antes de o servidor confirmar.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pet_connect/core/theme/app_theme.dart';
import 'package:pet_connect/core/theme/theme_providers.dart';
import 'package:pet_connect/features/pet/data/rascunho_cartaz_store.dart';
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
import 'package:pet_connect/features/pet/presentation/screens/pet_settings_screen.dart';
import 'package:pet_connect/features/usuario/domain/usuario.dart';
import 'package:pet_connect/features/usuario/presentation/providers/auth_providers.dart';
import 'package:pet_connect/features/usuario/presentation/screens/home_screen.dart';
import 'package:pet_connect/routing/pet_routes.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

Pet _pet(String nome, {String userId = 'uid-1'}) => Pet(
      id: '',
      userId: userId,
      nome: nome,
      especie: 'Cachorro',
      raca: 'SRD',
      cor: '',
      genero: 'Macho',
      porte: '',
      peso: '',
      dataNascimento: '',
      vacinado: false,
    );

/// Como o Firestore: a exclusão aparece no aparelho na hora e só depois o
/// servidor confirma ([confirmacao]) ou recusa ([recusar]); na recusa o
/// pet volta.
class _RepositorioComoFirestore extends FakePetRepository {
  Completer<void>? confirmacao;
  bool recusar = false;

  @override
  Future<void> deletePet(String petId) async {
    final antes = await watchPet(petId).first;
    await super.deletePet(petId);
    if (confirmacao != null) await confirmacao!.future;
    if (recusar) {
      await updatePet(antes!);
      throw StateError('permission-denied');
    }
  }
}

Future<GoRouter> _abrir(
  WidgetTester tester,
  FakePetRepository repo,
  SharedPreferences prefs, {
  String rotaInicial = '/home',
}) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    initialLocation: rotaInicial,
    routes: [
      GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
      ...buildPetRoutes(),
    ],
  );

  await tester.pumpWidget(ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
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
    child: MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
  ));
  await tester.pumpAndSettle();
  return router;
}

/// Home > perfil > configurações, como o tutor chega lá, e exclui.
Future<void> _excluirPelasConfiguracoes(
    WidgetTester tester, GoRouter router, String id) async {
  router.push('/pet/$id');
  await tester.pumpAndSettle();
  router.push('/pet/$id/configuracoes');
  await tester.pumpAndSettle();
  expect(find.byType(PetSettingsScreen), findsOneWidget);

  await tester.scrollUntilVisible(find.text('Excluir perfil do pet'), 200);
  await tester.tap(find.text('Excluir perfil do pet'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Excluir'));
  await tester.pumpAndSettle();
}

void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  group('Excluir um pet volta para Meus Pets', () {
    testWidgets(
        'antes de o servidor confirmar: já mostra Meus Pets, sem '
        '"Pet não encontrado"', (tester) async {
      final repo = _RepositorioComoFirestore()..confirmacao = Completer();
      final id = await repo.createPet(_pet('Rex'));
      await repo.createPet(_pet('Mel'));
      final router = await _abrir(tester, repo, prefs);

      await _excluirPelasConfiguracoes(tester, router, id);

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Pet não encontrado.'), findsNothing);
      expect(find.text('Rex'), findsNothing);
      expect(find.text('Mel'), findsOneWidget,
          reason: 'os perfis que restaram ficam acessíveis');
      expect(router.routerDelegate.currentConfiguration.uri.path, '/home');

      repo.confirmacao!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('servidor confirma na hora: Meus Pets', (tester) async {
      final repo = _RepositorioComoFirestore();
      final id = await repo.createPet(_pet('Rex'));
      final router = await _abrir(tester, repo, prefs);

      await _excluirPelasConfiguracoes(tester, router, id);

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Pet não encontrado.'), findsNothing);
      expect(router.routerDelegate.currentConfiguration.uri.path, '/home');
    });

    testWidgets(
        'o rascunho do cartaz sai junto, mesmo com a tela já fora do ar',
        (tester) async {
      final repo = _RepositorioComoFirestore()..confirmacao = Completer();
      final id = await repo.createPet(_pet('Rex'));
      final chave = RascunhoCartazStore.chave(_tutor.id, id);
      await prefs.setString(chave, '{}');
      final router = await _abrir(tester, repo, prefs);

      await _excluirPelasConfiguracoes(tester, router, id);
      expect(find.byType(PetSettingsScreen), findsNothing);

      repo.confirmacao!.complete();
      await tester.pumpAndSettle();

      expect(prefs.containsKey(chave), isFalse);
    });

    testWidgets(
        'servidor recusa: o pet volta para a lista e o aviso de erro aparece',
        (tester) async {
      final repo = _RepositorioComoFirestore()
        ..confirmacao = Completer()
        ..recusar = true;
      final id = await repo.createPet(_pet('Rex'));
      final router = await _abrir(tester, repo, prefs);

      await _excluirPelasConfiguracoes(tester, router, id);
      expect(find.byType(HomeScreen), findsOneWidget);

      repo.confirmacao!.complete();
      await tester.pumpAndSettle();

      expect(find.text('Rex'), findsOneWidget);
      expect(find.text('Não foi possível excluir o pet. Tente novamente.'),
          findsOneWidget);
    });
  });

  group('Pet que não existe mais', () {
    testWidgets('excluído em outro aparelho com o perfil aberto: Meus Pets',
        (tester) async {
      final repo = FakePetRepository();
      final id = await repo.createPet(_pet('Rex'));
      final router = await _abrir(tester, repo, prefs);
      router.push('/pet/$id');
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsNothing);

      await repo.deletePet(id);
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Pet não encontrado.'), findsNothing);
    });

    for (final rota in const ['', '/configuracoes', '/vacinas', '/fotos']) {
      testWidgets('link antigo para /pet/:id$rota: Meus Pets', (tester) async {
        final repo = FakePetRepository();
        await repo.createPet(_pet('Mel'));

        await _abrir(tester, repo, prefs, rotaInicial: '/pet/nao-existe$rota');

        expect(find.byType(HomeScreen), findsOneWidget);
        expect(find.text('Mel'), findsOneWidget);
      });
    }

    testWidgets('pet de outro tutor continua "Pet não encontrado."',
        (tester) async {
      final repo = FakePetRepository();
      final id = await repo.createPet(_pet('Luna', userId: 'uid-2'));

      await _abrir(tester, repo, prefs, rotaInicial: '/pet/$id');

      expect(find.text('Pet não encontrado.'), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);
    });
  });
}
