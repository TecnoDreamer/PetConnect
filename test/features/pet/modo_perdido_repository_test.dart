// Modo Perdido (issue #45): domínio e FirebasePetRepository
// (docs/features/modo-perdido.md, ADR 0010).

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pet_connect/features/pet/data/firebase_pet_repository.dart';
import 'package:pet_connect/features/pet/domain/alteracao_situacao.dart';
import 'package:pet_connect/features/pet/domain/pet.dart';

const _dono = 'tutor-dono';

Map<String, dynamic> _pet() => {
      'userId': _dono,
      'nome': 'Nina',
      'especie': 'Cachorro',
      'raca': 'SRD',
      'cor': 'Caramelo',
      'genero': 'Fêmea',
      'porte': 'Médio',
      'peso': '12kg',
      'dataNascimento': '01/03/2020',
      'vacinado': true,
    };

void main() {
  group('Domínio — situação DESAPARECIDO', () {
    test('DESAPARECIDO é lido; o pet continua vivo', () {
      final pet = Pet.fromMap('p1', {..._pet(), 'situacao': 'DESAPARECIDO'});
      expect(pet.situacao, SituacaoPet.desaparecido);
      expect(pet.desaparecido, isTrue);
      expect(pet.vivo, isTrue);
      expect(pet.falecido, isFalse);
    });

    test('pet legado e valor desconhecido continuam ativos', () {
      expect(Pet.fromMap('p1', _pet()).situacao, SituacaoPet.ativo);
      expect(Pet.fromMap('p1', {..._pet(), 'situacao': 'SUMIDO'}).situacao,
          SituacaoPet.ativo);
    });

    test('toMap não carrega a situação; copyWith a mantém', () {
      final pet = Pet.fromMap('p1', {..._pet(), 'situacao': 'DESAPARECIDO'});
      expect(pet.toMap().containsKey('situacao'), isFalse);
      expect(pet.toMap().containsKey('situacaoAtualizadaEm'), isFalse);
      expect(pet.copyWith(nome: 'Nina 2').desaparecido, isTrue);
    });

    group('transições', () {
      final perdido = AlteracaoDeSituacao.marcarPerdido();
      final encontrado = AlteracaoDeSituacao.marcarEncontrado();
      final falecimento = AlteracaoDeSituacao.registrarFalecimento();
      final correcao = AlteracaoDeSituacao.corrigirMarcacao();

      test('as que existem', () {
        expect(perdido.precisaAlterar(SituacaoPet.ativo), isTrue);
        expect(encontrado.precisaAlterar(SituacaoPet.desaparecido), isTrue);
        expect(falecimento.precisaAlterar(SituacaoPet.ativo), isTrue);
        expect(falecimento.precisaAlterar(SituacaoPet.desaparecido), isTrue);
        expect(correcao.precisaAlterar(SituacaoPet.falecido), isTrue);
      });

      test('pedir a situação atual não muda nada', () {
        expect(perdido.precisaAlterar(SituacaoPet.desaparecido), isFalse);
        expect(encontrado.precisaAlterar(SituacaoPet.ativo), isFalse);
        expect(falecimento.precisaAlterar(SituacaoPet.falecido), isFalse);
      });

      test('pet no Memorial não é marcado como perdido nem "encontrado"', () {
        expect(() => perdido.precisaAlterar(SituacaoPet.falecido),
            throwsA(isA<TransicaoDeSituacaoInvalidaException>()));
        expect(() => encontrado.precisaAlterar(SituacaoPet.falecido),
            throwsA(isA<TransicaoDeSituacaoInvalidaException>()));
      });

      test('"corrigir marcação" não serve para encerrar o Modo Perdido', () {
        expect(() => correcao.precisaAlterar(SituacaoPet.desaparecido),
            throwsA(isA<TransicaoDeSituacaoInvalidaException>()));
      });

      test('motivos de auditoria', () {
        expect(perdido.motivo.valor, 'marcado_perdido');
        expect(encontrado.motivo.valor, 'marcado_encontrado');
        expect(perdido.nova, SituacaoPet.desaparecido);
        expect(encontrado.nova, SituacaoPet.ativo);
      });
    });
  });

  group('FirebasePetRepository — Modo Perdido', () {
    late FakeFirebaseFirestore firestore;
    late FirebasePetRepository repo;
    late String petId;

    Future<Map<String, dynamic>> lerPet() async =>
        (await firestore.collection('Pets').doc(petId).get()).data()!;

    Future<List<Map<String, dynamic>>> eventos() async =>
        (await firestore.collection('Pets/$petId/eventosSituacao').get())
            .docs
            .map((d) => d.data())
            .toList();

    setUp(() async {
      firestore = FakeFirebaseFirestore();
      repo = FirebasePetRepository(firestore: firestore);
      petId = (await firestore.collection('Pets').add(_pet())).id;
      await firestore
          .collection('Pets/$petId/vacinas')
          .add({'nome': 'V10', 'proximaDose': '10/01/2027'});
      await firestore
          .collection('Pets/$petId/historicoMedico')
          .add({'descricao': 'Castração'});
    });

    test('marcar como perdido grava a situação, o horário e o evento',
        () async {
      await repo.alterarSituacao(petId, AlteracaoDeSituacao.marcarPerdido(),
          atorId: _dono);

      final pet = await lerPet();
      expect(pet['situacao'], 'DESAPARECIDO');
      expect(pet['situacaoAtualizadaEm'], isNotNull);
      expect(pet['nome'], 'Nina');
      expect(pet.containsKey('dataFalecimento'), isFalse);

      final log = await eventos();
      expect(log, hasLength(1));
      expect(log.single['atorId'], _dono);
      expect(log.single['situacaoAnterior'], 'ATIVO');
      expect(log.single['situacaoNova'], 'DESAPARECIDO');
      expect(log.single['motivo'], 'marcado_perdido');
    });

    test(
        'o pet observado traz desde quando está perdido (Timestamp → DateTime)',
        () async {
      // Gravado direto, com o Timestamp que o servidor devolve: o
      // fake_cloud_firestore não atualiza `snapshots()` logo depois de uma
      // transação, então a conversão é conferida aqui sem passar por ela.
      final desde = DateTime.utc(2026, 12, 10, 15, 30);
      await firestore.collection('Pets').doc(petId).update({
        'situacao': 'DESAPARECIDO',
        'situacaoAtualizadaEm': Timestamp.fromDate(desde),
      });

      final pet = await repo.watchPet(petId).first;
      expect(pet!.desaparecido, isTrue);
      expect(pet.situacaoAtualizadaEm!.isAtSameMomentAs(desde), isTrue);

      final lista = await repo.watchPets(_dono).first;
      expect(
          lista.single.situacaoAtualizadaEm!.isAtSameMomentAs(desde), isTrue);
    });

    test('toques repetidos não duplicam o evento', () async {
      final marcar = AlteracaoDeSituacao.marcarPerdido();
      await repo.alterarSituacao(petId, marcar, atorId: _dono);
      await Future.wait([
        repo.alterarSituacao(petId, marcar, atorId: _dono),
        repo.alterarSituacao(petId, marcar, atorId: _dono),
      ]);

      expect(await eventos(), hasLength(1));
      expect((await lerPet())['situacao'], 'DESAPARECIDO');
    });

    test('encontrado volta a ATIVO, guarda o histórico e os dados clínicos',
        () async {
      await repo.alterarSituacao(petId, AlteracaoDeSituacao.marcarPerdido(),
          atorId: _dono);
      await repo.alterarSituacao(petId, AlteracaoDeSituacao.marcarEncontrado(),
          atorId: _dono);

      expect((await lerPet())['situacao'], 'ATIVO');
      expect((await eventos()).map((e) => e['motivo']),
          ['marcado_perdido', 'marcado_encontrado']);
      for (final sub in ['vacinas', 'historicoMedico']) {
        final docs = await firestore.collection('Pets/$petId/$sub').get();
        expect(docs.docs, hasLength(1), reason: '$sub deveria continuar lá');
      }
    });

    test('pet perdido pode ter o falecimento registrado; o histórico fica',
        () async {
      await repo.alterarSituacao(petId, AlteracaoDeSituacao.marcarPerdido(),
          atorId: _dono);
      await repo.alterarSituacao(
          petId,
          AlteracaoDeSituacao.registrarFalecimento(
              dataFalecimento: '10/12/2026'),
          atorId: _dono);

      final pet = await lerPet();
      expect(pet['situacao'], 'FALECIDO');
      expect(pet['dataFalecimento'], '10/12/2026');
      final log = await eventos();
      expect(log.map((e) => e['situacaoNova']), ['DESAPARECIDO', 'FALECIDO']);
      expect(log.last['situacaoAnterior'], 'DESAPARECIDO');
    });

    test('pet no Memorial não vira perdido e nada é gravado', () async {
      await repo.alterarSituacao(
          petId, AlteracaoDeSituacao.registrarFalecimento(),
          atorId: _dono);

      await expectLater(
        repo.alterarSituacao(petId, AlteracaoDeSituacao.marcarPerdido(),
            atorId: _dono),
        throwsA(isA<TransicaoDeSituacaoInvalidaException>()),
      );
      expect((await lerPet())['situacao'], 'FALECIDO');
      expect(await eventos(), hasLength(1));
    });

    test('editar o perfil de um pet perdido mantém a situação', () async {
      await repo.alterarSituacao(petId, AlteracaoDeSituacao.marcarPerdido(),
          atorId: _dono);
      final pet = Pet.fromMap(petId, await lerPet());

      await repo.updatePet(pet.copyWith(nome: 'Nina Caramelo'));

      final atualizado = await lerPet();
      expect(atualizado['nome'], 'Nina Caramelo');
      expect(atualizado['situacao'], 'DESAPARECIDO');
    });
  });
}
