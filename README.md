# MoviePick — Projeto Flutter (Parte 3)

Aplicativo mobile para organizar, cadastrar, consultar e sortear filmes. O projeto utiliza autenticação local, persistência SQLite, integração com a API do TMDB e recursos nativos do aparelho.

## Integrantes

- Daniel Moreira Cesar de Souza Mingolelli
- Emanuel Caetano Chemin Goulart
- Pedro Rosim Sunfeld Giordano

## Atividades de cada integrante

| Integrante | Atividades desenvolvidas |
|---|---|
| Daniel Moreira Cesar de Souza Mingolelli | **Parte 1:** telas de login, cadastro e Início e navegação por abas. **Parte 3:** tela de busca no TMDB, importação dos dados para o formulário, créditos do TMDB, identidade visual (nome, ícone e splash) e dados da conta no Perfil. |
| Emanuel Caetano Chemin Goulart | **Parte 1:** sorteador com filtros, tela de resultado e sorteio da Minha Lista. **Parte 2:** câmera e galeria, autenticação local, logout e estatísticas do Perfil. **Parte 3:** serviço HTTP do TMDB (busca, filmes em alta e detalhes), modelos de resposta, testes da integração e sorteio ao chacoalhar o celular. |
| Pedro Rosim Sunfeld Giordano | **Parte 1:** CRUD de filmes com validações, busca e filtro por gênero, Minha Lista e filmes assistidos. **Parte 2:** persistência dos filmes em SQLite. **Parte 3:** permissões por criador do filme, migração do banco para a versão 3, status por usuário, testes e documentação. |

## Funcionalidades

- Cadastro de usuário com nome, e-mail e senha, validação de campos e e-mail único.
- Login local com senha derivada por PBKDF2-HMAC-SHA256 e salt aleatório individual.
- Sessão em memória e logout com proteção da rota principal.
- Catálogo de filmes compartilhado entre as contas cadastradas no mesmo aparelho.
- Cada filme novo registra o identificador do usuário que o cadastrou.
- Todos os usuários autenticados podem consultar o catálogo; somente o autor pode editar ou excluir os dados do filme.
- Os status **Assistido** e **Minha Lista** são pessoais e ficam separados por conta, inclusive para filmes cadastrados por outros usuários.
- Migração SQLite da versão 1/2 para a versão 3, preservando os registros já existentes e separando os status por usuário.
- Busca de filmes e lista dos filmes em alta na semana no **TMDB**, com importação de dados para o formulário de cadastro.
- Importação de título, ano, gênero, duração, nota, sinopse e pôster, quando esses dados estão disponíveis no TMDB.
- Classificação indicativa brasileira precisa ser conferida e selecionada manualmente no formulário, pois as classificações internacionais do TMDB não são equivalentes diretas à ClassInd.
- Câmera e galeria para escolher ou fotografar pôsteres.
- Sorteio de filmes com filtros, detalhes e estatísticas da biblioteca do usuário.
- Sorteio ao chacoalhar o celular, usando o acelerômetro, com vibração para confirmar.

## API externa: TMDB — The Movie Database

O aplicativo utiliza a API v3 do TMDB para pesquisar filmes, listar os que estão em alta na semana, consultar detalhes em português (`language=pt-BR`) e importar informações e pôsteres.

- Documentação: https://developer.themoviedb.org/docs
- Cadastro e token: https://www.themoviedb.org/settings/api
- O aplicativo espera o **API Read Access Token** do TMDB, enviado no cabeçalho `Authorization: Bearer`. Ele **não** é a **API Key (v3)** (veja a diferença abaixo).
- O uso não comercial exige atribuição ao TMDB, uso de um logo aprovado e a seguinte mensagem no aplicativo: **“This product uses the TMDB API but is not endorsed or certified by TMDB.”** O crédito está disponível em **Perfil → Sobre e créditos**.
- Requisitos oficiais: https://developer.themoviedb.org/docs/faq

### Como configurar o token

A página https://www.themoviedb.org/settings/api mostra duas credenciais diferentes:

| Credencial | Aparência | Serve para este app? |
|---|---|---|
| API Key (v3) | 32 letras e números | Não: o TMDB responde HTTP 401 |
| **API Read Access Token** | texto longo que começa com `eyJ` | **Sim** |

O token não deve ser adicionado ao código-fonte nem enviado ao GitHub. Execute o app informando-o por `--dart-define`.

**Windows PowerShell, Linux e macOS:**

```powershell
flutter run --dart-define="TMDB_ACCESS_TOKEN=COLE_SEU_TOKEN_TMDB"
```

**Prompt de Comando (CMD):**

```cmd
flutter run --dart-define=TMDB_ACCESS_TOKEN=COLE_SEU_TOKEN_TMDB
```

Se o token não for informado, a tela de busca exibirá instruções de configuração. O restante do aplicativo continua disponível.

> **Segurança:** `--dart-define` evita deixar o token escrito no repositório, mas não transforma um token embarcado em um aplicativo mobile em segredo impossível de extrair. Essa abordagem é adequada para demonstração acadêmica. Em um produto publicado, o ideal é intermediar as chamadas por um backend, com controle de acesso e proteção das credenciais.

## Requisitos

- Flutter 3.47 ou mais recente, com Dart 3.13 ou mais recente. Testado com Flutter 3.47.6.
- Android SDK e um emulador ou aparelho físico com depuração USB habilitada. Testado em emulador com Android 16 (API 36) e em um Galaxy S24 FE com Android 17.
- VS Code com extensões Flutter/Dart ou Android Studio.
- Internet para as consultas ao TMDB e para baixar as dependências.
- API Read Access Token do TMDB para testar a busca online. O restante do app continua funcionando sem ele.

## Instalação e execução

```bash
git clone https://github.com/Danmingo/projeto_mobile
cd projeto_mobile
flutter doctor
flutter pub get
flutter devices
```

Execute com o token conforme a seção **Como configurar o token**. Para executar sem a busca online, basta usar `flutter run`.

Para gerar um APK de depuração:

```bash
flutter build apk --debug --dart-define="TMDB_ACCESS_TOKEN=SEU_TOKEN"
```

Para verificar o código e os testes:

```bash
flutter analyze
flutter test
```

## Como testar as funcionalidades

### Autenticação

1. Abra o aplicativo e selecione **Cadastre-se**.
2. Informe nome, e-mail válido e senha com pelo menos 8 caracteres.
3. Faça login com as credenciais cadastradas.
4. Teste uma senha incorreta e um e-mail inexistente; o acesso deve ser recusado.
5. No Perfil, selecione **Sair da conta** e confirme.

### API do TMDB

1. Execute o app com o token configurado.
2. Entre em **Filmes → Novo filme**.
3. Selecione **Buscar dados no TMDB**. A tela abre com os filmes em alta na semana.
4. Pesquise um título e selecione um resultado.
5. Confira os dados importados, complete a classificação indicativa e salve.
6. Teste uma busca sem resultados, um token inválido e a ausência de conexão para verificar as mensagens de erro.

### Propriedade dos filmes

1. Cadastre uma conta A e crie um filme.
2. Faça logout e entre com uma conta B no mesmo aparelho.
3. A conta B deve visualizar o filme da conta A no catálogo e abrir seus detalhes.
4. A conta B não deve visualizar opções de edição ou exclusão dos dados do filme. Ela pode marcar o filme como assistido ou adicioná-lo à própria Minha Lista.
5. Cadastre um filme com a conta B; a conta B deve conseguir editá-lo e excluí-lo.
6. Volte para a conta A e confirme que o filme dela continua no catálogo.

### Câmera e galeria

1. Abra **Novo filme**.
2. Escolha **Tirar foto** para usar a câmera ou **Escolher da galeria** para selecionar uma imagem.
3. Salve o filme e confira se o pôster permanece após fechar e reabrir o aplicativo.

### Chacoalhar para sortear

1. Entre na aba **Sortear** e, se quiser, escolha os filtros.
2. Chacoalhe o celular: ele vibra e mostra um filme sorteado, como no botão **Sortear filme**.
3. Na tela do resultado, chacoalhe de novo para sortear outro.

No emulador do Android Studio, use **Extended controls (⋮) → Virtual sensors** para simular o movimento.

## Estrutura principal

- `lib/pages/`: telas, formulários e navegação.
- `lib/models/filme.dart`: modelo do filme, incluindo o identificador do criador.
- `lib/models/filme_api.dart`: modelos dos resultados e detalhes retornados pelo TMDB.
- `lib/services/auth_service.dart`: cadastro, validação, hash, login, sessão e logout.
- `lib/services/filme_service.dart`: regras de negócio e validação de propriedade dos filmes.
- `lib/services/filme_repository_sqlite.dart`: persistência e migração SQLite.
- `lib/services/api_config.dart`: leitura do token informado por `--dart-define`.
- `lib/services/tmdb_api_service.dart`: integração HTTP com o TMDB.
- `lib/pages/buscar_filme_api_page.dart`: interface de busca, filmes em alta e seleção.
- `lib/utils/detector_chacoalho.dart`: regra que reconhece o chacoalho nas leituras do acelerômetro.
- `lib/widgets/ao_chacoalhar.dart`: liga o acelerômetro só enquanto a tela está aberta.
- `test/`: testes unitários, de integração e de widgets.

## Particularidades e limitações conhecidas

- O SQLite é local ao aparelho. Não existe sincronização entre dispositivos; contas diferentes no mesmo aparelho compartilham o catálogo local.
- Os filmes de exemplo e os registros antigos sem proprietário associado ficam disponíveis somente para leitura quanto aos dados do filme. Novos filmes recebem o ID da conta que os cadastrou. Cada conta mantém seus próprios status de assistido e Minha Lista. Na migração de uma base da Parte 2 sem proprietário, os status antigos não podem ser atribuídos com segurança a uma conta e começam desmarcados para cada usuário.
- A versão web usa armazenamento em memória; os dados não permanecem após recarregar a página.
- Chacoalhar para sortear funciona só em celulares com acelerômetro. Nos demais aparelhos, use o botão.
- A sessão não é persistida: após reiniciar o aplicativo é necessário fazer login novamente.
- Não há recuperação de senha: as contas ficam só no aparelho, sem e-mail de verificação.
- A classificação indicativa brasileira deve ser selecionada pelo usuário após importar os dados do TMDB.
- A busca online depende de conexão e de um token válido. Limites e disponibilidade são definidos pelo TMDB.
- O token passado por `--dart-define` fica incorporado ao binário do aplicativo; não usar essa estratégia como armazenamento seguro em produção.
