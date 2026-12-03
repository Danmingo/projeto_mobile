import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../utils/detector_chacoalho.dart';

/// Chama [acao] quando o usuário chacoalha o celular com esta tela aberta.
///
/// O acelerômetro só fica ligado enquanto o widget existe, para poupar bateria.
class AoChacoalhar extends StatefulWidget {
  const AoChacoalhar({super.key, required this.acao, required this.child});

  /// `null` ignora os chacoalhos.
  final VoidCallback? acao;
  final Widget child;

  /// Só celulares têm o sensor; no navegador e no computador, não faz nada.
  static bool get disponivel =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  State<AoChacoalhar> createState() => _AoChacoalharState();
}

class _AoChacoalharState extends State<AoChacoalhar> {
  final _detector = DetectorChacoalho();
  StreamSubscription<AccelerometerEvent>? _leituras;

  @override
  void initState() {
    super.initState();
    if (!AoChacoalhar.disponivel) return;
    _leituras =
        accelerometerEventStream(samplingPeriod: SensorInterval.gameInterval)
            .listen(
              _aoLer,
              // Aparelho sem acelerômetro: o botão de sortear continua valendo.
              onError: (Object erro) => debugPrint('Sem acelerômetro: $erro'),
              cancelOnError: true,
            );
  }

  @override
  void dispose() {
    _leituras?.cancel();
    super.dispose();
  }

  void _aoLer(AccelerometerEvent leitura) {
    final chacoalhou = _detector.registrar(
      leitura.x,
      leitura.y,
      leitura.z,
      leitura.timestamp,
    );
    final acao = widget.acao;
    if (!chacoalhou || acao == null || !mounted) return;
    // Com outra tela ou um diálogo por cima, o chacoalho não é para esta.
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;

    HapticFeedback.mediumImpact();
    acao();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Avisa, abaixo do botão de sortear, que também dá para chacoalhar.
class DicaChacoalhar extends StatelessWidget {
  const DicaChacoalhar(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    if (!AoChacoalhar.disponivel) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.vibration_rounded, size: 18, color: Colors.grey.shade600),
          const SizedBox(width: 6),
          Text(texto, style: TextStyle(color: Colors.grey.shade600)),
        ],
      ),
    );
  }
}
