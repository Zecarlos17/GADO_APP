# Como estudar o código

Comece em lib/main.dart: a inicialização prepara o Firebase e mostra o login.

## Pastas e responsabilidades

- lib/screens: cada arquivo é uma tela. O método build descreve a interface; os demais métodos validam entradas, navegam e se comunicam com o Firebase.
- lib/utils/preco.dart: conversão única de preços usada na criação e edição de anúncios.
- lib/services/concluir_cadastro.dart: coordenação recuperável das etapas do cadastro, separada da interface para permitir testes.
- lib/firebase_options.dart: arquivo gerado pelo FlutterFire com as configurações das plataformas. Não contém a lógica de autorização.
- firestore.rules: validações executadas pelo banco para autorizar cada operação.
- test: testes de preço e recuperação de cadastro.
- security-tests: cenários de permissões no emulador Firestore.

## Conceitos usados nas telas

TextEditingController lê e acompanha o texto do campo. initState prepara valores iniciais e dispose libera controladores. setState atualiza a interface quando o estado muda. mounted indica se a tela ainda existe após uma espera assíncrona. StreamBuilder acompanha alterações em tempo real e mostra carregamento, falhas ou dados. UID é a identidade da conta no Firebase. Batch grava operações Firestore juntas; ele não transforma Authentication e Firestore em uma transação única.

Os comentários de documentação (///) explicam os métodos. Comentários de seção e de regras explicam os blocos principais. Pastas Android/iOS/web/desktop contêm a infraestrutura do Flutter e foram preservadas. JSON não aceita comentários: firebase.json indica o arquivo de regras, as plataformas e o emulador; .firebaserc identifica o projeto Firebase. pubspec.yaml declara dependências e imagens, e pubspec.lock fixa as versões resolvidas.
