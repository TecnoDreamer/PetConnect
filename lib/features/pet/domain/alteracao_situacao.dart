import 'pet.dart';

/// Transição de [SituacaoPet] pedida pelo tutor (Memorial do Pet, ver
/// docs/features/memorial-pet.md, e Modo Perdido, ver
/// docs/features/modo-perdido.md). As transições que existem:
///
/// ```text
/// ATIVO        --marcarPerdido-------->  DESAPARECIDO
/// DESAPARECIDO --marcarEncontrado----->  ATIVO
/// ATIVO        --registrarFalecimento->  FALECIDO
/// DESAPARECIDO --registrarFalecimento->  FALECIDO
/// FALECIDO     --corrigirMarcacao----->  ATIVO
/// ```
///
/// Pedir a situação em que o pet já está não muda nada (toque repetido ou
/// outro aparelho). Qualquer outra transição é recusada com
/// [TransicaoDeSituacaoInvalidaException] — por exemplo, marcar como
/// perdido um pet que está no Memorial.
class AlteracaoDeSituacao {
  const AlteracaoDeSituacao._({
    required this.nova,
    required this.motivo,
    required this.permitidaDe,
    this.dataFalecimento,
    this.homenagem,
  });

  /// [dataFalecimento] no formato `dd/MM/yyyy`; vazia ou nula = não
  /// informada. Vale também para um pet marcado como perdido (encontrado
  /// sem vida); o histórico do desaparecimento continua nos eventos.
  factory AlteracaoDeSituacao.registrarFalecimento({
    String? dataFalecimento,
    String? homenagem,
  }) =>
      AlteracaoDeSituacao._(
        nova: SituacaoPet.falecido,
        motivo: MotivoAlteracaoSituacao.registroFalecimento,
        permitidaDe: const {SituacaoPet.ativo, SituacaoPet.desaparecido},
        dataFalecimento: _textoOuNulo(dataFalecimento),
        homenagem: _textoOuNulo(homenagem),
      );

  /// Volta o pet para [SituacaoPet.ativo]. Data e homenagem do falecimento
  /// são descartadas (a marcação estava errada); nenhum dado clínico é
  /// tocado.
  factory AlteracaoDeSituacao.corrigirMarcacao() => const AlteracaoDeSituacao._(
        nova: SituacaoPet.ativo,
        motivo: MotivoAlteracaoSituacao.correcaoMarcacao,
        permitidaDe: {SituacaoPet.falecido},
      );

  /// Modo Perdido (issue #45). Só para pet ativo; nada é apagado nem
  /// publicado automaticamente.
  factory AlteracaoDeSituacao.marcarPerdido() => const AlteracaoDeSituacao._(
        nova: SituacaoPet.desaparecido,
        motivo: MotivoAlteracaoSituacao.marcadoPerdido,
        permitidaDe: {SituacaoPet.ativo},
      );

  /// Encerra o Modo Perdido: o pet volta a ser ativo. "Encontrado" é só o
  /// motivo do evento, não um estado.
  factory AlteracaoDeSituacao.marcarEncontrado() => const AlteracaoDeSituacao._(
        nova: SituacaoPet.ativo,
        motivo: MotivoAlteracaoSituacao.marcadoEncontrado,
        permitidaDe: {SituacaoPet.desaparecido},
      );

  final SituacaoPet nova;
  final MotivoAlteracaoSituacao motivo;

  /// Situações de onde esta transição pode sair.
  final Set<SituacaoPet> permitidaDe;
  final String? dataFalecimento;
  final String? homenagem;

  /// Se o pet já está em [nova], não há nada a fazer (`false`). Se a
  /// transição a partir de [anterior] não existe, lança
  /// [TransicaoDeSituacaoInvalidaException].
  bool precisaAlterar(SituacaoPet anterior) {
    if (anterior == nova) return false;
    if (!permitidaDe.contains(anterior)) {
      throw TransicaoDeSituacaoInvalidaException(anterior, nova);
    }
    return true;
  }

  static String? _textoOuNulo(String? texto) {
    final t = texto?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }
}

/// Motivo técnico gravado na auditoria da transição.
enum MotivoAlteracaoSituacao {
  registroFalecimento('registro_falecimento'),
  correcaoMarcacao('correcao_marcacao'),
  marcadoPerdido('marcado_perdido'),
  marcadoEncontrado('marcado_encontrado');

  const MotivoAlteracaoSituacao(this.valor);

  final String valor;
}

/// O pet não existe (ou não é visível para quem pediu a alteração).
class PetNaoEncontradoException implements Exception {
  const PetNaoEncontradoException();
}

/// A fonte de dados atual não permite mudar a situação (Memorial e Modo
/// Perdido) — ver [PetRepository.suportaMemorial].
class MemorialNaoSuportadoException implements Exception {
  const MemorialNaoSuportadoException();
}

/// A transição pedida não existe a partir da situação atual do pet (por
/// exemplo, marcar como perdido um pet que está no Memorial). Nada foi
/// alterado.
class TransicaoDeSituacaoInvalidaException implements Exception {
  const TransicaoDeSituacaoInvalidaException(this.anterior, this.pedida);

  final SituacaoPet anterior;
  final SituacaoPet pedida;

  @override
  String toString() => 'TransicaoDeSituacaoInvalidaException('
      '${anterior.valor} -> ${pedida.valor})';
}
