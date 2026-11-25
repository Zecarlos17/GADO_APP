/// Aceita moeda brasileira e ponto decimal de teclados numéricos.
/// Um ponto seguido de três dígitos representa milhar (ex.: 8.500).
double? interpretarPreco(String entrada) {
  var valor = entrada.trim().replaceFirst(RegExp(r'^R\$\s*'), '');
  valor = valor.replaceAll(RegExp(r'\s'), '');
  // Primeiro reconhece milhares brasileiros para não confundi-los com centavos.
  if (RegExp(r'^\d{1,3}(\.\d{3})+(,\d{1,2})?$').hasMatch(valor)) {
    valor = valor.replaceAll('.', '').replaceAll(',', '.');
  } else if (RegExp(r'^\d+(,\d{1,2})?$').hasMatch(valor)) {
    valor = valor.replaceAll(',', '.');
  } else if (!RegExp(r'^\d+\.\d{1,2}$').hasMatch(valor)) {
    return null;
  }
  // A conversão só acontece após validar o formato; aplica também o limite do banco.
  final numero = double.tryParse(valor);
  return numero != null && numero.isFinite && numero > 0 && numero <= 1000000000
      ? numero
      : null;
}
