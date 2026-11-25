// Valida os dados do animal e publica o anúncio associado à conta autenticada.

import '../utils/preco.dart';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CadastroAnuncioScreen extends StatefulWidget {
  const CadastroAnuncioScreen({super.key});

  @override
  State<CadastroAnuncioScreen> createState() => _CadastroAnuncioScreenState();
}

class _CadastroAnuncioScreenState extends State<CadastroAnuncioScreen> {
  final tituloController = TextEditingController();
  final racaController = TextEditingController();
  final idadeController = TextEditingController();
  final pesoController = TextEditingController();
  final precoController = TextEditingController();
  final localizacaoController = TextEditingController();
  final descricaoController = TextEditingController();

  // Categoria padrão
  String categoriaSelecionada = 'Bovino';

  // Sexo padrão
  String sexoSelecionado = 'Macho';

  bool carregando = false;

  static const verdePrincipal = Color(0xFF0B6B2C);

  // PUBLICAR ANÚNCIO

  /// Valida os campos, interpreta o preço e grava um anúncio com o UID do proprietário.
  Future<void> publicarAnuncio() async {
    final titulo = tituloController.text.trim();
    final raca = racaController.text.trim();
    final idadeTexto = idadeController.text.trim();
    final pesoTexto = pesoController.text.trim();
    final precoTexto = precoController.text.trim();
    final localizacao = localizacaoController.text.trim();
    final descricao = descricaoController.text.trim();

    // VALIDAÇÃO DOS CAMPOS

    if (titulo.isEmpty ||
        raca.isEmpty ||
        idadeTexto.isEmpty ||
        pesoTexto.isEmpty ||
        precoTexto.isEmpty ||
        localizacao.isEmpty) {
      mostrarMensagem('Preencha todos os campos obrigatórios.');
      return;
    }

    // CONVERTER IDADE

    final idade = int.tryParse(idadeTexto);

    if (idade == null || idade < 0) {
      mostrarMensagem('Digite uma idade válida.');
      return;
    }

    // CONVERTER PESO

    final peso = double.tryParse(pesoTexto.replaceAll(',', '.'));

    if (peso == null || !peso.isFinite || peso <= 0) {
      mostrarMensagem('Digite um peso válido.');
      return;
    }

    // CONVERTER PREÇO

    final preco = interpretarPreco(precoTexto);

    if (preco == null || preco <= 0) {
      mostrarMensagem('Digite um preço válido.');
      return;
    }

    // VERIFICAR USUÁRIO

    final usuario = FirebaseAuth.instance.currentUser;

    if (usuario == null) {
      mostrarMensagem('Você precisa estar logado para publicar.');
      return;
    }

    setState(() {
      carregando = true;
    });

    // SALVAR NO FIRESTORE

    try {
      await FirebaseFirestore.instance.collection('anuncios').add({
        'titulo': titulo,
        'categoria': categoriaSelecionada,
        'raca': raca,
        'sexo': sexoSelecionado,
        'idade': idade,
        'peso': peso,
        'preco': preco,
        'localizacao': localizacao,
        'descricao': descricao,
        'usuarioId': usuario.uid,
        'versaoSeguranca': 1,
        'ativo': true,
        'criadoEm': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Anúncio publicado com sucesso!')),
      );

      Navigator.pop(context);
    } on FirebaseException catch (e) {
      if (!mounted) return;

      mostrarMensagem('Erro no Firebase: ${e.message ?? e.code}');
    } catch (e) {
      if (!mounted) return;

      mostrarMensagem('Erro ao publicar anúncio: $e');
    } finally {
      if (mounted) {
        setState(() {
          carregando = false;
        });
      }
    }
  }

  // MOSTRAR MENSAGEM

  /// Apresenta um aviso breve na própria tela usando o ScaffoldMessenger.
  void mostrarMensagem(String mensagem) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensagem)));
  }

  // CAMPO DE TEXTO

  /// Reutiliza a apresentação de rótulo e entrada, recebendo controlador e opções de cada campo.
  Widget campoTexto({
    required String titulo,
    required String dica,
    required TextEditingController controller,
    TextInputType teclado = TextInputType.text,
    IconData? icone,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: const TextStyle(fontWeight: FontWeight.w600)),

        const SizedBox(height: 8),

        TextField(
          controller: controller,
          keyboardType: teclado,
          decoration: InputDecoration(
            hintText: dica,
            prefixIcon: icone != null ? Icon(icone) : null,
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFDADADA)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: verdePrincipal, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  // LIBERAR CONTROLLERS

  @override
  /// Libera os controladores criados por esta tela para não manter recursos após seu fechamento.
  void dispose() {
    tituloController.dispose();
    racaController.dispose();
    idadeController.dispose();
    pesoController.dispose();
    precoController.dispose();
    localizacaoController.dispose();
    descricaoController.dispose();

    super.dispose();
  }

  // TELA

  @override
  /// Monta a interface a partir do estado atual; consultas assíncronas tratam seus próprios estados de carregamento e erro.
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F7),

      // APP BAR
      appBar: AppBar(
        title: const Text(
          'Novo anúncio',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        surfaceTintColor: Colors.white,
        elevation: 0,
      ),

      // CONTEÚDO
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),

            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  // TÍTULO

                  const Text(
                    'Informações do animal',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 5),

                  const Text(
                    'Preencha os dados para criar seu anúncio.',
                    style: TextStyle(color: Colors.black54),
                  ),

                  const SizedBox(height: 25),

                  // TÍTULO DO ANÚNCIO
                  campoTexto(
                    titulo: 'Título do anúncio *',
                    dica: 'Ex: Nelore PO',
                    controller: tituloController,
                  ),

                  const SizedBox(height: 15),

                  // CATEGORIA
                  const Text(
                    'Categoria *',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),

                  const SizedBox(height: 8),

                  DropdownButtonFormField<String>(
                    initialValue: categoriaSelecionada,

                    items: const [
                      DropdownMenuItem(
                        value: 'Bovino',
                        child: Row(
                          children: [
                            Icon(Icons.agriculture_outlined, size: 20),
                            SizedBox(width: 10),
                            Text('Bovino'),
                          ],
                        ),
                      ),

                      DropdownMenuItem(
                        value: 'Bezerro',
                        child: Row(
                          children: [
                            Icon(Icons.pets_outlined, size: 20),
                            SizedBox(width: 10),
                            Text('Bezerro'),
                          ],
                        ),
                      ),
                    ],

                    onChanged: carregando
                        ? null
                        : (valor) {
                            if (valor != null) {
                              setState(() {
                                categoriaSelecionada = valor;
                              });
                            }
                          },

                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white,

                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),

                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFFDADADA)),
                      ),

                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: verdePrincipal,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 15),

                  // RAÇA
                  campoTexto(
                    titulo: 'Raça *',
                    dica: 'Ex: Nelore',
                    controller: racaController,
                  ),

                  const SizedBox(height: 15),

                  // SEXO
                  const Text(
                    'Sexo *',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),

                  const SizedBox(height: 8),

                  DropdownButtonFormField<String>(
                    initialValue: sexoSelecionado,

                    items: const [
                      DropdownMenuItem(value: 'Macho', child: Text('Macho')),

                      DropdownMenuItem(value: 'Fêmea', child: Text('Fêmea')),
                    ],

                    onChanged: carregando
                        ? null
                        : (valor) {
                            if (valor != null) {
                              setState(() {
                                sexoSelecionado = valor;
                              });
                            }
                          },

                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white,

                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),

                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFFDADADA)),
                      ),

                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: verdePrincipal,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 15),

                  // IDADE E PESO
                  Row(
                    children: [
                      Expanded(
                        child: campoTexto(
                          titulo: 'Idade *',
                          dica: 'Meses',
                          controller: idadeController,
                          teclado: TextInputType.number,
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: campoTexto(
                          titulo: 'Peso *',
                          dica: 'Kg',
                          controller: pesoController,
                          teclado: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 15),

                  // PREÇO
                  campoTexto(
                    titulo: 'Preço *',
                    dica: 'Ex: 8500,00',
                    controller: precoController,
                    teclado: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),

                  const SizedBox(height: 15),

                  // LOCALIZAÇÃO
                  campoTexto(
                    titulo: 'Localização *',
                    dica: 'Ex: Bauru - SP',
                    controller: localizacaoController,
                    icone: Icons.location_on_outlined,
                  ),

                  const SizedBox(height: 15),

                  // DESCRIÇÃO
                  const Text(
                    'Descrição',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),

                  const SizedBox(height: 8),

                  TextField(
                    controller: descricaoController,
                    maxLines: 5,

                    decoration: InputDecoration(
                      hintText:
                          'Descreva as principais características do animal...',

                      filled: true,
                      fillColor: Colors.white,

                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),

                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFFDADADA)),
                      ),

                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: verdePrincipal,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 28),

                  // PUBLICAR
                  SizedBox(
                    width: double.infinity,
                    height: 54,

                    child: ElevatedButton(
                      onPressed: carregando ? null : publicarAnuncio,

                      style: ElevatedButton.styleFrom(
                        backgroundColor: verdePrincipal,
                        foregroundColor: Colors.white,
                        elevation: 0,

                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),

                      child: carregando
                          ? const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                ),

                                SizedBox(width: 12),

                                Text('Publicando...'),
                              ],
                            )
                          : const Text(
                              'PUBLICAR ANÚNCIO',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 15),

                  const Center(
                    child: Text(
                      '* Campos obrigatórios',
                      style: TextStyle(color: Colors.black45, fontSize: 12),
                    ),
                  ),

                  const SizedBox(height: 25),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
