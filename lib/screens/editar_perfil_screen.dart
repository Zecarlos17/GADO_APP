// Atualiza o perfil privado e o nome público de forma conjunta no Firestore.

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EditarPerfilScreen extends StatefulWidget {
  final String nome;
  final String telefone;
  final String localizacao;

  const EditarPerfilScreen({
    super.key,
    required this.nome,
    required this.telefone,
    required this.localizacao,
  });

  @override
  State<EditarPerfilScreen> createState() => _EditarPerfilScreenState();
}

class _EditarPerfilScreenState extends State<EditarPerfilScreen> {
  static const verdePrincipal = Color(0xFF0B6B2C);

  late TextEditingController nomeController;
  late TextEditingController telefoneController;
  late TextEditingController localizacaoController;

  bool salvando = false;

  @override
  /// Prepara os valores iniciais da tela uma única vez, antes da primeira renderização.
  void initState() {
    super.initState();

    nomeController = TextEditingController(text: widget.nome);
    telefoneController = TextEditingController(text: widget.telefone);
    localizacaoController = TextEditingController(text: widget.localizacao);
  }

  // SALVAR ALTERAÇÕES

  /// Grava os dados privados e o nome público no mesmo batch para manter as duas versões coerentes.
  Future<void> salvarPerfil() async {
    final nome = nomeController.text.trim();
    final telefone = telefoneController.text.trim();
    final localizacao = localizacaoController.text.trim();

    if (nome.isEmpty) {
      mostrarMensagem('Digite seu nome.');
      return;
    }

    final usuario = FirebaseAuth.instance.currentUser;

    if (usuario == null) {
      mostrarMensagem('Usuário não autenticado.');
      return;
    }

    setState(() {
      salvando = true;
    });

    try {
      final batch = FirebaseFirestore.instance.batch();

      batch.set(
        FirebaseFirestore.instance.collection('usuarios').doc(usuario.uid),
        {
          'nomeCompleto': nome,
          'telefone': telefone,
          'localizacao': localizacao,
        },
        SetOptions(merge: true),
      );

      batch.set(
        FirebaseFirestore.instance
            .collection('usuarios_publicos')
            .doc(usuario.uid),
        {'nomeCompleto': nome},
        SetOptions(merge: true),
      );

      await batch.commit();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perfil atualizado com sucesso!')),
      );

      Navigator.pop(context);
    } on FirebaseException catch (e) {
      mostrarMensagem('Erro ao atualizar perfil: ${e.message ?? e.code}');
    } catch (e) {
      mostrarMensagem('Erro ao atualizar perfil.');
    } finally {
      if (mounted) {
        setState(() {
          salvando = false;
        });
      }
    }
  }

  // MENSAGEM

  /// Apresenta um aviso breve na própria tela usando o ScaffoldMessenger.
  void mostrarMensagem(String mensagem) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensagem)));
  }

  // CAMPO

  /// Constrói um campo de formulário reutilizável com as opções recebidas.
  Widget campo({
    required String titulo,
    required TextEditingController controller,
    required IconData icone,
    TextInputType teclado = TextInputType.text,
    String? dica,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: const TextStyle(fontWeight: FontWeight.w600)),

        const SizedBox(height: 8),

        TextField(
          controller: controller,
          keyboardType: teclado,
          enabled: !salvando,
          decoration: InputDecoration(
            hintText: dica,
            prefixIcon: Icon(icone),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFDADADA)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: verdePrincipal, width: 1.5),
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
    telefoneController.dispose();
    localizacaoController.dispose();

    super.dispose();
  }

  @override
  /// Monta a interface a partir do estado atual; consultas assíncronas tratam seus próprios estados de carregamento e erro.
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7F4),

      appBar: AppBar(
        title: const Text(
          'Editar perfil',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        surfaceTintColor: Colors.white,
        elevation: 0,
      ),

      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),

            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Dados pessoais',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 5),

                  const Text(
                    'Atualize as informações do seu perfil.',
                    style: TextStyle(color: Colors.black54),
                  ),

                  const SizedBox(height: 25),

                  campo(
                    titulo: 'Nome',
                    controller: nomeController,
                    icone: Icons.person_outline,
                    dica: 'Seu nome',
                  ),

                  const SizedBox(height: 18),

                  campo(
                    titulo: 'Telefone',
                    controller: telefoneController,
                    icone: Icons.phone_outlined,
                    teclado: TextInputType.phone,
                    dica: '(00) 00000-0000',
                  ),

                  const SizedBox(height: 18),

                  campo(
                    titulo: 'Localização',
                    controller: localizacaoController,
                    icone: Icons.location_on_outlined,
                    dica: 'Ex: Bauru - SP',
                  ),

                  const SizedBox(height: 30),

                  SizedBox(
                    width: double.infinity,
                    height: 52,

                    child: ElevatedButton.icon(
                      onPressed: salvando ? null : salvarPerfil,

                      icon: salvando
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_outlined),

                      label: Text(
                        salvando ? 'SALVANDO...' : 'SALVAR ALTERAÇÕES',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),

                      style: ElevatedButton.styleFrom(
                        backgroundColor: verdePrincipal,
                        foregroundColor: Colors.white,
                        elevation: 0,

                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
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
