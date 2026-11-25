/// Coordena um cadastro recuperável entre Authentication e Firestore.
/// Em falhas de gravação, a conta é preservada para nova tentativa autenticada.
Future<void> concluirCadastro({
  required Future<void> Function() autenticar,
  required Future<bool> Function() perfilExiste,
  required Future<void> Function() salvarPerfis,
  required Future<void> Function() sair,
}) async {
  try {
    // A consulta e a gravação só começam depois de comprovar a identidade.
    await autenticar();
    // O perfil existente pertence a uma conta concluída e não deve ser sobrescrito.
    if (await perfilExiste()) {
      throw const PerfilJaCadastrado();
    }
    // O adaptador Firebase grava os dois documentos no mesmo batch.
    await salvarPerfis();
  } catch (_) {
    // Uma falha ao sair não deve esconder o erro original da operação.
    try {
      await sair();
    } catch (_) {}
    rethrow;
  }
}

class PerfilJaCadastrado implements Exception {
  const PerfilJaCadastrado();
}
