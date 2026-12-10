/// Os visuais da Capi. Uns se compram com laranjas; os do Capi Pro vêm na
/// compra.
enum Visual {
  classica(0, false),
  chapeu(100, false),
  oculos(250, false),
  coroa(450, false),
  noturna(0, true),
  dourada(0, true);

  const Visual(this.laranjas, this.doPro);

  /// Preço em laranjas (0 = de graça ou do Pro).
  final int laranjas;

  /// Só com o Capi Pro.
  final bool doPro;

  static Visual porNome(String? n) => Visual.values.firstWhere(
    (v) => v.name == n,
    orElse: () => Visual.classica,
  );
}
