> Registro da etapa anterior. Para as correções posteriores de preço, cadastro e chat, consulte CORRECOES.md.

# Limpeza conservadora — 18/11/2026

Esta cópia foi preparada a partir do código fornecido em app_gado.rar. O original foi preservado.

## Alterações

- Retiradas da entrega pastas geradas e configurações locais: .dart_tool, build, node_modules, .idea, caches .gradle/.kotlin, arquivos .iml, .flutter-plugins-dependencies e local.properties.
- Removidas apenas linhas de comentário vazias `//` das telas. Os comentários explicativos foram preservados.
- Retirados os métodos vazios testExample dos alvos de testes iOS e macOS. Arquivos e referências Xcode foram preservados.
- README reorganizado como guia para iniciar, localizar telas e executar verificações.
- Registro anterior e resultado antigo dos testes movidos para docs, com indicação de que são históricos.
- .gitignore ampliado para dependências dos testes e arquivos locais Android.

## Escopo preservado

As expressões Dart, consultas, telas, imagens, dependências, regras Firestore, testes de segurança e configurações de plataformas foram preservados. Não houve publicação no Firebase.

## Pontos fora desta limpeza

Os problemas anteriormente encontrados em conversão de preço, recuperação de cadastro e prévia do chat exigem mudanças de comportamento. O acesso aos documentos de termos de uso também precisa de implementação. Eles continuam pendentes nesta cópia.

## Verificações desta cópia

- Comparados os tokens dos 13 arquivos Dart: todas as instruções são idênticas ao projeto recebido, desconsiderando comentários.
- Imagens e arquivos críticos (regras, configuração Firebase, dependências e suíte de segurança) comparados byte a byte com o original.
- Dependências resolvidas offline com sucesso.
- Compilação web debug concluída após a limpeza.
- Análise Flutter: nenhuma nova ocorrência; permanecem as mesmas 12 indicações de withOpacity depreciado.
- O APK Android e os 38 testes de regras haviam sido verificados na revisão imediatamente anterior. Não foram repetidos nesta limpeza, pois as instruções Dart, regras e cenários não mudaram.
- Não foi concluída uma verificação visual de todas as telas. As plataformas iOS/macOS não foram compiladas no Windows.
