/// Formato de subgrupo de produto conforme retornado pela API (real ou mock).
class SubgroupDto {
  final String id;
  final String groupId;
  final String name;
  final String? imageUrl;
  final int sortOrder;

  SubgroupDto({
    required this.id,
    required this.groupId,
    required this.name,
    this.imageUrl,
    this.sortOrder = 0,
  });

  factory SubgroupDto.fromJson(Map<String, dynamic> json) {
    return SubgroupDto(
      id: json['id'].toString(),
      groupId: json['groupId'].toString(),
      name: json['name'] as String,
      imageUrl: json['imageUrl'] as String?,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'groupId': groupId,
        'name': name,
        'imageUrl': imageUrl,
        'sortOrder': sortOrder,
      };
}
