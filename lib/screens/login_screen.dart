// Autentica a conta e verifica no servidor se o perfil foi concluído antes de abrir o início.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'home_screen.dart';
import 'cadastro_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const verdePrincipal = Color(0xFF0B6B2C);
  static const verdeEscuro = Color(0xFF174D2A);

  final emailController = TextEditingController();
  final senhaController = TextEditingController();

  bool senhaVisivel = false;
  bool carregando = false;

  // LOGIN

  /// Valida as credenciais e consulta o perfil antes de encaminhar a conta ao restante do aplicativo.
  Future<void> fazerLogin() async {
    if (carregando) return;
    final email = emailController.text.trim();
    final senha = senhaController.text.trim();

    if (email.isEmpty || senha.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Preencha o e-mail e a senha.')),
      );

      return;
    }

    setState(() {
      carregando = true;
    });

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: senha,
      );

      final usuario = FirebaseAuth.instance.currentUser!;
      final perfil = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(usuario.uid)
          .get(const GetOptions(source: Source.server));
      if (!perfil.exists) {
        await FirebaseAuth.instance.signOut();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Cadastro incompleto. Abra Criar conta e use o mesmo e-mail e senha para concluir.',
            ),
          ),
        );
        return;
      }
      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const HomeScreen()),
      );
    } on FirebaseAuthException catch (e) {
      String mensagem;

      switch (e.code) {
        case 'invalid-email':
          mensagem = 'E-mail inválido.';
          break;

        case 'user-not-found':
          mensagem = 'Usuário não encontrado.';
          break;

        case 'wrong-password':
        case 'invalid-credential':
          mensagem = 'E-mail ou senha incorretos.';
          break;

        case 'too-many-requests':
          mensagem = 'Muitas tentativas. Tente novamente mais tarde.';
          break;

        case 'network-request-failed':
          mensagem = 'Erro de conexão com a internet.';
          break;

        default:
          mensagem = 'Erro ao fazer login.';
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(mensagem)));
    } catch (_) {
      try {
        await FirebaseAuth.instance.signOut();
      } catch (_) {}
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Não foi possível consultar seu perfil. Verifique a conexão e tente novamente.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          carregando = false;
        });
      }
    }
  }

  // ESQUECI MINHA SENHA

  /// Exibe o aviso atual: a recuperação por e-mail ainda não está implementada nesta versão.
  void esqueciMinhaSenha() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('A recuperação de senha será implementada em breve.'),
      ),
    );
  }

  // ABRIR CADASTRO

  /// Abre o formulário de criação ou conclusão de uma conta.
  void abrirCadastro() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const CadastroScreen()),
    );
  }

  // LIBERAR CONTROLLERS

  @override
  /// Libera os controladores criados por esta tela para não manter recursos após seu fechamento.
  void dispose() {
    emailController.dispose();
    senhaController.dispose();

    super.dispose();
  }

  // TELA

  @override
  /// Monta a interface a partir do estado atual; consultas assíncronas tratam seus próprios estados de carregamento e erro.
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F7),

      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),

              child: Column(
                children: [
                  // FOTO SUPERIOR

                  SizedBox(
                    height: 360,
                    width: double.infinity,

                    child: ClipRRect(
                      borderRadius: const BorderRadius.only(
                        bottomLeft: Radius.circular(28),
                        bottomRight: Radius.circular(28),
                      ),

                      child: Stack(
                        fit: StackFit.expand,

                        children: [
                          // IMAGEM GRANDE

                          Image.asset(
                            'assets/images/login_gado.jpg',
                            fit: BoxFit.cover,

                            errorBuilder: (context, error, stackTrace) {
                              return Container(color: verdeEscuro);
                            },
                          ),

                          // SOMBREAMENTO DA FOTO
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,

                                colors: [
                                  Colors.black.withOpacity(0.10),

                                  Colors.black.withOpacity(0.18),

                                  Colors.black.withOpacity(0.60),
                                ],
                              ),
                            ),
                          ),

                          // CONTEÚDO SOBRE A FOTO
                          Padding(
                            padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),

                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,

                              children: [
                                // NOME DO APP

                                const Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,

                                  children: [
                                    Text(
                                      'Gado',

                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 30,
                                        height: 1,
                                        fontWeight: FontWeight.bold,

                                        shadows: [
                                          Shadow(
                                            blurRadius: 5,
                                            color: Colors.black54,
                                            offset: Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                    ),

                                    SizedBox(height: 5),

                                    Text(
                                      'Compra e Venda',

                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,

                                        shadows: [
                                          Shadow(
                                            blurRadius: 4,
                                            color: Colors.black54,
                                            offset: Offset(0, 1),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),

                                // Ocupa todo o espaço até a parte inferior
                                const Spacer(),

                                // TEXTO INFERIOR
                                const Text(
                                  'Faça login para continuar',

                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,

                                    shadows: [
                                      Shadow(
                                        blurRadius: 4,
                                        color: Colors.black54,
                                        offset: Offset(0, 1),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // FORMULÁRIO
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 26, 22, 30),

                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,

                      children: [
                        // EMAIL

                        const Text(
                          'E-mail',

                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),

                        const SizedBox(height: 8),

                        TextField(
                          controller: emailController,

                          keyboardType: TextInputType.emailAddress,

                          textInputAction: TextInputAction.next,

                          decoration: InputDecoration(
                            hintText: 'Digite seu e-mail',

                            prefixIcon: const Icon(Icons.mail_outline),

                            filled: true,
                            fillColor: Colors.white,

                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),

                              borderSide: const BorderSide(
                                color: Color(0xFFDADADA),
                              ),
                            ),

                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),

                              borderSide: const BorderSide(
                                color: Color(0xFFDADADA),
                              ),
                            ),

                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),

                              borderSide: const BorderSide(
                                color: verdePrincipal,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 18),

                        // SENHA
                        const Text(
                          'Senha',

                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),

                        const SizedBox(height: 8),

                        TextField(
                          controller: senhaController,

                          obscureText: !senhaVisivel,

                          textInputAction: TextInputAction.done,

                          onSubmitted: (_) {
                            if (!carregando) {
                              fazerLogin();
                            }
                          },

                          decoration: InputDecoration(
                            hintText: 'Digite sua senha',

                            prefixIcon: const Icon(Icons.lock_outline),

                            suffixIcon: IconButton(
                              onPressed: () {
                                setState(() {
                                  senhaVisivel = !senhaVisivel;
                                });
                              },

                              icon: Icon(
                                senhaVisivel
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                              ),
                            ),

                            filled: true,
                            fillColor: Colors.white,

                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),

                              borderSide: const BorderSide(
                                color: Color(0xFFDADADA),
                              ),
                            ),

                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),

                              borderSide: const BorderSide(
                                color: Color(0xFFDADADA),
                              ),
                            ),

                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),

                              borderSide: const BorderSide(
                                color: verdePrincipal,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),

                        // ESQUECI A SENHA
                        Align(
                          alignment: Alignment.centerRight,

                          child: TextButton(
                            onPressed: esqueciMinhaSenha,

                            child: const Text(
                              'Esqueci minha senha',

                              style: TextStyle(color: verdePrincipal),
                            ),
                          ),
                        ),

                        const SizedBox(height: 8),

                        // BOTÃO ENTRAR
                        SizedBox(
                          width: double.infinity,
                          height: 52,

                          child: ElevatedButton(
                            onPressed: carregando ? null : fazerLogin,

                            style: ElevatedButton.styleFrom(
                              backgroundColor: verdePrincipal,

                              foregroundColor: Colors.white,

                              elevation: 0,

                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),

                            child: carregando
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,

                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text(
                                    'ENTRAR',

                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // DIVISOR
                        const Row(
                          children: [
                            Expanded(child: Divider()),

                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 12),

                              child: Text(
                                'ou',

                                style: TextStyle(color: Colors.black45),
                              ),
                            ),

                            Expanded(child: Divider()),
                          ],
                        ),

                        const SizedBox(height: 22),

                        // GOOGLE
                        SizedBox(
                          width: double.infinity,
                          height: 50,

                          child: OutlinedButton.icon(
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Login com Google será implementado em breve.',
                                  ),
                                ),
                              );
                            },

                            icon: const Icon(Icons.g_mobiledata, size: 30),

                            label: const Text('Continuar com Google'),

                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.black87,

                              side: const BorderSide(color: Color(0xFFDADADA)),

                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // CADASTRO
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,

                          children: [
                            const Text('Não possui uma conta?'),

                            TextButton(
                              onPressed: abrirCadastro,

                              child: const Text(
                                'Cadastre-se',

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
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
