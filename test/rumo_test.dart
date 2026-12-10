import 'package:capihard/core/motor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a vista segue a direção do passo', () {
    expect(rumoDe(0, -3, Rumo.baixo), Rumo.cima);
    expect(rumoDe(0, 3, Rumo.cima), Rumo.baixo);
    expect(rumoDe(3, 0, Rumo.baixo), Rumo.lado);
    expect(rumoDe(-3, .5, Rumo.cima), Rumo.lado);
  });

  test('na diagonal a vista não fica trocando', () {
    expect(rumoDe(2, -2, Rumo.lado), Rumo.lado);
    expect(rumoDe(2, -2, Rumo.cima), Rumo.cima);
    expect(rumoDe(2, 2, Rumo.baixo), Rumo.baixo);
    // de costas, descendo na diagonal: vira
    expect(rumoDe(2, 2.2, Rumo.cima), Rumo.baixo);
  });

  test('parada, fica como estava', () {
    expect(rumoDe(0, 0, Rumo.lado), Rumo.lado);
  });
}
