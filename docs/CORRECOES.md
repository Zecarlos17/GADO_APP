# Correções — 18/11/2026

## Preços

Cadastro e edição compartilham `lib/utils/preco.dart`: aceita 8500,50, 8500.50, 8.500,50 e R$ 8.500,50 como 8500,50. No formato brasileiro, 8.500 significa 8500. Rejeita separadores malformados, valores não finitos, zero, negativos e valores acima do limite do banco. Ajustadas também as verificações de idade e peso na edição para não enviar negativos ao servidor.

## Cadastro

Uma tentativa com e-mail já registrado só retoma o perfil após autenticar a senha da própria conta e verificar no servidor que não existe perfil privado. Um perfil existente não é sobrescrito. Os perfis privado e público continuam gravados juntos em um batch. Se houver falha, a sessão é encerrada e a pessoa recebe instrução para tentar novamente com o mesmo e-mail e senha. Não se apaga automaticamente a conta: em falhas de rede a gravação pode ter sido confirmada no servidor sem resposta ao cliente. O login consulta o perfil no servidor e orienta a concluir o cadastro se ele estiver ausente.

Authentication e Firestore não possuem transação conjunta. A solução é uma operação recuperável e autenticada, não uma promessa de atomicidade entre os dois serviços. A consulta e a gravação continuam dependendo da conexão com o servidor.

## Chat

O batch de envio inclui `ultimaMensagemId`. As regras exigem uma mensagem nova no mesmo batch, com texto, remetente e horário correspondentes à prévia. Mensagem sem atualização da prévia, prévia sem mensagem, textos divergentes e reutilização de mensagem antiga são bloqueados. Os documentos de conversas antigas continuam legíveis e são atualizados sem migração destrutiva no próximo envio.

As regras corrigidas foram publicadas no Firebase de demonstração gadoapp-e2528 em 18/11/2026 e relidas pela API para confirmar que são idênticas ao arquivo do pacote. As regras anteriores foram preservadas em backup. Os documentos do banco não foram alterados. Use esta versão atualizada do app: versões anteriores não enviam o identificador de mensagem exigido pelas novas regras.

## Verificação

- 19 testes Flutter: conversão de preços, falhas nas etapas do cadastro e nova tentativa, proteção contra sobrescrita de perfil.
- 43 testes Firestore: os 38 anteriores e cinco cenários de regressão do chat, executados no emulador com dados fictícios.
- Análise Flutter: permanecem somente as 12 indicações antigas de withOpacity depreciado.
- Compilações de debug para web e Android verificadas.

Os testes de coordenação do cadastro simulam as operações assíncronas; não substituem uma avaliação da interface com contas reais. Não foram concluídos testes visuais de todas as telas nem compilação iOS/macOS neste Windows.

Os documentos de 16/11 e os resultados anteriores em docs são históricos. Este documento substitui a indicação anterior de que preço, cadastro e chat ainda estavam pendentes. O fornecimento dos documentos de Termos de Uso e Política de Privacidade continua pendente, fora do escopo destes três defeitos.

Documentados 76 métodos das telas, além do ponto de entrada, utilitários, serviço e regras. Os tokens dos arquivos Dart foram comparados antes e depois desta documentação para garantir que os comentários não alteraram o código.
