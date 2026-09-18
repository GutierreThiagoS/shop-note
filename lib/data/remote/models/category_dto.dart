/// Formato de categoria de produto conforme retornado pela API (real ou mock).
class CategoryDto {
  final String id;
  final String name;
  final String? imageUrl;
  final int sortOrder;

  CategoryDto({
    required this.id,
    required this.name,
    this.imageUrl,
    this.sortOrder = 0,
  });

  factory CategoryDto.fromJson(Map<String, dynamic> json) {
    return CategoryDto(
      id: json['id'].toString(),
      name: json['name'] as String,
      imageUrl: json['imageUrl'] as String?,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'imageUrl': imageUrl,
        'sortOrder': sortOrder,
      };
}
