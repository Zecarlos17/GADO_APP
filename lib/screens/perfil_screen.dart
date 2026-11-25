// Exibe os dados privados da própria conta e os anúncios associados ao seu UID.

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'login_screen.dart';
import 'detalhes_anuncio_screen.dart';
import 'editar_perfil_screen.dart';

class PerfilScreen extends StatefulWidget {
  const PerfilScreen({super.key});

  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  static const verdePrincipal = Color(0xFF0B6B2C);
  static const verdeEscuro = Color(0xFF174D2A);

  // LOGOUT

  /// Encerra a sessão no Firebase Authentication e retorna ao fluxo de login.
  Future<void> sair() async {
    await FirebaseAuth.instance.signOut();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false,
    );
  }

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
      return '-';
    }

    if (peso is int) {
      return peso.toString();
    }

    if (peso is double) {
      if (peso == peso.roundToDouble()) {
        return peso.toInt().toString();
      }

      return peso.toStringAsFixed(1).replaceAll('.', ',');
    }

    return peso.toString();
  }

  // ITEM DE INFORMAÇÃO DO PERFIL

  /// Padroniza a exibição de um dado do perfil com rótulo e ícone.
  Widget itemPerfil({
    required IconData icone,
    required String titulo,
    required String valor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE7E7E7)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: Color(0xFFE5F2E8),
              shape: BoxShape.circle,
            ),
            child: Icon(icone, color: verdePrincipal, size: 21),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(color: Colors.black54, fontSize: 12),
                ),
                const SizedBox(height: 3),
                Text(
                  valor.isEmpty ? 'Não informado' : valor,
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

  // CARD DOS MEUS ANÚNCIOS

  /// Apresenta um anúncio pertencente à conta dentro do perfil.
  Widget cardMeuAnuncio(QueryDocumentSnapshot<Map<String, dynamic>> documento) {
    final dados = documento.data();

    final titulo = dados['titulo']?.toString() ?? 'Sem título';

    final raca = dados['raca']?.toString() ?? 'Não informado';

    final localizacao = dados['localizacao']?.toString() ?? 'Não informado';

    final idade = dados['idade'];
    final peso = dados['peso'];
    final preco = dados['preco'];

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                DetalhesAnuncioScreen(anuncioId: documento.id, anuncio: dados),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE7E7E7)),
        ),
        child: Row(
          children: [
            // Visual temporário do anúncio
            Container(
              width: 85,
              height: 85,
              decoration: BoxDecoration(
                color: const Color(0xFFDDE8DF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.agriculture,
                color: Color(0xFF56745C),
                size: 48,
              ),
            ),

            const SizedBox(width: 14),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    raca,
                    style: const TextStyle(color: Colors.black54, fontSize: 13),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    '${idade ?? '-'} meses • ${formatarPeso(peso)} kg',
                    style: const TextStyle(color: Colors.black54, fontSize: 12),
                  ),

                  const SizedBox(height: 4),

                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 14,
                        color: Colors.black45,
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          localizacao,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.black54,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 7),

                  Text(
                    formatarPreco(preco),
                    style: const TextStyle(
                      color: verdePrincipal,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),

            const Icon(Icons.chevron_right, color: Colors.black38),
          ],
        ),
      ),
    );
  }

  // MEUS ANÚNCIOS

  /// Consulta anúncios pelo UID do proprietário e acompanha as alterações em tempo real.
  Widget meusAnuncios(String uid) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('anuncios')
          .where('usuarioId', isEqualTo: uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(30),
            child: Center(
              child: CircularProgressIndicator(color: verdePrincipal),
            ),
          );
        }

        if (snapshot.hasError) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              'Não foi possível carregar seus anúncios.\n'
              '${snapshot.error}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.redAccent),
            ),
          );
        }

        final documentos = snapshot.data?.docs ?? [];

        documentos.sort((a, b) {
          final dataA = a.data()['criadoEm'];
          final dataB = b.data()['criadoEm'];

          if (dataA is Timestamp && dataB is Timestamp) {
            return dataB.compareTo(dataA);
          }

          return 0;
        });

        if (documentos.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 35, horizontal: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.agriculture_outlined,
                  size: 55,
                  color: Colors.black26,
                ),
                SizedBox(height: 12),
                Text(
                  'Você ainda não possui anúncios',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 5),
                Text(
                  'Seus anúncios publicados aparecerão aqui.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54),
                ),
              ],
            ),
          );
        }

        return Column(
          children: documentos
              .map((documento) => cardMeuAnuncio(documento))
              .toList(),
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
        title: const Text(
          'Meu Perfil',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),

      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('usuarios')
            .doc(usuario.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: verdePrincipal),
            );
          }

          if (snapshot.hasError) {
            return const Center(child: Text('Erro ao carregar o perfil.'));
          }

          final dados = snapshot.data?.data() ?? {};

          final nomeCompleto =
              dados['nomeCompleto']?.toString() ??
              usuario.displayName ??
              'Usuário';

          final email = dados['email']?.toString() ?? usuario.email ?? '';

          final telefone = dados['telefone']?.toString() ?? '';

          final localizacao = dados['localizacao']?.toString() ?? '';

          final tipoConta = dados['tipoConta']?.toString() ?? '';

          String tipoContaFormatado = tipoConta;

          if (tipoConta.toLowerCase() == 'vendedor') {
            tipoContaFormatado = 'Vendedor';
          } else if (tipoConta.toLowerCase() == 'comprador') {
            tipoContaFormatado = 'Comprador';
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 40),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // CABEÇALHO DO PERFIL

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: verdeEscuro,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 85,
                            height: 85,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.person,
                              color: verdePrincipal,
                              size: 50,
                            ),
                          ),

                          const SizedBox(height: 14),

                          Text(
                            nomeCompleto,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 5),

                          Text(
                            tipoContaFormatado.isEmpty
                                ? 'Usuário App Gado'
                                : tipoContaFormatado,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 25),

                    // DADOS DA CONTA
                    const Text(
                      'Dados da conta',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 12),

                    itemPerfil(
                      icone: Icons.person_outline,
                      titulo: 'Nome',
                      valor: nomeCompleto,
                    ),

                    itemPerfil(
                      icone: Icons.email_outlined,
                      titulo: 'E-mail',
                      valor: email,
                    ),

                    itemPerfil(
                      icone: Icons.phone_outlined,
                      titulo: 'Telefone',
                      valor: telefone,
                    ),

                    itemPerfil(
                      icone: Icons.location_on_outlined,
                      titulo: 'Localização',
                      valor: localizacao,
                    ),

                    itemPerfil(
                      icone: Icons.badge_outlined,
                      titulo: 'Tipo de conta',
                      valor: tipoContaFormatado,
                    ),

                    const SizedBox(height: 10),

                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => EditarPerfilScreen(
                                nome: nomeCompleto,
                                telefone: telefone,
                                localizacao: localizacao,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text(
                          'EDITAR PERFIL',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: verdePrincipal,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 25),

                    // MEUS ANÚNCIOS
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Meus anúncios',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),

                        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                          stream: FirebaseFirestore.instance
                              .collection('anuncios')
                              .where('usuarioId', isEqualTo: usuario.uid)
                              .snapshots(),
                          builder: (context, snapshot) {
                            final quantidade = snapshot.data?.docs.length ?? 0;

                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE5F2E8),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                quantidade.toString(),
                                style: const TextStyle(
                                  color: verdePrincipal,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    meusAnuncios(usuario.uid),

                    const SizedBox(height: 30),

                    // SAIR
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: OutlinedButton.icon(
                        onPressed: sair,
                        icon: const Icon(Icons.logout),
                        label: const Text(
                          'SAIR DA CONTA',
                          style: TextStyle(fontWeight: FontWeight.bold),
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
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
