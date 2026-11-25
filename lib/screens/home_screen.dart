// Apresenta ofertas, categorias e navegação principal do aplicativo.

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'login_screen.dart';
import 'cadastro_anuncio_screen.dart';
import 'detalhes_anuncio_screen.dart';
import 'perfil_screen.dart';
import 'mensagens_screen.dart';
import 'buscar_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int indiceAtual = 0;

  static const verdePrincipal = Color(0xFF0B6B2C);
  static const verdeEscuro = Color(0xFF174D2A);

  // MENU INFERIOR

  /// Encaminha a seleção do menu inferior para a tela correspondente.
  void mudarAba(int index) {
    if (index == 1) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const BuscarScreen()),
      );

      return;
    }

    if (index == 2) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const CadastroAnuncioScreen()),
      );

      return;
    }

    if (index == 3) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const MensagensScreen()),
      );

      return;
    }

    if (index == 4) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const PerfilScreen()),
      );

      return;
    }

    setState(() {
      indiceAtual = index;
    });
  }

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
      return '0';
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

  // ABRIR BUSCA

  /// Abre a pesquisa, opcionalmente com uma categoria já selecionada.
  void abrirBusca({String? categoria}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BuscarScreen(categoriaInicial: categoria),
      ),
    );
  }

  // CATEGORIA COM IMAGEM

  /// Constrói o botão visual de uma categoria e conecta o toque à busca.
  Widget botaoCategoria({
    required String imagem,
    required String titulo,
    String? categoria,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),

      onTap: () {
        abrirBusca(categoria: categoria);
      },

      child: SizedBox(
        width: 92,

        child: Column(
          children: [
            Container(
              width: 68,
              height: 68,

              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),

                border: Border.all(color: const Color(0xFFE0E0E0)),

                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 5,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),

              child: ClipRRect(
                borderRadius: BorderRadius.circular(17),

                child: Image.asset(
                  imagem,
                  width: 68,
                  height: 68,
                  fit: BoxFit.cover,

                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: const Color(0xFFDDE8DF),

                      child: const Icon(
                        Icons.agriculture,
                        color: verdePrincipal,
                        size: 30,
                      ),
                    );
                  },
                ),
              ),
            ),

            const SizedBox(height: 7),

            Text(
              titulo,
              textAlign: TextAlign.center,

              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  // CARD DO ANÚNCIO

  /// Monta o resumo de um anúncio e permite abrir seus detalhes.
  Widget cardAnimal(QueryDocumentSnapshot<Map<String, dynamic>> documento) {
    final dados = documento.data();

    final titulo = dados['titulo']?.toString() ?? 'Sem título';

    final raca = dados['raca']?.toString() ?? '';

    final sexo = dados['sexo']?.toString() ?? '';

    final localizacao =
        dados['localizacao']?.toString() ?? 'Local não informado';

    final idade = dados['idade'];
    final peso = dados['peso'];
    final preco = dados['preco'];

    return InkWell(
      borderRadius: BorderRadius.circular(16),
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
        width: 235,
        margin: const EdgeInsets.only(right: 14, bottom: 5),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE8E8E8)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // IMAGEM DO CARD

            SizedBox(
              height: 130,
              width: double.infinity,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(16),
                        topRight: Radius.circular(16),
                      ),
                      child: Image.asset(
                        'assets/images/bovinos.jpg',
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            color: const Color(0xFFDDE8DF),
                            child: const Icon(
                              Icons.agriculture,
                              size: 65,
                              color: Color(0xFF56745C),
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                  // camada escura bem leve
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(16),
                          topRight: Radius.circular(16),
                        ),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withOpacity(0.05),
                            Colors.black.withOpacity(0.20),
                          ],
                        ),
                      ),
                    ),
                  ),

                  Positioned(
                    top: 9,
                    right: 9,
                    child: Container(
                      width: 35,
                      height: 35,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.favorite_border,
                        size: 20,
                        color: Colors.black54,
                      ),
                    ),
                  ),

                  Positioned(
                    left: 10,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.55),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Imagem ilustrativa',
                        style: TextStyle(color: Colors.white, fontSize: 9),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // INFORMAÇÕES
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(13),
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
                      '$raca • $sexo',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Row(
                      children: [
                        const Icon(
                          Icons.monitor_weight_outlined,
                          size: 15,
                          color: Colors.black45,
                        ),

                        const SizedBox(width: 4),

                        Expanded(
                          child: Text(
                            '${idade ?? '-'} meses • ${formatarPeso(peso)} kg',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.black54,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 6),

                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 15,
                          color: Colors.black45,
                        ),

                        const SizedBox(width: 3),

                        Expanded(
                          child: Text(
                            localizacao,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.black54,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const Spacer(),

                    Text(
                      formatarPreco(preco),
                      style: const TextStyle(
                        color: verdePrincipal,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // LISTA DE ANÚNCIOS

  /// Escuta os anúncios em tempo real e apresenta carregamento, erro, lista vazia ou os cartões.
  Widget listaAnuncios() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('anuncios')
          // O feed só consulta anúncios ativos; a versão segura é exigida pelas regras.
          .where('ativo', isEqualTo: true)
          .where('versaoSeguranca', isEqualTo: 1)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 315,
            child: Center(
              child: CircularProgressIndicator(color: verdePrincipal),
            ),
          );
        }

        if (snapshot.hasError) {
          return SizedBox(
            height: 200,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Não foi possível carregar os anúncios.\n'
                  '${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.redAccent),
                ),
              ),
            ),
          );
        }

        final documentos = snapshot.data?.docs ?? [];

        if (documentos.isEmpty) {
          return Container(
            height: 220,
            margin: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.agriculture_outlined,
                    size: 55,
                    color: Colors.black26,
                  ),

                  SizedBox(height: 12),

                  Text(
                    'Nenhum anúncio encontrado',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),

                  SizedBox(height: 5),

                  Text(
                    'Seja o primeiro a anunciar!',
                    style: TextStyle(color: Colors.black54),
                  ),
                ],
              ),
            ),
          );
        }

        final anuncios = [...documentos];

        anuncios.sort((a, b) {
          final dataA = a.data()['criadoEm'];

          final dataB = b.data()['criadoEm'];

          if (dataA is Timestamp && dataB is Timestamp) {
            return dataB.compareTo(dataA);
          }

          return 0;
        });

        return SizedBox(
          height: 315,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(left: 18),
            itemCount: anuncios.length,
            itemBuilder: (context, index) {
              return cardAnimal(anuncios[index]);
            },
          ),
        );
      },
    );
  }

  // BANNER PRINCIPAL

  /// Constrói a faixa visual de apresentação da página inicial.
  Widget bannerPrincipal() {
    return Container(
      margin: const EdgeInsets.fromLTRB(18, 18, 18, 0),
      height: 230,
      width: double.infinity,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                'assets/images/Banner_Gado.jpg',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(color: verdeEscuro);
                },
              ),
            ),

            // CAMADA ESCURA
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Colors.black.withOpacity(0.72),
                      Colors.black.withOpacity(0.36),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),

            // TEXTO SOBRE A IMAGEM
            Positioned(
              left: 22,
              top: 24,
              bottom: 20,
              width: 260,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: verdePrincipal,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Text(
                      'APP GADO',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                  ),

                  const SizedBox(height: 13),

                  const Text(
                    'Encontre o melhor\nnegócio em gado',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 27,
                      height: 1.05,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 10),

                  const Text(
                    'Conectando produtores e oportunidades.',
                    style: TextStyle(color: Colors.white, fontSize: 13),
                  ),

                  const Spacer(),

                  ElevatedButton.icon(
                    onPressed: abrirBusca,
                    icon: const Icon(Icons.search, size: 18),
                    label: const Text('Explorar anúncios'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: verdePrincipal,
                      elevation: 0,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // TELA PRINCIPAL

  @override
  /// Monta a interface a partir do estado atual; consultas assíncronas tratam seus próprios estados de carregamento e erro.
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7F4),

      // APP BAR
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,

        leading: const Padding(
          padding: EdgeInsets.all(8),
          child: CircleAvatar(
            backgroundColor: Color(0xFFE5F2E8),
            child: Icon(Icons.agriculture, color: verdePrincipal),
          ),
        ),

        title: const Column(
          children: [
            Text(
              'GADO',
              style: TextStyle(
                color: verdePrincipal,
                fontSize: 17,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
            Text(
              'NEGÓCIOS',
              style: TextStyle(
                color: Colors.black54,
                fontSize: 9,
                letterSpacing: 2,
              ),
            ),
          ],
        ),

        centerTitle: true,

        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.notifications_none, color: Colors.black87),
          ),

          PopupMenuButton<String>(
            onSelected: (valor) {
              if (valor == 'sair') {
                sair();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'sair',
                child: Row(
                  children: [
                    Icon(Icons.logout, size: 20),
                    SizedBox(width: 10),
                    Text('Sair'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),

      // CONTEÚDO
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // BANNER COM FOTO

                  bannerPrincipal(),

                  // CAMPO DE BUSCA
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: abrirBusca,
                      child: IgnorePointer(
                        child: TextField(
                          decoration: InputDecoration(
                            hintText: 'Buscar por raça ou localização...',

                            prefixIcon: const Icon(Icons.search),

                            suffixIcon: const Icon(
                              Icons.tune,
                              color: verdePrincipal,
                            ),

                            filled: true,
                            fillColor: Colors.white,

                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),

                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: Color(0xFFE4E4E4),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 25),

                  // TÍTULO CATEGORIAS
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 18),
                    child: Text(
                      'Categorias',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // CATEGORIAS COM FOTOS
                  SizedBox(
                    height: 105,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      children: [
                        botaoCategoria(
                          imagem: 'assets/images/Bovino.jpg',
                          titulo: 'Bovinos',
                          categoria: 'Bovino',
                        ),

                        const SizedBox(width: 8),

                        botaoCategoria(
                          imagem: 'assets/images/Bezerro.jpg',
                          titulo: 'Bezerros',
                          categoria: 'Bezerro',
                        ),

                        const SizedBox(width: 8),

                        botaoCategoria(
                          imagem: 'assets/images/ofertas.jpg',
                          titulo: 'Ofertas',
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 22),

                  // OFERTAS
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Ofertas de Gado',
                                style: TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                              SizedBox(height: 3),

                              Text(
                                'Anúncios mais recentes',
                                style: TextStyle(
                                  color: Colors.black54,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),

                        TextButton(
                          onPressed: abrirBusca,
                          child: const Text(
                            'Ver todos',
                            style: TextStyle(
                              color: verdePrincipal,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 10),

                  // FIRESTORE
                  listaAnuncios(),

                  // BANNER ANUNCIAR
                  Container(
                    margin: const EdgeInsets.fromLTRB(18, 28, 18, 0),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: verdeEscuro,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 50,
                          height: 50,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.add,
                            color: verdePrincipal,
                            size: 28,
                          ),
                        ),

                        const SizedBox(width: 14),

                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Quer vender seu gado?',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                              SizedBox(height: 4),

                              Text(
                                'Crie um anúncio e encontre compradores.',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(width: 8),

                        ElevatedButton(
                          onPressed: () {
                            mudarAba(2);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: verdePrincipal,
                            elevation: 0,
                          ),
                          child: const Text('Anunciar'),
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

      // MENU INFERIOR
      bottomNavigationBar: NavigationBar(
        selectedIndex: indiceAtual,
        onDestinationSelected: mudarAba,
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFDDEFE2),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: verdePrincipal),
            label: 'Início',
          ),

          NavigationDestination(icon: Icon(Icons.search), label: 'Buscar'),

          NavigationDestination(
            icon: Icon(Icons.add_circle_outline),
            selectedIcon: Icon(Icons.add_circle, color: verdePrincipal),
            label: 'Anunciar',
          ),

          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            label: 'Mensagens',
          ),

          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}
