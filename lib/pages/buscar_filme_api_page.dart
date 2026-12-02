import 'package:flutter/material.dart';

import '../models/filme_api.dart';
import '../services/tmdb_api_service.dart';

/// Busca filmes no TMDB e devolve os detalhes do escolhido ao formulário.
class BuscarFilmeApiPage extends StatefulWidget {
  const BuscarFilmeApiPage({super.key, this.tmdb});

  /// Informado só nos testes; o app usa o token de `--dart-define`.
  final TmdbApiService? tmdb;

  @override
  State<BuscarFilmeApiPage> createState() => _BuscarFilmeApiPageState();
}

class _BuscarFilmeApiPageState extends State<BuscarFilmeApiPage> {
  late final _tmdb = widget.tmdb ?? TmdbApiService();
  final _consulta = TextEditingController();
  List<FilmeApiResultado> _resultados = [];
  bool _buscando = false;
  String? _erro;
  String? _carregandoId;

  @override
  void initState() {
    super.initState();
    if (_tmdb.configurado) _carregarDestaques();
  }

  Future<void> _carregarDestaques() async {
    setState(() => _buscando = true);
    try {
      final resultados = await _tmdb.buscarEmAlta();
      if (mounted) setState(() => _resultados = resultados);
    } on FilmeApiException catch (erro) {
      if (mounted) setState(() => _erro = erro.message);
    } finally {
      if (mounted) setState(() => _buscando = false);
    }
  }

  @override
  void dispose() {
    _consulta.dispose();
    _tmdb.close();
    super.dispose();
  }

  Future<void> _buscar() async {
    final termo = _consulta.text.trim();
    if (termo.isEmpty) {
      setState(() => _erro = 'Digite o nome de um filme.');
      return;
    }

    setState(() {
      _buscando = true;
      _erro = null;
      _resultados = [];
    });
    try {
      final resultados = await _tmdb.buscarFilmes(termo);
      if (!mounted) return;
      setState(() => _resultados = resultados);
      if (resultados.isEmpty) _erro = 'Nenhum filme encontrado.';
    } on FilmeApiException catch (erro) {
      if (mounted) setState(() => _erro = erro.message);
    } catch (_) {
      if (mounted) setState(() => _erro = 'Não foi possível realizar a busca.');
    } finally {
      if (mounted) setState(() => _buscando = false);
    }
  }

  Future<void> _selecionar(FilmeApiResultado resultado) async {
    setState(() => _carregandoId = resultado.id);
    try {
      final detalhes = await _tmdb.buscarDetalhes(resultado);
      if (mounted) Navigator.of(context).pop(detalhes);
    } on FilmeApiException catch (erro) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(erro.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível carregar os detalhes.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _carregandoId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Buscar filme online')),
      body: _tmdb.configurado ? _busca() : const _ConfiguracaoPendente(),
    );
  }

  Widget _busca() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _consulta,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _buscar(),
                  decoration: const InputDecoration(
                    labelText: 'Título do filme',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _buscando ? null : _buscar,
                child: const Text('Buscar'),
              ),
            ],
          ),
        ),
        if (_buscando) const LinearProgressIndicator(),
        if (_consulta.text.isEmpty && _resultados.isNotEmpty)
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Em alta nesta semana',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        if (_erro != null)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(_erro!, textAlign: TextAlign.center),
          ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            itemCount: _resultados.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final resultado = _resultados[index];
              final carregando = _carregandoId == resultado.id;
              return Card(
                child: ListTile(
                  onTap: _carregandoId == null
                      ? () => _selecionar(resultado)
                      : null,
                  leading: _PosterApi(url: resultado.posterUrl),
                  title: Text(
                    resultado.titulo,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(resultado.ano),
                  trailing: carregando
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add_circle_outline),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _PosterApi extends StatelessWidget {
  const _PosterApi({this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    if (url == null) {
      return const SizedBox(
        width: 48,
        height: 68,
        child: Icon(Icons.movie_outlined, size: 32),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Image.network(
        url!,
        width: 48,
        height: 68,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const SizedBox(
          width: 48,
          height: 68,
          child: Icon(Icons.broken_image_outlined),
        ),
      ),
    );
  }
}

class _ConfiguracaoPendente extends StatelessWidget {
  const _ConfiguracaoPendente();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.key_outlined, size: 44),
            const SizedBox(height: 12),
            Text(
              'TMDB ainda não configurado',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Execute o aplicativo informando o TMDB_ACCESS_TOKEN por meio de '
              '--dart-define. Consulte o README para ver o passo a passo.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
