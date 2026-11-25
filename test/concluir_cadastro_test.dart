import 'package:flutter_test/flutter_test.dart';
import 'package:app_gado/services/concluir_cadastro.dart';

void main() {
  test('Cadastro bem-sucedido grava após verificar perfil', () async {
    final eventos = <String>[];
    await concluirCadastro(
      autenticar: () async {
        eventos.add('autenticar');
      },
      perfilExiste: () async {
        eventos.add('consultar');
        return false;
      },
      salvarPerfis: () async {
        eventos.add('salvar');
      },
      sair: () async {
        eventos.add('sair');
      },
    );
    expect(eventos, ['autenticar', 'consultar', 'salvar']);
  });
  test(
    'Falha ao salvar encerra sessão e permite concluir em nova tentativa',
    () async {
      var existe = false;
      var falhar = true;
      var saidas = 0;
      Future<void> tentar() => concluirCadastro(
        autenticar: () async {},
        perfilExiste: () async => existe,
        salvarPerfis: () async {
          if (falhar) throw StateError('sem rede');
          existe = true;
        },
        sair: () async {
          saidas++;
        },
      );
      await expectLater(tentar(), throwsStateError);
      expect(saidas, 1);
      expect(existe, isFalse);
      falhar = false;
      await tentar();
      expect(existe, isTrue);
    },
  );
  test('Não sobrescreve perfil existente após reautenticação', () async {
    var gravou = false;
    var saiu = false;
    await expectLater(
      concluirCadastro(
        autenticar: () async {},
        perfilExiste: () async => true,
        salvarPerfis: () async {
          gravou = true;
        },
        sair: () async {
          saiu = true;
        },
      ),
      throwsA(isA<PerfilJaCadastrado>()),
    );
    expect(gravou, isFalse);
    expect(saiu, isTrue);
  });
  test('Falha ao autenticar ou consultar não salva dados', () async {
    for (final etapa in ['auth', 'consulta']) {
      var gravou = false;
      await expectLater(
        concluirCadastro(
          autenticar: () async {
            if (etapa == 'auth') throw StateError('auth');
          },
          perfilExiste: () async {
            throw StateError('consulta');
          },
          salvarPerfis: () async {
            gravou = true;
          },
          sair: () async {},
        ),
        throwsStateError,
      );
      expect(gravou, isFalse);
    }
  });
}
