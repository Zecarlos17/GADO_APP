// Mostra o anúncio e oferece edição/exclusão ao dono ou abertura da conversa ao interessado.

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'editar_anuncio_screen.dart';
import 'chat_screen.dart';

class DetalhesAnuncioScreen extends StatefulWidget {
  final String anuncioId;
  final Map<String, dynamic> anuncio;

  const DetalhesAnuncioScreen({
    super.key,
    required this.anuncioId,
    required this.anuncio,
  });

  @override
  State<DetalhesAnuncioScreen> createState() => _DetalhesAnuncioScreenState();
}

class _DetalhesAnuncioScreenState extends State<DetalhesAnuncioScreen> {
  static const verdePrincipal = Color(0xFF0B6B2C);

  bool excluindo = false;

  // FORMATAR PREÇO

  /// Transforma o valor armazenado em texto monetário para exibição; não altera o preço no banco.
  String formatarPreco(dynamic valor) {
    if (valor == null) {
      return 'R\$ 0,00';
    }

    final numero = valor is num
        ? valor.toDouble()
        : double.tryParse(valor.toString()) ?? 0;

    final partes = numero.toStringAsFixed(2).split('.');
    final inteiro = partes[0];

    final buffer = StringBuffer();

    for (int i = 0; i < inteiro.length; i++) {
      if (i > 0 && (inteiro.length - i) % 3 == 0) {
        buffer.write('.');
      }

      buffer.write(inteiro[i]);
    }

    return 'R\$ ${buffer.toString()},${partes[1]}';
  }

  // FORMATAR PESO

  /// Prepara o peso para exibição, evitando casas decimais desnecessárias.
  String formatarPeso(dynamic peso) {
    if (peso == null) {
      return 'Não informado';
    }

    if (peso is int) {
      return '${peso.toString()} kg';
    }

    if (peso is double) {
      if (peso == peso.roundToDouble()) {
        return '${peso.toInt()} kg';
      }

      return '${peso.toStringAsFixed(1).replaceAll('.', ',')} kg';
    }

    return '${peso.toString()} kg';
  }

  // FORMATAR DATA

  /// Converte o horário recebido do Firestore em um texto legível para a lista.
  String formatarData(dynamic valor) {
    if (valor is! Timestamp) {
      return 'Data não disponível';
    }

    final data = valor.toDate();

    final dia = data.day.toString().padLeft(2, '0');
    final mes = data.month.toString().padLeft(2, '0');

    return '$dia/$mes/${data.year}';
  }

  // ABRIR CHAT

  /// Identifica comprador e vendedor e reutiliza ou cria a conversa vinculada ao anúncio.
  Future<void> abrirChat(Map<String, dynamic> anuncio) async {
    final usuario = FirebaseAuth.instance.currentUser;

    if (usuario == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Você precisa estar logado para iniciar uma conversa.'),
        ),
      );

      return;
    }

    final vendedorId = anuncio['usuarioId']?.toString() ?? '';

    final titulo = anuncio['titulo']?.toString() ?? 'Anúncio';

    if (vendedorId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível identificar o vendedor.'),
        ),
      );

      return;
    }

    if (vendedorId == usuario.uid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Este anúncio pertence a você.')),
      );

      return;
    }

    try {
      // BUSCAR DADOS DO VENDEDOR

      final vendedorDoc = await FirebaseFirestore.instance
          .collection('usuarios_publicos')
          .doc(vendedorId)
          .get();

      final vendedorDados = vendedorDoc.data();

      final vendedorNome =
          vendedorDados?['nomeCompleto']?.toString() ??
          vendedorDados?['nome']?.toString() ??
          'Vendedor';

      // ID ÚNICO DA CONVERSA

      final conversaId = '${widget.anuncioId}_${usuario.uid}_$vendedorId';

      final conversaRef = FirebaseFirestore.instance
          .collection('conversas')
          .doc(conversaId);

      final conversaDoc = await conversaRef.get();

      // CRIAR CONVERSA SE NÃO EXISTIR

      if (!conversaDoc.exists) {
        await conversaRef.set({
          'participantes': [usuario.uid, vendedorId],
          'compradorId': usuario.uid,
          'vendedorId': vendedorId,
          'anuncioId': widget.anuncioId,
          'anuncioTitulo': titulo,
          'ultimaMensagem': '',
          'ultimaMensagemEm': null,
          'criadoEm': FieldValue.serverTimestamp(),
          'atualizadoEm': FieldValue.serverTimestamp(),
        });
      }

      if (!mounted) return;

      // ABRIR TELA DE CHAT

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChatScreen(
            conversaId: conversaId,
            outroUsuarioId: vendedorId,
            outroUsuarioNome: vendedorNome,
            anuncioId: widget.anuncioId,
            anuncioTitulo: titulo,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao iniciar conversa: $e')));
    }
  }

  // CONFIRMAR EXCLUSÃO

  /// Pede confirmação antes de executar a exclusão definitiva do anúncio.
  Future<void> confirmarExclusao() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Excluir anúncio'),
          content: const Text(
            'Tem certeza que deseja excluir este anúncio? '
            'Esta ação não poderá ser desfeita.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context, true);
              },
              child: const Text(
                'Excluir',
                style: TextStyle(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmar != true) {
      return;
    }

    await excluirAnuncio();
  }

  // EXCLUIR ANÚNCIO

  /// Solicita a exclusão ao Firestore e trata o retorno; a autorização é verificada no servidor.
  Future<void> excluirAnuncio() async {
    setState(() {
      excluindo = true;
    });

    try {
      final usuario = FirebaseAuth.instance.currentUser;

      if (usuario == null) {
        throw Exception('Usuário não autenticado.');
      }

      final documento = await FirebaseFirestore.instance
          .collection('anuncios')
          .doc(widget.anuncioId)
          .get();

      if (!documento.exists) {
        throw Exception('Anúncio não encontrado.');
      }

      final dados = documento.data();

      if (dados == null || dados['usuarioId'] != usuario.uid) {
        throw Exception('Você não possui permissão para excluir este anúncio.');
      }

      await FirebaseFirestore.instance
          .collection('anuncios')
          .doc(widget.anuncioId)
          .delete();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Anúncio excluído com sucesso!')),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Erro ao excluir anúncio: $e')));
    } finally {
      if (mounted) {
        setState(() {
          excluindo = false;
        });
      }
    }
  }

  // ITEM DE INFORMAÇÃO

  /// Padroniza a apresentação de uma característica do animal.
  Widget itemInformacao({
    required IconData icone,
    required String titulo,
    required String valor,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7F7),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icone, color: verdePrincipal, size: 26),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),

                const SizedBox(height: 3),

                Text(
                  valor,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // CONTEÚDO DA TELA

  /// Organiza as informações do anúncio e as ações disponíveis para a conta atual.
  Widget construirConteudo(Map<String, dynamic> anuncio) {
    final usuario = FirebaseAuth.instance.currentUser;

    final usuarioId = anuncio['usuarioId']?.toString();

    final ehDono = usuario != null && usuario.uid == usuarioId;

    final titulo = anuncio['titulo']?.toString() ?? 'Sem título';

    final raca = anuncio['raca']?.toString() ?? 'Não informado';

    final sexo = anuncio['sexo']?.toString() ?? 'Não informado';

    final localizacao = anuncio['localizacao']?.toString() ?? 'Não informado';

    final descricao = anuncio['descricao']?.toString() ?? '';

    final idade = anuncio['idade'];
    final peso = anuncio['peso'];
    final preco = anuncio['preco'];
    final criadoEm = anuncio['criadoEm'];

    return SingleChildScrollView(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ÁREA VISUAL

              Container(
                width: double.infinity,
                height: 260,
                color: const Color(0xFFE4EFE7),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.agriculture, size: 85, color: verdePrincipal),
                    SizedBox(height: 10),
                    Text(
                      'App Gado',
                      style: TextStyle(
                        color: verdePrincipal,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // TÍTULO

                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            titulo,
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),

                        if (ehDono)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE5F2E8),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'Seu anúncio',
                              style: TextStyle(
                                color: verdePrincipal,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 19,
                          color: Colors.black54,
                        ),

                        const SizedBox(width: 4),

                        Expanded(
                          child: Text(
                            localizacao,
                            style: const TextStyle(
                              color: Colors.black54,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    Text(
                      formatarPreco(preco),
                      style: const TextStyle(
                        color: verdePrincipal,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 25),

                    // CARACTERÍSTICAS
                    const Text(
                      'Características',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 15),

                    Row(
                      children: [
                        Expanded(
                          child: itemInformacao(
                            icone: Icons.pets,
                            titulo: 'Raça',
                            valor: raca,
                          ),
                        ),

                        const SizedBox(width: 10),

                        Expanded(
                          child: itemInformacao(
                            icone: sexo == 'Fêmea' ? Icons.female : Icons.male,
                            titulo: 'Sexo',
                            valor: sexo,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 10),

                    Row(
                      children: [
                        Expanded(
                          child: itemInformacao(
                            icone: Icons.calendar_month_outlined,
                            titulo: 'Idade',
                            valor: '${idade ?? '-'} meses',
                          ),
                        ),

                        const SizedBox(width: 10),

                        Expanded(
                          child: itemInformacao(
                            icone: Icons.monitor_weight_outlined,
                            titulo: 'Peso',
                            valor: formatarPeso(peso),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 28),

                    // DESCRIÇÃO
                    const Text(
                      'Descrição',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Text(
                      descricao.isEmpty
                          ? 'O vendedor não adicionou uma descrição.'
                          : descricao,
                      style: const TextStyle(
                        fontSize: 15,
                        height: 1.5,
                        color: Colors.black87,
                      ),
                    ),

                    const SizedBox(height: 28),

                    // VENDEDOR
                    const Text(
                      'Vendedor',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 12),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE0E0E0)),
                      ),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            radius: 25,
                            backgroundColor: Color(0xFFE4EFE7),
                            child: Icon(Icons.person, color: verdePrincipal),
                          ),

                          const SizedBox(width: 13),

                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  ehDono ? 'Você' : 'Converse com o vendedor',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),

                                const SizedBox(height: 4),

                                Text(
                                  ehDono ? 'Este é o seu anúncio.' : 'Use o chat do app para entrar em contato.',
                                  style: const TextStyle(color: Colors.black54),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 22),

                    // DATA DA PUBLICAÇÃO
                    Row(
                      children: [
                        const Icon(
                          Icons.schedule,
                          size: 17,
                          color: Colors.black45,
                        ),

                        const SizedBox(width: 6),

                        Text(
                          'Publicado em ${formatarData(criadoEm)}',
                          style: const TextStyle(
                            color: Colors.black45,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 25),

                    // BOTÕES DO DONO
                    if (ehDono) ...[
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => EditarAnuncioScreen(
                                  anuncioId: widget.anuncioId,
                                  anuncio: anuncio,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text(
                            'EDITAR ANÚNCIO',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: verdePrincipal,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: OutlinedButton.icon(
                          onPressed: excluindo ? null : confirmarExclusao,
                          icon: excluindo
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.redAccent,
                                  ),
                                )
                              : const Icon(Icons.delete_outline),
                          label: Text(
                            excluindo ? 'EXCLUINDO...' : 'EXCLUIR ANÚNCIO',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.redAccent,
                            side: const BorderSide(color: Colors.redAccent),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                    ],

                    // ENTRAR EM CONTATO
                    if (!ehDono)
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            abrirChat(anuncio);
                          },
                          icon: const Icon(Icons.chat_bubble_outline),
                          label: const Text(
                            'ENTRAR EM CONTATO',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: verdePrincipal,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),

                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // BUILD

  @override
  /// Monta a interface a partir do estado atual; consultas assíncronas tratam seus próprios estados de carregamento e erro.
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),

      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        title: const Text(
          'Detalhes do anúncio',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),

      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('anuncios')
            .doc(widget.anuncioId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: verdePrincipal),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Erro ao carregar anúncio.\n'
                '${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            );
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(
              child: Text('Este anúncio não está mais disponível.'),
            );
          }

          final anuncio = snapshot.data!.data();

          if (anuncio == null) {
            return const Center(child: Text('Anúncio não encontrado.'));
          }

          return construirConteudo(anuncio);
        },
      ),
    );
  }
}
