/// Formato de produto conforme retornado pela API (real ou mock).
class ProductDto {
  final String id;
  final String groupId;
  final String subgroupId;
  final String sku;
  final String name;
  final String? description;
  final double price;
  final String unit;
  final int stock;
  final String? imageUrl;

  ProductDto({
    required this.id,
    required this.groupId,
    required this.subgroupId,
    required this.sku,
    required this.name,
    this.description,
    required this.price,
    required this.unit,
    required this.stock,
    this.imageUrl,
  });

  factory ProductDto.fromJson(Map<String, dynamic> json) {
    return ProductDto(
      id: json['id'].toString(),
      groupId: json['groupId'].toString(),
      subgroupId: json['subgroupId'].toString(),
      sku: json['sku'].toString(),
      name: json['name'] as String,
      description: json['description'] as String?,
      price: (json['price'] as num).toDouble(),
      unit: json['unit'] as String? ?? 'UN',
      stock: (json['stock'] as num?)?.toInt() ?? 0,
      imageUrl: json['imageUrl'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'groupId': groupId,
        'subgroupId': subgroupId,
        'sku': sku,
        'name': name,
        'description': description,
        'price': price,
        'unit': unit,
        'stock': stock,
        'imageUrl': imageUrl,
      };
}
