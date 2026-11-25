# Registro histórico de 16/11/2026

Este documento preserva o registro anterior. As afirmações sobre publicação e banco referem-se àquela revisão; não houve publicação nesta limpeza. O resultado histórico dos testes está em `resultado-testes-16nov2026.txt`.

# GADOapp com segurança no Firestore

As regras desta cópia foram publicadas e conferidas no projeto de demonstração `gadoapp-e2528` em 16/11/2026. Use esta cópia do app para acessar o banco atualizado.

## Executar a demonstração

Na pasta que contém `pubspec.yaml`, execute:

```sh
flutter pub get
flutter run -d chrome
```

Entre com uma das contas de teste que você já cadastrou. Os dados de autenticação dessas contas foram mantidos. O projeto requer o SDK Dart indicado no `pubspec.yaml` (3.13.2 ou compatível).

## Segurança implementada

- Firebase Authentication identifica a conta conectada.
- Em `usuarios/{uid}`, somente o titular pode ler o perfil privado e alterar os campos permitidos.
- `usuarios_publicos/{uid}` contém apenas o nome, consultável por outras contas autenticadas.
- Somente usuários autenticados podem ver anúncios ativos com `versaoSeguranca: 1`; o dono também pode ver os próprios anúncios inativos.
- O dono pode criar, editar e excluir seus anúncios; o banco bloqueia troca de proprietário, campos extras e valores inválidos.
- Apenas os participantes podem ler a conversa e suas mensagens. O remetente precisa corresponder à conta autenticada.
- Mensagens são limitadas a 2.000 caracteres e não podem ser editadas ou apagadas pelo cliente.

Os três anúncios existentes foram adaptados para a nova estrutura: o campo de e-mail foi removido do anúncio, mas o e-mail do cadastro continua no perfil privado e no Firebase Authentication. Foram criados documentos de nome público para as duas contas existentes. Conversas e mensagens existentes foram preservadas.

## Demonstrar para a banca

1. Entre com a conta A e mostre os anúncios e o perfil dela.
2. Entre com a conta B em outro perfil do navegador e abra um anúncio de A. O contato acontece pelo chat, sem exibir o e-mail de A.
3. Envie uma mensagem e responda com a outra conta.
4. Mostre `firestore.rules`, explicando que a comparação de UID no servidor impede acesso indevido, mesmo que alguém modifique a tela do app.
5. Mostre `docs/resultado-testes-16nov2026.txt`: os 38 testes cobrem acessos permitidos e negados, incluindo perfis alheios, anúncios, conversas e remetentes falsificados.

Frase para a apresentação: “A autenticação identifica o usuário. As regras do Firestore autorizam as operações conforme o dono do dado e os participantes da conversa. Dados privados ficam separados dos dados compartilhados.”

## Verificação realizada

- 38 testes de regras aprovados no Firestore Emulator, com usuários e documentos fictícios.
- Análise Dart sem erros nem avisos; somente 12 indicações de uso de `withOpacity` já presente no código.
- Compilação web concluída (`flutter build web --no-pub`).
- Regras publicadas e relidas pela API oficial para confirmar que correspondem a este arquivo.
- Migração conferida no banco; a consulta do feed retornou os três anúncios.

Os testes de permissões foram executados no emulador. A interface não foi percorrida em um navegador nesta revisão.

## Repetir os testes de regras

Instale Node.js 24, Java 21 ou superior e Firebase CLI. Depois:

```sh
cd security-tests
npm ci
```

No PowerShell, execute `./rodar-testes.ps1`. O script usa somente o projeto fictício `demo-gadoapp-seguranca`, no emulador local da porta 8089. Os testes não alteram o banco online.

## Alterações futuras

`firebase.json` referencia `firestore.rules`, e `.firebaserc` identifica o projeto de demonstração. Para publicar uma alteração futura nas regras, após validá-la:

```sh
firebase deploy --only firestore:rules --project gadoapp-e2528
```

Esta entrega foca a segurança de acesso ao Firestore. App Check e uma assinatura Android própria para distribuição continuam sendo melhorias futuras. O Android permanece configurado como demonstração.