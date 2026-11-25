import 'package:flutter_test/flutter_test.dart';
import 'package:app_gado/utils/preco.dart';

void main() {
  for (final entrada in ['8500,50', '8500.50', '8.500,50', 'R\$ 8.500,50']) {
    test('Preço $entrada preserva os centavos', () {
      expect(interpretarPreco(entrada), 8500.50);
    });
  }
  test('Milhares brasileiros e valores inteiros', () {
    expect(interpretarPreco('8.500'), 8500);
    expect(interpretarPreco('1.234.567,89'), 1234567.89);
    expect(interpretarPreco('8500'), 8500);
    expect(interpretarPreco('0,01'), 0.01);
  });
  for (final entrada in [
    '',
    '-5',
    '0',
    'NaN',
    'Infinity',
    '1e5',
    '12.34,56',
    '8,500.50',
    '1,234',
    '1000000001',
  ]) {
    test('Rejeita preço inválido: $entrada', () {
      expect(interpretarPreco(entrada), isNull);
    });
  }
}
