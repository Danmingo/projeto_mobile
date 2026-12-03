import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_mobile/utils/detector_chacoalho.dart';

void main() {
  const gravidade = 9.8;
  const forte = 30.0;
  late DetectorChacoalho detector;

  /// Registra uma leitura no eixo x, [ms] depois da primeira.
  bool ler(int ms, double x) => detector.registrar(
    x,
    0,
    0,
    DateTime(2026).add(Duration(milliseconds: ms)),
  );

  setUp(() {
    detector = DetectorChacoalho();
    // A primeira leitura começa o descanso inicial.
    ler(0, gravidade);
  });

  test('três movimentos fortes em um segundo são um chacoalho', () {
    expect(ler(2000, forte), isFalse);
    expect(ler(2200, -forte), isFalse);
    expect(ler(2400, forte), isTrue);
  });

  test('celular parado ou andando não dispara', () {
    for (var ms = 2000; ms < 6000; ms += 20) {
      expect(ler(ms, gravidade * 1.4), isFalse);
    }
  });

  test('um tranco só não dispara, mesmo com várias leituras seguidas', () {
    for (var ms = 2000; ms < 2100; ms += 20) {
      expect(ler(ms, forte), isFalse);
    }
  });

  test('movimentos fortes muito espaçados não se somam', () {
    expect(ler(2000, forte), isFalse);
    expect(ler(3500, forte), isFalse);
    expect(ler(5000, forte), isFalse);
  });

  test('o resto do movimento não dispara de novo', () {
    ler(2000, forte);
    ler(2200, forte);
    expect(ler(2400, forte), isTrue);

    for (var ms = 2600; ms < 3800; ms += 200) {
      expect(ler(ms, forte), isFalse);
    }
  });

  test('ignora o movimento que já vinha quando a tela abriu', () {
    detector = DetectorChacoalho();
    for (var ms = 0; ms < 1400; ms += 200) {
      expect(ler(ms, forte), isFalse);
    }
  });
}
