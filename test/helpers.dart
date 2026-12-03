import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_mobile/models/filme.dart';
import 'package:projeto_mobile/services/auth_scope.dart';
import 'package:projeto_mobile/services/auth_service.dart';
import 'package:projeto_mobile/services/filme_repository.dart';
import 'package:projeto_mobile/services/filme_scope.dart';
import 'package:projeto_mobile/services/filme_service.dart';

/// Tela de celular alta o bastante para o formulário inteiro caber sem rolar.
///
/// A fonte de teste desenha cada letra como um quadrado, mais larga que a
/// real; telas com títulos longos na mesma linha precisam de [largura] maior.
void usarTelaGrande(WidgetTester tester, {double largura = 540}) {
  tester.view.physicalSize = Size(largura * 2, 3200);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

/// Abre [tela] por cima de uma tela inicial, para que `Navigator.pop`
/// tenha para onde voltar.
Future<void> abrirTela(
  WidgetTester tester,
  FilmeService service,
  Widget tela,
) async {
  final auth = AuthService(memory: true);
  addTearDown(auth.dispose);
  await tester.pumpWidget(
    AuthScope(
      service: auth,
      child: FilmeScope(
        service: service,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () =>
                      Navigator.of(context)
                          .push(MaterialPageRoute<void>(builder: (_) => tela)),
                  child: const Text('abrir'),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
}

Future<void> escolherOpcao(
  WidgetTester tester,
  String chaveCampo,
  String opcao,
) async {
  await tester.tap(find.byKey(ValueKey(chaveCampo)));
  await tester.pumpAndSettle();
  await tester.tap(find.text(opcao).last);
  await tester.pumpAndSettle();
}

/// Repositório em que o teste decide quando (e se) a leitura termina.
class RepositorioControlado implements FilmeRepository {
  var leitura = Completer<List<Filme>>();

  @override
  Future<List<Filme>> listar({required int usuarioId}) => leitura.future;

  @override
  Future<Filme> inserir(Filme filme, {required int usuarioId}) =>
      throw UnimplementedError();

  @override
  Future<void> atualizar(Filme filme, {required int usuarioId}) =>
      throw UnimplementedError();

  @override
  Future<void> atualizarStatus(Filme filme, {required int usuarioId}) =>
      throw UnimplementedError();

  @override
  Future<void> remover(String id, {required int usuarioId}) =>
      throw UnimplementedError();
}

/// Sessão de teste criada com credenciais válidas (sem banco do aparelho).
///
/// O PBKDF2 faz pausas com `Future.delayed`. No relógio falso do `testWidgets`
/// elas nunca terminam; por isso o login roda no tempo real, com `runAsync`.
Future<AuthService> authAutenticadoParaTeste() async {
  final auth = AuthService(memory: true);
  await TestWidgetsFlutterBinding.instance.runAsync(() async {
    await auth.cadastrar('Usuário', 'teste@moviepick.local', 'SenhaTeste123');
    await auth.entrar('teste@moviepick.local', 'SenhaTeste123');
  });
  return auth;
}
