// Combina a consulta de anúncios permitidos com os filtros de texto e categoria na tela.

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'detalhes_anuncio_screen.dart';

class BuscarScreen extends StatefulWidget {
  final String? categoriaInicial;

  const BuscarScreen({super.key, this.categoriaInicial});

  @override
  State<BuscarScreen> createState() => _BuscarScreenState();
}

class _BuscarScreenState extends State<BuscarScreen> {
  static const verdePrincipal = Color(0xFF0B6B2C);

  final TextEditingController pesquisaController = TextEditingController();

  String termoPesquisa = '';

  // null = Todos
  // bovino = Bovinos
  // bezerro = Bezerros

  String? categoriaSelecionada;

  // NORMALIZAR CATEGORIA

  /// Converte variações do nome da categoria para o formato usado pelos filtros.
  String normalizarCategoria(String? categoria) {
    final valor = categoria?.trim().toLowerCase() ?? '';

    if (valor == 'bovino' || valor == 'bovinos') {
      return 'bovino';
    }

    if (valor == 'bezerro' || valor == 'bezerros') {
      return 'bezerro';
    }

    if (valor == 'todos' || valor == 'todas') {
      return '';
    }

    return valor;
  }

  // NOME DA CATEGORIA PARA MOSTRAR NA TELA

  /// Fornece o rótulo legível da categoria selecionada.
  String nomeCategoria(String? categoria) {
    final categoriaNormalizada = normalizarCategoria(categoria);

    if (categoriaNormalizada == 'bovino') {
      return 'Bovinos';
    }

    if (categoriaNormalizada == 'bezerro') {
      return 'Bezerros';
    }

    return categoria ?? '';
  }

  // INICIAR TELA

  @override
  /// Prepara os valores iniciais da tela uma única vez, antes da primeira renderização.
  void initState() {
    super.initState();

    final categoriaInicialNormalizada = normalizarCategoria(
      widget.categoriaInicial,
    );

    if (categoriaInicialNormalizada.isEmpty) {
      categoriaSelecionada = null;
    } else {
      categoriaSelecionada = categoriaInicialNormalizada;
    }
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

  // VERIFICAR SE ANÚNCIO COMBINA

  /// Verifica se os dados do anúncio correspondem ao texto e à categoria pesquisados.
  bool anuncioCombina(Map<String, dynamic> dados) {
    // FILTRO DE CATEGORIA

    final categoriaAnuncio = normalizarCategoria(
      dados['categoria']?.toString(),
    );

    if (categoriaSelecionada != null) {
      if (categoriaAnuncio != categoriaSelecionada) {
        return false;
      }
    }

    // FILTRO DE TEXTO

    if (termoPesquisa.isEmpty) {
      return true;
    }

    final termo = termoPesquisa.toLowerCase().trim();

    final titulo = dados['titulo']?.toString().toLowerCase() ?? '';
    final raca = dados['raca']?.toString().toLowerCase() ?? '';
    final localizacao = dados['localizacao']?.toString().toLowerCase() ?? '';
    final sexo = dados['sexo']?.toString().toLowerCase() ?? '';

    String categoriaParaPesquisa = categoriaAnuncio;

    if (categoriaAnuncio == 'bovino') {
      categoriaParaPesquisa = 'bovino bovinos';
    } else if (categoriaAnuncio == 'bezerro') {
      categoriaParaPesquisa = 'bezerro bezerros';
    }

    return titulo.contains(termo) ||
        raca.contains(termo) ||
        localizacao.contains(termo) ||
        sexo.contains(termo) ||
        categoriaParaPesquisa.contains(termo);
  }

  // ESCOLHER IMAGEM DO ANÚNCIO

  /// Escolhe a imagem local de apresentação conforme os dados da categoria.
  String imagemDoAnuncio(Map<String, dynamic> dados) {
    final categoria = normalizarCategoria(dados['categoria']?.toString());

    if (categoria == 'bezerro') {
      return 'assets/images/Bezerro.jpg';
    }

    return 'assets/images/bovinos.jpg';
  }

  // CARD DO ANÚNCIO

  /// Apresenta um resultado da pesquisa com seus dados e acesso aos detalhes.
  Widget cardAnuncio(QueryDocumentSnapshot<Map<String, dynamic>> documento) {
    final dados = documento.data();

    final titulo = dados['titulo']?.toString() ?? 'Sem título';

    final categoria = nomeCategoria(dados['categoria']?.toString());

    final raca = dados['raca']?.toString() ?? 'Não informado';

    final sexo = dados['sexo']?.toString() ?? 'Não informado';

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
        margin: const EdgeInsets.only(bottom: 14),

        decoration: BoxDecoration(
          color: Colors.white,

          borderRadius: BorderRadius.circular(14),

          border: Border.all(color: const Color(0xFFE7E7E7)),

          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 7,
              offset: const Offset(0, 3),
            ),
          ],
        ),

        child: Row(
          children: [
            // IMAGEM

            SizedBox(
              width: 115,
              height: 145,

              child: ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(14),
                  bottomLeft: Radius.circular(14),
                ),

                child: Image.asset(
                  imagemDoAnuncio(dados),

                  fit: BoxFit.cover,

                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: const Color(0xFFDDE8DF),

                      child: const Icon(
                        Icons.agriculture,
                        color: Color(0xFF56745C),
                        size: 58,
                      ),
                    );
                  },
                ),
              ),
            ),

            const SizedBox(width: 14),

            // INFORMAÇÕES
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 11),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    if (categoria.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),

                        decoration: BoxDecoration(
                          color: const Color(0xFFE5F2E8),

                          borderRadius: BorderRadius.circular(7),
                        ),

                        child: Text(
                          categoria,

                          style: const TextStyle(
                            color: verdePrincipal,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                    if (categoria.isNotEmpty) const SizedBox(height: 5),

                    Text(
                      titulo,

                      maxLines: 1,

                      overflow: TextOverflow.ellipsis,

                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      '$raca • $sexo',

                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 13,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      '${idade ?? '-'} meses • ${formatarPeso(peso)} kg',

                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                    ),

                    const SizedBox(height: 5),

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
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const Padding(
              padding: EdgeInsets.only(right: 10),

              child: Icon(Icons.chevron_right, color: Colors.black38),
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
          return const Padding(
            padding: EdgeInsets.all(40),

            child: Center(
              child: CircularProgressIndicator(color: verdePrincipal),
            ),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(20),

              child: Text(
                'Não foi possível carregar os anúncios.\n'
                '${snapshot.error}',

                textAlign: TextAlign.center,

                style: const TextStyle(color: Colors.redAccent),
              ),
            ),
          );
        }

        final documentos = snapshot.data?.docs ?? [];

        final anuncios = documentos
            .where((documento) => anuncioCombina(documento.data()))
            .toList();

        // MAIS RECENTES PRIMEIRO

        anuncios.sort((a, b) {
          final dataA = a.data()['criadoEm'];
          final dataB = b.data()['criadoEm'];

          if (dataA is Timestamp && dataB is Timestamp) {
            return dataB.compareTo(dataA);
          }

          return 0;
        });

        // NENHUM RESULTADO

        if (anuncios.isEmpty) {
          String mensagem;

          if (categoriaSelecionada != null && termoPesquisa.isNotEmpty) {
            mensagem =
                'Nenhum anúncio de ${nomeCategoria(categoriaSelecionada)} encontrado para "$termoPesquisa".';
          } else if (categoriaSelecionada != null) {
            mensagem =
                'Nenhum anúncio de ${nomeCategoria(categoriaSelecionada)} encontrado.';
          } else if (termoPesquisa.isNotEmpty) {
            mensagem = 'Nenhum anúncio encontrado para "$termoPesquisa".';
          } else {
            mensagem = 'Nenhum anúncio disponível.';
          }

          return Container(
            width: double.infinity,

            padding: const EdgeInsets.symmetric(vertical: 45, horizontal: 20),

            decoration: BoxDecoration(
              color: Colors.white,

              borderRadius: BorderRadius.circular(14),
            ),

            child: Column(
              children: [
                const Icon(Icons.search_off, size: 60, color: Colors.black26),

                const SizedBox(height: 12),

                const Text(
                  'Nenhum anúncio encontrado',

                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 5),

                Text(
                  mensagem,

                  textAlign: TextAlign.center,

                  style: const TextStyle(color: Colors.black54),
                ),
              ],
            ),
          );
        }

        return Column(
          children: anuncios
              .map((documento) => cardAnuncio(documento))
              .toList(),
        );
      },
    );
  }

  // LIMPAR PESQUISA

  /// Limpa os filtros de pesquisa e atualiza a apresentação da lista.
  void limparPesquisa() {
    pesquisaController.clear();

    setState(() {
      termoPesquisa = '';
    });
  }

  // ALTERAR CATEGORIA

  /// Atualiza a categoria selecionada e solicita a reconstrução da tela.
  void alterarCategoria(String? categoria) {
    setState(() {
      categoriaSelecionada = categoria;
    });
  }

  @override
  /// Libera os controladores criados por esta tela para não manter recursos após seu fechamento.
  void dispose() {
    pesquisaController.dispose();

    super.dispose();
  }

  // TELA

  @override
  /// Monta a interface a partir do estado atual; consultas assíncronas tratam seus próprios estados de carregamento e erro.
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7F4),

      // APP BAR
      appBar: AppBar(
        backgroundColor: Colors.white,

        surfaceTintColor: Colors.white,

        foregroundColor: Colors.black87,

        elevation: 0,

        title: const Text(
          'Buscar anúncios',

          style: TextStyle(fontWeight: FontWeight.bold),
        ),

        centerTitle: true,
      ),

      // CONTEÚDO
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),

            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 40),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  const Text(
                    'Encontre o gado ideal',

                    style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 5),

                  const Text(
                    'Pesquise por título, raça, sexo ou localização.',

                    style: TextStyle(color: Colors.black54),
                  ),

                  const SizedBox(height: 18),

                  // PESQUISA
                  TextField(
                    controller: pesquisaController,

                    onChanged: (valor) {
                      setState(() {
                        termoPesquisa = valor.trim();
                      });
                    },

                    decoration: InputDecoration(
                      hintText: 'Ex: Nelore, Bauru, Macho...',

                      prefixIcon: const Icon(Icons.search),

                      suffixIcon: termoPesquisa.isNotEmpty
                          ? IconButton(
                              onPressed: limparPesquisa,

                              icon: const Icon(Icons.close),
                            )
                          : null,

                      filled: true,

                      fillColor: Colors.white,

                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),

                        borderSide: BorderSide.none,
                      ),

                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),

                        borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
                      ),

                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),

                        borderSide: const BorderSide(
                          color: verdePrincipal,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  // CATEGORIAS
                  const Text(
                    'Categoria',

                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),

                  const SizedBox(height: 10),

                  Wrap(
                    spacing: 8,
                    runSpacing: 8,

                    children: [
                      // TODOS

                      ChoiceChip(
                        label: const Text('Todos'),

                        selected: categoriaSelecionada == null,

                        onSelected: (_) {
                          alterarCategoria(null);
                        },

                        selectedColor: const Color(0xFFDDEFE2),

                        labelStyle: TextStyle(
                          color: categoriaSelecionada == null
                              ? verdePrincipal
                              : Colors.black87,

                          fontWeight: categoriaSelecionada == null
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),

                      // BOVINOS
                      ChoiceChip(
                        label: const Text('Bovinos'),

                        selected: categoriaSelecionada == 'bovino',

                        onSelected: (_) {
                          alterarCategoria('bovino');
                        },

                        selectedColor: const Color(0xFFDDEFE2),

                        labelStyle: TextStyle(
                          color: categoriaSelecionada == 'bovino'
                              ? verdePrincipal
                              : Colors.black87,

                          fontWeight: categoriaSelecionada == 'bovino'
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),

                      // BEZERROS
                      ChoiceChip(
                        label: const Text('Bezerros'),

                        selected: categoriaSelecionada == 'bezerro',

                        onSelected: (_) {
                          alterarCategoria('bezerro');
                        },

                        selectedColor: const Color(0xFFDDEFE2),

                        labelStyle: TextStyle(
                          color: categoriaSelecionada == 'bezerro'
                              ? verdePrincipal
                              : Colors.black87,

                          fontWeight: categoriaSelecionada == 'bezerro'
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 25),

                  // RESULTADOS
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Resultados',

                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      if (categoriaSelecionada != null)
                        Text(
                          nomeCategoria(categoriaSelecionada),

                          style: const TextStyle(
                            color: verdePrincipal,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),

                  if (termoPesquisa.isNotEmpty) ...[
                    const SizedBox(height: 5),

                    Text(
                      'Buscando: "$termoPesquisa"',

                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                    ),
                  ],

                  const SizedBox(height: 15),

                  listaAnuncios(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
