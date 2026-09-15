/// Formato de grupo de produto conforme retornado pela API (real ou mock).
class GroupDto {
  final String id;
  final String name;
  final String? imageUrl;
  final int sortOrder;

  GroupDto({
    required this.id,
    required this.name,
    this.imageUrl,
    this.sortOrder = 0,
  });

  factory GroupDto.fromJson(Map<String, dynamic> json) {
    return GroupDto(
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
