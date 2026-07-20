class Category {
  final int id;
  final String name;
  final String icon;
  final String type;
  Category({required this.id,required this.name,required this.icon,required this.type});
  factory Category.fromjson(Map<String, dynamic> json) {
    return Category(
      id: json['id'] as int,
      name: json['name'] as String,
      icon: json['icon'] as String? ??'help',
      type: json['type'] as String,
    );
  } 
  Map<String, dynamic> tojson() {
    return {
      'id': id,
      'name': name,
      'icon': icon,
      'type': type,
    };
  }
}