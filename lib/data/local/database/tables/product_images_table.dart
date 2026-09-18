import 'package:drift/drift.dart';

import 'products_table.dart';

/// Imagens adicionais de um produto (0 a N). A primeira, por [sortOrder], é
/// usada como capa/miniatura em listas, cartão do carrinho e destaques da
/// tela Início; no detalhe do produto todas aparecem em um slide.
///
/// [path] guarda tanto uma URL (http/https, exibida com `Image.network`)
/// quanto um caminho de arquivo local (foto tirada com a câmera ou
/// escolhida na galeria, copiada para a pasta de documentos do app e
/// exibida com `Image.file`).
@DataClassName('ProductImageRow')
class ProductImagesTable extends Table {
  @override
  String get tableName => 'product_images';

  TextColumn get id => text()();
  TextColumn get productId =>
      text().references(ProductsTable, #id, onDelete: KeyAction.cascade)();
  TextColumn get path => text()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}
