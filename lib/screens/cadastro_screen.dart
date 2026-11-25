// Valida o formulário e cria ou retoma o cadastro autenticado, gravando os dois perfis juntos.

import '../services/concluir_cadastro.dart';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CadastroScreen extends StatefulWidget {
  const CadastroScreen({super.key});

  @override
  State<CadastroScreen> createState() => _CadastroScreenState();
}

class _CadastroScreenState extends State<CadastroScreen> {
  final TextEditingController nomeController = TextEditingController();
  final TextEditingController sobrenomeController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController telefoneController = TextEditingController();
  final TextEditingController senhaController = TextEditingController();
  final TextEditingController confirmarSenhaController =
      TextEditingController();

  bool ocultarSenha = true;
  bool ocultarConfirmarSenha = true;
  bool carregando = false;
  bool aceitouTermos = false;

  String tipoConta = 'vendedor';

  /// Autentica ou recupera a conta e conclui os perfis sem sobrescrever um cadastro já completo.
  Future<void> cadastrarUsuario() async {
    if (carregando) return;
    final nome = nomeController.text.trim();
    final sobrenome = sobrenomeController.text.trim();
    final email = emailController.text.trim();
    final telefone = telefoneController.text.trim();
    final senha = senhaController.text.trim();
    final confirmarSenha = confirmarSenhaController.text.trim();

    if (nome.isEmpty ||
        sobrenome.isEmpty ||
        email.isEmpty ||
        telefone.isEmpty ||
        senha.isEmpty ||
        confirmarSenha.isEmpty) {
      mostrarMensagem('Preencha todos os campos.');
      return;
    }

    if (senha.length < 6) {
      mostrarMensagem('A senha precisa ter pelo menos 6 caracteres.');
      return;
    }

    if (senha != confirmarSenha) {
      mostrarMensagem('As senhas não são iguais.');
      return;
    }

    if (!aceitouTermos) {
      mostrarMensagem(
        'Você precisa aceitar os Termos de Uso e a Política de Privacidade.',
      );
      return;
    }

    if (nome.length > 80 ||
        sobrenome.length > 120 ||
        '$nome $sobrenome'.length > 120 ||
        telefone.length > 40) {
      mostrarMensagem('Confira o tamanho do nome, sobrenome e telefone.');
      return;
    }

    setState(() {
      carregando = true;
    });

    try {
      final auth = FirebaseAuth.instance;
      final firestore = FirebaseFirestore.instance;
      await concluirCadastro(
        autenticar: () async {
          try {
            await auth.createUserWithEmailAndPassword(
              email: email,
              password: senha,
            );
          } on FirebaseAuthException catch (e) {
            if (e.code != 'email-already-in-use') rethrow;
            // Só recupera uma conta após comprovar sua senha.
            await auth.signInWithEmailAndPassword(
              email: email,
              password: senha,
            );
          }
        },
        perfilExiste: () async {
          final perfil = await firestore
              .collection('usuarios')
              .doc(auth.currentUser!.uid)
              .get(const GetOptions(source: Source.server))
              .timeout(const Duration(seconds: 20));
          return perfil.exists;
        },
        salvarPerfis: () async {
          final usuario = auth.currentUser!;
          final batch = firestore.batch();
          batch.set(firestore.collection('usuarios').doc(usuario.uid), {
            'nome': nome,
            'sobrenome': sobrenome,
            'nomeCompleto': '$nome $sobrenome',
            'email': usuario.email!,
            'telefone': telefone,
            'tipoConta': tipoConta,
            'criadoEm': FieldValue.serverTimestamp(),
          });
          batch.set(
            firestore.collection('usuarios_publicos').doc(usuario.uid),
            {'nomeCompleto': '$nome $sobrenome'},
          );
          // Um timeout não garante que o servidor cancelou a gravação.
          // A nova tentativa consulta o perfil antes de tentar gravar novamente.
          await batch.commit().timeout(const Duration(seconds: 20));
        },
        sair: auth.signOut,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Conta criada com sucesso!')),
      );

      Navigator.pop(context);
    } on PerfilJaCadastrado {
      if (!mounted) return;
      mostrarMensagem(
        'Este e-mail já está cadastrado. Entre pela tela de login.',
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      String mensagem;

      switch (e.code) {
        case 'email-already-in-use':
          mensagem = 'Este e-mail já está cadastrado.';
          break;

        case 'invalid-email':
          mensagem = 'O e-mail informado é inválido.';
          break;

        case 'weak-password':
          mensagem = 'A senha informada é muito fraca.';
          break;

        case 'invalid-credential':
        case 'wrong-password':
          mensagem = 'Confira o e-mail e a senha para retomar o cadastro.';
          break;

        case 'operation-not-allowed':
          mensagem =
              'O cadastro por e-mail e senha não está ativado no Firebase.';
          break;

        case 'network-request-failed':
          mensagem = 'Erro de conexão com a internet.';
          break;

        default:
          mensagem = 'Erro ao cadastrar: ${e.message}';
      }

      mostrarMensagem(mensagem);
    } catch (e) {
      if (!mounted) return;
      mostrarMensagem(
        'Não foi possível confirmar o perfil. Verifique a conexão e tente novamente com o mesmo e-mail e senha.',
      );
    } finally {
      if (mounted) {
        setState(() {
          carregando = false;
        });
      }
    }
  }

  /// Apresenta um aviso breve na própria tela usando o ScaffoldMessenger.
  void mostrarMensagem(String mensagem) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensagem)));
  }

  /// Reutiliza a apresentação de rótulo e entrada, recebendo controlador e opções de cada campo.
  Widget campoTexto({
    required String titulo,
    required String dica,
    required TextEditingController controller,
    IconData? icone,
    TextInputType teclado = TextInputType.text,
    bool senha = false,
    bool confirmarSenha = false,
  }) {
    bool ocultar = senha
        ? (confirmarSenha ? ocultarConfirmarSenha : ocultarSenha)
        : false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 7),
        TextField(
          controller: controller,
          keyboardType: teclado,
          obscureText: senha ? ocultar : false,
          decoration: InputDecoration(
            hintText: dica,
            prefixIcon: icone != null ? Icon(icone) : null,
            suffixIcon: senha
                ? IconButton(
                    onPressed: () {
                      setState(() {
                        if (confirmarSenha) {
                          ocultarConfirmarSenha = !ocultarConfirmarSenha;
                        } else {
                          ocultarSenha = !ocultarSenha;
                        }
                      });
                    },
                    icon: Icon(
                      ocultar
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  )
                : null,
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFDADADA)),
            ),
          ),
        ),
      ],
    );
  }

  @override
  /// Libera os controladores criados por esta tela para não manter recursos após seu fechamento.
  void dispose() {
    nomeController.dispose();
    sobrenomeController.dispose();
    emailController.dispose();
    telefoneController.dispose();
    senhaController.dispose();
    confirmarSenhaController.dispose();
    super.dispose();
  }

  @override
  /// Monta a interface a partir do estado atual; consultas assíncronas tratam seus próprios estados de carregamento e erro.
  Widget build(BuildContext context) {
    const verdePrincipal = Color(0xFF0B6B2C);
    const verdeClaro = Color(0xFFEAF5ED);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: verdePrincipal,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 30),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Criar conta',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 5),

                  const Text(
                    'Preencha os dados abaixo para se cadastrar',
                    style: TextStyle(color: Colors.black54),
                  ),

                  const SizedBox(height: 26),

                  const Row(
                    children: [
                      Icon(Icons.person_outline, color: verdePrincipal),
                      SizedBox(width: 8),
                      Text(
                        'Dados pessoais',
                        style: TextStyle(
                          color: verdePrincipal,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  LayoutBuilder(
                    builder: (context, constraints) {
                      if (constraints.maxWidth < 420) {
                        return Column(
                          children: [
                            campoTexto(
                              titulo: 'Nome',
                              dica: 'Digite seu nome',
                              controller: nomeController,
                              icone: Icons.person_outline,
                            ),
                            const SizedBox(height: 16),
                            campoTexto(
                              titulo: 'Sobrenome',
                              dica: 'Digite seu sobrenome',
                              controller: sobrenomeController,
                              icone: Icons.person_outline,
                            ),
                          ],
                        );
                      }

                      return Row(
                        children: [
                          Expanded(
                            child: campoTexto(
                              titulo: 'Nome',
                              dica: 'Digite seu nome',
                              controller: nomeController,
                              icone: Icons.person_outline,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: campoTexto(
                              titulo: 'Sobrenome',
                              dica: 'Digite seu sobrenome',
                              controller: sobrenomeController,
                              icone: Icons.person_outline,
                            ),
                          ),
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: 16),

                  campoTexto(
                    titulo: 'E-mail',
                    dica: 'Digite seu e-mail',
                    controller: emailController,
                    icone: Icons.email_outlined,
                    teclado: TextInputType.emailAddress,
                  ),

                  const SizedBox(height: 16),

                  campoTexto(
                    titulo: 'Telefone',
                    dica: '(00) 00000-0000',
                    controller: telefoneController,
                    icone: Icons.phone_outlined,
                    teclado: TextInputType.phone,
                  ),

                  const SizedBox(height: 16),

                  campoTexto(
                    titulo: 'Senha',
                    dica: 'Crie uma senha',
                    controller: senhaController,
                    icone: Icons.lock_outline,
                    senha: true,
                  ),

                  const SizedBox(height: 16),

                  campoTexto(
                    titulo: 'Confirmar senha',
                    dica: 'Confirme sua senha',
                    controller: confirmarSenhaController,
                    icone: Icons.lock_outline,
                    senha: true,
                    confirmarSenha: true,
                  ),

                  const SizedBox(height: 26),

                  const Text(
                    'Tipo de conta',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),

                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              tipoConta = 'vendedor';
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: tipoConta == 'vendedor'
                                  ? verdeClaro
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: tipoConta == 'vendedor'
                                    ? verdePrincipal
                                    : const Color(0xFFDADADA),
                              ),
                            ),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.person_outline,
                                  color: verdePrincipal,
                                  size: 32,
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Sou vendedor',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Quero anunciar\nmeus animais',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              tipoConta = 'comprador';
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: tipoConta == 'comprador'
                                  ? verdeClaro
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: tipoConta == 'comprador'
                                    ? verdePrincipal
                                    : const Color(0xFFDADADA),
                              ),
                            ),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.person_search_outlined,
                                  color: verdePrincipal,
                                  size: 32,
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Sou comprador',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Quero encontrar\nos melhores negócios',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Checkbox(
                        value: aceitouTermos,
                        activeColor: verdePrincipal,
                        onChanged: (valor) {
                          setState(() {
                            aceitouTermos = valor ?? false;
                          });
                        },
                      ),
                      const Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: Text(
                            'Eu aceito os Termos de Uso e a Política de Privacidade',
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 15),

                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: carregando ? null : cadastrarUsuario,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: verdePrincipal,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: carregando
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              'Cadastrar',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Já tem uma conta? '),
                      GestureDetector(
                        onTap: () {
                          Navigator.pop(context);
                        },
                        child: const Text(
                          'Entrar',
                          style: TextStyle(
                            color: verdePrincipal,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
