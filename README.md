# Gado App

Aplicativo Flutter para publicar e consultar anúncios de bovinos e iniciar conversas entre compradores e vendedores.

## Como rodar o app

Tenha o Git e o Flutter no `PATH`. O [pubspec.yaml](pubspec.yaml) exige Dart 3.13.2 ou uma versão compatível. Consulte o [guia de instalação do Flutter](https://docs.flutter.dev/install) se precisar configurar o SDK.

Clone o repositório e instale as dependências na pasta que contém `pubspec.yaml`.

```sh
git clone https://github.com/Zecarlos17/GADO_APP.git
cd GADO_APP
flutter doctor
flutter pub get
```

Se já tiver o projeto em uma pasta local, abra o terminal nessa pasta e comece pelo `flutter doctor`.

### No Chrome

Com o Chrome instalado, execute o comando abaixo. O Flutter abre a tela de login no navegador. Se o Chrome não for encontrado, confira se ele aparece em `flutter devices`. [Configuração do Flutter para web](https://docs.flutter.dev/platform-integration/web/setup)

```sh
flutter run -d chrome
```

### No Android

Configure o Android SDK no Android Studio. Inicie um emulador pelo **Device Manager** ou conecte um celular com a depuração USB ativada. Execute `flutter devices` e substitua `ID_DO_DISPOSITIVO` pelo identificador mostrado na lista. [Configuração do Flutter para Android](https://docs.flutter.dev/platform-integration/android/setup)

```sh
flutter devices
flutter run -d ID_DO_DISPOSITIVO
```

### Primeiro acesso

Entre com uma conta de teste ou use **Criar conta** na tela de login. A execução normal usa a configuração do Firebase de demonstração incluída no repositório. Cadastro, login e consultas dependem de conexão com a internet. O emulador do Firestore descrito abaixo é usado pelos testes de regras.

## Como executar os testes

Execute os comandos a partir da pasta raiz do projeto, onde estão os arquivos `pubspec.yaml` e `firebase.json`.

### Testes do aplicativo Flutter

Use uma instalação do Flutter com Dart compatível com o `pubspec.yaml` (Dart 3.13.2 ou compatível).

```sh
flutter pub get
flutter test
```

Você também pode rodar um grupo de testes por vez.

```sh
flutter test test/preco_test.dart
flutter test test/concluir_cadastro_test.dart
```

- [Conversão de preços](test/preco_test.dart) verifica a leitura de valores como `8.500,50`, a preservação dos centavos e a rejeição de entradas inválidas.
- [Conclusão de cadastro](test/concluir_cadastro_test.dart) verifica a ordem das operações, a nova tentativa após uma falha e a preservação de um perfil existente.

Esses testes usam dados de exemplo e funções simuladas.

### Testes das regras do Cloud Firestore

Use Node.js 24, JDK 21 ou superior e Firebase CLI disponível no terminal. A suíte em `security-tests` usa o projeto fictício `demo-gadoapp-seguranca` e o emulador local do Firestore na porta `8089`. O comando inicia o emulador, executa a suíte e encerra o processo ao final.

#### Windows com PowerShell

Use as versões `.cmd` do npm e do Firebase CLI para executar os testes com a política de scripts do PowerShell intacta.

```powershell
npm.cmd --prefix security-tests ci
```

Após instalar as dependências, execute o emulador com a suíte.

```powershell
$gadoJavaAnterior = $env:JAVA_TOOL_OPTIONS
try {
    $env:JAVA_TOOL_OPTIONS = '-Duser.language=en -Duser.country=US'
    firebase.cmd emulators:exec --only firestore --project demo-gadoapp-seguranca "npm.cmd --prefix security-tests test"
} finally {
    $env:JAVA_TOOL_OPTIONS = $gadoJavaAnterior
}
```

#### macOS e Linux

```sh
npm --prefix security-tests ci
firebase emulators:exec --only firestore --project demo-gadoapp-seguranca "npm --prefix security-tests test"
```

O [arquivo de regras](firestore.rules) é carregado pelo emulador. Os [testes](security-tests/firestore.test.mjs) usam contas fictícias para verificar leituras e escritas permitidas e bloqueadas, como a edição do próprio anúncio, o acesso ao perfil privado e a gravação conjunta da mensagem e da prévia do chat.

### Resultados registrados

Os relatórios no repositório registram [19 testes Flutter aprovados](docs/resultado-flutter-corrigido.txt) e [43 testes de regras aprovados](docs/resultado-regras-corrigidas.txt). Ao rodar uma versão com novos casos, confira o total correspondente e o resumo de falhas no terminal.
