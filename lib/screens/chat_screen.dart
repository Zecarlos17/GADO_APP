// Exibe o histórico em tempo real e envia mensagem e prévia em uma única gravação atômica.

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChatScreen extends StatefulWidget {
  final String conversaId;
  final String outroUsuarioId;
  final String outroUsuarioNome;
  final String anuncioId;
  final String anuncioTitulo;

  const ChatScreen({
    super.key,
    required this.conversaId,
    required this.outroUsuarioId,
    required this.outroUsuarioNome,
    required this.anuncioId,
    required this.anuncioTitulo,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  static const verdePrincipal = Color(0xFF0B6B2C);

  final TextEditingController mensagemController = TextEditingController();

  final ScrollController scrollController = ScrollController();

  bool enviando = false;

  // ENVIAR MENSAGEM

  /// Envia texto e atualiza a prévia no mesmo batch; as regras exigem que os dois correspondam.
  Future<void> enviarMensagem() async {
    final texto = mensagemController.text.trim();

    if (texto.isEmpty || enviando) {
      return;
    }

    if (texto.length > 2000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A mensagem deve ter até 2.000 caracteres.'),
        ),
      );
      return;
    }

    final usuario = FirebaseAuth.instance.currentUser;

    if (usuario == null) {
      return;
    }

    setState(() {
      enviando = true;
    });

    try {
      final conversaRef = FirebaseFirestore.instance
          .collection('conversas')
          .doc(widget.conversaId);

      final mensagemRef = conversaRef.collection('mensagens').doc();

      final batch = FirebaseFirestore.instance.batch();

      batch.set(mensagemRef, {
        'texto': texto,
        'remetenteId': usuario.uid,
        'destinatarioId': widget.outroUsuarioId,
        'criadoEm': FieldValue.serverTimestamp(),
      });

      batch.update(conversaRef, {
        'ultimaMensagemId': mensagemRef.id,
        'ultimaMensagem': texto,
        'ultimaMensagemEm': FieldValue.serverTimestamp(),
        'atualizadoEm': FieldValue.serverTimestamp(),
      });

      await batch.commit();

      if (mensagemController.text.trim() == texto) {
        mensagemController.clear();
      }

      if (scrollController.hasClients) {
        Future.delayed(const Duration(milliseconds: 200), () {
          if (scrollController.hasClients) {
            scrollController.animateTo(
              0,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          }
        });
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Erro ao enviar mensagem: $e')));
    } finally {
      if (mounted) {
        setState(() {
          enviando = false;
        });
      }
    }
  }

  // FORMATAR HORÁRIO

  /// Formata o Timestamp da mensagem para apresentação no histórico.
  String formatarHorario(dynamic valor) {
    if (valor is! Timestamp) {
      return '';
    }

    final data = valor.toDate();

    final hora = data.hour.toString().padLeft(2, '0');

    final minuto = data.minute.toString().padLeft(2, '0');

    return '$hora:$minuto';
  }

  // BOLHA DA MENSAGEM

  /// Alinha e estiliza a mensagem conforme ela tenha sido enviada ou recebida.
  Widget mensagemBolha(Map<String, dynamic> dados, String meuUsuarioId) {
    final texto = dados['texto']?.toString() ?? '';

    final remetenteId = dados['remetenteId']?.toString() ?? '';

    final minhaMensagem = remetenteId == meuUsuarioId;

    return Align(
      alignment: minhaMensagem ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 330),
        margin: const EdgeInsets.only(bottom: 10, left: 12, right: 12),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 7),
        decoration: BoxDecoration(
          color: minhaMensagem ? verdePrincipal : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(minhaMensagem ? 16 : 3),
            bottomRight: Radius.circular(minhaMensagem ? 3 : 16),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 5,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                texto,
                style: TextStyle(
                  color: minhaMensagem ? Colors.white : Colors.black87,
                  fontSize: 15,
                ),
              ),
            ),

            const SizedBox(height: 4),

            Text(
              formatarHorario(dados['criadoEm']),
              style: TextStyle(
                color: minhaMensagem ? Colors.white70 : Colors.black45,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  /// Libera os controladores criados por esta tela para não manter recursos após seu fechamento.
  void dispose() {
    mensagemController.dispose();
    scrollController.dispose();
    super.dispose();
  }

  // TELA

  @override
  /// Monta a interface a partir do estado atual; consultas assíncronas tratam seus próprios estados de carregamento e erro.
  Widget build(BuildContext context) {
    final usuario = FirebaseAuth.instance.currentUser;

    if (usuario == null) {
      return const Scaffold(
        body: Center(child: Text('Usuário não autenticado.')),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF3F5F2),

      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        titleSpacing: 0,
        title: Row(
          children: [
            const CircleAvatar(
              backgroundColor: Color(0xFFE5F2E8),
              child: Icon(Icons.person, color: verdePrincipal),
            ),

            const SizedBox(width: 10),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.outroUsuarioNome,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  Text(
                    widget.anuncioTitulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: Colors.black54),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),

      body: Column(
        children: [
          // IDENTIFICAÇÃO DO ANÚNCIO

          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: const Color(0xFFE5F2E8),
            child: Row(
              children: [
                const Icon(Icons.agriculture, color: verdePrincipal),

                const SizedBox(width: 10),

                Expanded(
                  child: Text(
                    'Conversa sobre: ${widget.anuncioTitulo}',
                    style: const TextStyle(
                      color: verdePrincipal,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // MENSAGENS
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('conversas')
                  .doc(widget.conversaId)
                  .collection('mensagens')
                  .orderBy('criadoEm', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: verdePrincipal),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'Erro ao carregar mensagens.\n'
                        '${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                final mensagens = snapshot.data?.docs ?? [];

                if (mensagens.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(30),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.chat_bubble_outline,
                            size: 55,
                            color: Colors.black26,
                          ),

                          SizedBox(height: 12),

                          Text(
                            'Nenhuma mensagem ainda',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          SizedBox(height: 5),

                          Text(
                            'Envie uma mensagem para iniciar a conversa.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.black54),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  controller: scrollController,
                  reverse: true,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  itemCount: mensagens.length,
                  itemBuilder: (context, index) {
                    final dados = mensagens[index].data();

                    return mensagemBolha(dados, usuario.uid);
                  },
                );
              },
            ),
          ),

          // CAMPO PARA ENVIAR
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFE5E5E5))),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: mensagemController,
                      textCapitalization: TextCapitalization.sentences,
                      minLines: 1,
                      maxLines: 4,
                      onSubmitted: (_) {
                        enviarMensagem();
                      },
                      decoration: InputDecoration(
                        hintText: 'Digite uma mensagem...',
                        filled: true,
                        fillColor: const Color(0xFFF5F5F5),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 8),

                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: verdePrincipal,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      onPressed: enviando ? null : enviarMensagem,
                      icon: enviando
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.send, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
