import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/br_date.dart';
import '../../../usuario/presentation/providers/auth_providers.dart';
import '../../domain/alteracao_situacao.dart';
import '../../domain/pet.dart';
import '../providers/pet_providers.dart';

/// Modo Perdido (issue #45, docs/features/modo-perdido.md): confirmação,
/// gravação, selo da Home e faixa do perfil. Reaproveita a mudança de
/// situação com auditoria do Memorial; o cartaz e os avistamentos são os
/// que já existem.

/// Pergunta ao tutor antes de marcar [pet] como perdido ([perdido] = true)
/// ou como encontrado. Explica o que fica visível no QR; nada é gravado
/// aqui.
Future<bool> confirmarModoPerdido(BuildContext context, Pet pet,
    {required bool perdido}) async {
  final confirmou = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(perdido ? 'Marcar como perdido' : 'Marcar como encontrado'),
      content: Text(perdido
          ? '${pet.nome} vai aparecer como perdido no app. Se a página do QR '
              'estiver publicada, quem escanear o QR verá o aviso "Perdido", '
              'só com os dados que você já autorizou. Nada é publicado em '
              'redes sociais e nenhum dado é apagado.'
          : 'O aviso de perdido sai do perfil de ${pet.nome} e da página do '
              'QR. O histórico fica guardado.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child:
              Text(perdido ? 'Marcar como perdido' : 'Marcar como encontrado'),
        ),
      ],
    ),
  );
  return confirmou == true;
}

/// Grava a mudança e avisa o tutor. A confirmação só aparece depois que o
/// servidor aceitou: sem internet a transação falha e nada muda. Usa o
/// container e o mensageiro do app, que continuam valendo mesmo que a tela
/// saia do ar no meio. Retorna se gravou.
Future<bool> gravarModoPerdido({
  required ProviderContainer container,
  required ScaffoldMessengerState mensagens,
  required Pet pet,
  required bool perdido,
}) async {
  final atorId = container.read(currentUsuarioProvider).valueOrNull?.id;
  if (atorId == null) return false;
  String aviso;
  var gravou = false;
  try {
    await container.read(petRepositoryProvider).alterarSituacao(
          pet.id,
          perdido
              ? AlteracaoDeSituacao.marcarPerdido()
              : AlteracaoDeSituacao.marcarEncontrado(),
          atorId: atorId,
        );
    container.invalidate(petsProvider);
    container.invalidate(petProvider(pet.id));
    gravou = true;
    aviso = perdido
        ? '${pet.nome} está marcado como perdido.'
        : '${pet.nome} foi marcado como encontrado.';
  } on TransicaoDeSituacaoInvalidaException {
    aviso = 'A situação de ${pet.nome} mudou em outro aparelho. Nada foi '
        'alterado.';
  } catch (_) {
    aviso = 'Não foi possível salvar agora. Nada foi alterado. Verifique a '
        'conexão e tente novamente.';
  }
  mensagens.showSnackBar(SnackBar(content: Text(aviso)));
  return gravou;
}

/// Selo "Perdido" do card da Home: ícone e texto, nunca só cor.
class SeloPerdido extends StatelessWidget {
  const SeloPerdido({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: 'Marcado como perdido.',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: colors.error.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(999),
        ),
        child: ExcludeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.campaign_outlined, size: 14, color: colors.error),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  'Perdido',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 12,
                      color: colors.error,
                      fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Faixa do perfil de um pet marcado como perdido: desde quando e os
/// atalhos para o cartaz, os avistamentos e "Marcar como encontrado".
class FaixaModoPerdido extends ConsumerStatefulWidget {
  const FaixaModoPerdido({super.key, required this.pet});

  final Pet pet;

  @override
  ConsumerState<FaixaModoPerdido> createState() => _FaixaModoPerdidoState();
}

class _FaixaModoPerdidoState extends ConsumerState<FaixaModoPerdido> {
  bool _salvando = false;

  Future<void> _marcarEncontrado() async {
    final pet = widget.pet;
    if (_salvando) return;
    if (!await confirmarModoPerdido(context, pet, perdido: false)) return;
    if (!mounted) return;
    final container = ProviderScope.containerOf(context, listen: false);
    final mensagens = ScaffoldMessenger.of(context);
    setState(() => _salvando = true);
    await gravarModoPerdido(
        container: container, mensagens: mensagens, pet: pet, perdido: false);
    if (mounted) setState(() => _salvando = false);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final pet = widget.pet;
    final desde = pet.situacaoAtualizadaEm;

    return Semantics(
      container: true,
      label: 'Modo perdido ativo',
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.error.withValues(alpha: 0.08),
          border: Border.all(color: colors.error.withValues(alpha: 0.5)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.campaign_outlined, color: colors.error),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    desde == null
                        ? '${pet.nome} está perdido'
                        : '${pet.nome} está perdido desde '
                            '${formatBrDate(desde.toLocal())}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Compartilhe o cartaz e acompanhe os avistamentos. Quando '
              '${pet.nome} voltar, marque como encontrado.',
              style: TextStyle(color: colors.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => context.push('/pet/${pet.id}/cartaz'),
                  icon: const Icon(Icons.description_outlined),
                  label: const Text('Abrir cartaz'),
                ),
                OutlinedButton.icon(
                  onPressed: () => context.push('/pet/${pet.id}/localizacao'),
                  icon: const Icon(Icons.location_on_outlined),
                  label: const Text('Ver avistamentos'),
                ),
                FilledButton.icon(
                  key: const ValueKey('marcar-encontrado'),
                  onPressed: _salvando ? null : _marcarEncontrado,
                  icon: _salvando
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.favorite_outline),
                  label: const Text('Marcar como encontrado'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
