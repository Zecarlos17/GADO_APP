// Lista somente as conversas em que a conta participa, com nome e prévia da última mensagem.

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'chat_screen.dart';

class MensagensScreen extends StatefulWidget {
  const MensagensScreen({super.key});

  @override
  State<MensagensScreen> createState() => _MensagensScreenState();
}

class _MensagensScreenState extends State<MensagensScreen> {
  static const verdePrincipal = Color(0xFF0B6B2C);

  // BUSCAR NOME DO OUTRO USUÁRIO

  /// Lê o nome do perfil público, sem consultar os dados privados de outra conta.
  Future<String> buscarNomeUsuario(String usuarioId) async {
    try {
      final documento = await FirebaseFirestore.instance
          .collection('usuarios_publicos')
          .doc(usuarioId)
          .get();

      if (!documento.exists) {
        return 'Usuário';
      }

      final dados = documento.data();

      return dados?['nomeCompleto']?.toString() ??
          dados?['nome']?.toString() ??
          'Usuário';
    } catch (_) {
      return 'Usuário';
    }
  }

  // FORMATAR DATA

  /// Converte o horário recebido do Firestore em um texto legível para a lista.
  String formatarData(dynamic valor) {
    if (valor is! Timestamp) {
      return '';
    }

    final data = valor.toDate();
    final agora = DateTime.now();

    final mesmoDia =
        data.year == agora.year &&
        data.month == agora.month &&
        data.day == agora.day;

    if (mesmoDia) {
      final hora = data.hour.toString().padLeft(2, '0');

      final minuto = data.minute.toString().padLeft(2, '0');

      return '$hora:$minuto';
    }

    final dia = data.day.toString().padLeft(2, '0');

    final mes = data.month.toString().padLeft(2, '0');

    return '$dia/$mes';
  }

  // CARD DA CONVERSA

  /// Mostra a identificação da conversa e permite abrir seu histórico de mensagens.
  Widget cardConversa(
    QueryDocumentSnapshot<Map<String, dynamic>> documento,
    String meuUsuarioId,
  ) {
    final dados = documento.data();

    final participantes = List<String>.from(dados['participantes'] ?? []);

    String outroUsuarioId = '';

    for (final id in participantes) {
      if (id != meuUsuarioId) {
        outroUsuarioId = id;
        break;
      }
    }

    final anuncioId = dados['anuncioId']?.toString() ?? '';

    final anuncioTitulo = dados['anuncioTitulo']?.toString() ?? 'Anúncio';

    final ultimaMensagem =
        dados['ultimaMensagem']?.toString() ?? 'Conversa iniciada';

    final ultimaMensagemEm = dados['ultimaMensagemEm'];

    if (outroUsuarioId.isEmpty) {
      return const SizedBox.shrink();
    }

    return FutureBuilder<String>(
      future: buscarNomeUsuario(outroUsuarioId),
      builder: (context, snapshotNome) {
        final nome = snapshotNome.data ?? 'Usuário';

        return InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ChatScreen(
                  conversaId: documento.id,
                  outroUsuarioId: outroUsuarioId,
                  outroUsuarioNome: nome,
                  anuncioId: anuncioId,
                  anuncioTitulo: anuncioTitulo,
                ),
              ),
            );
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE7E7E7)),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 27,
                  backgroundColor: Color(0xFFE5F2E8),
                  child: Icon(Icons.person, color: verdePrincipal, size: 29),
                ),

                const SizedBox(width: 13),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              nome,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),

                          Text(
                            formatarData(ultimaMensagemEm),
                            style: const TextStyle(
                              color: Colors.black45,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 3),

                      Text(
                        anuncioTitulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: verdePrincipal,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      const SizedBox(height: 5),

                      Text(
                        ultimaMensagem,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 5),

                const Icon(Icons.chevron_right, color: Colors.black38),
              ],
            ),
          ),
        );
      },
    );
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
      backgroundColor: const Color(0xFFF6F7F4),

      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Mensagens',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),

      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('conversas')
            // A consulta é limitada às conversas da conta, conforme a regra de leitura.
            .where('participantes', arrayContains: usuario.uid)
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
                  'Não foi possível carregar as conversas.\n'
                  '${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.redAccent),
                ),
              ),
            );
          }

          final documentos = snapshot.data?.docs ?? [];

          documentos.sort((a, b) {
            final dataA = a.data()['ultimaMensagemEm'];

            final dataB = b.data()['ultimaMensagemEm'];

            if (dataA is Timestamp && dataB is Timestamp) {
              return dataB.compareTo(dataA);
            }

            if (dataA is Timestamp) {
              return -1;
            }

            if (dataB is Timestamp) {
              return 1;
            }

            return 0;
          });

          if (documentos.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(30),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.chat_bubble_outline,
                      size: 65,
                      color: Colors.black26,
                    ),

                    SizedBox(height: 15),

                    Text(
                      'Nenhuma conversa',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    SizedBox(height: 6),

                    Text(
                      'Quando você entrar em contato com um vendedor, a conversa aparecerá aqui.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54),
                    ),
                  ],
                ),
              ),
            );
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 750),
              child: ListView.builder(
                padding: const EdgeInsets.all(18),
                itemCount: documentos.length,
                itemBuilder: (context, index) {
                  return cardConversa(documentos[index], usuario.uid);
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
