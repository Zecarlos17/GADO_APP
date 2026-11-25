// Carrega os dados atuais e salva as alterações do anúncio; as regras conferem a propriedade.

import '../utils/preco.dart';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EditarAnuncioScreen extends StatefulWidget {
  final String anuncioId;
  final Map<String, dynamic> anuncio;

  const EditarAnuncioScreen({
    super.key,
    required this.anuncioId,
    required this.anuncio,
  });

  @override
  State<EditarAnuncioScreen> createState() => _EditarAnuncioScreenState();
}

class _EditarAnuncioScreenState extends State<EditarAnuncioScreen> {
  static const verdePrincipal = Color(0xFF0B6B2C);

  late final TextEditingController tituloController;
  late final TextEditingController racaController;
  late final TextEditingController idadeController;
  late final TextEditingController pesoController;
  late final TextEditingController precoController;
  late final TextEditingController localizacaoController;
  late final TextEditingController descricaoController;

  String sexoSelecionado = 'Macho';

  bool salvando = false;

  @override
  /// Prepara os valores iniciais da tela uma única vez, antes da primeira renderização.
  void initState() {
    super.initState();

    final dados = widget.anuncio;

    tituloController = TextEditingController(
      text: dados['titulo']?.toString() ?? '',
    );

    racaController = TextEditingController(
      text: dados['raca']?.toString() ?? '',
    );

    idadeController = TextEditingController(
      text: dados['idade']?.toString() ?? '',
    );

    pesoController = TextEditingController(
      text: formatarNumeroCampo(dados['peso']),
    );

    precoController = TextEditingController(
      text: formatarNumeroCampo(dados['preco']),
    );

    localizacaoController = TextEditingController(
      text: dados['localizacao']?.toString() ?? '',
    );

    descricaoController = TextEditingController(
      text: dados['descricao']?.toString() ?? '',
    );

    final sexo = dados['sexo']?.toString();

    if (sexo == 'Fêmea') {
      sexoSelecionado = 'Fêmea';
    } else {
      sexoSelecionado = 'Macho';
    }
  }

  // FORMATAR NÚMERO PARA O CAMPO

  /// Converte o número salvo em texto editável no formulário.
  String formatarNumeroCampo(dynamic numero) {
    if (numero == null) {
      return '';
    }

    if (numero is int) {
      return numero.toString();
    }

    if (numero is double) {
      if (numero == numero.roundToDouble()) {
        return numero.toInt().toString();
      }

      return numero.toString().replaceAll('.', ',');
    }

    return numero.toString();
  }

  // MENSAGEM

  /// Apresenta um aviso breve na própria tela usando o ScaffoldMessenger.
  void mostrarMensagem(String mensagem) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensagem)));
  }

  // SALVAR ALTERAÇÕES

  /// Valida os campos editados e solicita a atualização do anúncio ao Firestore.
  Future<void> salvarAlteracoes() async {
    final titulo = tituloController.text.trim();
    final raca = racaController.text.trim();
    final idadeTexto = idadeController.text.trim();
    final pesoTexto = pesoController.text.trim();
    final precoTexto = precoController.text.trim();
    final localizacao = localizacaoController.text.trim();
    final descricao = descricaoController.text.trim();

    if (titulo.isEmpty ||
        raca.isEmpty ||
        idadeTexto.isEmpty ||
        pesoTexto.isEmpty ||
        precoTexto.isEmpty ||
        localizacao.isEmpty) {
      mostrarMensagem('Preencha todos os campos obrigatórios.');

      return;
    }

    final idade = int.tryParse(idadeTexto);

    final peso = double.tryParse(pesoTexto.replaceAll(',', '.'));

    final preco = interpretarPreco(precoTexto);

    if (idade == null || idade < 0) {
      mostrarMensagem('Digite uma idade válida.');

      return;
    }

    if (peso == null || !peso.isFinite || peso <= 0) {
      mostrarMensagem('Digite um peso válido.');

      return;
    }

    if (preco == null) {
      mostrarMensagem('Digite um preço válido.');

      return;
    }

    setState(() {
      salvando = true;
    });

    try {
      await FirebaseFirestore.instance
          .collection('anuncios')
          .doc(widget.anuncioId)
          .update({
            'titulo': titulo,
            'raca': raca,
            'sexo': sexoSelecionado,
            'idade': idade,
            'peso': peso,
            'preco': preco,
            'localizacao': localizacao,
            'descricao': descricao,
            'usuarioEmail': FieldValue.delete(),
            'versaoSeguranca': 1,
            'atualizadoEm': FieldValue.serverTimestamp(),
          });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Anúncio atualizado com sucesso!')),
      );

      Navigator.pop(context);
    } on FirebaseException catch (e) {
      if (!mounted) return;

      mostrarMensagem('Erro no Firebase: ${e.message ?? e.code}');
    } catch (e) {
      if (!mounted) return;

      mostrarMensagem('Erro ao atualizar anúncio: $e');
    } finally {
      if (mounted) {
        setState(() {
          salvando = false;
        });
      }
    }
  }

  // CAMPO PADRÃO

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
          ),
        ),
      ],
    );
  }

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

      appBar: AppBar(
        title: const Text(
          'Editar anúncio',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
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
                    'Editar informações',
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 5),

                  const Text(
                    'Altere os dados do seu anúncio.',
                    style: TextStyle(color: Colors.black54),
                  ),

                  const SizedBox(height: 25),

                  campoTexto(
                    titulo: 'Título do anúncio *',
                    dica: 'Ex: Nelore PO',
                    controller: tituloController,
                  ),

                  const SizedBox(height: 15),

                  campoTexto(
                    titulo: 'Raça *',
                    dica: 'Ex: Nelore',
                    controller: racaController,
                  ),

                  const SizedBox(height: 15),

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
                    onChanged: salvando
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
                    ),
                  ),

                  const SizedBox(height: 15),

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

                  campoTexto(
                    titulo: 'Preço *',
                    dica: 'Ex: 8500,00',
                    controller: precoController,
                    teclado: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),

                  const SizedBox(height: 15),

                  campoTexto(
                    titulo: 'Localização *',
                    dica: 'Ex: Bauru - SP',
                    controller: localizacaoController,
                    icone: Icons.location_on_outlined,
                  ),

                  const SizedBox(height: 15),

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
                    ),
                  ),

                  const SizedBox(height: 28),

                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: salvando ? null : salvarAlteracoes,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: verdePrincipal,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: salvando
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
                                Text('Salvando...'),
                              ],
                            )
                          : const Text(
                              'SALVAR ALTERAÇÕES',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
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
