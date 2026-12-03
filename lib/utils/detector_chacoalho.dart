import 'dart:math';

/// Decide, pelas leituras do acelerômetro, se o celular foi chacoalhado.
///
/// Um tranco só (apoiar o celular na mesa, por exemplo) não conta: é preciso
/// haver [_picosNecessarios] acelerações fortes dentro de [_janela].
class DetectorChacoalho {
  /// Em "g". Parado, o acelerômetro marca 1 g, que é a própria gravidade.
  static const _forcaMinima = 2.0;
  static const _gravidade = 9.80665;

  static const _picosNecessarios = 3;
  static const _janela = Duration(seconds: 1);

  /// Leituras mais próximas que isto são do mesmo movimento.
  static const _entrePicos = Duration(milliseconds: 100);

  /// Tempo sem detectar depois de um chacoalho, para ignorar o resto do
  /// movimento. Vale também no início: a tela que acabou de abrir por causa de
  /// um chacoalho ainda recebe o fim dele.
  static const _descanso = Duration(milliseconds: 1500);

  final _picos = <DateTime>[];
  DateTime? _inicioDoDescanso;

  /// Registra uma leitura, em m/s², e devolve `true` se ela completou um
  /// chacoalho.
  bool registrar(double x, double y, double z, DateTime instante) {
    final descansoDesde = _inicioDoDescanso ??= instante;
    if (instante.difference(descansoDesde) < _descanso) return false;

    final forca = sqrt(x * x + y * y + z * z) / _gravidade;
    if (forca < _forcaMinima) return false;

    _picos.removeWhere((pico) => instante.difference(pico) > _janela);
    if (_picos.isNotEmpty && instante.difference(_picos.last) < _entrePicos) {
      return false;
    }
    _picos.add(instante);
    if (_picos.length < _picosNecessarios) return false;

    _picos.clear();
    _inicioDoDescanso = instante;
    return true;
  }
}
