import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_mobile/pages/draw_page.dart';
import 'package:projeto_mobile/pages/resultado_sorteio_page.dart';
import 'package:projeto_mobile/services/filme_service.dart';
import 'package:sensors_plus_platform_interface/sensors_plus_platform_interface.dart';

import 'helpers.dart';

/// Faz o papel do acelerômetro: o teste decide as leituras.
class _SensorFalso extends SensorsPlatform {
  final leituras = StreamController<AccelerometerEvent>.broadcast(sync: true);
  var _instante = DateTime(2026);

  @override
  Stream<AccelerometerEvent> accelerometerEventStream({
    Duration samplingPeriod = SensorInterval.normalInterval,
  }) => leituras.stream;

  void _ler(double x, Duration depois) {
    _instante = _instante.add(depois);
    leituras.add(AccelerometerEvent(x, 0, 0, _instante));
  }

  /// Segura o celular parado e depois o chacoalha.
  Future<void> chacoalhar(WidgetTester tester) async {
    _ler(9.8, const Duration(seconds: 2));
    _ler(9.8, const Duration(seconds: 2));
    for (var i = 0; i < 3; i++) {
      _ler(30, const Duration(milliseconds: 200));
    }
    await tester.pumpAndSettle();
  }
}

void main() {
  late _SensorFalso sensor;
  late SensorsPlatform original;

  setUp(() {
    original = SensorsPlatform.instance;
    sensor = _SensorFalso();
    SensorsPlatform.instance = sensor;
  });

  tearDown(() {
    SensorsPlatform.instance = original;
    sensor.leituras.close();
  });

  String tituloSorteado(WidgetTester tester, FilmeService service) => service
      .filmes
      .map((filme) => filme.titulo)
      .singleWhere((titulo) => find.text(titulo).evaluate().isNotEmpty);

  testWidgets('chacoalhar na tela do sorteador abre o resultado', (
    tester,
  ) async {
    usarTelaGrande(tester);
    await abrirTela(tester, FilmeService.comExemplos(), const DrawPage());
    expect(find.text('Ou chacoalhe o celular'), findsOneWidget);

    await sensor.chacoalhar(tester);

    expect(find.byType(ResultadoSorteioPage), findsOneWidget);
  });

  testWidgets('no resultado, sorteia outro filme sem abrir outra tela', (
    tester,
  ) async {
    usarTelaGrande(tester);
    final service = FilmeService.comExemplos();
    await abrirTela(tester, service, const DrawPage());
    await sensor.chacoalhar(tester);
    final primeiro = tituloSorteado(tester, service);

    await sensor.chacoalhar(tester);

    expect(tituloSorteado(tester, service), isNot(primeiro));
    expect(
      find.byType(ResultadoSorteioPage, skipOffstage: false),
      findsOneWidget,
    );
  });

  testWidgets('sem filmes cadastrados, chacoalhar não faz nada', (
    tester,
  ) async {
    usarTelaGrande(tester);
    await abrirTela(tester, FilmeService.emMemoria(), const DrawPage());

    await sensor.chacoalhar(tester);

    expect(find.byType(ResultadoSorteioPage), findsNothing);
  });

  testWidgets('sair da tela desliga o acelerômetro', (tester) async {
    usarTelaGrande(tester);
    await abrirTela(tester, FilmeService.comExemplos(), const DrawPage());
    expect(sensor.leituras.hasListener, isTrue);

    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();

    expect(sensor.leituras.hasListener, isFalse);
  });

  testWidgets('aparelho sem acelerômetro continua sorteando pelo botão', (
    tester,
  ) async {
    usarTelaGrande(tester);
    await abrirTela(tester, FilmeService.comExemplos(), const DrawPage());
    sensor.leituras.addError(Exception('NO_SENSOR'));
    await tester.pump();

    await tester.tap(find.text('Sortear filme').last);
    await tester.pumpAndSettle();

    expect(find.byType(ResultadoSorteioPage), findsOneWidget);
  });
}
