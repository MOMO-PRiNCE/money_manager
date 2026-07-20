class Profile {
  final String id;
  final String? fullName;

  Profile({required this.id, this.fullName});
  factory Profile.fromjson(Map<String, dynamic> json) {
    return Profile(
      id: json['id'] as String,
      fullName: json['full_name'] as String?,
    );
  }
  Map<String, dynamic> tojson() {
    return {
      'id': id,
      'full_name':fullName, 
    };
  }
}