class Profile {
  final String id;
  final String? fullName;
  final String? phone;
  final String? currency;

  Profile({
    required this.id,
    this.fullName,
    this.phone,
    this.currency,
  });

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      id: json['id'] as String,
      fullName: json['full_name'] as String?,
      phone: json['phone'] as String?,
      currency: json['currency'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'phone': phone,
      'currency': currency,
    };
  }
}